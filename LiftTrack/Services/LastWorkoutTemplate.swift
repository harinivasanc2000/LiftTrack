import Foundation

enum LastWorkoutTemplate {
    /// Builds a fresh session mirroring the last completed workout (empty sets with suggestions).
    static func fromLastSession(_ sessions: [WorkoutSession], dataStore: DataStore) -> WorkoutSession? {
        guard let last = sessions.sorted(by: { $0.startDate > $1.startDate }).first,
              !last.entries.isEmpty else { return nil }

        let name = "Repeat · \(last.name)"
        let entries: [WorkoutEntry] = last.entries.sorted { $0.order < $1.order }.map { old in
            var entry = WorkoutEntry(
                exercise: old.exercise,
                sets: [],
                restTimes: dataStore.savedRestTimes[old.exercise.name] ?? old.restTimes,
                order: old.order
            )
            var set = WorkoutSet()
            set.fillSuggestions(from: old.exercise.name, dataStore: dataStore, after: nil)
            if let best = old.sets.filter(\.isDone).last {
                set.suggestedWeight = best.weight
                set.suggestedReps = best.reps
                set.type = best.type
            }
            entry.sets = [set]
            return entry
        }
        return WorkoutSession(name: name, entries: entries)
    }
}
