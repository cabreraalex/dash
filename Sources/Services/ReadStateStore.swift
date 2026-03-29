import Foundation

@MainActor @Observable
final class ReadStateStore {
    private(set) var state = ReadState()

    private var fileURL: URL {
        guard let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            fatalError("Application Support directory not available")
        }
        return appSupport
            .appendingPathComponent("GitHubDash", isDirectory: true)
            .appendingPathComponent("read_state.json")
    }

    func load() {
        let fm = FileManager.default
        let url = fileURL

        guard fm.fileExists(atPath: url.path) else { return }

        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .secondsSince1970
            state = try decoder.decode(ReadState.self, from: data)
            state.prune()
            save()
        } catch {
            // If the file is corrupted, start fresh
            state = ReadState()
        }
    }

    func save() {
        let fm = FileManager.default
        let url = fileURL
        let directory = url.deletingLastPathComponent()

        do {
            if !fm.fileExists(atPath: directory.path) {
                try fm.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            }
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .secondsSince1970
            let data = try encoder.encode(state)
            try data.write(to: url, options: .atomic)
            try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        } catch {
            // Silently fail; persistence is best-effort
        }
    }

    func markRead(_ id: String) {
        state.markRead(id)
        save()
    }

    func markAllRead(_ ids: [String]) {
        state.markAllRead(ids)
        save()
    }

    func isRead(_ id: String) -> Bool {
        state.isRead(id)
    }
}
