import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var selectedType: TrainingType = .powerbuilding
    @State private var page = 0 // simple page index, no PageTabView (expensive on A13)

    var body: some View {
        ZStack {
            Color.pageBg.ignoresSafeArea()
            VStack(spacing: 0) {
                // Progress dots
                HStack(spacing: 6) {
                    ForEach(0..<2) { i in
                        Capsule()
                            .fill(page == i ? Color.accent : Color.primary.opacity(0.2))
                            .frame(width: page == i ? 20 : 8, height: 6)
                    }
                }
                .padding(.top, 56)
                .animation(.easeOut(duration: 0.2), value: page)

                Spacer()

                if page == 0 {
                    welcomePage
                } else {
                    trainingTypePage
                }

                Spacer()

                // CTA
                VStack(spacing: 12) {
                    if page == 0 {
                        LTPrimaryButton(title: "Let's go", icon: "arrow.right") { page = 1 }
                    } else {
                        LTPrimaryButton(title: "Start Training") {
                            dataStore.completeOnboarding(trainingType: selectedType)
                        }
                        Button("Back") { page = 0 }
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, LT.pad)
                .padding(.bottom, 48)
            }
        }
    }

    private var welcomePage: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle().fill(Color.accent.opacity(0.1)).frame(width: 110, height: 110)
                Image(systemName: "dumbbell.fill")
                    .font(.system(size: 44, weight: .medium))
                    .foregroundStyle(Color.accent)
            }
            Text("Welcome to\nLiftTrack")
                .font(.system(size: 32, weight: .bold))
                .multilineTextAlignment(.center)
            Text("Your intelligent training journal.\nTrack lifts, hit milestones, earn trophies.")
                .font(.subheadline).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
    }

    private var trainingTypePage: some View {
        VStack(spacing: 20) {
            VStack(spacing: 6) {
                Text("How do you train?")
                    .font(.system(size: 26, weight: .bold))
                Text("You can change this anytime in settings.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)

            VStack(spacing: 10) {
                ForEach(TrainingType.allCases) { type in
                    OnboardingCard(type: type, isSelected: selectedType == type) {
                        selectedType = type
                    }
                }
            }
            .padding(.horizontal, LT.pad)
        }
    }
}

struct OnboardingCard: View {
    let type: TrainingType
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.accent.opacity(isSelected ? 0.2 : 0.08))
                        .frame(width: 44, height: 44)
                    Image(systemName: type.icon)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(Color.accent)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(type.rawValue)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text(type.description)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(isSelected ? Color.accent : Color.primary.opacity(0.2))
            }
            .padding(14)
            .background(Color.cardBg)
            .overlay(
                RoundedRectangle(cornerRadius: LT.r)
                    .stroke(isSelected ? Color.accent : Color.clear, lineWidth: 1.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: LT.r))
        }
        .buttonStyle(LTButtonStyle())
    }
}
