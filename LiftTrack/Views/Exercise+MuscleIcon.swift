//
//  Exercise+MuscleIcon.swift
//  LiftTrack
//
//  Created by Hari Nivasan Chandrasekaran on 19/04/2026.
//

//
//  Exercise+MuscleIcon.swift
//  LiftTrack
//

import Foundation

enum PrimaryMuscle: String {
    case chest, back, legs, shoulders, arms, core, glutes, cardio
    
    var iconName: String {
        switch self {
        case .chest:     return "figure.strengthtraining.traditional"
        case .back:      return "figure.rower"
        case .legs:      return "figure.strengthtraining.traditional"
        case .shoulders: return "figure.mind.and.body"
        case .arms:      return "figure.arms.open"
        case .core:      return "figure.core.training"
        case .glutes:    return "figure.strengthtraining.traditional"
        case .cardio:    return "heart.circle.fill"
        }
    }
}

extension Exercise {
    var primaryMuscle: PrimaryMuscle {
        let name = self.name.lowercased()
        if name.contains("bench") || name.contains("fly") || name.contains("pec") { return .chest }
        if name.contains("row") || name.contains("pull") || name.contains("deadlift") || name.contains("lat") { return .back }
        if name.contains("squat") || name.contains("leg") || name.contains("lunge") || (name.contains("extension") && !name.contains("tricep")) || (name.contains("curl") && !name.contains("bicep")) { return .legs }
        if (name.contains("press") && !name.contains("bench")) || name.contains("raise") || name.contains("shoulder") { return .shoulders }
        if name.contains("curl") || name.contains("bicep") || name.contains("tricep") || name.contains("pushdown") { return .arms }
        if name.contains("plank") || name.contains("crunch") || name.contains("ab") { return .core }
        if name.contains("hip thrust") || name.contains("glute") { return .glutes }
        return .cardio
    }
}
