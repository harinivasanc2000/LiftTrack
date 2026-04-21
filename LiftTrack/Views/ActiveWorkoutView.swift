import SwiftUI
import AudioToolbox

// MARK: - ActiveWorkoutView (Idle / Start)
struct ActiveWorkoutView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var isActive      = false
    @State private var activeSession: WorkoutSession?

    var body: some View {
        NavigationStack {
            ZStack {
                Color.pageBg.ignoresSafeArea()
                if isActive, let session = activeSession {
                    LiveWorkoutView(
                        session: Binding(get: { session }, set: { activeSession = $0 }),
                        onFinish: {
                            if let s = activeSession { dataStore.addSession(s) }
                            activeSession = nil; isActive = false
                        }
                    )
                    .transition(.opacity)
                } else {
                    idleView
                }
            }
            .navigationBarHidden(true)
        }
    }

    private var idleView: some View {
        VStack(spacing: 0) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.accent.opacity(0.1))
                    .frame(width: 100, height: 100)
                Image(systemName: "dumbbell.fill")
                    .font(.system(size: 38, weight: .medium))
                    .foregroundStyle(Color.accent)
            }
            .padding(.bottom, 20)

            Text("Ready to lift?")
                .font(.system(size: 26, weight: .bold))
                .padding(.bottom, 6)
            Text("Start a new session or pick from your active plan.")
                .font(.subheadline).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            Spacer()

            VStack(spacing: 12) {
                LTPrimaryButton(title: "Start Empty Workout", icon: "plus") {
                    beginNew()
                }

                if let plan = dataStore.workoutPlans.first(where: \.isActive) {
                    Button(action: { beginFromPlan(plan) }) {
                        HStack {
                            Image(systemName: "calendar.badge.clock")
                                .foregroundStyle(Color.accent)
                            Text(plan.name)
                                .font(.system(size: 15, weight: .medium))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.cardBg)
                        .clipShape(RoundedRectangle(cornerRadius: LT.r))
                        .overlay(
                            RoundedRectangle(cornerRadius: LT.r)
                                .stroke(Color.accent.opacity(0.3), lineWidth: 0.5)
                        )
                    }
                    .buttonStyle(LTButtonStyle())
                }
            }
            .padding(.horizontal, LT.pad)
            .padding(.bottom, 32)
        }
    }

    private func beginNew() {
        activeSession = WorkoutSession(name: "Workout \(dataStore.workoutSessions.count + 1)")
        isActive = true
    }

    private func beginFromPlan(_ plan: WorkoutPlan) {
        let today = Calendar.current.component(.weekday, from: Date()) - 1
        guard let day = plan.schedule.first(where: { $0.dayOfWeek == today }) else { beginNew(); return }
        let entries = day.workoutTemplate.plannedExercises.enumerated().map { i, pe in
            WorkoutEntry(exercise: pe.exercise, sets: [], restTimes: pe.restTimes, order: i)
        }
        activeSession = WorkoutSession(name: day.workoutTemplate.name, entries: entries)
        isActive = true
    }
}

// MARK: - LiveWorkoutView (Scrolling All Exercises)
struct LiveWorkoutView: View {
    @EnvironmentObject var dataStore: DataStore
    @Binding var session: WorkoutSession
    let onFinish: () -> Void

    @State private var showFinish        = false
    @State private var showAddExercise   = false
    @State private var elapsedSeconds    = 0
    @State private var clockTimer: Timer?

    // Rest timer state
    @State private var restRemaining = 0
    @State private var restTotal     = 0
    @State private var showRestBar   = false
    @State private var restTimer: Timer?

    // Smart features
    @State private var smartRestEnabled = true
    @State private var selectedExerciseForDetail: Exercise?

    // Insights
    private var previousSessionVolume: Double {
        dataStore.workoutSessions.dropFirst().first?.totalVolume ?? 0
    }
    private var volumeTrend: Double {
        guard previousSessionVolume > 0 else { return 0 }
        return (session.totalVolume - previousSessionVolume) / previousSessionVolume
    }
    private var fatigueWarning: Bool {
        session.fatigueScore > 0.4
    }

