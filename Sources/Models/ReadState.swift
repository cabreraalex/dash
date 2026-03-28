import Foundation

struct ReadState: Codable {
    /// Maps activity ID to the date it was marked as read
    var readItems: [String: Date]

    init() {
        self.readItems = [:]
    }

    func isRead(_ id: String) -> Bool {
        readItems[id] != nil
    }

    mutating func markRead(_ id: String) {
        readItems[id] = Date()
    }

    mutating func markAllRead(_ ids: [String]) {
        let now = Date()
        for id in ids {
            readItems[id] = now
        }
    }

    /// Prune entries older than 30 days to prevent unbounded growth
    mutating func prune() {
        let cutoff = Date().addingTimeInterval(-30 * 24 * 60 * 60)
        readItems = readItems.filter { $0.value > cutoff }
    }
}
