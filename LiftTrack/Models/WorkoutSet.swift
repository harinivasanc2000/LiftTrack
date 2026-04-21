import Foundation

enum SetType: String, CaseIterable, Identifiable, Codable {
    case warmup  = "Warm-up"
    case working = "Working"
    case failure = "Failure"
    var id: String { rawValue }
}

struct WorkoutSet: Identifiable, Codable {
    var id: UUID = UUID()
    var exerciseName: String = ""
    var weight: Double = 0
    var reps: Int = 0
    var suggestedWeight: Double = 20
    var suggestedReps: Int = 10
    var type: SetType = .working
    var isDone: Bool = false
    var rpe: Double? = nil

    // Convenience accessors used throughout codebase
    var isWarmup:    Bool { type == .warmup }
    var isFailure:   Bool { type == .failure }
    var isCompleted: Bool { isDone }

    var totalVolume: Double { weight * Double(reps) }
}
