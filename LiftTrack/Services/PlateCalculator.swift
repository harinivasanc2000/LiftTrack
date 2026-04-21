// PlateCalculator.swift — figures out exactly which plates to load
import Foundation

enum PlateCalculator {
    static let barWeightKg: Double = 20

    // Standard plate denominations (kg)
    static let plates: [Double] = [25, 20, 15, 10, 5, 2.5, 1.25]

    struct PlateSet {
        let totalWeight: Double
        let barWeight: Double
        let perSide: [(Double, Int)]   // [(plateSize, count)]
        var achievable: Bool
    }

    static func calculate(targetWeight: Double, barWeight: Double = barWeightKg) -> PlateSet {
        let available = targetWeight - barWeight
        guard available >= 0 else {
            return PlateSet(totalWeight: barWeight, barWeight: barWeight, perSide: [], achievable: false)
        }
        let perSide = available / 2.0
        var remaining = perSide
        var result: [(Double, Int)] = []

        for plate in plates {
            let count = Int(remaining / plate)
            if count > 0 {
                result.append((plate, count))
                remaining -= Double(count) * plate
            }
        }

        let loaded = barWeight + result.reduce(0) { $0 + $1.0 * Double($1.1) } * 2
        return PlateSet(totalWeight: loaded, barWeight: barWeight, perSide: result, achievable: remaining < 0.01)
    }
}
