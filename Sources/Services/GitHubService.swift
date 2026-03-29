import Foundation

@MainActor @Observable
final class GitHubService {
    var myPRs: [PullRequest] = []
    var reviewPRs: [PullRequest] = []
    var isLoading: Bool = false
    var error: String?
    var username: String = ""

    let token: String
    private let endpoint = URL(string: "https://api.github.com/graphql")!
    private let dateFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()
    private let dateFormatterFractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    // MARK: - Init

    init() {
        let ghFound = Self.ghPath()
        guard let ghBinary = ghFound else {
            self.token = ""
            self.error = "gh CLI not found. Install it with: brew install gh"
            return
        }

        let fetchedToken = Self.fetchGHValue(binary: ghBinary, args: ["auth", "token"])
        self.token = fetchedToken
        if fetchedToken.isEmpty {
            self.error = "Not authenticated. Run: gh auth login"
        }
    }

    /// Find the gh binary — checks Homebrew (Apple Silicon + Intel), then falls back to PATH
    private nonisolated static func ghPath() -> String? {
        let candidates = [
            "/opt/homebrew/bin/gh",
            "/usr/local/bin/gh",
            "/run/current-system/sw/bin/gh",
        ]
        return candidates.first { FileManager.default.fileExists(atPath: $0) }
    }

