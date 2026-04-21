//
//  TrainingType.swift
//  LiftTrack
//
import Combine
import Foundation

enum TrainingType: String, Codable, CaseIterable, Identifiable {
    case hypertrophy = "Hypertrophy"
    case powerlifting = "Powerlifting"
    case powerbuilding = "Powerbuilding"
    
    var id: String { rawValue }
    
    var description: String {
        switch self {
        case .hypertrophy:
            return "Build muscle with moderate weights, higher reps (8–15), and shorter rest. Focus on pump and mind-muscle connection."
        case .powerlifting:
            return "Build raw strength with heavy weights, low reps (1–5), and longer rest. Big three: Squat, Bench, Deadlift."
        case .powerbuilding:
            return "Combine both: strength gains with muscle growth. Periodized approach to get big and strong."
        }
    }
    
    var icon: String {
        switch self {
        case .hypertrophy: return "figure.strengthtraining.functional"
        case .powerlifting: return "dumbbell.fill"
        case .powerbuilding: return "flame.fill"
        }
    }
}
