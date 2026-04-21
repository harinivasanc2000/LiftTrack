//
//  WeightSuggestionService.swift
//  LiftTrack
//
//  Created by Hari Nivasan Chandrasekaran on 19/04/2026.
//

import Foundation

enum WeightSuggestionService {
    static func suggestedWeight(for exerciseName: String, currentWeight: Double, dataStore: DataStore) -> Double {
        // Get last session's sets for this exercise
        let sessions = dataStore.workoutSessions
        let lastSets = sessions.flatMap { $0.entries.filter { $0.exercise.name == exerciseName } }
            .flatMap { $0.sets }
            .filter { $0.isDone && !$0.isWarmup }

        guard let lastSet = lastSets.last else { return currentWeight }

        let lastWeight = lastSet.weight
        let lastReps = lastSet.reps

        // Simple progressive overload: if you hit 10+ reps, increase weight by ~2.5%
        if lastReps >= 10 {
            return roundToPlate(lastWeight * 1.025)
        } else if lastReps < 6 {
            // Struggling, suggest a slight deload
            return roundToPlate(lastWeight * 0.97)
        }
        return lastWeight
    }

    private static func roundToPlate(_ weight: Double) -> Double {
        let plate = 2.5
        return (weight / plate).rounded() * plate
    }
}
