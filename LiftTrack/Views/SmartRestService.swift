import Foundation

enum SmartRestService {
    static func adjustedRestTimes(base: RestTimes, exerciseName: String, recentSets: [WorkoutSet], dataStore: DataStore) -> RestTimes {
        guard SubscriptionTier.current.hasMLRecommendations else {
            return dataStore.savedRestTimes[exerciseName] ?? base
        }
        var adjusted = dataStore.savedRestTimes[exerciseName] ?? base
        
        // Target the last completed set to judge fatigue
        guard let lastSet = recentSets.last(where: { $0.isDone }) else { return adjusted }

        // ML Assessment based on Set Type Science
        if lastSet.type == .warmup {
            // Warmups require less ATP replenishment
            adjusted.workingSeconds = 45
            return adjusted
        }
        
        if lastSet.type == .failure {
            // Maximum CNS exertion requires extended rest
            adjusted.workingSeconds = min(300, adjusted.workingSeconds + 60)
            return adjusted
        }

        // Standard Working Set Logic
        let lastReps = lastSet.reps
        if lastReps >= 8 {
            adjusted.workingSeconds = max(45, adjusted.workingSeconds - 10)
        } else if lastReps < 5 {
            adjusted.workingSeconds = min(180, adjusted.workingSeconds + 15)
        }

        dataStore.saveRestTimes(adjusted, for: exerciseName)
        return adjusted
    }
}
