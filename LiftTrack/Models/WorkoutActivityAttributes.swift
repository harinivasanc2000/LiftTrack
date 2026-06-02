// WorkoutActivityAttributes.swift
// ADD THIS FILE TO BOTH the main LiftTrack target AND your Widget Extension target.
import ActivityKit
import Foundation

struct WorkoutActivityAttributes: ActivityAttributes {
    // Static — set once when activity starts, never changes
    let workoutName: String
    let startDate:   Date

    // Dynamic — updated live during the workout
    struct ContentState: Codable, Hashable {
        var exerciseName:       String
        var setNumber:          Int       // 1-based
        var totalSets:          Int
        var lastWeight:         Double
        var lastReps:           Int
        var isResting:          Bool
        var restSecondsLeft:    Int
        var restTotal:          Int
        var elapsedSeconds:     Int
        var completedSets:      Int       // across whole workout
        var totalVolume:        Double    // kg so far
    }
}
