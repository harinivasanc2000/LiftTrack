//
//  TrophyTier.swift
//  LiftTrack
//
import Combine
import Foundation

enum TrophyTier: String, Codable, CaseIterable, Identifiable {
    case beginner = "Beginner"
    case intermediate = "Intermediate"
    case advanced = "Advanced"
    case elite = "Elite"
    
    var id: String { rawValue }
    
    var sortOrder: Int {
        switch self {
        case .beginner: return 0
        case .intermediate: return 1
        case .advanced: return 2
        case .elite: return 3
        }
    }
    
    var icon: String {
        switch self {
        case .beginner: return "leaf.fill"
        case .intermediate: return "flame.fill"
        case .advanced: return "bolt.fill"
        case .elite: return "crown.fill"
        }
    }
    
    var colorName: String { "AccentOrange" }
}
