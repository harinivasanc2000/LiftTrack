// Shared with main app — keep in sync with LiftTrack/Models/WorkoutActivityAttributes.swift
import ActivityKit
import Foundation

struct WorkoutActivityAttributes: ActivityAttributes {
    let workoutName: String
    let startDate: Date

    struct ContentState: Codable, Hashable {
        var exerciseName: String
        var setNumber: Int
        var totalSets: Int
        var lastWeight: Double
        var lastReps: Int
        var isResting: Bool
        var restSecondsLeft: Int
        var restTotal: Int
        var elapsedSeconds: Int
        var completedSets: Int
        var totalVolume: Double
    }
}
