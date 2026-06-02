//
//  SubscriptionTier.swift
//  LiftTrack
//
import Combine
import Foundation

enum SubscriptionTier: String, CaseIterable, Identifiable {
    case free
    case premium
    
    var id: String { rawValue }
    
    private static let storageKey = "subscription_tier"
    
    static var current: SubscriptionTier {
        get {
            if let raw = UserDefaults.standard.string(forKey: storageKey),
               let tier = SubscriptionTier(rawValue: raw) {
                return tier
            }
            return .free
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: storageKey)
        }
    }
    
    var maxFolders: Int {
        self == .premium ? .max : 2
    }
    
    var maxRoutines: Int {
        self == .premium ? .max : 6
    }
    
    var hasMLRecommendations: Bool { self == .premium }
    var hasCSVImport: Bool { self == .premium }
    var hasAdvancedInsights: Bool { self == .premium }
    var hasPremiumThemes: Bool { self == .premium }
}
