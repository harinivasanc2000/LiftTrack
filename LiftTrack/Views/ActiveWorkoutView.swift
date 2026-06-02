import SwiftUI
import AudioToolbox

// MARK: - Root idle view
struct ActiveWorkoutView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var isActive      = false
    @State private var activeSession: WorkoutSession?
    @State private var restoredDraft: WorkoutDraft?

    private var hPad: CGFloat { LT.pad(compact: dataStore.compactUI) }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.pageBg.ignoresSafeArea()
                if isActive, let session = activeSession {
                    LiveWorkoutView(
                        session: Binding(get: { session }, set: { activeSession = $0 }),
                        restoredDraft: restoredDraft,
                        onFinish: {
                            if let s = activeSession { dataStore.addSession(s) }
                            dataStore.clearWorkoutDraft()
                            WorkoutLiveActivityService.shared.end()
                            activeSession = nil
                            restoredDraft = nil
                            isActive = false
                        }
                    )
                    .transition(.opacity)
                } else {
                    idleView
                }
            }
            .navigationBarHidden(true)
            .onAppear { resumePendingWorkoutIfNeeded() }
            .onChange(of: dataStore.activeWorkout) { _, session in
                if let session { resumePendingWorkout(session) }
            }
        }
    }

    private func resumePendingWorkoutIfNeeded() {
        if let session = dataStore.activeWorkout { resumePendingWorkout(session) }
    }

    private func resumePendingWorkout(_ session: WorkoutSession) {
        activeSession = session
        isActive = true
        WorkoutLiveActivityService.shared.start(workoutName: session.name)
        dataStore.activeWorkout = nil
    }

    private var idleView: some View {
        VStack(spacing: 0) {
            Spacer()
            ZStack {
                Circle().fill(Color.accent.opacity(0.1)).frame(width: 100, height: 100)
                Image(systemName: "dumbbell.fill")
                    .font(.system(size: 38, weight: .medium)).foregroundStyle(Color.accent)
            }
            .padding(.bottom, 20)

            Text("Ready to lift?").font(.system(size: 26, weight: .bold)).padding(.bottom, 6)
            Text("Start a new session or pick from your active plan.")
                .font(.subheadline).foregroundStyle(.secondary)
                .multilineTextAlignment(.center).padding(.horizontal, 40)
            Spacer()

            VStack(spacing: 12) {
                if let draft = dataStore.workoutDraft {
                    resumeDraftCard(draft)
                }

                LTPrimaryButton(title: "Start Empty Workout", icon: "plus") { beginNew() }

                if dataStore.workoutSessions.first != nil {
                    Button(action: beginRepeatLast) {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.counterclockwise")
                                .foregroundStyle(Color.accent)
                            Text("Repeat Last Workout")
                                .font(.system(size: 15, weight: .medium))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.cardBg)
                        .clipShape(RoundedRectangle(cornerRadius: LT.r))
                    }
                    .buttonStyle(LTButtonStyle())
                }

                if let plan = dataStore.workoutPlans.first(where: \.isActive) {
                    Button(action: { beginFromPlan(plan) }) {
                        HStack {
                            Image(systemName: "calendar.badge.clock").foregroundStyle(Color.accent)
                            Text(plan.name).font(.system(size: 15, weight: .medium))
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Color.cardBg).clipShape(RoundedRectangle(cornerRadius: LT.r))
                        .overlay(RoundedRectangle(cornerRadius: LT.r)
                            .stroke(Color.accent.opacity(0.3), lineWidth: 0.5))
                    }.buttonStyle(LTButtonStyle())
                }
            }
            .padding(.horizontal, hPad).padding(.bottom, 32)
        }
    }

    private func resumeDraftCard(_ draft: WorkoutDraft) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "clock.arrow.circlepath")
                    .foregroundStyle(Color.lt_amber)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Resume in progress")
                        .font(.system(size: 13, weight: .semibold))
                    Text("\(draft.session.name) · \(WorkoutTimerService.formatElapsed(draft.elapsedSeconds))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            HStack(spacing: 10) {
                Button("Resume") { resumeDraft(draft) }
                    .font(.system(size: 14, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.accent)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: LT.r3))
                Button("Discard") { dataStore.clearWorkoutDraft() }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(Color.lt_amber.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: LT.r))
    }

    private func beginNew() {
        dataStore.clearWorkoutDraft()
        let name = "Workout \(dataStore.workoutSessions.count + 1)"
        activeSession = WorkoutSession(name: name)
        restoredDraft = nil
        WorkoutLiveActivityService.shared.start(workoutName: name)
        isActive = true
    }

    private func beginRepeatLast() {
        guard let template = dataStore.repeatLastWorkoutTemplate() else { return }
        dataStore.clearWorkoutDraft()
        activeSession = template
        restoredDraft = nil
        WorkoutLiveActivityService.shared.start(workoutName: template.name)
        isActive = true
    }

    private func resumeDraft(_ draft: WorkoutDraft) {
        activeSession = draft.session
        restoredDraft = draft
        WorkoutLiveActivityService.shared.start(workoutName: draft.session.name)
        isActive = true
    }

    private func beginFromPlan(_ plan: WorkoutPlan) {
        let today = Calendar.current.component(.weekday, from: Date()) - 1
        guard let day = plan.schedule.first(where: { $0.dayOfWeek == today }) else { beginNew(); return }
        let entries = day.workoutTemplate.plannedExercises.enumerated().map { i, pe in
            var entry = WorkoutEntry(exercise: pe.exercise, sets: [], restTimes: pe.restTimes, order: i)
            var set = WorkoutSet()
            set.fillSuggestions(from: pe.exercise.name, dataStore: dataStore, after: nil)
            entry.sets = [set]
            return entry
        }
        let name = day.workoutTemplate.name
        dataStore.clearWorkoutDraft()
        activeSession = WorkoutSession(name: name, entries: entries)
        restoredDraft = nil
        WorkoutLiveActivityService.shared.start(workoutName: name)
        isActive = true
    }
}

