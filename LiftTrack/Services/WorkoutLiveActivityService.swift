// WorkoutLiveActivityService.swift — main app target only
import ActivityKit
import Foundation

@MainActor
final class WorkoutLiveActivityService {
    static let shared = WorkoutLiveActivityService()

    private var activity: Activity<WorkoutActivityAttributes>?

    // Call this when the user starts a workout
    func start(workoutName: String) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let attrs = WorkoutActivityAttributes(workoutName: workoutName, startDate: Date())
        let initial = WorkoutActivityAttributes.ContentState(
            exerciseName: "Starting…",
            setNumber: 0, totalSets: 0,
            lastWeight: 0, lastReps: 0,
            isResting: false, restSecondsLeft: 0, restTotal: 0,
            elapsedSeconds: 0, completedSets: 0, totalVolume: 0
        )

        do {
            let content = ActivityContent(state: initial, staleDate: nil)
            activity = try Activity.request(
                attributes: attrs,
                content: content,
                pushType: nil
            )
        } catch {
            // Live Activities not available on simulator or older OS — fail silently
            print("LiveActivity start failed: \(error)")
        }
    }

    // Call on every set completion / rest tick / exercise change
    func update(_ state: WorkoutActivityAttributes.ContentState) {
        guard let activity else { return }
        Task {
            await activity.update(ActivityContent(state: state, staleDate: nil))
        }
    }

    // Call when workout is finished or cancelled
    func end(finalState: WorkoutActivityAttributes.ContentState? = nil) {
        guard let activity else { return }
        Task {
            let content = finalState.map { ActivityContent(state: $0, staleDate: nil) }
            await activity.end(content, dismissalPolicy: .after(Date().addingTimeInterval(10)))
            self.activity = nil
        }
    }

    var isActive: Bool { activity != nil }
}
