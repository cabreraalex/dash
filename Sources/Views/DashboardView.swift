import SwiftUI

struct DashboardView: View {
    var gitHubService: GitHubService
    var readStateStore: ReadStateStore
    var settingsStore: SettingsStore

    @Environment(\.colorScheme) var colorScheme
    @State private var selectedTab: Tab = .myPRs
    @State private var hoverTab: Tab?
    @State private var showSettings = false

    enum Tab: CaseIterable {
        case myPRs
        case reviews

        var label: String {
            switch self {
            case .myPRs: return "AUTHORED"
            case .reviews: return "REVIEWING"
            }
        }

        var icon: String {
            switch self {
            case .myPRs: return "arrow.up.circle"
            case .reviews: return "eye.circle"
            }
        }
    }

    // MARK: - Helpers

    static func prHasUnread(_ pr: PullRequest, readStateStore: ReadStateStore) -> Bool {
        pr.latestComments.contains { !readStateStore.isRead($0.id) }
    }

    private func prHasUnread(_ pr: PullRequest) -> Bool {
        Self.prHasUnread(pr, readStateStore: readStateStore)
    }

    private func sortedPRs(_ prs: [PullRequest]) -> [PullRequest] {
        prs.sorted { a, b in
            let aUnread = prHasUnread(a)
            let bUnread = prHasUnread(b)
            if aUnread != bUnread { return aUnread }
            return a.updatedAt > b.updatedAt
        }
    }

    private var unreadMyPRs: Int {
        gitHubService.myPRs.filter { prHasUnread($0) }.count
    }

    private var unreadReviews: Int {
        gitHubService.reviewPRs.filter { prHasUnread($0) }.count
    }

    private func badgeCount(for tab: Tab) -> Int {
        switch tab {
        case .myPRs: return unreadMyPRs
        case .reviews: return unreadReviews
        }
    }

    private func prsForTab() -> [PullRequest] {
        switch selectedTab {
        case .myPRs: return sortedPRs(gitHubService.myPRs)
        case .reviews: return sortedPRs(gitHubService.reviewPRs)
        }
    }

    private func markAllRead() {
        let prs = selectedTab == .myPRs ? gitHubService.myPRs : gitHubService.reviewPRs
        let ids = prs.flatMap { $0.latestComments.map(\.id) }
        readStateStore.markAllRead(ids)
    }

    private var repoLabel: String {
        if settingsStore.showAllRepos { return "all repos" }
        let repos = settingsStore.selectedRepos
        if repos.count == 1, let r = repos.first { return r }
        return "\(repos.count) repos"
    }

    private var hasUnread: Bool {
        let prs = selectedTab == .myPRs ? gitHubService.myPRs : gitHubService.reviewPRs
        return prs.contains { prHasUnread($0) }
    }

    // MARK: - Body

    var body: some View {
        Group {
            if showSettings {
                SettingsView(
                    settingsStore: settingsStore,
                    gitHubService: gitHubService,
                    onDismiss: {
                        withAnimation(.easeOut(duration: 0.2)) { showSettings = false }
                        Task { await gitHubService.fetchData(settings: settingsStore) }
                    }
                )
            } else {
                VStack(spacing: 0) {
                    tabBar
                    content
                    footer
                }
            }
        }
        .frame(width: 440, height: 520)
        .background(DashColors.background(colorScheme))
        .onAppear { settingsStore.applyTheme() }
    }