// MARK: - Live Workout
struct LiveWorkoutView: View {
    @EnvironmentObject var dataStore: DataStore
    @Binding var session: WorkoutSession
    var restoredDraft: WorkoutDraft?
    let onFinish: () -> Void

    @StateObject private var timer = WorkoutTimerService()

    @State private var showFinish       = false
    @State private var showAddExercise  = false
    @State private var showPlates       = false
    @State private var showRestModal    = false

    @State private var smartRestEnabled = SubscriptionTier.current.hasMLRecommendations

    private var animationsEnabled: Bool { !dataStore.reduceAnimations }
    private var hPad: CGFloat { LT.pad(compact: dataStore.compactUI) }

    @State private var lastCompletedSet: WorkoutSet?
    @State private var lastCompletedEntry: String = ""
    @State private var draftSaveTask: Task<Void, Never>?

    var body: some View {
        VStack(spacing: 0) {
            workoutHeader
            restTimerBar         // compact, always in-line — tappable to expand
            exerciseList
        }
        .background(Color.pageBg.ignoresSafeArea())
        .onAppear { configureTimer() }
        .onDisappear { timer.stopAll(); draftSaveTask?.cancel() }
        .onChange(of: session) { _, _ in scheduleDraftSave() }
        .sheet(isPresented: $showPlates)       { PlateCalculatorSheet().environmentObject(dataStore) }
        .sheet(isPresented: $showFinish) {
            FinishWorkoutSheet(session: $session, elapsedSeconds: timer.elapsedSeconds, onComplete: onFinish)
                .environmentObject(dataStore)
        }
        .sheet(isPresented: $showAddExercise)  { AddExerciseSheet(session: $session).environmentObject(dataStore) }
        .sheet(isPresented: $showRestModal) {
            RestTimerModal(timer: timer, onSkip: { timer.skipRest(); showRestModal = false })
                .presentationDetents([.medium])
        }
    }

