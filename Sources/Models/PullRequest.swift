import Foundation

struct PullRequest: Identifiable, Codable, Hashable {
    let id: String
    let number: Int
    let title: String
    let url: String
    let repository: String
    let author: String
    let createdAt: Date
    let updatedAt: Date
    let isDraft: Bool
    let additions: Int
    let deletions: Int
    let reviewDecision: ReviewDecision?
    let checksStatus: ChecksStatus
    let commentCount: Int
    let reviewRequests: [String]
    let latestComments: [Comment]

    enum ReviewDecision: String, Codable {
        case approved = "APPROVED"
        case changesRequested = "CHANGES_REQUESTED"
        case reviewRequired = "REVIEW_REQUIRED"
    }

    enum ChecksStatus: String, Codable {
        case success = "SUCCESS"
        case failure = "FAILURE"
        case pending = "PENDING"
        case unknown = "UNKNOWN"
    }

    struct Comment: Identifiable, Codable, Hashable {
        let id: String
        let author: String
        let body: String
        let createdAt: Date
        let url: String
    }
}
