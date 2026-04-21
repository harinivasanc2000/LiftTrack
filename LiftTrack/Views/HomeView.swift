import SwiftUI

struct HomeView: View {
    @EnvironmentObject var dataStore: DataStore
    @Binding var selectedTab: Int

    @State private var tipIndex    = 0
    @State private var showEdit:   WorkoutSession?
    @State private var showPlates  = false

    private let tips  = ExerciseScienceTipsService.allTips
    private let quote = QuotesService.dailyQuote()

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 18, pinnedViews: []) {
                    greetingBanner
                    statsTriple
                    if let next = nextWorkout { upNextCard(next) }
                    prSpotlight // Now uses the new carousel
                    scienceTipCard
                    if !dataStore.workoutSessions.isEmpty { recentSection }
                    Color.clear.frame(height: 8)
                }
                .padding(.horizontal, LT.pad)
                .padding(.top, 6).padding(.bottom, 24)
            }
            .ltPageBg()
            .navigationTitle("LiftTrack")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 14) {
                        Button(action: { showPlates = true }) {
                            Image(systemName: "scalemass")
                                .foregroundStyle(Color.accent)
                        }
                        NavigationLink(destination: SettingsView()) {
                            Image(systemName: "gearshape")
                                .foregroundStyle(Color.accent)
                        }
                    }
                }
            }
            .sheet(item: $showEdit)       { EditWorkoutView(session: $0) }
            .sheet(isPresented: $showPlates) { PlateCalculatorSheet() }
        }
    }

    // MARK: - Greeting banner
    private var greetingBanner: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Text("\u{201C}\(quote.text)\u{201D}")
                    .font(.system(size: 14, weight: .regular, design: .serif))
                    .fixedSize(horizontal: false, vertical: true)
                Text("— \(quote.author)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.accent)
            }
            LTDivider()
            LTPrimaryButton(title: "Start Workout", icon: "dumbbell.fill") { selectedTab = 2 }
        }
        .ltCard()
    }

    // MARK: - Stats triple
    private var statsTriple: some View {
        HStack(spacing: 10) {
            LTStatChip(label: "This month", value: "\(dataStore.workoutsThisMonth)")
            LTStatChip(label: "Streak",     value: "\(dataStore.currentStreak)d")
            LTStatChip(label: "Volume",     value: formatVol(dataStore.totalVolumeAllTime))
        }
    }

    // MARK: - Up next
    private struct NextWorkout { let name: String; let date: Date; let exercises: Int; let dayId: UUID }
    private var nextWorkout: NextWorkout? {
        guard let plan = dataStore.workoutPlans.first(where: \.isActive) else { return nil }
        let today = Calendar.current.component(.weekday, from: Date()) - 1
        let sorted = plan.schedule.sorted { $0.dayOfWeek < $1.dayOfWeek }
        guard let day = sorted.first(where: { $0.dayOfWeek >= today }) ?? sorted.first else { return nil }
        let comps = DateComponents(weekday: day.dayOfWeek + 1)
        guard let d = Calendar.current.nextDate(after: Date(), matching: comps, matchingPolicy: .nextTime) else { return nil }
        return NextWorkout(name: day.workoutTemplate.name, date: d,
                           exercises: day.workoutTemplate.plannedExercises.count, dayId: day.id)
    }

    private func upNextCard(_ next: NextWorkout) -> some View {
        HStack(spacing: 12) {
            AccentBar()
            VStack(alignment: .leading, spacing: 4) {
                LTBadge(text: "UP NEXT")
                Text(next.name).font(.system(size: 15, weight: .semibold))
                Text("\(next.exercises) exercises · \(next.date, style: .date)")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Start") { startWorkout(next) }
                .font(.system(size: 14, weight: .semibold))
                .padding(.horizontal, 16).padding(.vertical, 8)
                .background(Color.accent).foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: LT.r3))
                .buttonStyle(LTButtonStyle())
        }
        .ltCard()
    }

    // MARK: - PR Spotlight Carousel
    private var prSpotlight: some View {
        let keyLifts = ["Squat", "Bench Press", "Deadlift", "Overhead Press"]
        let prs = keyLifts.compactMap { name -> (String, Double)? in
            let pr = PRTracker.best1RM(for: name, in: dataStore.workoutSessions)
            return pr > 0 ? (name, pr) : nil
        }
        
        guard !prs.isEmpty else { return AnyView(EmptyView()) }

        return AnyView(
            VStack(alignment: .leading, spacing: 10) {
                LTSectionHeader(title: "Major Compounds (1RM)")
                
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 12) {
                        ForEach(prs, id: \.0) { name, rm in
                            VStack(spacing: 4) {
                                Text("\(Int(rm))")
                                    .font(.system(size: 24, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.accent)
                                Text("kg")
                                    .font(.system(size: 10))
                                    .foregroundStyle(.tertiary)
                                
                                Spacer(minLength: 4)
                                
                                Text(shortName(name))
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(.primary)
                            }
                            .frame(width: 100, height: 85)
                            .padding(.vertical, 12)
                            .background(Color.accent.opacity(0.07))
                            .clipShape(RoundedRectangle(cornerRadius: LT.r))
                            .overlay(
                                RoundedRectangle(cornerRadius: LT.r)
                                    .stroke(Color.primary.opacity(0.05), lineWidth: 1)
                            )
                        }
                    }
                    .padding(.horizontal, 2)
                }
            }
            .ltCard()
        )
    }

    private func shortName(_ n: String) -> String {
        switch n {
        case "Bench Press":    return "Bench"
        case "Overhead Press": return "OHP"
        case "Romanian Deadlift": return "RDL"
        default:               return n.components(separatedBy: " ").first ?? n
        }
    }

    // MARK: - Science tip
    private var scienceTipCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "lightbulb.fill")
                .font(.system(size: 16)).foregroundStyle(Color.lt_amber).frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text("Science tip")
                    .font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary).tracking(0.6)
                Text(tips[tipIndex % tips.count])
                    .font(.system(size: 13)).fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            Button { tipIndex = (tipIndex + 1) % tips.count } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
            }
        }
        .ltCard(padding: 14)
    }

    // MARK: - Recent
    private var recentSection: some View {
        VStack(spacing: 10) {
            LTSectionHeader(title: "Recent Workouts")
            ForEach(dataStore.workoutSessions.prefix(3)) { s in
                RecentRow(session: s) { showEdit = s }
            }
        }
    }

    // MARK: - Helpers
    private func formatVol(_ v: Double) -> String { v >= 1000 ? "\(Int(v/1000))t" : "\(Int(v))kg" }

    private func startWorkout(_ next: NextWorkout) {
        guard let plan = dataStore.workoutPlans.first(where: \.isActive),
              let day  = plan.schedule.first(where: { $0.id == next.dayId }) else { return }
        dataStore.activeWorkout = WorkoutSession(
            name: day.workoutTemplate.name,
            entries: day.workoutTemplate.plannedExercises.map { pe in
                WorkoutEntry(exercise: pe.exercise, sets: [], restTimes: pe.restTimes, order: pe.order)
            })
        selectedTab = 2
    }
}

