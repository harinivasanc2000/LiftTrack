//
//  Achievement+Predefined.swift
//  LiftTrack
//

import Foundation
import Combine

extension Achievement {
    static let predefined: [Achievement] = {
        var list: [Achievement] = []
        
        // MARK: - Consistency
        list += [
            Achievement(title: "First Rep", description: "Complete your first workout", icon: "star.fill", category: .milestones, requirement: .workoutCount(1)),
            Achievement(title: "Week Warrior", description: "Complete 7 workouts", icon: "flame.fill", category: .consistency, requirement: .workoutCount(7)),
            Achievement(title: "Monthly Grind", description: "Complete 30 workouts", icon: "calendar", category: .consistency, requirement: .workoutCount(30)),
            Achievement(title: "Century Club", description: "Complete 100 workouts", icon: "100.circle.fill", category: .milestones, requirement: .workoutCount(100)),
            Achievement(title: "3 Day Streak", description: "Work out 3 days in a row", icon: "bolt.fill", category: .consistency, requirement: .streak(3)),
            Achievement(title: "Week Strong", description: "7 day workout streak", icon: "flame.circle.fill", category: .consistency, requirement: .streak(7)),
        ]
        
        // MARK: - Volume
        list += [
            Achievement(title: "Ton of Iron", description: "Lift 1,000 kg total volume", icon: "scalemass.fill", category: .volume, requirement: .totalVolume(1000)),
            Achievement(title: "Volume King", description: "Lift 10,000 kg total volume", icon: "crown.fill", category: .volume, requirement: .totalVolume(10000)),
        ]
        
        // MARK: - Special
        list += [
            Achievement(title: "Marathon Session", description: "Complete a 60+ minute workout", icon: "clock.fill", category: .special, requirement: .workoutDuration(3600)),
        ]
        
        // MARK: - Beginner Tiers (Exercise PRs)
        list += exerciseTrophies()
        
        // MARK: - Phase Completion (Hidden until all tier trophies done)
        list += [
            Achievement(title: "Beginner Phase Complete", description: "Unlock all beginner lift milestones", icon: "trophy.fill", category: .phaseCompletion, requirement: .phaseCompletion(.beginner), tier: .beginner, isHidden: true),
            Achievement(title: "Intermediate Phase Complete", description: "Unlock all intermediate lift milestones", icon: "trophy.fill", category: .phaseCompletion, requirement: .phaseCompletion(.intermediate), tier: .intermediate, isHidden: true),
            Achievement(title: "Advanced Phase Complete", description: "Unlock all advanced lift milestones", icon: "trophy.fill", category: .phaseCompletion, requirement: .phaseCompletion(.advanced), tier: .advanced, isHidden: true),
            Achievement(title: "Elite Phase Complete", description: "Unlock all elite lift milestones", icon: "trophy.fill", category: .phaseCompletion, requirement: .phaseCompletion(.elite), tier: .elite, isHidden: true),
        ]
        
        return list
    }()
    
