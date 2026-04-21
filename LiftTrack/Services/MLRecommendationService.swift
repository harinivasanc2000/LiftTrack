import Foundation

enum MLRecommendationService {
    static var isAvailable: Bool { SubscriptionTier.current == .premium }

    static func recommendedRestTimes(exercise: String, goal: TrainingGoal,
                                     lastReps: Int?, lastRestUsed: Int) -> RestTimes {
        guard isAvailable else { return .default }
        
        var base: Double
        switch goal {
        case .hypertrophy: base = 60.0
        case .strength:    base = 180.0
        case .cardio:      base = 45.0
        }
        
        // Smooth multiplier instead of flat +60s.
        // If reps are low (e.g., 3), fatigue factor is higher.
        var fatigueFactor = 1.0
        if let reps = lastReps, reps > 0 {
            // e.g., 10 / 4 reps = 2.5 multiplier on the base impact
            fatigueFactor = 10.0 / Double(reps)
            // Cap the multiplier so it doesn't get crazy on 1-rep maxes
            fatigueFactor = min(fatigueFactor, 2.5)
        }
        
        // Shift weight: Trust the user's last rest (60%) more than our formula (40%)
        let algorithmTarget = base * fatigueFactor
        let adjusted = Int((algorithmTarget * 0.4) + (Double(lastRestUsed) * 0.6))
        
        return RestTimes(warmupSeconds: max(30, adjusted / 2),
                         workingSeconds: adjusted,
                         failureSeconds: min(300, adjusted + 60))
    }

    static func adjustRestTime(current: Int, repsImproved: Bool) -> Int {
        guard isAvailable else { return current }
        return repsImproved ? max(30, current - 10) : min(300, current + 20)
    }

    static func suggestedWarmupWeights(workingWeight: Double) -> [Double] {
        guard isAvailable else { return [] }
        return [0.4, 0.6, 0.75].map { roundToNearestPlate(workingWeight * $0) }
    }

    static func suggestedNextWeight(lastWeight: Double, lastReps: Int, targetReps: Int) -> Double {
        guard isAvailable else { return lastWeight }
        if lastReps >= targetReps       { return roundToNearestPlate(lastWeight * 1.025) }
        else if lastReps < targetReps - 2 { return roundToNearestPlate(lastWeight * 0.97) }
        return lastWeight
    }

    static func fatigueScore(from sets: [WorkoutSet]) -> Double {
        guard isAvailable, !sets.isEmpty else { return 0 }
        let volumes = sets.map { $0.totalVolume }
        let avg  = volumes.reduce(0, +) / Double(volumes.count)
        let last = volumes.last ?? avg
        return max(0, min(1, 1 - (last / max(avg, 1))))
    }

    static func volumeTrend(sessions: [WorkoutSession]) -> Double {
        guard isAvailable, sessions.count >= 2,
              let first = sessions.first?.totalVolume,
              let last  = sessions.last?.totalVolume else { return 0 }
        return (last - first) / max(first, 1)
    }

    static func insights(sessions: [WorkoutSession]) -> [String] {
        guard isAvailable, !sessions.isEmpty else { return [] }
        var out: [String] = []
        let trend = volumeTrend(sessions: sessions)
        if trend > 0.1        { out.append("📈 Strong progress — keep increasing load") }
        else if trend < -0.1  { out.append("📉 Volume dropping — consider recovery") }
        else                  { out.append("⚖️ Stable performance — push harder next session") }
        if let last = sessions.last {
            if fatigueScore(from: last.allSets) > 0.4  { out.append("😴 High fatigue — increase rest or deload") }
            if (last.duration ?? 0) > 5400             { out.append("⏱ Long session — optimise rest times") }
        }
        return out
    }

    static func volumeChartData(sessions: [WorkoutSession]) -> [Double] {
        guard isAvailable else { return [] }
        return sessions.map { $0.totalVolume }
    }

    private static func roundToNearestPlate(_ weight: Double) -> Double {
        let plate = 2.5
        return (weight / plate).rounded() * plate
    }
}

enum TrainingGoal: String, CaseIterable {
    case hypertrophy = "Hypertrophy"
    case strength    = "Strength"
    case cardio      = "Cardio"
}
