//
//  LiftTrackApp.swift
//  LiftTrack
//

import SwiftUI
import Combine

@main
struct LiftTrackApp: App {
    @StateObject private var dataStore = DataStore()
    
    var body: some Scene {
        WindowGroup {
            if dataStore.hasCompletedOnboarding {
                MainTabView()
                    .environmentObject(dataStore)
            } else {
                OnboardingView()
                    .environmentObject(dataStore)
            }
        }
    }
}
