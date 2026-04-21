//
//  SmartRestService.swift
//  LiftTrack
//
//  Created by Hari Nivasan Chandrasekaran on 19/04/2026.
//

import Foundation

enum SmartRestService {
    static func adjustedRestTimes(base: RestTimes, exerciseName: String, recentPerformance: [Int], dataStore: DataStore) -> RestTimes {
        // Start with saved or default
        var adjusted = dataStore.savedRestTimes[exerciseName] ?? base

        // If we have recent set performance, adjust
        if let lastReps = recentPerformance.last {
            let avgReps = recentPerformance.reduce(0, +) / recentPerformance.count
            // If hitting reps easily (above 8 for hypertrophy), reduce rest slightly
            if lastReps >= 8 && avgReps >= 8 {
                adjusted.workingSeconds = max(45, adjusted.workingSeconds - 10)
            } else if lastReps < 5 {
                // Struggling with low reps, increase rest
                adjusted.workingSeconds = min(180, adjusted.workingSeconds + 15)
            }
        }

        // Fatigue adjustment
        let fatigue = MLRecommendationService.fatigueScore(from: []) // can't compute here easily, just placeholder
        if fatigue > 0.3 {
            adjusted.workingSeconds = min(240, adjusted.workingSeconds + 20)
        }

        // Persist for future use
        dataStore.saveRestTimes(adjusted, for: exerciseName)
        return adjusted
    }
}