    private func configureTimer() {
        timer.onRestFinished = {
            if dataStore.restSoundsEnabled { AudioServicesPlaySystemSound(1003) }
            LTHaptic.success()
            pushLiveActivity()
        }
        timer.onTick = { elapsed in
            if elapsed % 5 == 0 || timer.isResting { pushLiveActivity() }
        }

        if let draft = restoredDraft ?? dataStore.workoutDraft, draft.session.id == session.id {
            timer.restore(elapsed: draft.elapsedSeconds, restRemaining: draft.restRemaining, restTotal: draft.restTotal)
        } else {
            timer.startWorkout()
        }
        scheduleDraftSave()
    }

    private func scheduleDraftSave() {
        draftSaveTask?.cancel()
        draftSaveTask = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            let draft = WorkoutDraft(
                session: session,
                elapsedSeconds: timer.elapsedSeconds,
                restRemaining: timer.restRemaining,
                restTotal: timer.restTotal,
                savedAt: Date()
            )
            dataStore.saveWorkoutDraft(draft)
        }
    }

    // MARK: - Header
    private var workoutHeader: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(session.name)
                    .font(.system(size: 16, weight: .semibold)).lineLimit(1)
                Text(WorkoutTimerService.formatElapsed(timer.elapsedSeconds))
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(Color.accent)
            }

            Spacer()

            if SubscriptionTier.current.hasMLRecommendations {
                Button(action: { smartRestEnabled.toggle() }) {
                    HStack(spacing: 4) {
                        Image(systemName: "brain.head.profile")
                        Text("Smart").font(.system(size: 11, weight: .medium))
                    }
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(smartRestEnabled ? Color.accent.opacity(0.2) : Color.primary.opacity(0.08))
                    .foregroundStyle(smartRestEnabled ? Color.accent : .secondary)
                    .clipShape(Capsule())
                }
                .buttonStyle(LTButtonStyle())
            }

            // Plate calculator
            Button(action: { showPlates = true }) {
                Image(systemName: "scalemass")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white).padding(8)
                    .background(Color.accent).clipShape(Circle())
            }

            // Finish
            Button("Finish") { session.endDate = Date(); showFinish = true }
                .font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.accent)
        }
        .padding(.horizontal, hPad).padding(.vertical, 12)
        .background(Color.cardBg)
        .overlay(alignment: .bottom) { LTDivider() }
    }

    // MARK: - Rest timer bar (compact, tappable)
    @ViewBuilder
    private var restTimerBar: some View {
        if timer.isResting {
            Button(action: { showRestModal = true }) {
                CompactRestBar(remaining: timer.restRemaining, total: timer.restTotal, onSkip: { timer.skipRest() })
            }
            .buttonStyle(.plain)
            .transition(animationsEnabled ? .move(edge: .top).combined(with: .opacity) : .identity)
        }
    }

    // MARK: - Exercise list
    private var exerciseList: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach($session.entries.sorted { $0.wrappedValue.order < $1.wrappedValue.order }) { $entry in
                    ExerciseSectionView(
                        entry: $entry,
                        smartRestEnabled: smartRestEnabled,
                        onSetComplete: { set in
                            lastCompletedSet  = set
                            lastCompletedEntry = entry.exercise.name
                            let rt = smartRestEnabled
                                ? SmartRestService.adjustedRestTimes(
                                    base: entry.restTimes,
                                    exerciseName: entry.exercise.name,
                                    recentSets: entry.sets, dataStore: dataStore)
                                : entry.restTimes
                            startRest(for: set, restTimes: rt)
                            pushLiveActivity()
                        }
                    )
                }

                Button(action: { showAddExercise = true }) {
                    HStack(spacing: 8) {
                        Image(systemName: "plus.circle.fill").font(.system(size: 18))
                        Text("Add Exercise").font(.system(size: 16, weight: .medium))
                    }
                    .foregroundStyle(Color.accent).frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Color.accent.opacity(0.08)).clipShape(RoundedRectangle(cornerRadius: LT.r2))
                }.buttonStyle(LTButtonStyle()).padding(.top, 4)
            }
            .padding(hPad)
        }
    }

    private func startRest(for set: WorkoutSet, restTimes: RestTimes) {
        timer.startRest(seconds: restTimes.restForSet(set))
        scheduleDraftSave()
    }

    // MARK: - Live Activity push
    private func pushLiveActivity() {
        guard WorkoutLiveActivityService.shared.isActive else { return }
        let doneSets = session.entries.flatMap(\.sets).filter(\.isDone)
        let vol      = session.totalVolume
        let curEntry = session.entries.last(where: { !$0.sets.isEmpty })
        let state = WorkoutActivityAttributes.ContentState(
            exerciseName:    lastCompletedEntry.isEmpty ? (curEntry?.exercise.name ?? "—") : lastCompletedEntry,
            setNumber:       curEntry.map { $0.sets.filter(\.isDone).count } ?? 0,
            totalSets:       curEntry.map { $0.sets.count } ?? 0,
            lastWeight:      lastCompletedSet?.weight ?? 0,
            lastReps:        lastCompletedSet?.reps   ?? 0,
            isResting:       timer.isResting,
            restSecondsLeft: timer.restRemaining,
            restTotal:       timer.restTotal,
            elapsedSeconds:  timer.elapsedSeconds,
            completedSets:   doneSets.count,
            totalVolume:     vol
        )
        WorkoutLiveActivityService.shared.update(state)
    }
}

