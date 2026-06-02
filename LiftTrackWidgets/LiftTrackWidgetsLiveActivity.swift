import ActivityKit
import WidgetKit
import SwiftUI

struct LiftTrackWidgetsLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            let s = context.state
            VStack(alignment: .leading, spacing: 6) {
                Text(context.attributes.workoutName)
                    .font(.headline)
                Text(s.exerciseName)
                    .font(.subheadline)
                HStack {
                    if s.isResting {
                        Label("\(s.restSecondsLeft)s rest", systemImage: "timer")
                    } else {
                        Text("Set \(s.setNumber)/\(max(s.totalSets, 1))")
                        Text("\(Int(s.lastWeight)) kg × \(s.lastReps)")
                    }
                    Spacer()
                    Text(formatElapsed(s.elapsedSeconds))
                        .font(.caption.monospacedDigit())
                }
                .font(.caption)
            }
            .padding()
            .activityBackgroundTint(Color.orange.opacity(0.15))
        } dynamicIsland: { context in
            let s = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(context.attributes.workoutName)
                        .font(.caption.bold())
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(formatElapsed(s.elapsedSeconds))
                        .font(.caption.monospacedDigit())
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(s.isResting ? "Rest \(s.restSecondsLeft)s" : "\(s.exerciseName) · \(Int(s.lastWeight))×\(s.lastReps)")
                        .font(.caption)
                }
            } compactLeading: {
                Image(systemName: s.isResting ? "timer" : "dumbbell.fill")
            } compactTrailing: {
                Text(s.isResting ? "\(s.restSecondsLeft)s" : "\(s.setNumber)")
                    .font(.caption.bold().monospacedDigit())
            } minimal: {
                Image(systemName: "dumbbell.fill")
            }
        }
    }

    private func formatElapsed(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return m > 0 ? "\(m):\(String(format: "%02d", s))" : "\(s)s"
    }
}
