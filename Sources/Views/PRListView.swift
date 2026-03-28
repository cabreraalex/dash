import SwiftUI

struct PRListView: View {
    let pullRequests: [PullRequest]
    var readStateStore: ReadStateStore

    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        if pullRequests.isEmpty {
            emptyState
        } else {
            ScrollView {
                LazyVStack(spacing: 1) {
                    ForEach(Array(pullRequests.enumerated()), id: \.element.id) { _, pr in
                        let hasUnread = DashboardView.prHasUnread(pr, readStateStore: readStateStore)
                        PRRowView(pullRequest: pr, hasUnread: hasUnread)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                // Jump to first unread comment, or fall back to PR page
                                let firstUnread = pr.latestComments.first { !readStateStore.isRead($0.id) }
                                let target = firstUnread?.url ?? pr.url
                                readStateStore.markAllRead(pr.latestComments.map(\.id))
                                if let url = URL(string: target) {
                                    NSWorkspace.shared.open(url)
                                }
                            }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.top, 4)
                .padding(.bottom, 8)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "checkmark.seal")
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(
                    LinearGradient(
                        colors: [DashColors.accentGreen, DashColors.accentBlue],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            Text("ALL CLEAR")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(DashColors.textTertiary(colorScheme))
                .tracking(3)
            Text("No open pull requests")
                .font(.system(size: 12))
                .foregroundStyle(DashColors.textTertiary(colorScheme))
            Spacer()
        }
    }
}
