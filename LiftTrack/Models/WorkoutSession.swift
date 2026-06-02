import Foundation

struct WorkoutSession: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var entries: [WorkoutEntry]
    var startDate: Date
    var endDate: Date?
    var mood: WorkoutMood?
    var energyLevel: Int?
    var notes: String

    init(id: UUID = UUID(), name: String, entries: [WorkoutEntry] = [],
         startDate: Date = Date(), endDate: Date? = nil,
         mood: WorkoutMood? = nil, energyLevel: Int? = nil, notes: String = "") {
        self.id = id; self.name = name; self.entries = entries
        self.startDate = startDate; self.endDate = endDate
        self.mood = mood; self.energyLevel = energyLevel; self.notes = notes
    }

    var duration: TimeInterval? {
        guard let end = endDate else { return nil }
        return end.timeIntervalSince(startDate)
    }

    var allSets: [WorkoutSet] { entries.flatMap { $0.sets } }

    // Pre-computed once — no string parsing
    var totalVolume: Double { entries.reduce(0) { $0 + $1.totalVolume } }

    var averageWeight: Double {
        let weights = allSets.map { $0.weight }.filter { $0 > 0 }
        guard !weights.isEmpty else { return 0 }
        return weights.reduce(0, +) / Double(weights.count)
    }

    var totalReps: Int { allSets.reduce(0) { $0 + $1.reps } }

    var fatigueScore: Double {
        guard !allSets.isEmpty else { return 0 }
        let volumes = allSets.map { $0.totalVolume }
        let avg = volumes.reduce(0, +) / Double(volumes.count)
        let last = volumes.last ?? avg
        return max(0, min(1, 1 - (last / max(avg, 1))))
    }

    var performanceScore: Double {
        var score: Double = min(totalVolume / 1000, 50)
        if let e = energyLevel { score += Double(e * 5) }
        if let m = mood {
            switch m {
            case .great: score += 20
            case .good:  score += 15
            case .okay:  score += 10
            case .tired: score += 5
            case .bad:   break
            }
        }
        score -= fatigueScore * 20
        return max(0, min(100, score))
    }

    var quickInsights: [String] {
        var out: [String] = []
        if performanceScore > 75 { out.append("🔥 Strong session — great performance") }
        else if performanceScore < 40 { out.append("⚠️ Low performance — recovery needed") }
        if fatigueScore > 0.4 { out.append("😴 High fatigue — increase rest") }
        if totalVolume > 5000 { out.append("💪 High training volume") }
        if let d = duration, d > 5400 { out.append("⏱ Long session — optimise rest time") }
        if let e = energyLevel, let m = mood, e <= 2 && m == .tired {
            out.append("🧠 CNS fatigue detected — consider deload")
        }
        return out
    }
}

enum WorkoutMood: String, Codable, CaseIterable, Identifiable, Equatable {
    case great = "Great"; case good = "Good"; case okay = "Okay"
    case tired = "Tired"; case bad  = "Bad"
    var id: String { rawValue }
    var emoji: String {
        switch self {
        case .great: return "🔥"; case .good: return "💪"; case .okay: return "😐"
        case .tired: return "😴"; case .bad:  return "😤"
        }
    }
}
