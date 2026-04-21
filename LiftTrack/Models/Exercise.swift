//
//  Exercise.swift
//  LiftTrack
//

import Foundation
import Combine

struct Exercise: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    var category: ExerciseCategory
    var muscleGroups: [String]
    var notes: String
    
    init(id: UUID = UUID(), name: String, category: ExerciseCategory, muscleGroups: [String] = [], notes: String = "") {
        self.id = id
        self.name = name
        self.category = category
        self.muscleGroups = muscleGroups
        self.notes = notes
    }
}

enum ExerciseCategory: String, Codable, CaseIterable, Identifiable {
    case compound = "Compound"
    case isolation = "Isolation"
    case cardio = "Cardio"
    
    var id: String { rawValue }
    
    var icon: String {
        switch self {
        case .compound: return "figure.strengthtraining.traditional"
        case .isolation: return "figure.flexibility"
        case .cardio: return "heart.fill"
        }
    }
}
