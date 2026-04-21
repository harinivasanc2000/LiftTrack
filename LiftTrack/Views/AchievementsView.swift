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
                ScrollView {
                    LazyVStack(spacing: 12) {
                        // FIX: We pass the data directly into a dedicated sub-view
                        ForEach(filtered) { achievement in
                            TrophyRow(achievement: achievement)
                                .environmentObject(dataStore)
                                .onTapGesture { selected = achievement }
                        }
                    }
                    .padding(LT.pad)
                }
            }
            .ltPageBg()
            .navigationTitle("Trophies")
            .sheet(item: $selected) { ach in
                TrophyDetailSheet(achievement: ach, dataStore: dataStore)
            }
        }
    }
    
    // MARK: - Subviews
    private var progressHeader: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle().stroke(Color.primary.opacity(0.1), lineWidth: 6)
                Circle()
                    .trim(from: 0, to: CGFloat(pct))
                    .stroke(Color.accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 1.0), value: pct)
                
                Text("\(Int(pct * 100))%")
                    .font(.system(size: 16, weight: .bold))
            }
            .frame(width: 56, height: 56)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Trophy Case").font(.headline)
                Text("\(unlocked) of \(total) unlocked")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
    }
    
    private var tierFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(title: "All", isSelected: selectedTier == nil) {
                    selectedTier = nil
                }
                ForEach(TrophyTier.allCases) { tier in
                    FilterChip(title: tier.rawValue, isSelected: selectedTier == tier) {
                        selectedTier = tier
                    }
                }
            }
        }
    }
}

// MARK: - Helper Views

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? Color.accent : Color.primary.opacity(0.08))
                .foregroundStyle(isSelected ? .white : .primary)
                .clipShape(Capsule())
        }
    }
}

// MARK: - Extracted Row (The Fix!)
// Extracting this prevents the SwiftUI compiler from crashing on type inference
struct TrophyRow: View {
    @EnvironmentObject var dataStore: DataStore
    let achievement: Achievement
    
    var body: some View {
        // Because this is inside its own View, it is perfectly safe to calculate logic here
        let progressData = dataStore.progressTowardAchievement(achievement)
        let progress = progressData.progress
        let progressText = progressData.text
        
        HStack(spacing: 16) {
            // Icon
            ZStack {
                Circle()
                    .fill(achievement.isUnlocked ? Color.accent.opacity(0.15) : Color.primary.opacity(0.06))
                    .frame(width: 48, height: 48)
                Image(systemName: achievement.isHidden && !achievement.isUnlocked ? "lock.fill" : achievement.icon)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(achievement.isUnlocked ? Color.accent : .secondary)
            }
            
            // Details
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(achievement.isHidden && !achievement.isUnlocked ? "Secret Trophy" : achievement.title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(achievement.isUnlocked ? .primary : .secondary)
                    
                    if let tier = achievement.tier {
                        LTBadge(text: tier.rawValue, color: Color.accent)
                    }
                }

                // Progress bar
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
