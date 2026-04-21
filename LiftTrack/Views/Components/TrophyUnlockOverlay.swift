import SwiftUI

struct TrophyUnlockOverlay: View {
    let achievement: Achievement
    let onDismiss: () -> Void

    @State private var scale:   CGFloat = 0.75
    @State private var opacity: Double  = 0

    var body: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
                .onTapGesture { dismiss() }

            VStack(spacing: 20) {
                // Icon
                ZStack {
                    Circle()
                        .fill(Color.accent.opacity(0.2))
                        .frame(width: 100, height: 100)
                    Image(systemName: achievement.icon)
                        .font(.system(size: 44, weight: .medium))
                        .foregroundStyle(Color.accent)
                }
                .scaleEffect(scale)

                LTBadge(text: "Trophy Unlocked")

                Text(achievement.title)
                    .font(.system(size: 22, weight: .bold))
                    .multilineTextAlignment(.center)

                Text(achievement.description)
                    .font(.subheadline).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)

                let q = AchievementQuoteProvider.quote(for: achievement)
                VStack(spacing: 4) {
                    Text("\u{201C}\(q.text)\u{201D}")
                        .font(.system(size: 13, design: .serif).italic())
                        .multilineTextAlignment(.center)
                    Text("— \(q.author)")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.accent)
                }
                .padding(.horizontal, 4)

                LTPrimaryButton(title: "Continue", action: dismiss)
                    .padding(.top, 4)
            }
            .padding(28)
            .background(Color.cardBg)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .padding(.horizontal, 28)
            .opacity(opacity)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.22)) { scale = 1; opacity = 1 }
        }
    }

    private func dismiss() {
        withAnimation(.easeIn(duration: 0.16)) { opacity = 0; scale = 0.9 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { onDismiss() }
    }
}