    // MARK: - Tab Bar

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases, id: \.self) { tab in
                tabButton(tab)
            }

            Spacer()

            if hasUnread {
                Button {
                    withAnimation(.easeOut(duration: 0.2)) {
                        markAllRead()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle")
                            .font(.system(size: 10))
                        Text("READ ALL")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                    }
                    .foregroundStyle(DashColors.textSecondary(colorScheme))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(DashColors.border(colorScheme))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 2)
    }

    private func tabButton(_ tab: Tab) -> some View {
        let isSelected = selectedTab == tab
        let badge = badgeCount(for: tab)
        let isHovered = hoverTab == tab

        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                selectedTab = tab
            }
        } label: {
            VStack(spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: tab.icon)
                        .font(.system(size: 12, weight: isSelected ? .bold : .regular))

                    Text(tab.label)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .tracking(1.5)

                    if badge > 0 {
                        Text("\(badge)")
                            .font(.system(size: 9, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(minWidth: 16, minHeight: 16)
                            .background(
                                Circle()
                                    .fill(DashColors.accentBlue)
                                    .shadow(color: DashColors.accentBlue.opacity(0.5), radius: 4)
                            )
                    }
                }
                .foregroundStyle(
                    isSelected
                        ? DashColors.textPrimary(colorScheme)
                        : DashColors.textTertiary(colorScheme)
                )

                // Animated underline
                Rectangle()
                    .fill(
                        isSelected
                            ? AnyShapeStyle(LinearGradient(
                                colors: [DashColors.accentBlue, DashColors.accentPurple],
                                startPoint: .leading,
                                endPoint: .trailing
                              ))
                            : AnyShapeStyle(Color.clear)
                    )
                    .frame(height: 2)
                    .scaleX(isSelected || isHovered ? 1.0 : 0.0)
                    .opacity(isHovered && !isSelected ? 0.3 : 1.0)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.15)) {
                hoverTab = hovering ? tab : nil
            }
        }
    }

    // MARK: - Content

    private var content: some View {
        Group {
            if gitHubService.isLoading && gitHubService.myPRs.isEmpty && gitHubService.reviewPRs.isEmpty {
                loadingView
            } else if let error = gitHubService.error, gitHubService.myPRs.isEmpty {
                errorView(error)
            } else {
                PRListView(
                    pullRequests: prsForTab(),
                    readStateStore: readStateStore
                )
                .id(selectedTab)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var loadingView: some View {
        VStack(spacing: 12) {
            ProgressView()
                .controlSize(.small)
                .tint(DashColors.accentBlue)
            Text("FETCHING")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(DashColors.textTertiary(colorScheme))
                .tracking(3)
        }
    }

    private func errorView(_ error: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(DashColors.accentRed)

            Text(error)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(DashColors.textSecondary(colorScheme))
                .multilineTextAlignment(.center)

            if error.contains("brew install") || error.contains("gh auth") {
                Text("Then restart the app.")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(DashColors.textTertiary(colorScheme))
            }

            Button {
                Task { await gitHubService.fetchData(settings: settingsStore) }
            } label: {
                Text("RETRY")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(DashColors.accentBlue)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(DashColors.accentBlue.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 32)
    }

    // MARK: - Footer

    private var footer: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(gitHubService.error != nil ? DashColors.accentRed : DashColors.accentGreen)
                .frame(width: 6, height: 6)
                .shadow(
                    color: (gitHubService.error != nil ? DashColors.accentRed : DashColors.accentGreen).opacity(0.6),
                    radius: 3
                )

            if gitHubService.isLoading {
                Text("SYNCING")
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(DashColors.textTertiary(colorScheme))
            } else {
                Text("LIVE")
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(DashColors.textTertiary(colorScheme))
            }

            Spacer()

            Text("DASH")
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .foregroundStyle(DashColors.textTertiary(colorScheme).opacity(0.5))
                .tracking(2)

            Spacer()

            Text(repoLabel)
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .foregroundStyle(DashColors.textTertiary(colorScheme))

            Button {
                withAnimation(.easeOut(duration: 0.2)) {
                    showSettings = true
                }
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(DashColors.textTertiary(colorScheme))
            }
            .buttonStyle(.plain)

            Button {
                Task { await gitHubService.fetchData(settings: settingsStore) }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(DashColors.textTertiary(colorScheme))
                    .rotationEffect(.degrees(gitHubService.isLoading ? 360 : 0))
                    .animation(
                        gitHubService.isLoading
                            ? .linear(duration: 1).repeatForever(autoreverses: false)
                            : .default,
                        value: gitHubService.isLoading
                    )
            }
            .buttonStyle(.plain)
            .disabled(gitHubService.isLoading)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(DashColors.border(colorScheme))
    }
}
