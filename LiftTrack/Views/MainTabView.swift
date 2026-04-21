import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView(selectedTab: $selectedTab)
                .tabItem { Label("Home",    systemImage: "house.fill") }.tag(0)
            JournalView()
                .tabItem { Label("Journal", systemImage: "book.closed.fill") }.tag(1)
            ActiveWorkoutView()
                .tabItem { Label("Workout", systemImage: "dumbbell.fill") }.tag(2)
            PlanView()
                .tabItem { Label("Plans",   systemImage: "calendar.badge.clock") }.tag(3)
            AchievementsView()
                .tabItem { Label("Trophies",systemImage: "trophy.fill") }.tag(4)
            SettingsView()
                .tabItem { Label("Settings",systemImage: "gearshape.fill") }.tag(5)
        }
        .tint(Color("AccentOrange"))
        .fullScreenCover(item: Binding(
            get: { dataStore.newlyUnlockedAchievement.map { IdentifiableAchievement(achievement: $0) } },
            set: { dataStore.newlyUnlockedAchievement = $0?.achievement }
        )) { wrapper in
            TrophyUnlockOverlay(achievement: wrapper.achievement) {
                dataStore.newlyUnlockedAchievement = nil
            }
        }
    }
}

private struct IdentifiableAchievement: Identifiable {
    var id: UUID { achievement.id }
    let achievement: Achievement
}