    var body: some View {
        VStack(spacing: 0) {
            workoutHeader

            // Insights Bar
            insightsBar

            // Rest timer bar
            if showRestBar {
                RestTimerBar(remaining: restRemaining, total: restTotal, onSkip: stopRest)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }

            ScrollView {
                LazyVStack(spacing: 16) {
                    ForEach($session.entries.sorted { $0.wrappedValue.order < $1.wrappedValue.order }) { $entry in
                        ExerciseSectionView(
                            entry: $entry,
                            onSetComplete: { set in startRest(for: set, restTimes: adjustedRestTimes(for: entry)) },
                            onExerciseTap: { selectedExerciseForDetail = entry.exercise },
                            smartRestEnabled: smartRestEnabled
                        )
                    }

                    Button(action: { showAddExercise = true }) {
                        HStack(spacing: 8) {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 18))
                            Text("Add Exercise")
                                .font(.system(size: 16, weight: .medium))
                        }
                        .foregroundStyle(Color.accent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.accent.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: LT.r2))
                    }
                    .buttonStyle(LTButtonStyle())
                    .padding(.top, 4)
                }
                .padding(LT.pad)
            }
        }
        .background(Color.pageBg.ignoresSafeArea())
        .onAppear   { startClock() }
        .onDisappear { stopClock(); stopRest() }
        .sheet(isPresented: $showFinish) {
            FinishWorkoutSheet(session: $session, elapsedSeconds: elapsedSeconds, onComplete: onFinish)
                .environmentObject(dataStore)
        }
        .sheet(isPresented: $showAddExercise) {
            AddExerciseSheet(session: $session).environmentObject(dataStore)
        }
        .sheet(item: $selectedExerciseForDetail) { exercise in
            ExerciseDetailView(exercise: exercise, dataStore: dataStore)
        }
    }

    // MARK: - Header with Smart Rest Toggle
    private var workoutHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(session.name)
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(1)
                Text(formatElapsed(elapsedSeconds))
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(Color.accent)
            }
            Spacer()

            // Smart Rest Toggle
            Button(action: { smartRestEnabled.toggle() }) {
                HStack(spacing: 4) {
                    Image(systemName: "brain.head.profile")
                    Text("Smart")
                        .font(.system(size: 11, weight: .medium))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(smartRestEnabled ? Color.accent.opacity(0.2) : Color.primary.opacity(0.08))
                .foregroundStyle(smartRestEnabled ? Color.accent : .secondary)
                .clipShape(Capsule())
            }
            .buttonStyle(LTButtonStyle())

            let totalSets = session.entries.reduce(0) { $0 + $1.sets.filter(\.isDone).count }
            LTBadge(text: "\(totalSets) sets done")

            Button("Finish") {
                session.endDate = Date()
                showFinish = true
            }
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(Color.accent)
            .padding(.leading, 8)
        }
        .padding(.horizontal, LT.pad)
        .padding(.vertical, 12)
        .background(Color.cardBg)
        .overlay(alignment: .bottom) { LTDivider() }
    }

    // Insights Bar
    private var insightsBar: some View {
        HStack(spacing: 16) {
            if volumeTrend != 0 {
                HStack(spacing: 4) {
                    Image(systemName: volumeTrend > 0 ? "arrow.up" : "arrow.down")
                        .font(.system(size: 10, weight: .bold))
                    Text("\(abs(Int(volumeTrend * 100)))% vs last")
                        .font(.system(size: 11))
                }
                .foregroundStyle(volumeTrend > 0 ? Color.lt_green : Color.lt_red)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.primary.opacity(0.05))
                .clipShape(Capsule())
            }
            if fatigueWarning {
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 10))
                    Text("High fatigue")
                        .font(.system(size: 11))
                }
                .foregroundStyle(Color.lt_amber)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.lt_amber.opacity(0.1))
                .clipShape(Capsule())
            }
            Spacer()
        }
        .padding(.horizontal, LT.pad)
        .padding(.vertical, 8)
        .background(Color.cardBg.opacity(0.8))
    }

    // Adjusted rest times with smart logic
    private func adjustedRestTimes(for entry: WorkoutEntry) -> RestTimes {
        guard smartRestEnabled else { return entry.restTimes }
        return SmartRestService.adjustedRestTimes(
            base: entry.restTimes,
            exerciseName: entry.exercise.name,
            recentPerformance: entry.sets.suffix(3).compactMap { $0.isDone ? $0.reps : nil },
            dataStore: dataStore
        )
    }

    // Rest timer start
    private func startRest(for set: WorkoutSet, restTimes: RestTimes) {
        let seconds = restTimes.restForSet(set)
        restRemaining = seconds
        restTotal = seconds
        withAnimation(.easeOut(duration: 0.2)) { showRestBar = true }
        restTimer?.invalidate()
        restTimer = Timer(timeInterval: 1, repeats: true) { _ in
            if restRemaining > 1 {
                restRemaining -= 1
            } else {
                stopRest()
                AudioServicesPlaySystemSound(1003)
            }
        }
        RunLoop.main.add(restTimer!, forMode: .common)
    }

    private func stopRest() {
        restTimer?.invalidate()
        restTimer = nil
        withAnimation(.easeOut(duration: 0.15)) { showRestBar = false }
        restRemaining = 0
        restTotal = 0
    }

    // Clock
    private func startClock() {
        clockTimer = Timer(timeInterval: 1, repeats: true) { _ in elapsedSeconds += 1 }
        RunLoop.main.add(clockTimer!, forMode: .common)
    }
    private func stopClock() {
        clockTimer?.invalidate()
        clockTimer = nil
    }

    private func formatElapsed(_ s: Int) -> String {
        let h = s / 3600
        let m = (s % 3600) / 60
        let sec = s % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, sec) }
        return String(format: "%d:%02d", m, sec)
    }
}

