import SwiftUI

/// Named to avoid clashing with SwiftUI's `ProgressView` loader.
struct ProgressTabView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var selectedExercise: Exercise?
    @State private var showDetail = false

    // Key lifts for the summary cards
    private let keyLifts = ["Bench Press", "Squat", "Deadlift", "Overhead Press", "Barbell Row"]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 18) {
                    // Overall stats
                    overallCard

                    // Key lift cards
                    VStack(spacing: 10) {
                        LTSectionHeader(title: "Key Lifts — Est. 1RM History")
                        ForEach(keyLifts, id: \.self) { name in
                            let history = PRTracker.history(for: name, in: dataStore.workoutSessions)
                            if !history.isEmpty {
                                LiftProgressCard(
                                    exerciseName: name,
                                    history: history,
                                    onTap: {
                                        if let ex = dataStore.exercises.first(where: { $0.name == name }) {
                                            selectedExercise = ex
                                        }
                                    }
                                )
                            }
                        }
                    }

                    // Weekly volume by muscle group
                    weeklyMuscleCard

                    Color.clear.frame(height: 8)
                }
                .padding(.horizontal, LT.pad)
                .padding(.top, 6).padding(.bottom, 24)
            }
            .ltPageBg()
            .navigationTitle("Progress")
            .sheet(item: $selectedExercise) { ex in
                ExerciseDetailView(exercise: ex, dataStore: dataStore)
            }
        }
    }

    // MARK: - Overall card
    private var overallCard: some View {
        VStack(spacing: 14) {
            LTSectionHeader(title: "All Time")
            HStack(spacing: 10) {
                LTStatChip(label: "Sessions",   value: "\(dataStore.workoutSessions.count)")
                LTStatChip(label: "Total kg",   value: formatVol(dataStore.totalVolumeAllTime))
                LTStatChip(label: "Best streak",value: "\(dataStore.currentStreak)d")
            }

            // Session frequency — last 12 weeks as sparkline dots
            if dataStore.workoutSessions.count > 1 {
                SessionFrequencyBar(sessions: dataStore.workoutSessions)
                    .frame(height: 36)
            }
        }
        .ltCard()
    }

    // MARK: - Weekly muscle volume
    private var weeklyMuscleCard: some View {
        let volumes = weeklyMuscleVolumes()
        guard !volumes.isEmpty else { return AnyView(EmptyView()) }

        return AnyView(
            VStack(alignment: .leading, spacing: 12) {
                LTSectionHeader(title: "Volume This Week — by Muscle")
                ForEach(volumes, id: \.muscle) { entry in
                    HStack(spacing: 10) {
                        Text(entry.muscle)
                            .font(.system(size: 13, weight: .medium))
                            .frame(width: 90, alignment: .leading)
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.primary.opacity(0.07))
                                Capsule().fill(Color.accent.opacity(0.7))
                                    .frame(width: geo.size.width * entry.fraction)
                            }
                        }
                        .frame(height: 8)
                        Text("\(Int(entry.volume)) kg")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color.accent)
                            .frame(width: 60, alignment: .trailing)
                    }
                }
            }
            .ltCard()
        )
    }

    private struct MuscleVolume { let muscle: String; let volume: Double; let fraction: Double }
    private func weeklyMuscleVolumes() -> [MuscleVolume] {
        let startOfWeek = Calendar.current.date(from: Calendar.current.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date()))!
        let recent = dataStore.workoutSessions.filter { $0.startDate >= startOfWeek }
        guard !recent.isEmpty else { return [] }

        var volumes: [String: Double] = [:]
        for session in recent {
            for entry in session.entries {
                let muscle = entry.exercise.primaryMuscle.rawValue.capitalized
                volumes[muscle, default: 0] += entry.totalVolume
            }
        }
        let maxV = volumes.values.max() ?? 1
        return volumes.sorted { $0.value > $1.value }.prefix(6).map {
            MuscleVolume(muscle: $0.key, volume: $0.value, fraction: $0.value / maxV)
        }
    }

    private func formatVol(_ v: Double) -> String {
        let s = WeightFormat.shortVolume(v, unit: dataStore.weightUnit)
        return "\(s)\(dataStore.weightUnit.symbol)"
    }
}

