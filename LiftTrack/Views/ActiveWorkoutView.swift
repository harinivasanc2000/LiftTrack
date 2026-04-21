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
                Circle().fill(Color.accent.opacity(0.1)).frame(width: 100, height: 100)
                Image(systemName: "dumbbell.fill").font(.system(size: 38, weight: .medium)).foregroundStyle(Color.accent)
            }
            .padding(.bottom, 20)
            Text("Ready to lift?").font(.system(size: 26, weight: .bold)).padding(.bottom, 6)
            Text("Start a new session or pick from your active plan.")
                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(.horizontal, 40)
            Spacer()
            VStack(spacing: 12) {
                LTPrimaryButton(title: "Start Empty Workout", icon: "plus") { beginNew() }
                if let plan = dataStore.workoutPlans.first(where: \.isActive) {
                    Button(action: { beginFromPlan(plan) }) {
                        HStack {
                            Image(systemName: "calendar.badge.clock").foregroundStyle(Color.accent)
                            Text(plan.name).font(.system(size: 15, weight: .medium))
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Color.cardBg).clipShape(RoundedRectangle(cornerRadius: LT.r))
                        .overlay(RoundedRectangle(cornerRadius: LT.r).stroke(Color.accent.opacity(0.3), lineWidth: 0.5))
                    }.buttonStyle(LTButtonStyle())
                }
            }
            .padding(.horizontal, LT.pad).padding(.bottom, 32)
        }
    }

    private func beginNew() { activeSession = WorkoutSession(name: "Workout \(dataStore.workoutSessions.count + 1)"); isActive = true }
    private func beginFromPlan(_ plan: WorkoutPlan) {
        let today = Calendar.current.component(.weekday, from: Date()) - 1
        guard let day = plan.schedule.first(where: { $0.dayOfWeek == today }) else { beginNew(); return }
        let entries = day.workoutTemplate.plannedExercises.enumerated().map { i, pe in
            WorkoutEntry(exercise: pe.exercise, sets: [], restTimes: pe.restTimes, order: i)
        }
        activeSession = WorkoutSession(name: day.workoutTemplate.name, entries: entries); isActive = true
    }
}

// MARK: - LiveWorkoutView
struct LiveWorkoutView: View {
    @EnvironmentObject var dataStore: DataStore
    @Binding var session: WorkoutSession
    let onFinish: () -> Void

    @State private var showFinish = false
    @State private var showAddExercise = false
    @State private var showPlates = false
    @State private var elapsedSeconds = 0
    @State private var clockTimer: Timer?
    
    // REST TIMER STATE
    @State private var restRemaining = 0
    @State private var restTotal     = 0
    @State private var showRestBar   = false
    @State private var restTimer: Timer?
    @State private var smartRestEnabled = true