    private static func exerciseTrophies() -> [Achievement] {
        let compoundExercises: [(String, Double, Double, Double, Double, String)] = [
            ("Bench Press", 40, 60, 80, 100, "Pec Commander"),
            ("Squat", 60, 100, 120, 150, "Quad Crusher"),
            ("Deadlift", 100, 140, 180, 200, "Hinge Master"),
            ("Overhead Press", 30, 50, 65, 80, "Shoulder Cannon"),
            ("Barbell Row", 50, 80, 100, 120, "Back Builder"),
            ("Romanian Deadlift", 60, 100, 120, 140, "Hamstring Hunter"),
            ("Incline Dumbbell Press", 15, 22, 30, 35, "Upper Chest King"),
            ("Leg Press", 80, 120, 160, 200, "Leg Press Titan"),
            ("Hip Thrust", 60, 100, 140, 180, "Glute Crusher"),
            ("Goblet Squat", 12, 20, 28, 36, "Goblet Guardian"),
            ("Front Squat", 40, 60, 80, 100, "Front Squat Force"),
        ]
        
        let isolationWeights: [(String, Double, Double, Double, Double, String)] = [
            ("Bicep Curl", 10, 14, 18, 22, "Gun Show"),
            ("Tricep Pushdown", 20, 30, 40, 50, "Arm Cannon"),
            ("Lateral Raise", 6, 10, 14, 18, "Cape Builder"),
            ("Leg Curl", 30, 45, 55, 65, "Hamstring Curler"),
            ("Leg Extension", 40, 55, 70, 85, "Quadzilla"),
            ("Calf Raise", 50, 70, 90, 110, "Calf Crusher"),
            ("Face Pull", 15, 25, 35, 45, "Face Puller"),
            ("Pec Deck", 25, 40, 55, 70, "Pec Sculptor"),
            ("Cable Fly", 10, 15, 22, 30, "Cable Master"),
        ]
        
        var trophies: [Achievement] = []
        let tiers: [TrophyTier] = [.beginner, .intermediate, .advanced, .elite]
        
        for (name, b, i, a, e, playful) in compoundExercises {
            let weights = [b, i, a, e]
            for (idx, tier) in tiers.enumerated() {
                trophies.append(makeTrophy(name: name, weight: weights[idx], tier: tier, playfulTitle: playful))
            }
        }
        for (name, b, i, a, e, playful) in isolationWeights {
            let weights = [b, i, a, e]
            for (idx, tier) in tiers.enumerated() {
                trophies.append(makeTrophy(name: name, weight: weights[idx], tier: tier, playfulTitle: playful))
            }
        }
        
        for (name, count, title) in [("Bench Press", 10, "Pec Master"), ("Squat", 10, "Squat Sensei"), ("Deadlift", 10, "Deadlift Dominator"), ("Overhead Press", 10, "Press Pro"), ("Barbell Row", 10, "Row Row")] {
            trophies.append(Achievement(title: title, description: "\(count) sessions of \(name)", icon: iconForExercise(name), category: .strength, requirement: .exerciseMastery(name, count), exerciseName: name))
        }
        
        return trophies
    }
    
    private static func makeTrophy(name: String, weight: Double, tier: TrophyTier, playfulTitle: String? = nil) -> Achievement {
        let title = "\(tier.rawValue) \(playfulTitle ?? name)"
        return Achievement(
            title: title,
            description: "\(Int(weight)) kg \(name)",
            icon: iconForExercise(name),
            category: .strength,
            requirement: .singleLiftWeight(name, weight),
            tier: tier,
            isHidden: false,
            exerciseName: name,
            targetValue: weight,
            quoteKey: quoteKeyForExercise(name)
        )
    }
    
    private static func quoteKeyForExercise(_ name: String) -> String? {
        let n = name.lowercased()
        if n.contains("squat") && !n.contains("front") && !n.contains("goblet") { return "squat" }
        if n.contains("bench") || n.contains("press") && n.contains("incline") { return "bench" }
        if n.contains("deadlift") || n.contains("romanian") { return "deadlift" }
        if n.contains("row") || n.contains("pull") { return "back" }
        if n.contains("curl") || n.contains("bicep") || n.contains("tricep") || n.contains("pushdown") { return "arms" }
        if n.contains("leg") || n.contains("quad") { return "legs" }
        return nil
    }
    
    private static func iconForExercise(_ name: String) -> String {
        let n = name.lowercased()
        if n.contains("bench") || n.contains("press") || n.contains("squat") || n.contains("deadlift") || n.contains("row") { return "figure.strengthtraining.traditional" }
        if n.contains("curl") || n.contains("bicep") { return "figure.flexibility" }
        if n.contains("raise") || n.contains("calf") { return "figure.strengthtraining.traditional" }
        return "dumbbell.fill"
    }
}
