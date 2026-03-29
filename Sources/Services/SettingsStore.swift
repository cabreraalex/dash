import AppKit
import Foundation

@MainActor @Observable
final class SettingsStore {
    var selectedRepos: Set<String> = []
    var showAllRepos: Bool = true
    var theme: AppTheme = .system
    var availableRepos: [String] = []
    var isLoadingRepos: Bool = false
    var repoFetchError: String?

    private var fileURL: URL {
        guard let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            fatalError("Application Support directory not available")
        }
        return appSupport
            .appendingPathComponent("GitHubDash", isDirectory: true)
            .appendingPathComponent("settings.json")
    }

    func load() {
        let url = fileURL
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        do {
            let data = try Data(contentsOf: url)
            let decoded = try JSONDecoder().decode(PersistedSettings.self, from: data)
            selectedRepos = Set(decoded.selectedRepos)
            showAllRepos = decoded.showAllRepos
            theme = decoded.theme ?? .system
            applyTheme()
        } catch {
            // Start fresh
        }
    }

    func save() {
        let url = fileURL
        let directory = url.deletingLastPathComponent()
        let fm = FileManager.default
        do {
            if !fm.fileExists(atPath: directory.path) {
                try fm.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            }
            let persisted = PersistedSettings(
                selectedRepos: Array(selectedRepos).sorted(),
                showAllRepos: showAllRepos,
                theme: theme
            )
            let data = try JSONEncoder().encode(persisted)
            try data.write(to: url, options: .atomic)
            try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        } catch {}
    }

    func toggleRepo(_ repo: String) {
        if selectedRepos.contains(repo) {
            selectedRepos.remove(repo)
        } else {
            selectedRepos.insert(repo)
        }
        if !selectedRepos.isEmpty {
            showAllRepos = false
        }
        save()
    }

    func setShowAll(_ showAll: Bool) {
        showAllRepos = showAll
        if showAll {
            selectedRepos.removeAll()
        }
        save()
    }

    func applyTheme() {
        guard let app = NSApp else { return }
        switch theme {
        case .system: app.appearance = nil
        case .light:  app.appearance = NSAppearance(named: .aqua)
        case .dark:   app.appearance = NSAppearance(named: .darkAqua)
        }
    }

    func shouldShow(repo: String) -> Bool {
        showAllRepos || selectedRepos.contains(repo)
    }

    private static let repoNamePattern = try! NSRegularExpression(pattern: "^[a-zA-Z0-9._-]+/[a-zA-Z0-9._-]+$")

    func addManualRepo(_ repo: String) {
        let trimmed = repo.trimmingCharacters(in: .whitespacesAndNewlines)
        let range = NSRange(trimmed.startIndex..., in: trimmed)
        guard Self.repoNamePattern.firstMatch(in: trimmed, range: range) != nil else { return }
        if !availableRepos.contains(trimmed) {
            availableRepos.insert(trimmed, at: 0)
        }
        selectedRepos.insert(trimmed)
        showAllRepos = false
        save()
    }

    /// Fetch repos: user's own repos + all repos from their organizations
    func fetchAvailableRepos(token: String) async {
        isLoadingRepos = true
        repoFetchError = nil
        defer { isLoadingRepos = false }

        let query = """
        {
          viewer {
            repositories(first: 100, orderBy: {field: PUSHED_AT, direction: DESC}, affiliations: [OWNER, COLLABORATOR, ORGANIZATION_MEMBER]) {
              nodes { nameWithOwner }
            }
            organizations(first: 20) {
              nodes {
                repositories(first: 100, orderBy: {field: PUSHED_AT, direction: DESC}) {
                  nodes { nameWithOwner }
                }
              }
            }
          }
        }
        """

        do {
            let jsonBody: [String: Any] = ["query": query]
            let bodyData = try JSONSerialization.data(withJSONObject: jsonBody)

            var request = URLRequest(url: URL(string: "https://api.github.com/graphql")!)
            request.httpMethod = "POST"
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = bodyData

            let (data, _) = try await URLSession.shared.data(for: request)

            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let dataDict = json["data"] as? [String: Any],
                  let viewer = dataDict["viewer"] as? [String: Any] else { return }

            var allRepos = Set<String>()

            // User's own repos
            if let repos = viewer["repositories"] as? [String: Any],
               let nodes = repos["nodes"] as? [[String: Any]] {
                for node in nodes {
                    if let name = node["nameWithOwner"] as? String {
                        allRepos.insert(name)
                    }
                }
            }

            // Org repos
            if let orgs = viewer["organizations"] as? [String: Any],
               let orgNodes = orgs["nodes"] as? [[String: Any]] {
                for org in orgNodes {
                    if let repos = org["repositories"] as? [String: Any],
                       let repoNodes = repos["nodes"] as? [[String: Any]] {
                        for node in repoNodes {
                            if let name = node["nameWithOwner"] as? String {
                                allRepos.insert(name)
                            }
                        }
                    }
                }
            }

            // Also keep any manually-added repos that are already selected
            for repo in selectedRepos {
                allRepos.insert(repo)
            }

            availableRepos = allRepos.sorted()
        } catch {
            repoFetchError = error.localizedDescription
        }
    }

    private struct PersistedSettings: Codable {
        let selectedRepos: [String]
        let showAllRepos: Bool
        let theme: AppTheme?
    }
}
