import Foundation

struct WorkoutEntry: Identifiable, Codable, Equatable {
    var id: UUID
    var exercise: Exercise
    var sets: [WorkoutSet]
    var restTimes: RestTimes
    var order: Int

    init(id: UUID = UUID(), exercise: Exercise, sets: [WorkoutSet] = [], restTimes: RestTimes = .default, order: Int = 0) {
        self.id = id
        self.exercise = exercise
        self.sets = sets
        self.restTimes = restTimes
        self.order = order
    }

    var warmupSets:  [WorkoutSet] { sets.filter { $0.type == .warmup } }
    var workingSets: [WorkoutSet] { sets.filter { $0.type == .working } }
    var failureSets: [WorkoutSet] { sets.filter { $0.type == .failure } }

    var totalVolume: Double { sets.reduce(0) { $0 + $1.totalVolume } }

    // MARK: - Codable
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id       = try c.decode(UUID.self,          forKey: .id)
        exercise = try c.decode(Exercise.self,       forKey: .exercise)
        sets     = try c.decode([WorkoutSet].self,   forKey: .sets)
        order    = try c.decode(Int.self,            forKey: .order)
        if let rt = try? c.decode(RestTimes.self, forKey: .restTimes) {
            restTimes = rt
        } else {
            restTimes = .default
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,        forKey: .id)
        try c.encode(exercise,  forKey: .exercise)
        try c.encode(sets,      forKey: .sets)
        try c.encode(order,     forKey: .order)
        try c.encode(restTimes, forKey: .restTimes)
    }

    private enum CodingKeys: String, CodingKey {
        case id, exercise, sets, restTimes, order
    }
}