// MARK: - Compact rest bar (subtle, always dismissible, tappable to expand)
struct CompactRestBar: View {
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
            // Circular mini-timer
            ZStack {
                Circle().stroke(Color.primary.opacity(0.1), lineWidth: 3)
                Circle()
                    .trim(from: 0, to: CGFloat(progress))
                    .stroke(barColor, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: "timer")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(barColor)
            }
            .frame(width: 28, height: 28)

            Text(formatTime(remaining))
                .font(.system(size: 15, weight: .semibold, design: .monospaced))
                .foregroundStyle(.primary)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.08))
                    Capsule().fill(barColor)
                        .frame(width: geo.size.width * progress)
                }
            }
            .frame(height: 5)

            Button("Skip", action: onSkip)
                .font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
        }
        .padding(.horizontal, LT.pad).padding(.vertical, 9)
        .background(Color.cardBg)
        .overlay(alignment: .bottom) { LTDivider() }
    }
    private func formatTime(_ s: Int) -> String {
        s >= 60 ? "\(s/60):\(String(format:"%02d", s % 60))" : "\(s)s"
    }
}

// MARK: - Rest Timer Modal (expanded, shown on tap)
struct RestTimerModal: View {
    @ObservedObject var timer: WorkoutTimerService
    let onSkip: () -> Void
    @Environment(\.dismiss) var dismiss

    private var remaining: Int { timer.restRemaining }
    private var total: Int { timer.restTotal }
    private var isActive: Bool { timer.isResting }
    private var progress: Double { total > 0 ? Double(remaining) / Double(total) : 0 }
    private var barColor: Color {
        if progress > 0.6 { return .lt_green }
        if progress > 0.3 { return .lt_amber }
        return .lt_red
    }

