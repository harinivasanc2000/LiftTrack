import Foundation

struct BodyStatEntry: Identifiable, Codable {
    var id: UUID = UUID()
    var date: Date
    var weightKg: Double
    var bodyFatPct: Double?
    var notes: String

    init(date: Date = Date(), weightKg: Double, bodyFatPct: Double? = nil, notes: String = "") {
        self.date = date; self.weightKg = weightKg
        self.bodyFatPct = bodyFatPct; self.notes = notes
    }
}
