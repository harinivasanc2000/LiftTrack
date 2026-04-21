import Foundation

enum CSVImportService {
    struct ImportResult {
        var sessions: [WorkoutSession]
        var errors: [String]
    }

    static func parse(_ csv: String) -> ImportResult {
        guard SubscriptionTier.current == .premium else {
            return ImportResult(sessions: [], errors: ["CSV import is a Premium feature"])
        }
        let rows = csv.components(separatedBy: .newlines).filter { !$0.isEmpty }
        guard rows.count > 1 else {
            return ImportResult(sessions: [], errors: ["Empty file"])
        }
        var sessions: [WorkoutSession] = []
        for row in rows.dropFirst() {
            let cols = row.components(separatedBy: ",")
            if let session = parseRow(cols) { sessions.append(session) }
        }
        return ImportResult(sessions: sessions, errors: [])
    }

    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    private static func parseRow(_ cols: [String]) -> WorkoutSession? {
        guard cols.count >= 3,
              let date = formatter.date(from: cols[0].trimmingCharacters(in: .whitespaces))
        else { return nil }
        let name   = cols[1].trimmingCharacters(in: .whitespaces)
        let weight = Double(cols[2]) ?? 0
        let reps   = Int(cols.count > 3 ? cols[3] : "0") ?? 0
        let exercise = Exercise(name: name, category: .compound)
        var set = WorkoutSet(); set.exerciseName = name; set.weight = weight; set.reps = reps
        let entry = WorkoutEntry(exercise: exercise, sets: [set])
        return WorkoutSession(name: "Imported", entries: [entry], startDate: date, endDate: date)
    }
}
