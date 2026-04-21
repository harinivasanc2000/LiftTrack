import SwiftUI

struct AchievementsView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var search          = ""
    @State private var selectedTier:   TrophyTier? = nil
    @State private var selected:       Achievement?

    private var unlocked: Int { dataStore.achievements.filter(\.isUnlocked).count }
    private var total:    Int { dataStore.achievements.count }
    private var pct:      Double { total > 0 ? Double(unlocked) / Double(total) : 0 }

    private var filtered: [Achievement] {
        dataStore.achievements.filter { a in
            let matchSearch = search.isEmpty ||
                a.title.localizedCaseInsensitiveContains(search) ||
                (a.exerciseName?.localizedCaseInsensitiveContains(search) ?? false) ||
                a.category.rawValue.localizedCaseInsensitiveContains(search)
            let matchTier = selectedTier == nil || a.tier == selectedTier
            return matchSearch && matchTier
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Progress header
                progressHeader
                    .padding(LT.pad)
                    .background(Color.cardBg)
                    .overlay(alignment: .bottom) { LTDivider() }

                // Tier filter strip
                tierFilter
                    .padding(.horizontal, LT.pad)
                    .padding(.vertical, 10)

                // Trophy list
                List {
                    ForEach(filtered) { achievement in
                        let progress = dataStore.progressTowardAchievement(achievement)
                        let current  = dataStore.currentValueForAchievement(achievement)
                        TrophyRow(
                            achievement:   achievement,
                            progress:      progress,
                            currentValue:  current,
                            sessionCount:  dataStore.workoutSessions.count,
                            streak:        dataStore.currentStreak,
                            totalVolume:   dataStore.totalVolumeAllTime
                        )
                        .contentShape(Rectangle())
                        .onTapGesture { selected = achievement }
                        .listRowBackground(Color.cardBg)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 4, leading: LT.pad, bottom: 4, trailing: LT.pad))
                    }
                }
                .listStyle(.plain)
                .searchable(text: $search, prompt: "Search trophies…")
            }
            .ltPageBg()
            .navigationTitle("Trophies")
            .sheet(item: $selected) { a in
                TrophyDetailSheet(achievement: a, dataStore: dataStore)
            }
        }
    }

    private var progressHeader: some View {
        VStack(spacing: 8) {
            HStack {
                Text("\(unlocked) of \(total) unlocked")
                    .font(.system(size: 14, weight: .semibold))
                Spacer()
                Text("\(Int(pct * 100))%")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.accent)
            }
            // Progress track
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.08))
                    Capsule().fill(Color.accent)
                        .frame(width: geo.size.width * pct)
                }
            }
            .frame(height: 6)
        }
    }

    private var tierFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                tierChip(label: "All", tier: nil)
                ForEach(TrophyTier.allCases) { tier in
                    tierChip(label: tier.rawValue, tier: tier)
                }
            }
        }
    }

    private func tierChip(label: String, tier: TrophyTier?) -> some View {
        let active = selectedTier == tier
        return Button(action: { selectedTier = tier }) {
            Text(label)
                .font(.system(size: 12, weight: active ? .semibold : .regular))
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(active ? Color.accent : Color.primary.opacity(0.07))
                .foregroundStyle(active ? .white : .primary)
                .clipShape(Capsule())
        }
        .buttonStyle(LTButtonStyle())
    }
}

// MARK: - Trophy Row (pure value types — no DataStore observation)
struct TrophyRow: View {
    let achievement:  Achievement
    let progress:     Double
    let currentValue: Double?
    let sessionCount: Int
    let streak:       Int
    let totalVolume:  Double

    private var progressText: String {
        if achievement.isUnlocked { return "Unlocked" }
        if let target = achievement.targetValue, target > 0, let cur = currentValue {
            return "\(Int(cur)) / \(Int(target)) kg"
        }
        switch achievement.requirement {
        case .workoutCount(let n): return "\(sessionCount) / \(n)"
        case .streak(let n):       return "\(streak) / \(n)"
        case .totalVolume(let v):  return "\(Int(totalVolume)) / \(Int(v)) kg"
        default:                   return ""
        }
    }

    private var tierColor: Color {
        switch achievement.tier {
        case .beginner:     return .lt_green
        case .intermediate: return .lt_amber
        case .advanced:     return Color(red: 0.9, green: 0.4, blue: 0.1)
        case .elite:        return .accent
        case .none:         return .secondary
        }
    }

    var body: some View {
        HStack(spacing: 14) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(achievement.isUnlocked ? Color.accent.opacity(0.15) : Color.primary.opacity(0.06))
                    .frame(width: 44, height: 44)
                if achievement.isHidden && !achievement.isUnlocked {
                    Image(systemName: "questionmark")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.tertiary)
                } else if achievement.exerciseName != nil, achievement.targetValue != nil, !achievement.isUnlocked {
                    ProgressSymbolView(symbol: achievement.icon, progress: progress, size: 26)
                } else {
                    Image(systemName: achievement.icon)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(achievement.isUnlocked ? Color.accent : .secondary)
                }
            }

            // Text
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(achievement.isHidden && !achievement.isUnlocked ? "???" : achievement.title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(achievement.isUnlocked ? .primary : .secondary)
                    if let tier = achievement.tier {
                        LTBadge(text: tier.rawValue, color: tierColor)
                    }
                }

                // Progress bar (only when there is meaningful progress)
                if !achievement.isUnlocked, progress > 0 {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.primary.opacity(0.08))
                            Capsule().fill(Color.accent.opacity(0.7))
                                .frame(width: geo.size.width * min(progress, 1))
                        }
                    }
                    .frame(height: 3)
                }

                Text(achievement.isHidden && !achievement.isUnlocked
                     ? "Complete prerequisites to reveal"
                     : (progressText.isEmpty ? achievement.description : progressText))
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            if achievement.isUnlocked {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Color.lt_green)
                    .font(.system(size: 18))
            }
        }
        .padding(12)
        .background(Color.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: LT.r2))
    }
}
