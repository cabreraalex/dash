import SwiftUI

@main
struct GitHubDashApp: App {
    @State private var gitHubService = GitHubService()
    @State private var readStateStore = ReadStateStore()
    @State private var settingsStore = SettingsStore()
    @State private var poller: Poller?

    private var hasUnread: Bool {
        let allPRs = gitHubService.myPRs + gitHubService.reviewPRs
        return allPRs.flatMap(\.latestComments).contains { !readStateStore.isRead($0.id) }
    }

    var body: some Scene {
        MenuBarExtra {
            DashboardView(
                gitHubService: gitHubService,
                readStateStore: readStateStore,
                settingsStore: settingsStore
            )
        } label: {
            HStack(spacing: 3) {
                Image(systemName: "arrow.triangle.pull")
                if hasUnread {
                    Circle()
                        .fill(Color.blue)
                        .frame(width: 5, height: 5)
                }
            }
        }
        .menuBarExtraStyle(.window)
    }

    init() {
        let service = GitHubService()
        let readStore = ReadStateStore()
        let settings = SettingsStore()
        _gitHubService = State(initialValue: service)
        _readStateStore = State(initialValue: readStore)
        _settingsStore = State(initialValue: settings)

        readStore.load()
        settings.load()

        let poller = Poller(interval: 60) {
            await service.fetchData(settings: settings)
        }
        _poller = State(initialValue: poller)

        poller.start()
    }
}
