//
//  Exercise+Predefined.swift
//  LiftTrack
//

import Foundation
import Combine

extension Exercise {
    static let predefined: [Exercise] = [
        Exercise(name: "Bench Press", category: .compound, muscleGroups: ["Chest", "Triceps", "Shoulders"]),
        Exercise(name: "Squat", category: .compound, muscleGroups: ["Quadriceps", "Glutes", "Hamstrings"]),
        Exercise(name: "Deadlift", category: .compound, muscleGroups: ["Back", "Hamstrings", "Glutes"]),
        Exercise(name: "Overhead Press", category: .compound, muscleGroups: ["Shoulders", "Triceps"]),
        Exercise(name: "Barbell Row", category: .compound, muscleGroups: ["Back", "Biceps"]),
        Exercise(name: "Pull-up", category: .compound, muscleGroups: ["Back", "Biceps"]),
        Exercise(name: "Romanian Deadlift", category: .compound, muscleGroups: ["Hamstrings", "Glutes"]),
        Exercise(name: "Incline Dumbbell Press", category: .compound, muscleGroups: ["Chest", "Shoulders"]),
        Exercise(name: "Dumbbell Fly", category: .isolation, muscleGroups: ["Chest"]),
        Exercise(name: "Bicep Curl", category: .isolation, muscleGroups: ["Biceps"]),
        Exercise(name: "Tricep Pushdown", category: .isolation, muscleGroups: ["Triceps"]),
        Exercise(name: "Lateral Raise", category: .isolation, muscleGroups: ["Shoulders"]),
        Exercise(name: "Leg Curl", category: .isolation, muscleGroups: ["Hamstrings"]),
        Exercise(name: "Leg Extension", category: .isolation, muscleGroups: ["Quadriceps"]),
        Exercise(name: "Calf Raise", category: .isolation, muscleGroups: ["Calves"]),
        Exercise(name: "Face Pull", category: .isolation, muscleGroups: ["Rear Delts", "Rhomboids"]),
        Exercise(name: "Hip Thrust", category: .compound, muscleGroups: ["Glutes", "Hamstrings"]),
        Exercise(name: "Goblet Squat", category: .compound, muscleGroups: ["Quadriceps", "Glutes"]),
        Exercise(name: "Front Squat", category: .compound, muscleGroups: ["Quadriceps", "Core"]),
        Exercise(name: "Pec Deck", category: .isolation, muscleGroups: ["Chest"]),
        Exercise(name: "Cable Fly", category: .isolation, muscleGroups: ["Chest"])
    ]
}
