//
//  StrengthStandardsService.swift
//  LiftTrack
//

import Foundation
import Combine

struct StrengthStats {
    let percentile: Int        // Top X%
    let liftersReachPercent: Int  // ~Y% of lifters reach this
    let level: String          // Untrained, Novice, Intermediate, Advanced, Elite
}

/// Strength standards based on exrx.net / Symmetric Strength (bodyweight ratios).
/// Uses 75kg default bodyweight if not set.
enum StrengthStandardsService {
    private static let defaultBodyweight = 75.0
    
    /// Percentiles: roughly 50% untrained, 25% novice, 15% intermediate, 7% advanced, 3% elite
    /// Ratios (weight/bodyweight) for main lifts - male standards
    private static let benchRatios: [(Double, String, Int, Int)] = [
        (0.5, "Untrained", 60, 40),
        (0.75, "Novice", 25, 25),
        (1.0, "Intermediate", 12, 15),
        (1.25, "Advanced", 5, 7),
        (1.5, "Elite", 2, 3),
    ]
    
    private static let squatRatios: [(Double, String, Int, Int)] = [
        (0.75, "Untrained", 55, 45),
        (1.0, "Novice", 25, 25),
        (1.5, "Intermediate", 12, 15),
        (2.0, "Advanced", 5, 7),
        (2.5, "Elite", 2, 3),
    ]
    
    private static let deadliftRatios: [(Double, String, Int, Int)] = [
        (1.0, "Untrained", 55, 45),
        (1.25, "Novice", 25, 25),
        (1.75, "Intermediate", 12, 15),
        (2.25, "Advanced", 5, 7),
        (2.75, "Elite", 2, 3),
    ]
    
    private static let ohpRatios: [(Double, String, Int, Int)] = [
        (0.35, "Untrained", 60, 40),
        (0.5, "Novice", 25, 25),
        (0.65, "Intermediate", 12, 15),
        (0.8, "Advanced", 5, 7),
        (1.0, "Elite", 2, 3),
    ]
    
    static func stats(for exerciseName: String, weight: Double, bodyweight: Double = defaultBodyweight) -> StrengthStats? {
        let ratio = bodyweight > 0 ? weight / bodyweight : 0
        guard let table = tableForExercise(exerciseName) else { return nil }
        return statsFromTable(ratio, table: table)
    }
    
    private static func tableForExercise(_ name: String) -> [(Double, String, Int, Int)]? {
        let n = name.lowercased()
        if n.contains("bench") { return benchRatios }
        if n.contains("squat") && !n.contains("romanian") { return squatRatios }
        if n.contains("deadlift") && !n.contains("romanian") { return deadliftRatios }
        if n.contains("overhead") || n.contains("press") && !n.contains("incline") && !n.contains("bench") { return ohpRatios }
        if n.contains("row") { return benchRatios.map { ($0.0 * 0.9, $0.1, $0.2, $0.3) } }
        return nil
    }
    
    private static func statsFromTable(_ ratio: Double, table: [(Double, String, Int, Int)]) -> StrengthStats {
        for (minRatio, level, topPct, reachPct) in table.reversed() {
            if ratio >= minRatio {
                return StrengthStats(percentile: topPct, liftersReachPercent: reachPct, level: level)
            }
        }
        let first = table[0]
        return StrengthStats(percentile: first.2, liftersReachPercent: first.3, level: first.1)
    }
}
