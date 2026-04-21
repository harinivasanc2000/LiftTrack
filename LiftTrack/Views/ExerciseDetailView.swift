import SwiftUI

// MARK: - Exercise Detail View
struct ExerciseDetailView: View {
    let exercise: Exercise
    @ObservedObject var dataStore: DataStore
    @Environment(\.dismiss) var dismiss

    @State private var chartMode: ChartMode = .oneRM

    enum ChartMode: String, CaseIterable {
        case oneRM   = "Est. 1RM"
        case volume  = "Volume"
    }

    private var prHistory: [PRTracker.PRPoint] {
        PRTracker.history(for: exercise.name, in: dataStore.workoutSessions)
    }
    private var volumeHistory: [(date: Date, volume: Double)] {
        PRTracker.volumeHistory(for: exercise.name, in: dataStore.workoutSessions)
    }
    private var best1RM: Double {
        PRTracker.best1RM(for: exercise.name, in: dataStore.workoutSessions)
    }
    private var actualPR: Double { dataStore.maxPR(for: exercise.name) }
    private var stats: StrengthStats? {
        StrengthStandardsService.stats(for: exercise.name, weight: max(actualPR, 0))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 16) {
                    // Stat row
                    if actualPR > 0 {
                        HStack(spacing: 10) {
                            LTStatChip(label: "Actual PR",    value: "\(Int(actualPR)) kg")
                            LTStatChip(label: "Est. 1RM",     value: best1RM > 0 ? "\(Int(best1RM)) kg" : "—")
                            if let s = stats { LTStatChip(label: "Level", value: s.level) }
                        }
                    }

                    // History chart
                    if !prHistory.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                LTSectionHeader(title: "Progress")
                                Spacer()
                                Picker("", selection: $chartMode) {
                                    ForEach(ChartMode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                                }.pickerStyle(.segmented).frame(width: 160)
                            }
                            SimpleBarChart(
                                values: chartMode == .oneRM
                                    ? prHistory.map(\.estimated1RM)
                                    : volumeHistory.map(\.volume),
                                labels: chartMode == .oneRM
                                    ? prHistory.map { shortDate($0.date) }
                                    : volumeHistory.map { shortDate($0.date) }
                            )
                            .frame(height: 120)
                        }
                        .ltCard()
                    }

                    // Muscle heatmap
                    MuscleHeatmapView(primary: exercise.primaryMuscle, secondaryMuscles: exercise.muscleGroups)
                        .frame(height: 200)
                        .ltCard()

                    // Science facts
                    VStack(alignment: .leading, spacing: 10) {
                        LTSectionHeader(title: "Science & Tips")
                        ForEach(Array(exerciseFacts(exercise.name).enumerated()), id: \.offset) { _, fact in
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "brain.head.profile")
                                    .foregroundStyle(Color.accent).font(.system(size: 13))
                                Text(fact).font(.subheadline)
                            }
                        }
                    }
                    .ltCard()

                    // Strength standard
                    if let s = stats {
                        VStack(alignment: .leading, spacing: 10) {
                            LTSectionHeader(title: "Strength Level")
                            HStack(spacing: 10) {
                                LTStatChip(label: "Percentile", value: "Top \(s.percentile)%")
                                LTStatChip(label: "Lifters",    value: "~\(s.liftersReachPercent)%")
                            }
                            Text("~\(s.liftersReachPercent)% of lifters reach this level.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        .ltCard()
                    }
                }
                .padding(LT.pad)
            }
            .ltPageBg()
            .navigationTitle(exercise.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
        }
    }

    private func shortDate(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "d/M"; return f.string(from: d)
    }

    private func exerciseFacts(_ name: String) -> [String] {
        let n = name.lowercased()
        if n.contains("bench") { return ["Pectoralis major is primary mover.","Wider grip = more chest; narrow = more triceps.","Leg drive adds 15-20% force output."] }
        if n.contains("squat") { return ["Quads, glutes & adductors synergise.","Full depth increases glute activation 25%.","Core bracing reduces spinal load 40%."] }
        if n.contains("deadlift") && !n.contains("romanian") { return ["Highest full-body muscle recruitment of any lift.","Conventional = more back; sumo = more legs.","Grip strength is usually the limiting factor."] }
        if n.contains("overhead") || (n.contains("press") && !n.contains("bench")) { return ["Anterior deltoid is primary mover.","Scapular stability is critical to avoid impingement.","Engage lats to keep bar path vertical."] }
        if n.contains("curl") || n.contains("bicep") { return ["Supination increases peak contraction.","90° angle = peak tension point.","Eccentric (lowering) phase builds most size."] }
        return ["Compound movements recruit more muscle fibres.", "Progressive overload is the #1 driver of growth.", "Rest 2-3 minutes between working sets."]
    }
}

