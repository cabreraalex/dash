import SwiftUI

struct SettingsView: View {
    var settingsStore: SettingsStore
    var gitHubService: GitHubService
    var onDismiss: () -> Void

    @Environment(\.colorScheme) var colorScheme
    @State private var searchText = ""
    @State private var manualRepo = ""

    private var filteredRepos: [String] {
        if searchText.isEmpty {
            return settingsStore.availableRepos
        }
        return settingsStore.availableRepos.filter {
            $0.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Button {
                    onDismiss()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 10, weight: .bold))
                        Text("BACK")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                    }
                    .foregroundStyle(DashColors.textSecondary(colorScheme))
                }
                .buttonStyle(.plain)

                Spacer()

                Text("SETTINGS")
                    .font(.system(size: 11, weight: .heavy, design: .monospaced))
                    .foregroundStyle(DashColors.textSecondary(colorScheme))
                    .tracking(2)

                Spacer()

                // Invisible spacer to balance the back button
                Text("BACK")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .hidden()
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 12)

            Divider().background(DashColors.border(colorScheme))

            // User info
            HStack(spacing: 8) {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [DashColors.accentBlue, DashColors.accentPurple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 28, height: 28)
                    .overlay(
                        Text(String(gitHubService.username.prefix(1)).uppercased())
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                    )

                VStack(alignment: .leading, spacing: 1) {
                    Text(gitHubService.username)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(DashColors.textPrimary(colorScheme))
                    Text("Authenticated via gh CLI")
                        .font(.system(size: 10))
                        .foregroundStyle(DashColors.textTertiary(colorScheme))
                }

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            Divider().background(DashColors.border(colorScheme))

            // MARK: - Theme Section

            HStack {
                Text("THEME")
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .foregroundStyle(DashColors.textTertiary(colorScheme))
                    .tracking(1.5)

                Spacer()

                Picker("", selection: Binding(
                    get: { settingsStore.theme },
                    set: {
                        settingsStore.theme = $0
                        settingsStore.applyTheme()
                        settingsStore.save()
                    }
                )) {
                    ForEach(AppTheme.allCases, id: \.self) { theme in
                        Text(theme.label).tag(theme)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 200)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 8)

            Divider().background(DashColors.border(colorScheme))

            // MARK: - Repo Filter Section

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("REPOSITORIES")
                        .font(.system(size: 10, weight: .heavy, design: .monospaced))
                        .foregroundStyle(DashColors.textTertiary(colorScheme))
                        .tracking(1.5)

                    Spacer()

                    if settingsStore.isLoadingRepos {
                        ProgressView()
                            .controlSize(.mini)
                            .tint(DashColors.accentBlue)
                    }
                }

                // Show all toggle
                Button {
                    settingsStore.setShowAll(!settingsStore.showAllRepos)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: settingsStore.showAllRepos ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 14))
                            .foregroundStyle(
                                settingsStore.showAllRepos
                                    ? DashColors.accentBlue
                                    : DashColors.textTertiary(colorScheme)
                            )
                        Text("Show all repositories")
                            .font(.system(size: 12))
                            .foregroundStyle(DashColors.textSecondary(colorScheme))
                        Spacer()
                    }
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 6)

            if !settingsStore.showAllRepos {
                // Add manually
                HStack(spacing: 6) {
                    Image(systemName: "plus.circle")
                        .font(.system(size: 10))
                        .foregroundStyle(DashColors.accentBlue.opacity(0.6))
                    TextField("Add repo (owner/name)...", text: $manualRepo)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(DashColors.textPrimary(colorScheme))
                        .onSubmit {
                            if !manualRepo.isEmpty {
                                settingsStore.addManualRepo(manualRepo)
                                manualRepo = ""
                            }
                        }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(DashColors.accentBlue.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(DashColors.accentBlue.opacity(0.15), lineWidth: 1)
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 4)

                // Search / filter
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 10))
                        .foregroundStyle(DashColors.textTertiary(colorScheme))
                    TextField("Filter repos...", text: $searchText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(DashColors.textPrimary(colorScheme))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(DashColors.border(colorScheme))
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .padding(.horizontal, 16)
                .padding(.bottom, 6)

                // Repo list
                ScrollView {
                    LazyVStack(spacing: 1) {
                        ForEach(filteredRepos, id: \.self) { repo in
                            repoRow(repo)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                }

                if !settingsStore.selectedRepos.isEmpty {
                    Divider().background(DashColors.border(colorScheme))

                    HStack {
                        Text("\(settingsStore.selectedRepos.count) selected")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(DashColors.textTertiary(colorScheme))

                        Spacer()

                        Button {
                            settingsStore.setShowAll(true)
                        } label: {
                            Text("CLEAR")
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundStyle(DashColors.accentRed.opacity(0.7))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                }
            }

            Spacer(minLength: 0)

            Divider().background(DashColors.border(colorScheme))

            QuitButton()
        }
        .frame(width: 440, height: 520)
        .background(DashColors.background(colorScheme))
        .task {
            if settingsStore.availableRepos.isEmpty {
                await settingsStore.fetchAvailableRepos(token: gitHubService.token)
            }
        }
    }

    private func repoRow(_ repo: String) -> some View {
        let isSelected = settingsStore.selectedRepos.contains(repo)
        return Button {
            withAnimation(.easeOut(duration: 0.15)) {
                settingsStore.toggleRepo(repo)
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                    .font(.system(size: 13))
                    .foregroundStyle(isSelected ? DashColors.accentBlue : DashColors.textTertiary(colorScheme))

                Text(repo)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(
                        isSelected
                            ? DashColors.textPrimary(colorScheme)
                            : DashColors.textSecondary(colorScheme)
                    )
                    .lineLimit(1)

                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(isSelected ? DashColors.accentBlue.opacity(0.06) : .clear)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Quit Button

private struct QuitButton: View {
    @State private var isHovered = false

    var body: some View {
        Button {
            NSApp.terminate(nil)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "power")
                    .font(.system(size: 10, weight: .medium))
                Text("QUIT DASH")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
            }
            .foregroundStyle(DashColors.accentRed)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(isHovered ? DashColors.accentRed.opacity(0.12) : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}