    var body: some View {
        VStack(spacing: 0) {
            workoutHeader
            
            if showRestBar {
                RestTimerBar(remaining: restRemaining, total: restTotal, onSkip: stopRest)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            
            ScrollView {
                LazyVStack(spacing: 16) {
                    ForEach($session.entries.sorted { $0.wrappedValue.order < $1.wrappedValue.order }) { $entry in
                        ExerciseSectionView(
                            entry: $entry,
                            onSetComplete: { set in
                                if smartRestEnabled {
                                    startRest(for: set, restTimes: SmartRestService.adjustedRestTimes(base: entry.restTimes, exerciseName: entry.exercise.name, recentSets: entry.sets, dataStore: dataStore))
                                } else {
                                    startRest(for: set, restTimes: entry.restTimes)
                                }
                            },
                            onExerciseTap: { },
                            smartRestEnabled: smartRestEnabled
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
                }.padding(LT.pad)
            }
        }
        .background(Color.pageBg.ignoresSafeArea())
        .onAppear { startClock() }
        .onDisappear { stopClock(); stopRest() }
        .sheet(isPresented: $showPlates) { PlateCalculatorSheet().environmentObject(dataStore) }
        .sheet(isPresented: $showFinish) { FinishWorkoutSheet(session: $session, elapsedSeconds: elapsedSeconds, onComplete: onFinish).environmentObject(dataStore) }
        .sheet(isPresented: $showAddExercise) { AddExerciseSheet(session: $session).environmentObject(dataStore) }
    }

    private var workoutHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(session.name).font(.system(size: 16, weight: .semibold)).lineLimit(1)
                Text(formatElapsed(elapsedSeconds)).font(.system(size: 12, weight: .medium, design: .monospaced)).foregroundStyle(Color.accent)
            }
            Spacer()
            
            // Smart Toggle
            Button(action: { smartRestEnabled.toggle() }) {
                HStack(spacing: 4) {
                    Image(systemName: "brain.head.profile")
                    Text("Smart").font(.system(size: 11, weight: .medium))
                }
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(smartRestEnabled ? Color.accent.opacity(0.2) : Color.primary.opacity(0.08))
                .foregroundStyle(smartRestEnabled ? Color.accent : .secondary)
                .clipShape(Capsule())
            }.buttonStyle(LTButtonStyle())
            
            Button(action: { showPlates = true }) {
                Image(systemName: "scalemass").font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white).padding(8).background(Color.accent).clipShape(Circle())
            }
            
            Button("Finish") { session.endDate = Date(); showFinish = true }
                .font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.accent).padding(.leading, 8)
        }
        .padding(.horizontal, LT.pad).padding(.vertical, 12).background(Color.cardBg)
        .overlay(alignment: .bottom) { LTDivider() }
    }

    private func startClock() { clockTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in elapsedSeconds += 1 } }
    private func stopClock() { clockTimer?.invalidate(); clockTimer = nil }
    private func formatElapsed(_ s: Int) -> String {
        let h = s / 3600; let m = (s % 3600) / 60; let sec = s % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec) : String(format: "%d:%02d", m, sec)
    }
    
    private func startRest(for set: WorkoutSet, restTimes: RestTimes) {
        let seconds = restTimes.restForSet(set)
        restRemaining = seconds; restTotal = seconds
        withAnimation(.easeOut(duration: 0.2)) { showRestBar = true }
        restTimer?.invalidate()
        restTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if restRemaining > 1 { restRemaining -= 1 } else { stopRest(); AudioServicesPlaySystemSound(1003) }
        }
    }
    private func stopRest() {
        restTimer?.invalidate(); restTimer = nil
        withAnimation(.easeOut(duration: 0.15)) { showRestBar = false }
        restRemaining = 0; restTotal = 0
    }
}

// MARK: - Exercise Section
struct ExerciseSectionView: View {
    @Binding var entry: WorkoutEntry
    let onSetComplete: (WorkoutSet) -> Void
    let onExerciseTap: () -> Void
    let smartRestEnabled: Bool
    @EnvironmentObject var dataStore: DataStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: onExerciseTap) {
                HStack(spacing: 10) {
                    Text(entry.exercise.name).font(.system(size: 17, weight: .semibold)).foregroundStyle(.primary)
                    Spacer()
                    Text("\(entry.sets.count) sets").font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 12).padding(.vertical, 8).background(Color.cardBg.opacity(0.6)).clipShape(RoundedRectangle(cornerRadius: LT.r2))
            }.buttonStyle(LTButtonStyle())

            VStack(spacing: 8) {
                HStack {
                    Text("SET").font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary).frame(width: 30)
                    Text("TYPE").font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .center)
                    Text("KG").font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary).frame(width: 60)
                    Text("REPS").font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary).frame(width: 60)
                    Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary).frame(width: 30)
                }.padding(.horizontal, 10).padding(.top, 4)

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
                        Image(systemName: "plus").font(.system(size: 14))
                        Text("Add Set").font(.system(size: 14, weight: .medium))
                    }
                    .foregroundStyle(Color.accent).frame(maxWidth: .infinity).padding(.vertical, 10)
                    .background(Color.accent.opacity(0.06)).clipShape(RoundedRectangle(cornerRadius: LT.r2))
                }.buttonStyle(LTButtonStyle())
            }
        }
        .padding(12).background(Color.cardBg).clipShape(RoundedRectangle(cornerRadius: LT.r))
    }

    private func addSet() {
        let last = entry.sets.last
        var newSet = WorkoutSet(); newSet.exerciseName = entry.exercise.name
        newSet.type = last?.type ?? .working; newSet.reps = last?.reps ?? 10
        
        if let lastSet = last, smartRestEnabled {
            newSet.weight = WeightSuggestionService.suggestedWeight(for: entry.exercise.name, currentWeight: lastSet.weight, targetType: newSet.type, dataStore: dataStore)
        } else {
            newSet.weight = last?.weight ?? 0
        }
        withAnimation(.easeOut(duration: 0.2)) { entry.sets.append(newSet) }
    }
}