// MARK: - Simple Bar Chart
struct SimpleBarChart: View {
    let values: [Double]
    let labels: [String]

    private var maxVal: Double { values.max() ?? 1 }

    var body: some View {
        GeometryReader { geo in
            let count  = values.count
            let gap: CGFloat = 6
            let barW = (geo.size.width - CGFloat(count - 1) * gap) / CGFloat(max(count, 1))

            ZStack(alignment: .bottomLeading) {
                Rectangle()
                    .fill(Color.primary.opacity(0.1))
                    .frame(height: 0.5)
                    .frame(maxWidth: .infinity)

                HStack(alignment: .bottom, spacing: gap) {
                    ForEach(values.indices, id: \.self) { i in
                        let h = maxVal > 0 ? (values[i] / maxVal) * (geo.size.height - 20) : 0
                        VStack(spacing: 2) {
                            Spacer()
                            RoundedRectangle(cornerRadius: 4)
                                .fill(i == values.indices.last ? Color.accent : Color.accent.opacity(0.45))
                                .frame(width: barW, height: max(2, h))
                            if labels.count > i {
                                Text(labels[i])
                                    .font(.system(size: 8))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .frame(width: barW)
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Muscle Heatmap
struct MuscleHeatmapView: View {
    let primary: PrimaryMuscle
    let secondaryMuscles: [String]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                BodyOutline()
                    .stroke(Color.primary.opacity(0.3), lineWidth: 1.5)

                MuscleZone(muscle: primary)
                    .fill(Color.red.opacity(0.6))

                ForEach(secondaryZones, id: \.self) { zone in
                    MuscleZone(muscle: zone)
                        .fill(Color.yellow.opacity(0.4))
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private var secondaryZones: [PrimaryMuscle] {
        secondaryMuscles.compactMap { muscleName in
            let lower = muscleName.lowercased()
            if lower.contains("chest") { return .chest }
            if lower.contains("back") || lower.contains("rhomboid") || lower.contains("lat") { return .back }
            if lower.contains("quad") || lower.contains("hamstring") || lower.contains("calf") { return .legs }
            if lower.contains("shoulder") || lower.contains("delt") { return .shoulders }
            if lower.contains("bicep") || lower.contains("tricep") { return .arms }
            return nil
        }
    }
}

struct BodyOutline: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width * 0.4
        let h = rect.height * 0.7
        let startX = rect.midX - w/2
        let startY = rect.midY - h/2

        path.addEllipse(in: CGRect(x: rect.midX - w*0.3, y: startY - h*0.15, width: w*0.6, height: h*0.2))
        path.addRoundedRect(in: CGRect(x: startX, y: startY, width: w, height: h), cornerSize: CGSize(width: 20, height: 20))
        path.addRoundedRect(in: CGRect(x: startX - w*0.3, y: startY, width: w*0.25, height: h*0.6), cornerSize: CGSize(width: 10, height: 10))
        path.addRoundedRect(in: CGRect(x: startX + w*1.05, y: startY, width: w*0.25, height: h*0.6), cornerSize: CGSize(width: 10, height: 10))
        path.addRoundedRect(in: CGRect(x: startX + w*0.15, y: startY + h, width: w*0.3, height: h*0.5), cornerSize: CGSize(width: 10, height: 10))
        path.addRoundedRect(in: CGRect(x: startX + w*0.55, y: startY + h, width: w*0.3, height: h*0.5), cornerSize: CGSize(width: 10, height: 10))
        return path
    }
}

struct MuscleZone: Shape {
    let muscle: PrimaryMuscle
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width * 0.4
        let h = rect.height * 0.7
        let startX = rect.midX - w/2
        let startY = rect.midY - h/2

        switch muscle {
        case .chest:
            path.addRect(CGRect(x: startX, y: startY + h*0.1, width: w, height: h*0.3))
        case .back:
            path.addRect(CGRect(x: startX, y: startY + h*0.1, width: w, height: h*0.4))
        case .shoulders:
            path.addRect(CGRect(x: startX - w*0.15, y: startY, width: w*0.3, height: h*0.15))
            path.addRect(CGRect(x: startX + w*0.85, y: startY, width: w*0.3, height: h*0.15))
        case .arms:
            path.addRect(CGRect(x: startX - w*0.3, y: startY + h*0.2, width: w*0.25, height: h*0.4))
            path.addRect(CGRect(x: startX + w*1.05, y: startY + h*0.2, width: w*0.25, height: h*0.4))
        case .legs:
            path.addRect(CGRect(x: startX + w*0.15, y: startY + h*0.8, width: w*0.3, height: h*0.5))
            path.addRect(CGRect(x: startX + w*0.55, y: startY + h*0.8, width: w*0.3, height: h*0.5))
        default:
            break
        }
        return path
    }
}
