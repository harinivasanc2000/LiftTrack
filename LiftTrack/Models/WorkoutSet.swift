import Foundation

enum SetType: String, CaseIterable, Identifiable, Codable, Equatable {
    case warmup  = "Warm-up"
    case working = "Working"
    case failure = "Failure"
    var id: String { rawValue }
}

struct WorkoutSet: Identifiable, Codable, Equatable {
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

    enum CodingKeys: String, CodingKey {
        case id, exerciseName, weight, reps, suggestedWeight, suggestedReps, type, isDone, rpe
        case isWarmup, isFailure, isCompleted
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        exerciseName = try c.decodeIfPresent(String.self, forKey: .exerciseName) ?? ""
        weight = try c.decodeIfPresent(Double.self, forKey: .weight) ?? 0
        reps = try c.decodeIfPresent(Int.self, forKey: .reps) ?? 0
        suggestedWeight = try c.decodeIfPresent(Double.self, forKey: .suggestedWeight) ?? 20
        suggestedReps = try c.decodeIfPresent(Int.self, forKey: .suggestedReps) ?? 10
        type = try c.decodeIfPresent(SetType.self, forKey: .type) ?? .working
        if try c.decodeIfPresent(Bool.self, forKey: .isWarmup) == true { type = .warmup }
        if try c.decodeIfPresent(Bool.self, forKey: .isFailure) == true { type = .failure }
        isDone = try c.decodeIfPresent(Bool.self, forKey: .isDone)
            ?? c.decodeIfPresent(Bool.self, forKey: .isCompleted)
            ?? false
        rpe = try c.decodeIfPresent(Double.self, forKey: .rpe)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(exerciseName, forKey: .exerciseName)
        try c.encode(weight, forKey: .weight)
        try c.encode(reps, forKey: .reps)
        try c.encode(suggestedWeight, forKey: .suggestedWeight)
        try c.encode(suggestedReps, forKey: .suggestedReps)
        try c.encode(type, forKey: .type)
        try c.encode(isDone, forKey: .isDone)
        try c.encodeIfPresent(rpe, forKey: .rpe)
    }
}