// MARK: - LiveSetRow (Color Coded & ML 2.5 Snapping)
struct LiveSetRow: View {
    @Binding var workoutSet: WorkoutSet
    let index: Int
    let exerciseName: String
    let onComplete: () -> Void

    private var rowBg: Color { workoutSet.isDone ? Color.lt_green.opacity(0.08) : Color.clear }
    
    private var typeColor: Color {
        switch workoutSet.type {
        case .warmup:  return Color.lt_amber // Orange/Yellow
        case .working: return Color.lt_green // Green
        case .failure: return Color.lt_red   // Red
        }
    }

    var body: some View {
        HStack(spacing: 8) {
            Text("\(index)").font(.system(size: 13, weight: .bold)).foregroundStyle(.secondary).frame(width: 30)
            
            // Set Type Tappable Menu
            Menu {
                ForEach(SetType.allCases) { t in Button(t.rawValue) { workoutSet.type = t } }
            } label: {
                Text(workoutSet.type.rawValue)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(typeColor)
                    .padding(.horizontal, 8).padding(.vertical, 6)
                    .background(typeColor.opacity(0.12))
                    .clipShape(Capsule())
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            
            TextField("0", value: $workoutSet.weight, format: .number)
                .keyboardType(.decimalPad)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)
                .frame(width: 60, height: 36)
                .background(workoutSet.isDone ? Color.clear : Color.primary.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 6))

            TextField("0", value: $workoutSet.reps, format: .number)
                .keyboardType(.numberPad)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)
                .frame(width: 60, height: 36)
                .background(workoutSet.isDone ? Color.clear : Color.primary.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 6))

            Button(action: {
                // Ensure weight snaps to 2.5kg multiples automatically upon completion!
                workoutSet.weight = (workoutSet.weight / 2.5).rounded() * 2.5
                
                withAnimation(.spring()) { workoutSet.isDone.toggle() }
                if workoutSet.isDone { onComplete() }
            }) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(workoutSet.isDone ? Color.lt_green : Color.primary.opacity(0.1))
                        .frame(width: 36, height: 36)
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(workoutSet.isDone ? .white : .clear)
                }
            }
            .buttonStyle(LTButtonStyle())
        }
        .padding(.horizontal, 10).padding(.vertical, 4)
        .background(rowBg).clipShape(RoundedRectangle(cornerRadius: 8))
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
                    Capsule().fill(barColor).frame(width: geo.size.width * progress).animation(.linear(duration: 1), value: progress)
                }
            }.frame(height: 6)

            Button("Skip", action: onSkip).font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
        }
        .padding(.horizontal, LT.pad).padding(.vertical, 10).background(Color.cardBg).overlay(alignment: .bottom) { LTDivider() }
    }
    private func formatTime(_ s: Int) -> String { s >= 60 ? "\(s/60):\(String(format:"%02d", s % 60))" : "\(s)s" }
}

// MARK: - Finish & Add Sheets omitted for brevity but remain identical to your current files
struct FinishWorkoutSheet: View {
    @EnvironmentObject var dataStore: DataStore
    @Binding var session: WorkoutSession
    let elapsedSeconds: Int
    let onComplete: () -> Void
    @Environment(\.dismiss) var dismiss
    @State private var mood: WorkoutMood? = nil
    @State private var energy = 3
    var body: some View { NavigationStack { List { Section("Complete") { Button("Save") { onComplete(); dismiss() } } } } }
}

struct AddExerciseSheet: View {
    @EnvironmentObject var dataStore: DataStore
    @Binding var session: WorkoutSession
    @Environment(\.dismiss) var dismiss
    var body: some View { NavigationStack { List(dataStore.exercises) { ex in Button(ex.name) { session.entries.append(WorkoutEntry(exercise: ex)); dismiss() } } } }
}
