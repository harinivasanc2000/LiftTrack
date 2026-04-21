// DesignSystem.swift — LiftTrack visual language
// Single file, zero allocations at runtime (all constants)

import SwiftUI

// MARK: - Spacing
enum LT {
    static let pad:  CGFloat = 16
    static let pad2: CGFloat = 12
    static let pad3: CGFloat = 8
    static let r:    CGFloat = 14   // card corner radius
    static let r2:   CGFloat = 10   // inner element radius
    static let r3:   CGFloat = 8    // pill / badge radius
}

// MARK: - Colours
extension Color {
    // Accent — use sparingly, high-signal moments only
    static let accent   = Color("AccentOrange")
    static let cardBg   = Color("CardBackground")
    static let pageBg   = Color("Background")

    // Semantic
    static let lt_green  = Color(red: 0.18, green: 0.75, blue: 0.48)
    static let lt_red    = Color(red: 0.95, green: 0.35, blue: 0.35)
    static let lt_amber  = Color(red: 0.97, green: 0.65, blue: 0.15)
}

// MARK: - Card modifier (zero-overhead, value type)
struct LTCard: ViewModifier {
    var padding: CGFloat = LT.pad
    func body(content: Content) -> some View {
        content
            .padding(padding)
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
    func ltCard(padding: CGFloat = LT.pad) -> some View {
        modifier(LTCard(padding: padding))
    }
    func ltPageBg() -> some View {
        modifier(LTPageBg())
    }
}

// MARK: - Chip / Badge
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
            .foregroundStyle(.secondary)
            .tracking(0.8)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Divider
struct LTDivider: View {
    var body: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.07))
            .frame(height: 0.5)
    }
}

// MARK: - Stat chip (e.g. "42 kg · 8 reps")
struct LTStatChip: View {
    let label: String
    let value: String
    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color.primary.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: LT.r2))
    }
}

// MARK: - Primary CTA button
struct LTPrimaryButton: View {
    let title: String
    var icon: String? = nil
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon).font(.system(size: 15, weight: .semibold)) }
                Text(title).font(.system(size: 16, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(Color.accent)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: LT.r))
        }
        .buttonStyle(LTButtonStyle())
    }
}

// Cheap press-scale — GPU-composited transform only, no layout recalc
struct LTButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - Empty state
struct LTEmptyState: View {
    let icon: String
    let title: String
    let subtitle: String
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 40))
                .foregroundStyle(Color.accent.opacity(0.6))
            Text(title).font(.headline)
            Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }
}

// MARK: - Accent bar (thin left-border highlight used in set rows)
struct AccentBar: View {
    var color: Color = .accent
    var body: some View {
        RoundedRectangle(cornerRadius: 2)
            .fill(color)
            .frame(width: 3)
    }
}
