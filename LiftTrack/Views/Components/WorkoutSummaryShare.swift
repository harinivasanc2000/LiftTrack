import SwiftUI

/// Plain-text summary — free export for sharing to Notes/Messages.
enum WorkoutSummaryShare {
    static func text(for session: WorkoutSession, elapsedSeconds: Int, unit: WeightUnit) -> String {
        var lines: [String] = []
        lines.append("LiftTrack — \(session.name)")
        lines.append("Date: \(session.startDate.formatted(date: .abbreviated, time: .shortened))")
        lines.append("Duration: \(WorkoutTimerService.formatElapsed(elapsedSeconds))")
        lines.append("Volume: \(WeightFormat.volume(session.totalVolume, unit: unit))")
        lines.append("")
        for entry in session.entries.sorted(by: { $0.order < $1.order }) {
            let done = entry.sets.filter { $0.isDone }
            guard !done.isEmpty else { continue }
            lines.append(entry.exercise.name)
            for (i, set) in done.enumerated() {
                let w = unit.displayWeight(set.weight)
                lines.append("  \(i + 1). \(set.type.rawValue) — \(w) \(unit.symbol) × \(set.reps)")
            }
        }
        if !session.notes.isEmpty {
            lines.append("")
            lines.append("Notes: \(session.notes)")
        }
        return lines.joined(separator: "\n")
    }
}