    var body: some View {
        VStack(spacing: 28) {
            Text("Rest Timer").font(.headline).padding(.top, 8)

            // Big circular timer
            ZStack {
                Circle()
                    .stroke(Color.primary.opacity(0.08), lineWidth: 14)
                    .frame(width: 180, height: 180)
                Circle()
                    .trim(from: 0, to: CGFloat(isActive ? progress : 0))
                    .stroke(barColor, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 180, height: 180)

                VStack(spacing: 4) {
                    Text(formatTime(remaining))
                        .font(.system(size: 44, weight: .bold, design: .monospaced))
                        .foregroundStyle(isActive ? barColor : .secondary)
                    if total > 0 {
                        Text("of \(formatTime(total))")
                            .font(.system(size: 13)).foregroundStyle(.secondary)
                    }
                }
            }

            if isActive {
                Button(action: { onSkip(); dismiss() }) {
                    Text("Skip Rest")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Color.lt_red.opacity(0.12))
                        .foregroundStyle(Color.lt_red)
                        .clipShape(RoundedRectangle(cornerRadius: LT.r))
                }
                .padding(.horizontal, LT.pad)
                .buttonStyle(LTButtonStyle())
            } else {
                Text("No rest timer active")
                    .font(.subheadline).foregroundStyle(.secondary)
            }

            // Rest time science note
            VStack(spacing: 4) {
                Text("Optimal rest by goal:")
                    .font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary).tracking(0.6)
                HStack(spacing: 16) {
                    scienceChip(label: "Hypertrophy", value: "60–90s")
                    scienceChip(label: "Strength",    value: "2–5 min")
                    scienceChip(label: "Cardio",      value: "30–60s")
                }
            }
            .padding(.horizontal, LT.pad)
            .padding(.bottom, 8)
        }
    }

    private func scienceChip(label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.accent)
            Text(label).font(.system(size: 10)).foregroundStyle(.secondary)
        }
        .padding(.vertical, 8).frame(maxWidth: .infinity)
        .background(Color.primary.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: LT.r2))
    }

    private func formatTime(_ s: Int) -> String {
        s >= 60 ? "\(s/60):\(String(format:"%02d",s % 60))" : "\(s)s"
    }
}

// MARK: - Exercise Section with swipe-to-delete sets
struct ExerciseSectionView: View {
    @Binding var entry: WorkoutEntry
    let smartRestEnabled: Bool
    let onSetComplete: (WorkoutSet) -> Void
    @EnvironmentObject var dataStore: DataStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Exercise header
            HStack(spacing: 10) {
                Text(entry.exercise.name)
                    .font(.system(size: 17, weight: .semibold))
                Spacer()
                Text("\(entry.sets.filter(\.isDone).count)/\(entry.sets.count) sets")
                    .font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(Color.primary.opacity(0.04))
            .clipShape(RoundedRectangle(cornerRadius: LT.r2))

            // Column headers
            HStack {
                Text("SET").font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary).frame(width: 28)
                Text("TYPE").font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .center)
                Text(WeightFormat.label(unit: dataStore.weightUnit))
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 60)
                Text("REPS").font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary).frame(width: 60)
                Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary).frame(width: 36)
            }
            .padding(.horizontal, 8).padding(.top, 2)

            // Set rows — with swipe-to-delete
            VStack(spacing: 6) {
                ForEach($entry.sets) { $set in
                    let idx = (entry.sets.firstIndex(where: { $0.id == set.id }) ?? 0) + 1
                    SwipeToDeleteWrapper(onDelete: {
                        if dataStore.reduceAnimations {
                            entry.sets.removeAll { $0.id == set.id }
                        } else {
                            withAnimation(.easeOut(duration: 0.2)) {
                                entry.sets.removeAll { $0.id == set.id }
                            }
                        }
                    }) {
                        LiveSetRow(
                            workoutSet: $set,
                            index: idx,
                            onComplete: { completed in onSetComplete(completed) }
                        )
                    }
                }
            }

            // Add set
            Button(action: addSet) {
                HStack(spacing: 6) {
                    Image(systemName: "plus").font(.system(size: 14))
                    Text("Add Set").font(.system(size: 14, weight: .medium))
                }
                .foregroundStyle(Color.accent).frame(maxWidth: .infinity).padding(.vertical, 10)
                .background(Color.accent.opacity(0.06)).clipShape(RoundedRectangle(cornerRadius: LT.r2))
            }.buttonStyle(LTButtonStyle())
        }
        .padding(12).background(Color.cardBg).clipShape(RoundedRectangle(cornerRadius: LT.r))
    }

    private func addSet() {
        var s = WorkoutSet()
        s.fillSuggestions(from: entry.exercise.name, dataStore: dataStore, after: entry.sets.last)
        entry.sets.append(s)
    }
}

