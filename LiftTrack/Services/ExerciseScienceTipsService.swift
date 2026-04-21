//
//  ExerciseScienceTipsService.swift
//  LiftTrack
//

import Foundation
import Combine

enum ExerciseScienceTipsService {
    private static let tips: [String] = [
        "Hypertrophy: 60-90 seconds rest between sets for muscle growth.",
        "Strength: 3-5 minutes rest for maximum force output.",
        "Progressive overload: Add weight, reps, or sets to keep progressing.",
        "Protein timing: 20-40g per meal for optimal muscle protein synthesis.",
        "Sleep: 7-9 hours for recovery and growth hormone release.",
        "Compound movements recruit more muscle fibers than isolation.",
        "Eccentric (lowering) phase causes most muscle damage and growth.",
        "Mind-muscle connection can increase activation by 20%.",
        "Warm-up sets prime the nervous system for heavy lifting.",
        "Deload every 4-6 weeks to avoid overtraining.",
        "Volume (sets × reps × weight) drives hypertrophy.",
        "Full range of motion leads to better muscle development.",
        "Breathe out on exertion, in on the negative.",
        "Caffeine can improve performance by 2-5%.",
        "Creatine: 5g daily for strength and power gains.",
        "Pre-workout carbs fuel high-intensity sessions.",
        "Post-workout: Carbs + protein within 2 hours optimizes recovery.",
        "Periodization prevents plateaus and overtraining.",
        "Muscle protein synthesis peaks 24-48 hours after training.",
        "Stability work reduces injury risk.",
        "Unilateral exercises fix imbalances.",
        "Tempo training: Control the eccentric for more tension.",
        "Drop sets extend time under tension.",
        "Rest-pause increases metabolic stress.",
        "Glycogen depletion affects strength after 60-90 min.",
        "Neural adaptations occur faster than muscle growth.",
        "Flexibility improves with consistent stretching.",
        "Core bracing protects the spine during heavy lifts.",
        "Grip strength correlates with overall strength.",
        "Recovery is when adaptation happens.",
    ]
    
    static var allTips: [String] {
        return tips
    }
    
    private static var tipIndex: Int = 0
    
    static func currentTip(seed: Date = Date()) -> String {
        let sec = Calendar.current.component(.second, from: seed)
        let min = Calendar.current.component(.minute, from: seed)
        let index = (min * 60 + sec) / 15 % tips.count
        return tips[index]
    }
    
    static func nextTip() -> String {
        tipIndex = (tipIndex + 1) % tips.count
        return tips[tipIndex]
    }
    
    static func tipForRotation(intervalIndex: Int) -> String {
        tips[intervalIndex % tips.count]
    }
}
