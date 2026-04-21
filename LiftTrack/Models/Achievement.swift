//
//  Achievement.swift
//  LiftTrack
//

import Foundation
import Combine

struct Achievement: Identifiable, Codable {
    var id: UUID
    var title: String
    var description: String
    var icon: String
    var category: AchievementCategory
    var requirement: AchievementRequirement
    var unlockedAt: Date?
    var tier: TrophyTier?
    var isHidden: Bool = false
    var exerciseName: String?
    var targetValue: Double?
    var quoteKey: String?      // e.g. "squat", "bench", "back", "arms" for athlete quote mapping
    var progressTips: [String]? // tips to progress toward this trophy
    
    init(id: UUID = UUID(), title: String, description: String, icon: String, category: AchievementCategory, requirement: AchievementRequirement, unlockedAt: Date? = nil, tier: TrophyTier? = nil, isHidden: Bool = false, exerciseName: String? = nil, targetValue: Double? = nil, quoteKey: String? = nil, progressTips: [String]? = nil) {
        self.id = id
        self.title = title
        self.description = description
        self.icon = icon
        self.category = category
        self.requirement = requirement
        self.unlockedAt = unlockedAt
        self.tier = tier
        self.isHidden = isHidden
        self.exerciseName = exerciseName
        self.targetValue = targetValue
        self.quoteKey = quoteKey
        self.progressTips = progressTips
    }
    
    var isUnlocked: Bool {
        unlockedAt != nil
    }
    
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        description = try c.decode(String.self, forKey: .description)
        icon = try c.decode(String.self, forKey: .icon)
        category = try c.decode(AchievementCategory.self, forKey: .category)
        requirement = try c.decode(AchievementRequirement.self, forKey: .requirement)
        unlockedAt = try c.decodeIfPresent(Date.self, forKey: .unlockedAt)
        tier = try c.decodeIfPresent(TrophyTier.self, forKey: .tier)
        isHidden = try c.decodeIfPresent(Bool.self, forKey: .isHidden) ?? false
        exerciseName = try c.decodeIfPresent(String.self, forKey: .exerciseName)
        targetValue = try c.decodeIfPresent(Double.self, forKey: .targetValue)
        quoteKey = try c.decodeIfPresent(String.self, forKey: .quoteKey)
        progressTips = try c.decodeIfPresent([String].self, forKey: .progressTips)
    }
    
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(title, forKey: .title)
        try c.encode(description, forKey: .description)
        try c.encode(icon, forKey: .icon)
        try c.encode(category, forKey: .category)
        try c.encode(requirement, forKey: .requirement)
        try c.encodeIfPresent(unlockedAt, forKey: .unlockedAt)
        try c.encodeIfPresent(tier, forKey: .tier)
        try c.encode(isHidden, forKey: .isHidden)
        try c.encodeIfPresent(exerciseName, forKey: .exerciseName)
        try c.encodeIfPresent(targetValue, forKey: .targetValue)
        try c.encodeIfPresent(quoteKey, forKey: .quoteKey)
        try c.encodeIfPresent(progressTips, forKey: .progressTips)
    }
    
    private enum CodingKeys: String, CodingKey {
        case id, title, description, icon, category, requirement
        case unlockedAt, tier, isHidden, exerciseName, targetValue, quoteKey, progressTips
    }
}

enum AchievementCategory: String, Codable, CaseIterable {
    case consistency = "Consistency"
    case strength = "Strength"
    case volume = "Volume"
    case milestones = "Milestones"
    case special = "Special"
    case phaseCompletion = "Phase Completion"
}

enum AchievementRequirement: Codable, Equatable {
    case workoutCount(Int)
    case streak(Int)
    case totalVolume(Double)
    case singleLiftWeight(String, Double)
    case workoutDuration(TimeInterval)
    case exerciseMastery(String, Int)
    case phaseCompletion(TrophyTier)
}