// MARK: - Recent Row
private struct RecentRow: View {
    let session: WorkoutSession
    let onEdit: () -> Void
    var body: some View {
        HStack(spacing: 12) {
            Circle().fill(moodColor).frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 2) {
                Text(session.name).font(.system(size: 14, weight: .semibold))
                Text(meta).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Text(session.startDate, style: .date).font(.caption2).foregroundStyle(.tertiary)
            Button(action: onEdit) {
                Image(systemName: "pencil").font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.accent).padding(6)
                    .background(Color.accent.opacity(0.1)).clipShape(Circle())
            }
        }
        .ltCard(padding: 12)
    }
    private var moodColor: Color {
        switch session.mood {
        case .great: return .lt_green; case .good: return Color.lt_green.opacity(0.7)
        case .okay:  return .lt_amber;  case .tired: return .secondary
        case .bad:   return .lt_red;    case .none:  return Color.accent.opacity(0.4)
        }
    }
    private var meta: String {
        let sets = session.entries.reduce(0) { $0 + $1.sets.count }
        return "\(session.entries.count) exercises · \(sets) sets · \(Int(session.totalVolume)) kg"
    }
}

// MARK: - Edit views
struct EditWorkoutView: View {
    @EnvironmentObject var dataStore: DataStore
    @Environment(\.dismiss) var dismiss
    @State var session: WorkoutSession
    var body: some View {
        NavigationStack {
            Form {
                Section("Details") {
                    TextField("Name", text: $session.name)
                    DatePicker("Date", selection: $session.startDate, displayedComponents: .date)
                }
                Section("Exercises (\(session.entries.count))") {
                    ForEach(session.entries.indices, id: \.self) { i in
                        NavigationLink(destination: EditExerciseView(entry: $session.entries[i])) {
                            HStack {
                                Text(session.entries[i].exercise.name)
                                Spacer()
                                Text("\(session.entries[i].sets.count) sets").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                Section("Notes") {
                    TextField("Optional notes…", text: $session.notes, axis: .vertical).lineLimit(3...6)
                }
            }
            .navigationTitle("Edit Workout").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { dataStore.updateSession(session); dismiss() } }
            }
        }
    }
}
struct EditExerciseView: View {
    @Binding var entry: WorkoutEntry
    var body: some View {
        List {
            ForEach(entry.sets.indices, id: \.self) { i in
                HStack(spacing: 8) {
                    Picker("", selection: $entry.sets[i].type) {
                        ForEach(SetType.allCases) { t in Text(t.rawValue).tag(t) }
                    }.pickerStyle(.menu).frame(maxWidth: 100)
                    TextField("kg", value: $entry.sets[i].weight, format: .number).keyboardType(.decimalPad).frame(width: 60).textFieldStyle(.roundedBorder)
                    TextField("reps", value: $entry.sets[i].reps, format: .number).keyboardType(.numberPad).frame(width: 52).textFieldStyle(.roundedBorder)
                    Spacer()
                    if entry.sets[i].isDone { Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.accent) }
                }
            }.onDelete { entry.sets.remove(atOffsets: $0) }
            Button("Add Set") {
                var s = WorkoutSet(); s.exerciseName = entry.exercise.name
                if let l = entry.sets.last { s.weight = l.weight; s.reps = l.reps }
                entry.sets.append(s)
            }
        }.navigationTitle(entry.exercise.name)
    }
}
