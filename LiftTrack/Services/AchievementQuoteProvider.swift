//
//  AchievementQuoteProvider.swift
//  LiftTrack
//

import Foundation
import Combine
struct AthleteQuote {
    let text: String
    let author: String
}

enum AchievementQuoteProvider {
    private static let quotesByKey: [String: [AthleteQuote]] = [
        "squat": [
            AthleteQuote(text: "The pain you feel today will be the strength you feel tomorrow.", author: "Tom Platz"),
            AthleteQuote(text: "I don't do half squats. Full depth or nothing.", author: "Tom Platz"),
            AthleteQuote(text: "The squat is the king of lower body exercises.", author: "Tom Platz"),
        ],
        "bench": [
            AthleteQuote(text: "The bench press separates the men from the boys.", author: "Louie Simmons"),
            AthleteQuote(text: "Train hard, train smart.", author: "Jim Wendler"),
            AthleteQuote(text: "Strength is a skill.", author: "Pavel Tsatsouline"),
        ],
        "deadlift": [
            AthleteQuote(text: "There is no better exercise for building total body strength.", author: "Ed Coan"),
            AthleteQuote(text: "The deadlift is the most honest exercise.", author: "Konstantin Konstantinovs"),
            AthleteQuote(text: "Pick it up. Put it down. Repeat.", author: "Unknown"),
        ],
        "back": [
            AthleteQuote(text: "Train your back twice as hard as your chest.", author: "Dorian Yates"),
            AthleteQuote(text: "A wide back is the foundation of a great physique.", author: "Dorian Yates"),
            AthleteQuote(text: "No weakness. No excuses.", author: "Dorian Yates"),
        ],
        "arms": [
            AthleteQuote(text: "The bicep curl is the most important exercise for arm development.", author: "Arnold Schwarzenegger"),
            AthleteQuote(text: "The chest and back get you in the door. The arms keep you there.", author: "Arnold Schwarzenegger"),
            AthleteQuote(text: "Pump. That's the feeling.", author: "Arnold Schwarzenegger"),
        ],
        "legs": [
            AthleteQuote(text: "The legs feed the wolf.", author: "Herb Brooks"),
            AthleteQuote(text: "Nobody wants to train legs. That's why you have to.", author: "Tom Platz"),
            AthleteQuote(text: "Leg day is the most important day.", author: "Tom Platz"),
        ],
        "cardio": [
            AthleteQuote(text: "I don't run from a challenge. I run toward it.", author: "Usain Bolt"),
            AthleteQuote(text: "Train like a beast, perform like a champion.", author: "Usain Bolt"),
            AthleteQuote(text: "The only way to define your limits is to go beyond them.", author: "Usain Bolt"),
        ],
        "general": [
            AthleteQuote(text: "The only bad workout is the one that didn't happen.", author: "Unknown"),
            AthleteQuote(text: "Champions keep playing until they get it right.", author: "Billie Jean King"),
            AthleteQuote(text: "It's not the size of the dog in the fight, it's the size of the fight in the dog.", author: "Mark Twain"),
        ],
    ]
    
    static func quote(for achievement: Achievement, unlocked: Bool = false) -> AthleteQuote {
        let key = achievement.quoteKey ?? exerciseToQuoteKey(achievement.exerciseName) ?? "general"
        let list = quotesByKey[key] ?? quotesByKey["general"]!
        let index = (achievement.id.hashValue & 0x7FFF_FFFF) % list.count
        return list[index]
    }
    
    private static func exerciseToQuoteKey(_ name: String?) -> String? {
        guard let n = name?.lowercased() else { return nil }
        if n.contains("squat") || n.contains("leg") { return "squat" }
        if n.contains("bench") { return "bench" }
        if n.contains("deadlift") { return "deadlift" }
        if n.contains("row") || n.contains("pull") { return "back" }
        if n.contains("curl") || n.contains("bicep") || n.contains("tricep") { return "arms" }
        return nil
    }
}
