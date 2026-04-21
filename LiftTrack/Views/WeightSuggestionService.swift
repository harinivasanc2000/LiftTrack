import Foundation

enum WeightSuggestionService {
    static func suggestedWeight(for exerciseName: String, currentWeight: Double, targetType: SetType, dataStore: DataStore) -> Double {
        
        // ML Warmup Prediction: 50% - 60% of current weight
        if targetType == .warmup {
            return roundToPlate(currentWeight * 0.55)
        }
        
        let sessions = dataStore.workoutSessions
        let lastWorkingSets = sessions.flatMap { $0.entries.filter { $0.exercise.name == exerciseName } }
            .flatMap { $0.sets }
            .filter { $0.isDone && $0.type == .working }

        guard let lastSet = lastWorkingSets.last else { return currentWeight }

        let lastWeight = lastSet.weight
        let lastReps = lastSet.reps

        // Progressive Overload Logic
        if lastReps >= 10 {
            return roundToPlate(lastWeight * 1.05) // 5% increase snapped to 2.5
        } else if lastReps < 5 {
            return roundToPlate(lastWeight * 0.90) // 10% deload
        }
        
        return lastWeight
    }

    private static func roundToPlate(_ weight: Double) -> Double {
        let plate = 2.5
        return (weight / plate).rounded() * plate
    }
}