// MARK: - Exercise Section
struct ExerciseSectionView: View {
    @Binding var entry: WorkoutEntry
    let onSetComplete: (WorkoutSet) -> Void
    let onExerciseTap: () -> Void
    let smartRestEnabled: Bool

    private var muscleIcon: String {
        entry.exercise.primaryMuscle.iconName
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Header tappable
            Button(action: onExerciseTap) {
                HStack(spacing: 10) {
                    Image(systemName: muscleIcon)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(Color.accent)
                        .frame(width: 28)

                    Text(entry.exercise.name)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.primary)

                    Spacer()

                    Text("\(entry.sets.count) sets")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.secondary)

                    Image(systemName: "info.circle")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.accent.opacity(0.7))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.cardBg.opacity(0.6))
                .clipShape(RoundedRectangle(cornerRadius: LT.r2))
            }
            .buttonStyle(LTButtonStyle())

            // Sets
            VStack(spacing: 8) {
                ForEach($entry.sets) { $set in
                    LiveSetRow(
                        workoutSet: $set,
                        index: (entry.sets.firstIndex(where: { $0.id == set.id }) ?? 0) + 1,
                        exerciseName: entry.exercise.name,
                        onComplete: { onSetComplete(set) }
                    )
                }

                Button(action: addSet) {
                    HStack(spacing: 6) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 14))
                        Text("Add Set")
                            .font(.system(size: 14, weight: .medium))
                    }
                    .foregroundStyle(Color.accent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.accent.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: LT.r2))
                }
                .buttonStyle(LTButtonStyle())
            }
        }
        .padding(12)
        .background(Color.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: LT.r))
    }

    private func addSet() {
        let last = entry.sets.last
        var newSet = WorkoutSet()
        newSet.exerciseName = entry.exercise.name
        newSet.weight = last?.weight ?? 0
        newSet.reps   = last?.reps ?? 10
        newSet.type   = last?.type ?? .working
        entry.sets.append(newSet)
    }
}