// MARK: - Swipe-to-delete wrapper for LazyVStack rows
struct SwipeToDeleteWrapper<Content: View>: View {
    let onDelete: () -> Void
    @ViewBuilder let content: () -> Content

    @State private var offset: CGFloat = 0
    @State private var revealed  = false
    private let deleteWidth: CGFloat = 68

    var body: some View {
        ZStack(alignment: .trailing) {
            // Delete button — revealed behind
            Button(action: {
                withAnimation(.easeOut(duration: 0.2)) { offset = 0; revealed = false }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { onDelete() }
            }) {
                VStack(spacing: 3) {
                    Image(systemName: "trash.fill").font(.system(size: 14, weight: .semibold))
                    Text("Delete").font(.system(size: 10, weight: .semibold))
                }
                .foregroundStyle(.white)
                .frame(width: deleteWidth)
                .frame(maxHeight: .infinity)
                .background(Color.lt_red)
                .clipShape(RoundedRectangle(cornerRadius: LT.r2))
            }
            .opacity(revealed ? 1 : max(0, (-offset - 10) / deleteWidth))

            // Main row — slides left on drag
            content()
                .offset(x: offset)
                .gesture(
                    DragGesture(minimumDistance: 15, coordinateSpace: .local)
                        .onChanged { value in
                            let dx = value.translation.width
                            // Only allow left swipe
                            if dx < 0 {
                                offset = max(-deleteWidth, dx * 0.7)
                            } else if revealed {
                                offset = min(0, -deleteWidth + dx * 0.7)
                            }
                        }
                        .onEnded { value in
                            withAnimation(.easeOut(duration: 0.22)) {
                                if -offset > deleteWidth * 0.45 {
                                    offset = -deleteWidth; revealed = true
                                } else {
                                    offset = 0; revealed = false
                                }
                            }
                        }
                )
                .onTapGesture {
                    if revealed {
                        withAnimation(.easeOut(duration: 0.2)) { offset = 0; revealed = false }
                    }
                }
        }
        .clipShape(RoundedRectangle(cornerRadius: LT.r2))
    }
}

// MARK: - Live Set Row
struct LiveSetRow: View {
    @Binding var workoutSet: WorkoutSet
    let index: Int
    let onComplete: (WorkoutSet) -> Void

    private var rowBg: Color { workoutSet.isDone ? Color.lt_green.opacity(0.08) : Color.clear }
    private var typeColor: Color {
        switch workoutSet.type {
        case .warmup:  return .lt_amber
        case .working: return .lt_green
        case .failure: return .lt_red
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            Text("\(index)")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.secondary)
                .frame(width: 28, alignment: .center)

            Menu {
                ForEach(SetType.allCases) { t in Button(t.rawValue) { workoutSet.type = t } }
            } label: {
                Text(workoutSet.type.rawValue)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(typeColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 6)
                    .frame(minWidth: 72, maxWidth: 88)
                    .background(typeColor.opacity(0.12))
                    .clipShape(Capsule())
            }

            SuggestedWeightField(value: $workoutSet.weight, suggested: workoutSet.suggestedWeight)
                .disabled(workoutSet.isDone)

            SuggestedRepsField(value: $workoutSet.reps, suggested: workoutSet.suggestedReps)
                .disabled(workoutSet.isDone)

            Button(action: toggleDone) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(workoutSet.isDone ? Color.lt_green : Color.primary.opacity(0.1))
                        .frame(width: 36, height: 36)
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(workoutSet.isDone ? .white : Color.primary.opacity(0.3))
                }
            }
            .buttonStyle(LTButtonStyle())
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(rowBg)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func toggleDone() {
        if !workoutSet.isDone {
            workoutSet.applySuggestionsIfEmpty()
            workoutSet.weight = (workoutSet.weight / 2.5).rounded() * 2.5
        }
        workoutSet.isDone.toggle()
        if workoutSet.isDone { onComplete(workoutSet) }
    }
}

