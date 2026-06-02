// DesignSystem.swift — LiftTrack visual language
import SwiftUI

// MARK: - Spacing
enum LT {
    static let pad:  CGFloat = 16
    static let pad2: CGFloat = 12
    static let pad3: CGFloat = 8
    static let r:    CGFloat = 14
    static let r2:   CGFloat = 10
    static let r3:   CGFloat = 8

    static func pad(compact: Bool) -> CGFloat { compact ? 12 : 16 }
    static func spacing(compact: Bool) -> CGFloat { compact ? 12 : 16 }
}

// MARK: - Colours
extension Color {
    static let accent  = Color("AccentOrange")
    static let cardBg  = Color("CardBackground")
    static let pageBg  = Color("Background")
    static let lt_green = Color(red: 0.18, green: 0.75, blue: 0.48)
    static let lt_red   = Color(red: 0.95, green: 0.35, blue: 0.35)
    static let lt_amber = Color(red: 0.97, green: 0.65, blue: 0.15)
}

// MARK: - Haptics — cheap, native, no UIKit overhead
enum LTHaptic {
    private static var enabled: Bool {
        !UserDefaults.standard.bool(forKey: "performance_mode")
            && !ProcessInfo.processInfo.isLowPowerModeEnabled
    }

    static func light()   { guard enabled else { return }; UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func medium()  { guard enabled else { return }; UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func success() { guard enabled else { return }; UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func error()   { guard enabled else { return }; UINotificationFeedbackGenerator().notificationOccurred(.error) }
}

// MARK: - Card modifier
struct LTCard: ViewModifier {
    var padding: CGFloat = LT.pad
    func body(content: Content) -> some View {
        content.padding(padding)
            .background(Color.cardBg)
            .clipShape(RoundedRectangle(cornerRadius: LT.r))
    }
}
struct LTPageBg: ViewModifier {
    func body(content: Content) -> some View {
        content.background(Color.pageBg.ignoresSafeArea())
    }
}
extension View {
    func ltCard(padding: CGFloat = LT.pad) -> some View { modifier(LTCard(padding: padding)) }
    func ltPageBg() -> some View { modifier(LTPageBg()) }
}

// MARK: - Badge
struct LTBadge: View {
    let text: String
    var color: Color = .accent
    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .padding(.horizontal, 7).padding(.vertical, 3)
            .background(color.opacity(0.15))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
}

// MARK: - Section header
struct LTSectionHeader: View {
    let title: String
    var body: some View {
        Text(title.uppercased())
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.secondary).tracking(0.8)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Divider
struct LTDivider: View {
    var body: some View {
        Rectangle().fill(Color.primary.opacity(0.07)).frame(height: 0.5)
    }
}

// MARK: - Stat chip
struct LTStatChip: View {
    let label: String
    let value: String
    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
            Text(label)
                .font(.system(size: 10, weight: .medium)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 10)
        .background(Color.primary.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: LT.r2))
    }
}

// MARK: - Primary button
struct LTPrimaryButton: View {
    let title: String
    var icon: String? = nil
    let action: () -> Void
    var body: some View {
        Button(action: { LTHaptic.medium(); action() }) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon).font(.system(size: 15, weight: .semibold)) }
                Text(title).font(.system(size: 16, weight: .semibold))
            }
            .frame(maxWidth: .infinity).padding(.vertical, 15)
            .background(Color.accent).foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: LT.r))
        }
        .buttonStyle(LTButtonStyle())
    }
}

// Press-scale — GPU transform only
struct LTButtonStyle: ButtonStyle {
    @EnvironmentObject private var dataStore: DataStore

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !dataStore.reduceAnimations ? 0.97 : 1)
            .animation(dataStore.reduceAnimations ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// Minimum 44pt tap target for iPhone 11 accessibility.
struct LTMinTap: ViewModifier {
    func body(content: Content) -> some View {
        content.frame(minWidth: 44, minHeight: 44, alignment: .center)
    }
}
extension View {
    func ltMinTap() -> some View { modifier(LTMinTap()) }
}

// MARK: - Empty state
struct LTEmptyState: View {
    let icon: String; let title: String; let subtitle: String
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 40))
                .foregroundStyle(Color.accent.opacity(0.6))
            Text(title).font(.headline)
            Text(subtitle).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 48)
    }
}

// MARK: - Accent bar
struct AccentBar: View {
    var color: Color = .accent
    var body: some View {
        RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 3)
    }
}

// MARK: - Shimmer (loading state, cheap — just opacity pulse)
struct LTShimmer: ViewModifier {
    @State private var on = false
    func body(content: Content) -> some View {
        content
            .opacity(on ? 0.4 : 1)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { on = true }
            }
    }
}
extension View {
    func ltShimmer() -> some View { modifier(LTShimmer()) }
}
