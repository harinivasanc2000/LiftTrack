import Foundation
import Combine
import AudioToolbox

/// Single lightweight ticker for workout elapsed + rest countdown (iPhone 11 friendly).
@MainActor
final class WorkoutTimerService: ObservableObject {
    @Published private(set) var elapsedSeconds = 0
    @Published private(set) var restRemaining = 0
    @Published private(set) var restTotal = 0
    @Published private(set) var isResting = false

    var onRestFinished: (() -> Void)?
    var onTick: ((Int) -> Void)?

    private var tickTask: Task<Void, Never>?

    func restore(elapsed: Int, restRemaining: Int, restTotal: Int) {
        elapsedSeconds = max(0, elapsed)
        self.restRemaining = max(0, restRemaining)
        self.restTotal = max(0, restTotal)
        isResting = self.restRemaining > 0
        ensureTicking()
    }

    func startWorkout(elapsed: Int = 0) {
        elapsedSeconds = max(0, elapsed)
        ensureTicking()
    }

    func startRest(seconds: Int) {
        let s = max(1, seconds)
        restTotal = s
        restRemaining = s
        isResting = true
        ensureTicking()
    }

    func skipRest() {
        restRemaining = 0
        restTotal = 0
        isResting = false
    }

    func stopAll() {
        tickTask?.cancel()
        tickTask = nil
        isResting = false
        restRemaining = 0
        restTotal = 0
    }

    func reset() {
        stopAll()
        elapsedSeconds = 0
    }

    private func ensureTicking() {
        guard tickTask == nil else { return }
        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, let self else { return }
                self.tick()
            }
        }
    }

    private func tick() {
        elapsedSeconds += 1
        onTick?(elapsedSeconds)

        guard isResting, restRemaining > 0 else { return }
        restRemaining -= 1
        if restRemaining <= 0 {
            isResting = false
            restTotal = 0
            onRestFinished?()
        }
    }

    static func formatElapsed(_ s: Int) -> String {
        let h = s / 3600
        let m = (s % 3600) / 60
        let sec = s % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec) : String(format: "%d:%02d", m, sec)
    }

    static func formatRest(_ s: Int) -> String {
        s >= 60 ? "\(s / 60):\(String(format: "%02d", s % 60))" : "\(s)s"
    }
}