// MARK: - LiveSetRow with Weight Suggestion
struct LiveSetRow: View {
    @Binding var workoutSet: WorkoutSet
    let index: Int
    let exerciseName: String
    let onComplete: () -> Void
    @EnvironmentObject var dataStore: DataStore

    @State private var showWeightSuggestion = false

    private var rowBg: Color {
        workoutSet.isDone ? Color.lt_green.opacity(0.08) : Color.cardBg
    }
    private var accentColor: Color {
        switch workoutSet.type {
        case .warmup:  return .lt_amber
        case .working: return .accent
        case .failure: return .lt_red
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            AccentBar(color: accentColor)

            Text("\(index)")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(accentColor)
                .frame(width: 18)

            Menu {
                ForEach(SetType.allCases) { t in
                    Button(t.rawValue) { workoutSet.type = t }
                }
            } label: {
                Text(workoutSet.type.rawValue)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(accentColor)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(accentColor.opacity(0.1))
                    .clipShape(Capsule())
            }

            Spacer()

            HStack(spacing: 3) {
                TextField("0", value: $workoutSet.weight, format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .frame(width: 52)
                Text("kg")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            // Weight suggestion button
            Button(action: { showWeightSuggestion = true }) {
                Image(systemName: "lightbulb.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.lt_amber)
            }
            .buttonStyle(LTButtonStyle())
            .popover(isPresented: $showWeightSuggestion, arrowEdge: .top) {
                WeightSuggestionPopover(exerciseName: exerciseName, currentWeight: workoutSet.weight) { suggested in
                    workoutSet.weight = suggested
                    showWeightSuggestion = false
                }
                .presentationCompactAdaptation(.popover)
            }

            HStack(spacing: 3) {
                TextField("0", value: $workoutSet.reps, format: .number)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .frame(width: 36)
                Text("reps")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Button(action: {
                guard !workoutSet.isDone else { return }
                workoutSet.isDone = true
                onComplete()
            }) {
                ZStack {
                    Circle()
                        .fill(workoutSet.isDone ? Color.lt_green : Color.primary.opacity(0.08))
                        .frame(width: 36, height: 36)
                    Image(systemName: workoutSet.isDone ? "checkmark" : "circle")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(workoutSet.isDone ? .white : .secondary)
                }
            }
            .buttonStyle(LTButtonStyle())
            .disabled(workoutSet.isDone)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(rowBg)
        .clipShape(RoundedRectangle(cornerRadius: LT.r2))
    }
}

// MARK: - Weight Suggestion Popover
struct WeightSuggestionPopover: View {
    let exerciseName: String
    let currentWeight: Double
    let onSelect: (Double) -> Void
    @EnvironmentObject var dataStore: DataStore

    private var suggestion: Double {
        WeightSuggestionService.suggestedWeight(
            for: exerciseName,
            currentWeight: currentWeight,
            dataStore: dataStore
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Suggested Weight")
                .font(.headline)
            HStack {
                Text("Based on your previous sessions")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            HStack {
                Text("\(Int(suggestion)) kg")
                    .font(.title2.bold())
                Spacer()
                Button("Apply") {
                    onSelect(suggestion)
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .frame(width: 260)
    }
}

// MARK: - Rest Timer Bar
struct RestTimerBar: View {
    let remaining: Int
    let total: Int
    let onSkip: () -> Void

    private var progress: Double { total > 0 ? Double(remaining) / Double(total) : 0 }

    private var barColor: Color {
        if progress > 0.6 { return .lt_green }
        if progress > 0.3 { return .lt_amber }
        return .lt_red
    }

    var body: some View {
        HStack(spacing: 12) {
            Text(formatTime(remaining))
                .font(.system(size: 15, weight: .semibold, design: .monospaced))
                .foregroundStyle(.primary)
                .frame(width: 48)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.1))
                    Capsule().fill(barColor)
                        .frame(width: geo.size.width * progress)
                        .animation(.linear(duration: 1), value: progress)
                }
            }
            .frame(height: 6)

            Button("Skip", action: onSkip)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, LT.pad)
        .padding(.vertical, 10)
        .background(Color.cardBg)
        .overlay(alignment: .bottom) { LTDivider() }
    }

    private func formatTime(_ s: Int) -> String {
        s >= 60 ? "\(s/60):\(String(format:"%02d", s % 60))" : "\(s)s"
    }
}

// MARK: - Finish Workout Sheet
struct FinishWorkoutSheet: View {
    @EnvironmentObject var dataStore: DataStore
    @Binding var session: WorkoutSession
    let elapsedSeconds: Int
    let onComplete: () -> Void
    @Environment(\.dismiss) var dismiss

    @State private var mood: WorkoutMood? = nil
    @State private var energy = 3

    private let setsLogged: Int
    private let volume: Double

    init(session: Binding<WorkoutSession>, elapsedSeconds: Int, onComplete: @escaping () -> Void) {
        self._session = session
        self.elapsedSeconds = elapsedSeconds
        self.onComplete = onComplete
        self.setsLogged = session.wrappedValue.entries.reduce(0) { $0 + $1.sets.count }
        self.volume = session.wrappedValue.totalVolume
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 10) {
                        LTStatChip(label: "Volume", value: "\(Int(volume)) kg")
                        LTStatChip(label: "Sets", value: "\(setsLogged)")
                        LTStatChip(label: "Time", value: formatMins(elapsedSeconds))
                    }
                    .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
                    .listRowBackground(Color.clear)
                }

                Section("How did it feel?") {
                    HStack(spacing: 0) {
                        ForEach(WorkoutMood.allCases) { m in
                            Button(action: { mood = m }) {
                                VStack(spacing: 4) {
                                    Text(m.emoji).font(.title2)
                                    Text(m.rawValue)
                                        .font(.system(size: 9, weight: .medium))
                                        .foregroundStyle(mood == m ? Color.accent : .secondary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(mood == m ? Color.accent.opacity(0.1) : Color.clear)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Section("Energy level") {
                    VStack(spacing: 6) {
                        HStack {
                            Text("⚡️").font(.caption)
                            Slider(value: Binding(get: { Double(energy) }, set: { energy = Int($0) }),
                                   in: 1...5, step: 1)
                            Text("🔥").font(.caption)
                        }
                        Text("\(energy) / 5")
                            .font(.system(size: 12)).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section("Notes") {
                    TextField("Optional notes…", text: $session.notes, axis: .vertical)
                        .lineLimit(3...5)
                }
            }
            .navigationTitle("Finish Workout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        session.mood = mood
                        session.energyLevel = energy
                        onComplete()
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold))
                }
            }
        }
    }

    private func formatMins(_ s: Int) -> String {
        s >= 3600 ? "\(s/3600)h\((s%3600)/60)m" : "\((s%3600)/60)m"
    }
}

// MARK: - Add Exercise Sheet
struct AddExerciseSheet: View {
    @EnvironmentObject var dataStore: DataStore
    @Binding var session: WorkoutSession
    @Environment(\.dismiss) var dismiss
    @State private var search = ""

    private var filtered: [Exercise] {
        search.isEmpty ? dataStore.exercises
        : dataStore.exercises.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        NavigationStack {
            List(filtered) { exercise in
                Button {
                    session.entries.append(
                        WorkoutEntry(exercise: exercise, restTimes: .default,
                                     order: session.entries.count))
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(exercise.name).font(.system(size: 15, weight: .medium))
                            Text(exercise.category.rawValue)
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "plus.circle")
                            .foregroundStyle(Color.accent)
                    }
                }
                .buttonStyle(.plain)
            }
            .searchable(text: $search, prompt: "Search exercises")
            .navigationTitle("Add Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
    }
}