// MARK: - Finish & Add sheets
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
        self._session = session; self.elapsedSeconds = elapsedSeconds; self.onComplete = onComplete
        self.setsLogged = session.wrappedValue.entries.reduce(0) { $0 + $1.sets.count }
        self.volume = session.wrappedValue.totalVolume
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 10) {
                        LTStatChip(label: "Volume", value: WeightFormat.volume(volume, unit: dataStore.weightUnit))
                        LTStatChip(label: "Sets",    value: "\(setsLogged)")
                        LTStatChip(label: "Time",    value: formatMins(elapsedSeconds))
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
                                    Text(m.rawValue).font(.system(size: 9, weight: .medium))
                                        .foregroundStyle(mood == m ? Color.accent : .secondary)
                                }
                                .frame(maxWidth: .infinity).padding(.vertical, 8)
                                .background(mood == m ? Color.accent.opacity(0.1) : Color.clear)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            }.buttonStyle(.plain)
                        }
                    }
                }
                Section("Energy level") {
                    VStack(spacing: 6) {
                        HStack {
                            Text("⚡️").font(.caption)
                            Slider(value: Binding(get: { Double(energy) }, set: { energy = Int($0) }), in: 1...5, step: 1)
                            Text("🔥").font(.caption)
                        }
                        Text("\(energy) / 5").font(.system(size: 12)).foregroundStyle(.secondary)
                    }.padding(.vertical, 4)
                }
                Section("Notes") {
                    TextField("Optional notes…", text: $session.notes, axis: .vertical).lineLimit(3...5)
                }
            }
            .navigationTitle("Finish Workout").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .bottomBar) {
                    ShareLink(
                        item: WorkoutSummaryShare.text(for: session, elapsedSeconds: elapsedSeconds, unit: dataStore.weightUnit)
                    ) {
                        Label("Share summary", systemImage: "square.and.arrow.up")
                    }
                }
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

struct AddExerciseSheet: View {
    @EnvironmentObject var dataStore: DataStore
    @Binding var session: WorkoutSession
    @Environment(\.dismiss) var dismiss
    @State private var search = ""
    @State private var selectedCategory: ExerciseCategory? = nil

    private var filtered: [Exercise] {
        dataStore.exercises.filter { ex in
            let matchSearch = search.isEmpty || ex.name.localizedCaseInsensitiveContains(search)
            let matchCat    = selectedCategory == nil || ex.category == selectedCategory
            return matchSearch && matchCat
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Category filter
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        filterChip("All", nil)
                        ForEach(ExerciseCategory.allCases) { cat in filterChip(cat.rawValue, cat) }
                    }
                    .padding(.horizontal, LT.pad).padding(.vertical, 10)
                }
                .background(Color.cardBg)
                .overlay(alignment: .bottom) { LTDivider() }

                List(filtered) { exercise in
                    Button {
                        var entry = WorkoutEntry(
                            exercise: exercise,
                            restTimes: dataStore.savedRestTimes[exercise.name] ?? .default,
                            order: session.entries.count
                        )
                        var first = WorkoutSet()
                        first.fillSuggestions(from: exercise.name, dataStore: dataStore, after: nil)
                        entry.sets = [first]
                        session.entries.append(entry)
                        dismiss()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(exercise.name).font(.system(size: 15, weight: .medium))
                                Text(exercise.muscleGroups.prefix(2).joined(separator: ", "))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "plus.circle").foregroundStyle(Color.accent)
                        }
                    }.buttonStyle(.plain)
                }
                .listStyle(.plain)
            }
            .searchable(text: $search, prompt: "Search exercises")
            .navigationTitle("Add Exercise").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }

    private func filterChip(_ title: String, _ cat: ExerciseCategory?) -> some View {
        let active = selectedCategory == cat
        return Button(action: { selectedCategory = cat }) {
            Text(title)
                .font(.system(size: 12, weight: active ? .semibold : .regular))
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(active ? Color.accent : Color.primary.opacity(0.07))
                .foregroundStyle(active ? .white : .primary)
                .clipShape(Capsule())
        }.buttonStyle(LTButtonStyle())
    }
}
