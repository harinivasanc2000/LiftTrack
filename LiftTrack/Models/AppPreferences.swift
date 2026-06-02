import SwiftUI

enum WeightUnit: String, CaseIterable, Identifiable, Codable {
    case kg = "Kilograms"
    case lb = "Pounds"

    var id: String { rawValue }
    var symbol: String { self == .kg ? "kg" : "lb" }

    func displayWeight(_ kg: Double) -> String {
        let v = self == .kg ? kg : kg * 2.20462
        if v.truncatingRemainder(dividingBy: 1) == 0 { return "\(Int(v.rounded()))" }
        return String(format: "%.1f", v)
    }

    func storageWeight(fromDisplay display: Double) -> Double {
        self == .kg ? display : display / 2.20462
    }
}

enum AppAppearance: String, CaseIterable, Identifiable, Codable {
    case system = "System"
    case light  = "Light"
    case dark   = "Dark"

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

struct WorkoutDraft: Codable, Equatable {
    var session: WorkoutSession
    var elapsedSeconds: Int
    var restRemaining: Int
    var restTotal: Int
    var savedAt: Date
}

enum WeightFormat {
    static func label(unit: WeightUnit) -> String { unit.symbol.uppercased() }

    static func volume(_ kg: Double, unit: WeightUnit) -> String {
        let v = unit == .kg ? kg : kg * 2.20462
        if v >= 1000 {
            let k = v / 1000
            return String(format: "%.1fk %@", k, unit.symbol)
        }
        return "\(unit.displayWeight(kg)) \(unit.symbol)"
    }

    static func shortVolume(_ kg: Double, unit: WeightUnit) -> String {
        let v = unit == .kg ? kg : kg * 2.20462
        if v >= 1000 { return String(format: "%.1fk", v / 1000) }
        return "\(Int(v))"
    }
}
