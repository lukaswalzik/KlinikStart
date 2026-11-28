import SwiftUI
import UIKit

// MARK: - Clinical Palette (Adaptive Light & Dark Mode for iOS 16+)

enum Theme {
    static let canvas = adaptive(light: 0xF3F5F8, dark: 0x0B1016)
    static let surface = adaptive(light: 0xFFFFFF, dark: 0x151D27)
    static let surfaceElevated = adaptive(light: 0xF8FAFC, dark: 0x1C2735)
    static let border = adaptive(light: 0xE2E8F0, dark: 0x263445)

    static let primary = adaptive(light: 0x0B6E75, dark: 0x2DD4BF)
    static let primaryDeep = Color(hex: 0x0A4F58)
    static let primaryMid = Color(hex: 0x0E7480)
    static let primaryTint = adaptive(light: 0xE6F5F6, dark: 0x123136)

    static let crimson = adaptive(light: 0xDC2626, dark: 0xF87171)
    static let crimsonTint = adaptive(light: 0xFEF2F2, dark: 0x35181C)

    static let amber = adaptive(light: 0xD97706, dark: 0xFBBF24)
    static let amberTint = adaptive(light: 0xFFFBEB, dark: 0x332712)

    static let emerald = adaptive(light: 0x059669, dark: 0x34D399)
    static let emeraldTint = adaptive(light: 0xECFDF5, dark: 0x102E24)

    static let cobalt = adaptive(light: 0x2563EB, dark: 0x60A5FA)
    static let cobaltTint = adaptive(light: 0xEFF6FF, dark: 0x142542)

    static let violet = adaptive(light: 0x7C3AED, dark: 0xA78BFA)
    static let violetTint = adaptive(light: 0xF5F3FF, dark: 0x251A3E)

    static let orange = adaptive(light: 0xEA580C, dark: 0xFB923C)
    static let orangeTint = adaptive(light: 0xFFF7ED, dark: 0x362013)

    static let textPrimary = adaptive(light: 0x0F172A, dark: 0xF1F5F9)
    static let textSecondary = adaptive(light: 0x475569, dark: 0x94A3B8)
    static let textMuted = adaptive(light: 0x64748B, dark: 0x64748B)

    static func accent(named name: String) -> Color {
        switch name.lowercased() {
        case "teal": return primary
        case "red", "crimson": return crimson
        case "blue", "cobalt": return cobalt
        case "purple", "violet": return violet
        case "orange", "amber": return orange
        case "emerald", "green": return emerald
        default: return primary
        }
    }

    static func accentTint(named name: String) -> Color {
        switch name.lowercased() {
        case "teal": return primaryTint
        case "red", "crimson": return crimsonTint
        case "blue", "cobalt": return cobaltTint
        case "purple", "violet": return violetTint
        case "orange", "amber": return orangeTint
        case "emerald", "green": return emeraldTint
        default: return primaryTint
        }
    }

    static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255.0,
            green: CGFloat((hex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(hex & 0xFF) / 255.0,
            alpha: alpha
        )
    }
}

// MARK: - Haptic Feedback

enum Haptics {
    static func light() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }

    static func medium() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
    }

    static func success() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    static func error() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.error)
    }

    static func warning() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.warning)
    }
}

// MARK: - Reusable Clinical Card Modifiers & Components

struct ClinicalCardModifier: ViewModifier {
    var padding: CGFloat = 18
    var cornerRadius: CGFloat = 20

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Theme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(Theme.border.opacity(0.8), lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 4)
            )
    }
}

extension View {
    func clinicalCard(padding: CGFloat = 18, cornerRadius: CGFloat = 20) -> some View {
        modifier(ClinicalCardModifier(padding: padding, cornerRadius: cornerRadius))
    }
}

struct CategoryPill: View {
    let text: String
    var color: Color = Theme.primary
    var tint: Color = Theme.primaryTint
    var icon: String? = nil

    var body: some View {
        HStack(spacing: 4) {
            if let icon {
                Image(systemName: icon)
                    .font(.caption2.weight(.semibold))
            }
            Text(text)
                .font(.caption.weight(.semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(tint, in: Capsule())
    }
}

struct CircularProgressRing: View {
    let progress: Double
    var lineWidth: CGFloat = 6
    var color: Color = Theme.primary
    var trackColor: Color = Theme.border

    var body: some View {
        ZStack {
            Circle()
                .stroke(trackColor, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(1.0, max(0.0, progress)))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.45), value: progress)
        }
    }
}

struct SectionHeaderLabel: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if let icon {
                Image(systemName: icon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.primary)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            Spacer()
        }
    }
}

struct EmptyStateBox: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 34, weight: .medium))
                .foregroundStyle(Theme.primary)
                .padding(14)
                .background(Theme.primaryTint, in: Circle())
            Text(title)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Theme.border, lineWidth: 1)
                )
        )
    }
}
