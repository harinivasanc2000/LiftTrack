import Foundation
import SwiftUI

struct PlateType: Identifiable, Codable {
    var id: Double { weight }
    let weight: Double
    var colorHex: String
    var isEnabled: Bool
}

enum PlateCalculator {
    static let barWeightKg: Double = 20

    static func calculate(targetWeight: Double, barWeight: Double, availablePlates: [PlateType]) -> [(Double, Int, Color)] {
        let available = targetWeight - barWeight
        guard available >= 0 else { return [] }
        var remainingPerSide = available / 2.0
        var result: [(Double, Int, Color)] = []
        
        let activePlates = availablePlates.filter { $0.isEnabled }.sorted { $0.weight > $1.weight }
        
        for plate in activePlates {
            let count = Int(remainingPerSide / plate.weight)
            if count > 0 {
                result.append((plate.weight, count, Color(hex: plate.colorHex)))
                remainingPerSide -= Double(count) * plate.weight
            }
        }
        return result
    }
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}