// MARK: - Lift Progress Card
struct LiftProgressCard: View {
    let exerciseName: String
    let history: [PRTracker.PRPoint]
    let onTap: () -> Void

    private var latest: Double { history.last?.estimated1RM ?? 0 }
    private var first:  Double { history.first?.estimated1RM ?? 0 }
    private var delta:  Double { first > 0 ? (latest - first) / first : 0 }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(exerciseName)
                        .font(.system(size: 14, weight: .semibold))
                    HStack(spacing: 6) {
                        Text("\(Int(latest)) kg")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.accent)
                        if abs(delta) > 0.01 {
                            HStack(spacing: 2) {
                                Image(systemName: delta > 0 ? "arrow.up" : "arrow.down")
                                    .font(.system(size: 10, weight: .bold))
                                Text("\(Int(abs(delta * 100)))%")
                                    .font(.system(size: 11, weight: .semibold))
                            }
                            .foregroundStyle(delta > 0 ? Color.lt_green : Color.lt_red)
                        }
                    }
                    Text("est. 1RM · \(history.count) sessions")
                        .font(.caption).foregroundStyle(.secondary)
                }

                Spacer()

                // Mini sparkline
                MiniSparkline(values: history.map(\.estimated1RM))
                    .frame(width: 80, height: 36)
            }
            .ltCard(padding: 14)
        }
        .buttonStyle(LTButtonStyle())
    }
}

// MARK: - Mini Sparkline
struct MiniSparkline: View {
    let values: [Double]
    private var maxV: Double { values.max() ?? 1 }
    private var minV: Double { values.min() ?? 0 }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width; let h = geo.size.height
            let range = max(maxV - minV, 1)
            let pts = values.enumerated().map { i, v -> CGPoint in
                let x = values.count > 1 ? CGFloat(i) / CGFloat(values.count - 1) * w : w / 2
                let y = h - ((CGFloat(v - minV) / CGFloat(range)) * h)
                return CGPoint(x: x, y: y)
            }
            if pts.count > 1 {
                Path { path in
                    path.move(to: pts[0])
                    for p in pts.dropFirst() { path.addLine(to: p) }
                }
                .stroke(Color.accent, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))

                // End dot
                if let last = pts.last {
                    Circle().fill(Color.accent).frame(width: 6, height: 6)
                        .position(x: last.x, y: last.y)
                }
            }
        }
    }
}

// MARK: - Session Frequency Bar
struct SessionFrequencyBar: View {
    let sessions: [WorkoutSession]

    private var weeks: [(String, Int)] {
        let cal = Calendar.current
        var result: [(String, Int)] = []
        for weekOffset in stride(from: -11, through: 0, by: 1) {
            guard let weekStart = cal.date(byAdding: .weekOfYear, value: weekOffset, to: Date()),
                  let weekInterval = cal.dateInterval(of: .weekOfYear, for: weekStart) else { continue }
            let count = sessions.filter { weekInterval.contains($0.startDate) }.count
            let f = DateFormatter(); f.dateFormat = "d/M"
            result.append((f.string(from: weekInterval.start), count))
        }
        return result
    }

    var body: some View {
        let maxCount = weeks.map(\.1).max() ?? 1
        HStack(alignment: .bottom, spacing: 4) {
            ForEach(weeks, id: \.0) { _, count in
                VStack(spacing: 2) {
                    Spacer()
                    RoundedRectangle(cornerRadius: 3)
                        .fill(count > 0 ? Color.accent : Color.primary.opacity(0.08))
                        .frame(height: max(4, CGFloat(count) / CGFloat(max(maxCount, 1)) * 28))
                }
            }
        }
    }
}
