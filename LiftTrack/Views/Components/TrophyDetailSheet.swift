import SwiftUI

struct TrophyDetailSheet: View {
    @Environment(\.dismiss) var dismiss
    let achievement: Achievement
    @ObservedObject var dataStore: DataStore

    private var strengthStats: StrengthStats? {
        guard let name = achievement.exerciseName,
              let target = achievement.targetValue, target > 0 else { return nil }
        return StrengthStandardsService.stats(for: name, weight: max(dataStore.maxPR(for: name), target))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Icon header
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(achievement.isUnlocked ? Color.accent.opacity(0.15) : Color.primary.opacity(0.06))
                                .frame(width: 80, height: 80)
                            Image(systemName: achievement.icon)
                                .font(.system(size: 34, weight: .medium))
                                .foregroundStyle(achievement.isUnlocked ? Color.accent : .secondary)
                        }

                        Text(achievement.title)
                            .font(.system(size: 20, weight: .bold))
                            .multilineTextAlignment(.center)

                        Text(achievement.description)
                            .font(.subheadline).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)

                        if let date = achievement.unlockedAt {
                            LTBadge(text: "Unlocked \(date.formatted(date: .abbreviated, time: .omitted))")
                        } else {
                            // 1. Get the bundle of data
                            let progressData = dataStore.progressTowardAchievement(achievement)

                            // 2. Extract the specific pieces you need
                            let progressValue = progressData.progress  // This is the Double (e.g., 0.5)
                            let progressText = progressData.text       // This is the String (e.g., "5 / 10 Workouts")
                            
                            // Displays both the percentage and the text requirement cleanly
                            LTBadge(text: "\(Int(progressValue * 100))% • \(progressText)")
                        }
                    }
                    .padding(.top, 8)

                    // Quote
                    let q = AchievementQuoteProvider.quote(for: achievement)
                    VStack(alignment: .leading, spacing: 8) {
                        LTSectionHeader(title: "Athlete quote")
                        Text("\u{201C}\(q.text)\u{201D}")
                            .font(.system(size: 14, design: .serif).italic())
                        Text("— \(q.author)")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.accent)
                    }
                    .ltCard()

                    // Strength stats
                    if let stats = strengthStats {
                        VStack(alignment: .leading, spacing: 12) {
                            LTSectionHeader(title: "Strength level")
                            HStack(spacing: 10) {
                                LTStatChip(label: "Percentile",
                                           value: "Top \(stats.percentile)%")
                                LTStatChip(label: "Lifters reach this",
                                           value: "~\(stats.liftersReachPercent)%")
                            }
                            LTBadge(text: stats.level)
                        }
                        .ltCard()
                    }

                    // Tips
                    let tips = achievement.progressTips ?? defaultTips
                    VStack(alignment: .leading, spacing: 10) {
                        LTSectionHeader(title: "Tips to progress")
                        ForEach(Array(tips.enumerated()), id: \.offset) { _, tip in
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "checkmark.circle")
                                    .foregroundStyle(Color.accent)
                                    .font(.system(size: 14))
                                Text(tip).font(.subheadline)
                            }
                        }
                    }
                    .ltCard()

                    Color.clear.frame(height: 8)
                }
                .padding(LT.pad)
            }
            .ltPageBg()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var defaultTips: [String] {
        achievement.exerciseName != nil
            ? ["Add weight progressively each week",
               "Rest 2–3 min between heavy sets",
               "Prioritise form before increasing load"]
            : ["Stay consistent with your sessions",
               "Track progress to spot trends"]
    }
}
