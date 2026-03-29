import SwiftUI

// MARK: - AppTheme

enum AppTheme: String, Codable, CaseIterable {
    case system
    case light
    case dark

    var label: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

// MARK: - Color(hex:)

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}

// MARK: - View.scaleX

extension View {
    func scaleX(_ scale: CGFloat) -> some View {
        self.scaleEffect(x: scale, y: 1.0)
    }
}

// MARK: - Safe URL Opening

import AppKit

enum SafeOpen {
    /// Only opens HTTPS URLs on github.com
    static func gitHubURL(_ urlString: String) {
        guard let url = URL(string: urlString),
              let scheme = url.scheme?.lowercased(),
              scheme == "https",
              let host = url.host?.lowercased(),
              host == "github.com" || host.hasSuffix(".github.com") else {
            return
        }
        NSWorkspace.shared.open(url)
    }
}

// MARK: - Cached RelativeDateTimeFormatter

enum SharedFormatters {
    static let relativeDate: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter
    }()
}

// MARK: - Semantic Colors

struct DashColors {
    // MARK: Backgrounds
    static func background(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(hex: 0x141418)
            : Color(hex: 0xF0F1F3)
    }

    static func cardBackground(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(hex: 0x1C1C22)
            : Color.white
    }

    static func cardHover(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.white.opacity(0.06)
            : Color.black.opacity(0.04)
    }

    // MARK: Text
    static func textPrimary(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.white.opacity(0.92)
            : Color(hex: 0x1B1F24)
    }

    static func textSecondary(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.white.opacity(0.55)
            : Color(hex: 0x57606A)
    }

    static func textTertiary(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.white.opacity(0.25)
            : Color(hex: 0x8B949E)
    }

    // MARK: Chrome
    static func border(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.white.opacity(0.08)
            : Color.black.opacity(0.10)
    }

    // MARK: Accent (same in both modes)
    static let accentBlue   = Color(hex: 0x58A6FF)
    static let accentGreen  = Color(hex: 0x3FB950)
    static let accentRed    = Color(hex: 0xF78166)
    static let accentOrange = Color(hex: 0xD29922)
    static let accentPurple = Color(hex: 0xBC8CFF)
}
