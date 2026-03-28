import SwiftUI

struct PRRowView: View {
    let pullRequest: PullRequest
    var hasUnread: Bool = false

    @Environment(\.colorScheme) var colorScheme
    @State private var isHovered = false

    private var relativeTime: String {
        SharedFormatters.relativeDate.localizedString(for: pullRequest.updatedAt, relativeTo: Date())
    }

    private var cardBackground: Color {
        if hasUnread {
            return DashColors.accentBlue.opacity(isHovered ? 0.12 : 0.06)
        }
        return isHovered
            ? DashColors.cardHover(colorScheme)
            : DashColors.cardBackground(colorScheme)
    }

    private var leftAccentColor: Color {
        if hasUnread { return DashColors.accentBlue }
        if let decision = pullRequest.reviewDecision {
            switch decision {
            case .approved: return DashColors.accentGreen
            case .changesRequested: return DashColors.accentRed
            case .reviewRequired: return DashColors.accentOrange
            }
        }
        return DashColors.border(colorScheme)
    }

    var body: some View {
        HStack(spacing: 0) {
            // Left accent bar
            RoundedRectangle(cornerRadius: 1)
                .fill(leftAccentColor)
                .frame(width: 3)
                .padding(.vertical, 4)
                .shadow(color: leftAccentColor.opacity(0.4), radius: hasUnread ? 4 : 0)

            // Content
            VStack(alignment: .leading, spacing: 6) {
                // Top row: title + draft
                HStack(spacing: 6) {
                    if hasUnread {
                        Circle()
                            .fill(DashColors.accentBlue)
                            .frame(width: 6, height: 6)
                            .shadow(color: DashColors.accentBlue.opacity(0.6), radius: 3)
                    }

                    Text(pullRequest.title)
                        .font(.system(size: 13, weight: hasUnread ? .bold : .medium))
                        .foregroundStyle(
                            hasUnread
                                ? DashColors.textPrimary(colorScheme)
                                : DashColors.textSecondary(colorScheme)
                        )
                        .lineLimit(1)
                        .truncationMode(.tail)

                    if pullRequest.isDraft {
                        Text("DRAFT")
                            .font(.system(size: 8, weight: .heavy, design: .monospaced))
                            .foregroundStyle(DashColors.textTertiary(colorScheme))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(DashColors.border(colorScheme))
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                    }
                }

                // Bottom row: metadata
                HStack(spacing: 10) {
                    // PR number
                    Text("#\(pullRequest.number)")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(DashColors.textTertiary(colorScheme))

                    // Time
                    Text(relativeTime)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(DashColors.textTertiary(colorScheme))

                    // Diff
                    HStack(spacing: 4) {
                        Text("+\(pullRequest.additions)")
                            .foregroundStyle(DashColors.accentGreen.opacity(0.7))
                        Text("-\(pullRequest.deletions)")
                            .foregroundStyle(DashColors.accentRed.opacity(0.7))
                    }
                    .font(.system(size: 10, weight: .medium, design: .monospaced))

                    // Comments
                    if pullRequest.commentCount > 0 {
                        HStack(spacing: 3) {
                            Image(systemName: "bubble.left.fill")
                                .font(.system(size: 8))
                            Text("\(pullRequest.commentCount)")
                                .font(.system(size: 10, weight: .medium, design: .monospaced))
                        }
                        .foregroundStyle(hasUnread ? DashColors.accentBlue : DashColors.textTertiary(colorScheme))
                    }

                    Spacer()

                    // Status badges
                    statusBadges
                }
            }
            .padding(.leading, 10)
            .padding(.trailing, 12)
            .padding(.vertical, 10)
        }
        .background(cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.12)) {
                isHovered = hovering
            }
        }
    }

    // MARK: - Status Badges

    @ViewBuilder
    private var statusBadges: some View {
        HStack(spacing: 6) {
            // Review decision
            if let decision = pullRequest.reviewDecision {
                reviewBadge(decision)
            }

            // CI status
            ciBadge(pullRequest.checksStatus)
        }
    }

    @ViewBuilder
    private func reviewBadge(_ decision: PullRequest.ReviewDecision) -> some View {
        let (icon, color, label): (String, Color, String) = {
            switch decision {
            case .approved:
                return ("checkmark", DashColors.accentGreen, "OK")
            case .changesRequested:
                return ("arrow.uturn.backward", DashColors.accentRed, "FIX")
            case .reviewRequired:
                return ("clock", DashColors.accentOrange, "REV")
            }
        }()

        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 8, weight: .bold))
            Text(label)
                .font(.system(size: 8, weight: .heavy, design: .monospaced))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(color.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 4))
    }

    @ViewBuilder
    private func ciBadge(_ status: PullRequest.ChecksStatus) -> some View {
        let (icon, color): (String, Color) = {
            switch status {
            case .success: return ("checkmark.circle.fill", DashColors.accentGreen)
            case .failure: return ("xmark.circle.fill", DashColors.accentRed)
            case .pending: return ("clock.circle.fill", DashColors.accentOrange)
            case .unknown: return ("circle.dashed", DashColors.textTertiary(colorScheme))
            }
        }()

        Image(systemName: icon)
            .font(.system(size: 12))
            .foregroundStyle(color)
            .shadow(color: status != .unknown ? color.opacity(0.4) : .clear, radius: 3)
    }
}