    nonisolated private static func fetchGHValue(binary: String, args: [String]) -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: binary)
        process.arguments = args
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do {
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { return "" }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        } catch {
            return ""
        }
    }

    // MARK: - Fetch username

    func fetchUsername() async {
        if !username.isEmpty { return }

        let query = "{ viewer { login } }"
        do {
            let result = try await graphQLRequest(query: query)
            if let viewer = result["viewer"] as? [String: Any],
               let login = viewer["login"] as? String {
                username = login
            }
        } catch {
            self.error = "Failed to fetch username: \(error.localizedDescription)"
        }
    }

    // MARK: - GraphQL Query Builder

    private func buildQuery() -> String {
        let prFields = """
            id
            number
            title
            url
            repository { nameWithOwner }
            author { login }
            createdAt
            updatedAt
            isDraft
            additions
            deletions
            reviewDecision
            commits(last: 1) {
              nodes {
                commit {
                  statusCheckRollup { state }
                }
              }
            }
            totalCommentsCount
            reviewRequests(first: 20) {
              nodes {
                requestedReviewer {
                  ... on User { login }
                  ... on Team { name }
                }
              }
            }
            comments(last: 5) {
              nodes {
                id
                author { login }
                body
                createdAt
                url
              }
            }
            reviews(last: 10) {
              nodes {
                id
                author { login }
                body
                state
                createdAt
                url
              }
            }
        """

        return """
        query($searchQuery: String!) {
          myPRs: viewer {
            pullRequests(first: 50, states: OPEN, orderBy: {field: UPDATED_AT, direction: DESC}) {
              nodes {
                \(prFields)
              }
            }
          }
          reviewRequests: search(query: $searchQuery, type: ISSUE, first: 50) {
            nodes {
              ... on PullRequest {
                \(prFields)
              }
            }
          }
        }
        """
    }

    private func buildVariables() -> [String: Any] {
        ["searchQuery": "is:open is:pr review-requested:\(username)"]
    }

    // MARK: - Fetch

    func fetchData(settings: SettingsStore) async {
        isLoading = true
        error = nil

        // Ensure we have the username
        await fetchUsername()
        guard !username.isEmpty else {
            error = "Could not determine GitHub username"
            isLoading = false
            return
        }

        do {
            let dataDict = try await graphQLRequest(query: buildQuery(), variables: buildVariables())

            // Parse my PRs
            var parsedMyPRs: [PullRequest] = []
            if let viewer = dataDict["myPRs"] as? [String: Any],
               let pullRequests = viewer["pullRequests"] as? [String: Any],
               let nodes = pullRequests["nodes"] as? [[String: Any]] {
                parsedMyPRs = nodes.compactMap { parsePullRequest($0) }
            }

            // Parse review-requested PRs
            var parsedReviewPRs: [PullRequest] = []
            if let search = dataDict["reviewRequests"] as? [String: Any],
               let nodes = search["nodes"] as? [[String: Any]] {
                parsedReviewPRs = nodes.compactMap { parsePullRequest($0) }
            }

            // Apply repo filter
            if !settings.showAllRepos {
                parsedMyPRs = parsedMyPRs.filter { settings.shouldShow(repo: $0.repository) }
                parsedReviewPRs = parsedReviewPRs.filter { settings.shouldShow(repo: $0.repository) }
            }

            // Deduplicate review PRs against my PRs
            let myPRIDs = Set(parsedMyPRs.map { $0.id })
            parsedReviewPRs = parsedReviewPRs.filter { !myPRIDs.contains($0.id) }

            myPRs = parsedMyPRs
            reviewPRs = parsedReviewPRs
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
    }

    // MARK: - GraphQL Helper

    private func graphQLRequest(query: String, variables: [String: Any]? = nil) async throws -> [String: Any] {
        var jsonBody: [String: Any] = ["query": query]
        if let variables { jsonBody["variables"] = variables }
        let bodyData = try JSONSerialization.data(withJSONObject: jsonBody)

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = bodyData

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
            throw ServiceError.httpError(statusCode)
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let dataDict = json["data"] as? [String: Any] else {
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let errors = json["errors"] as? [[String: Any]],
               let firstMessage = errors.first?["message"] as? String {
                throw ServiceError.graphQL(firstMessage)
            }
            throw ServiceError.invalidResponse
        }

        return dataDict
    }

    // MARK: - Parsing Helpers

    private func parsePullRequest(_ node: [String: Any]) -> PullRequest? {
        guard let id = node["id"] as? String,
              let number = node["number"] as? Int,
              let title = node["title"] as? String,
              let url = node["url"] as? String,
              let repo = (node["repository"] as? [String: Any])?["nameWithOwner"] as? String,
              let authorLogin = (node["author"] as? [String: Any])?["login"] as? String,
              let createdAtStr = node["createdAt"] as? String,
              let updatedAtStr = node["updatedAt"] as? String,
              let createdAt = parseDate(createdAtStr),
              let updatedAt = parseDate(updatedAtStr) else {
            return nil
        }

        let isDraft = node["isDraft"] as? Bool ?? false
        let additions = node["additions"] as? Int ?? 0
        let deletions = node["deletions"] as? Int ?? 0
        let commentCount = node["totalCommentsCount"] as? Int ?? 0

        let reviewDecision: PullRequest.ReviewDecision?
        if let rdStr = node["reviewDecision"] as? String {
            reviewDecision = PullRequest.ReviewDecision(rawValue: rdStr)
        } else {
            reviewDecision = nil
        }

        let checksStatus: PullRequest.ChecksStatus
        if let commits = node["commits"] as? [String: Any],
           let commitNodes = commits["nodes"] as? [[String: Any]],
           let lastCommit = commitNodes.last,
           let commit = lastCommit["commit"] as? [String: Any],
           let rollup = commit["statusCheckRollup"] as? [String: Any],
           let state = rollup["state"] as? String {
            switch state {
            case "SUCCESS": checksStatus = .success
            case "FAILURE", "ERROR": checksStatus = .failure
            case "PENDING", "EXPECTED": checksStatus = .pending
            default: checksStatus = .unknown
            }
        } else {
            checksStatus = .unknown
        }

        var reviewRequestLogins: [String] = []
        if let reviewRequests = node["reviewRequests"] as? [String: Any],
           let rrNodes = reviewRequests["nodes"] as? [[String: Any]] {
            for rrNode in rrNodes {
                if let reviewer = rrNode["requestedReviewer"] as? [String: Any] {
                    if let login = reviewer["login"] as? String {
                        reviewRequestLogins.append(login)
                    } else if let name = reviewer["name"] as? String {
                        reviewRequestLogins.append(name)
                    }
                }
            }
        }

        var comments: [PullRequest.Comment] = []
        if let commentsDict = node["comments"] as? [String: Any],
           let commentNodes = commentsDict["nodes"] as? [[String: Any]] {
            for cNode in commentNodes {
                if let comment = parseComment(cNode) {
                    comments.append(comment)
                }
            }
        }

        return PullRequest(
            id: id, number: number, title: title, url: url,
            repository: repo, author: authorLogin,
            createdAt: createdAt, updatedAt: updatedAt,
            isDraft: isDraft, additions: additions, deletions: deletions,
            reviewDecision: reviewDecision, checksStatus: checksStatus,
            commentCount: commentCount, reviewRequests: reviewRequestLogins,
            latestComments: comments
        )
    }

    private func parseComment(_ node: [String: Any]) -> PullRequest.Comment? {
        guard let id = node["id"] as? String,
              let authorLogin = (node["author"] as? [String: Any])?["login"] as? String,
              let body = node["body"] as? String,
              let createdAtStr = node["createdAt"] as? String,
              let createdAt = parseDate(createdAtStr),
              let url = node["url"] as? String else {
            return nil
        }
        return PullRequest.Comment(id: id, author: authorLogin, body: body, createdAt: createdAt, url: url)
    }

    private func parseDate(_ string: String) -> Date? {
        dateFormatter.date(from: string) ?? dateFormatterFractional.date(from: string)
    }

    // MARK: - Errors

    private enum ServiceError: LocalizedError {
        case httpError(Int)
        case invalidResponse
        case graphQL(String)

        var errorDescription: String? {
            switch self {
            case .httpError(let code): return "GitHub API returned status \(code)"
            case .invalidResponse: return "Invalid response from GitHub API"
            case .graphQL(let message): return "GraphQL error: \(message)"
            }
        }
    }
}
