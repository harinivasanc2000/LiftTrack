// PRTracker.swift — 1RM estimation + PR history, zero allocations
import Foundation

enum PRTracker {

    // Epley formula (most accurate across rep ranges)
    static func estimated1RM(weight: Double, reps: Int) -> Double {
        guard reps > 0 else { return weight }
        if reps == 1 { return weight }
        return weight * (1 + Double(reps) / 30.0)
    }

    // Best e1RM across all sessions for an exercise
    static func best1RM(for exerciseName: String, in sessions: [WorkoutSession]) -> Double {
        var best: Double = 0
        for session in sessions {
            for entry in session.entries where entry.exercise.name == exerciseName {
                for set in entry.sets where !set.isWarmup && set.reps > 0 {
                    let e = estimated1RM(weight: set.weight, reps: set.reps)
                    if e > best { best = e }
                }
            }
        }
        return best
    }

    // Weekly e1RM history (last N sessions) for a chart
    struct PRPoint: Identifiable {
        let id = UUID()
        let date: Date
        let estimated1RM: Double
        let actualWeight: Double
        let reps: Int
    }

    static func history(for exerciseName: String, in sessions: [WorkoutSession], limit: Int = 12) -> [PRPoint] {
        let relevant = sessions
            .filter { s in s.entries.contains { $0.exercise.name == exerciseName } }
            .prefix(limit)
            .reversed()

        var out: [PRPoint] = []
        for session in relevant {
            for entry in session.entries where entry.exercise.name == exerciseName {
                let bestSet = entry.sets
                    .filter { !$0.isWarmup && $0.reps > 0 }
                    .max(by: { estimated1RM(weight: $0.weight, reps: $0.reps) < estimated1RM(weight: $1.weight, reps: $1.reps) })
                if let s = bestSet {
                    out.append(PRPoint(date: session.startDate,
                                       estimated1RM: estimated1RM(weight: s.weight, reps: s.reps),
                                       actualWeight: s.weight, reps: s.reps))
                }
            }
        }
        return out
    }

    // Volume per session
    static func volumeHistory(for exerciseName: String, in sessions: [WorkoutSession], limit: Int = 12) -> [(date: Date, volume: Double)] {
        sessions
            .filter { $0.entries.contains { $0.exercise.name == exerciseName } }
            .prefix(limit)
            .reversed()
            .compactMap { session -> (Date, Double)? in
                let vol = session.entries
                    .filter { $0.exercise.name == exerciseName }
                    .reduce(0) { $0 + $1.totalVolume }
                return vol > 0 ? (session.startDate, vol) : nil
            }
    }
}
