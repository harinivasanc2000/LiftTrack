import SwiftUI

@main
struct LiftTrackApp: App {
    @StateObject private var dataStore      = DataStore()
    @StateObject private var remoteContent  = RemoteContentService.shared

    var body: some Scene {
        WindowGroup {
            Group {
                if dataStore.hasCompletedOnboarding {
                    MainTabView()
                } else {
                    OnboardingView()
                }
            }
            .environmentObject(dataStore)
            .environmentObject(remoteContent)
            .preferredColorScheme(dataStore.appearance.colorScheme)
        }
    }
}
