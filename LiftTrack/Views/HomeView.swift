import SwiftUI

struct HomeView: View {
    @EnvironmentObject var dataStore: DataStore
    @EnvironmentObject var content: RemoteContentService   // injected via App
    @Binding var selectedTab: Int

    @State private var tipIndex  = 0
    @State private var showEdit: WorkoutSession?
    @State private var showPlates = false

    private var quote: Quote {
        guard !content.quotes.isEmpty else { return QuotesService.dailyQuote() }
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        return content.quotes[(day - 1) % content.quotes.count]
    }
    private var tips: [String] {
        content.tips.isEmpty ? ExerciseScienceTipsService.allTips : content.tips
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 18) {
                    greetingBanner
                    statsTriple
                    if let insight = weeklyInsightCard { insight }
                    if let next = nextWorkout { upNextCard(next) }
                    if !prEntries.isEmpty { prSpotlight }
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
                    HStack(spacing: 16) {
                        Button { showPlates = true } label: {
                            Image(systemName: "scalemass").foregroundStyle(Color.accent)
                        }
                        NavigationLink(destination: SettingsView()) {
                            Image(systemName: "gearshape").foregroundStyle(Color.accent)
                        }
                    }
                }
            }
            .sheet(item: $showEdit) { session in
                EditWorkoutView(session: session).environmentObject(dataStore)
            }
            .sheet(isPresented: $showPlates) { PlateCalculatorSheet().environmentObject(dataStore) }
        }
    }

    // MARK: - Greeting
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

    // MARK: - Stats
    private var statsTriple: some View {
        HStack(spacing: 10) {
            LTStatChip(label: "This month", value: "\(dataStore.workoutsThisMonth)")
            LTStatChip(label: "Streak",     value: "\(dataStore.currentStreak)d")
            LTStatChip(label: "Volume",     value: formatVol(dataStore.totalVolumeAllTime))
        }
    }

    // MARK: - Up Next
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

    // MARK: - PR Spotlight
    private let keyLifts = ["Squat", "Bench Press", "Deadlift", "Overhead Press"]
    private var prEntries: [(String, Double)] {
        keyLifts.compactMap { name -> (String, Double)? in
            let rm = PRTracker.best1RM(for: name, in: dataStore.workoutSessions)
            return rm > 0 ? (name, rm) : nil
        }
    }
    private var prSpotlight: some View {
        VStack(alignment: .leading, spacing: 10) {
            LTSectionHeader(title: "Major Compounds — Est. 1RM")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(prEntries, id: \.0) { name, rm in
                        VStack(spacing: 4) {
                            Text("\(Int(rm))")
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.accent)
                            Text("kg").font(.system(size: 10)).foregroundStyle(.tertiary)
                            Spacer(minLength: 4)
                            Text(shortName(name))
                                .font(.system(size: 12, weight: .semibold)).foregroundStyle(.primary)
                        }
                        .frame(width: 96, height: 88)
                        .padding(.vertical, 10)
                        .background(Color.accent.opacity(0.07))
                        .clipShape(RoundedRectangle(cornerRadius: LT.r))
                        .overlay(RoundedRectangle(cornerRadius: LT.r).stroke(Color.primary.opacity(0.05), lineWidth: 0.5))
                    }
                }
                .padding(.horizontal, 2)
            }
        }
        .ltCard()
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
    private var weeklyInsightCard: AnyView? {
        if SubscriptionTier.current.hasAdvancedInsights {
            let tips = MLRecommendationService.insights(sessions: Array(dataStore.workoutSessions.prefix(8)))
            guard let first = tips.first else { return nil }
            return AnyView(insightBanner(icon: "sparkles", title: "Coach insight", text: first))
        }
        if let text = dataStore.weeklyInsight {
            return AnyView(insightBanner(icon: "chart.line.uptrend.xyaxis", title: "This week", text: text))
        }
        return nil
    }

    private func insightBanner(icon: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(Color.accent)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .tracking(0.5)
                Text(text)
                    .font(.system(size: 13))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .ltCard(padding: 14)
    }

    private func formatVol(_ v: Double) -> String {
        let s = WeightFormat.shortVolume(v, unit: dataStore.weightUnit)
        return "\(s)\(dataStore.weightUnit.symbol)"
    }
    private func shortName(_ n: String) -> String {
        switch n {
        case "Bench Press": return "Bench"
        case "Overhead Press": return "OHP"
        default: return n.components(separatedBy: " ").first ?? n
        }
    }
    private func startWorkout(_ next: NextWorkout) {
        guard let plan = dataStore.workoutPlans.first(where: \.isActive),
              let day  = plan.schedule.first(where: { $0.id == next.dayId }) else { return }
        dataStore.activeWorkout = WorkoutSession(
            name: day.workoutTemplate.name,
            entries: day.workoutTemplate.plannedExercises.map {
                WorkoutEntry(exercise: $0.exercise, sets: [], restTimes: $0.restTimes, order: $0.order)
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

// MARK: - Edit views (shared across Home & Journal)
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
                    TextField("kg", value: $entry.sets[i].weight, format: .number)
                        .keyboardType(.decimalPad).frame(width: 60).textFieldStyle(.roundedBorder)
                    TextField("reps", value: $entry.sets[i].reps, format: .number)
                        .keyboardType(.numberPad).frame(width: 52).textFieldStyle(.roundedBorder)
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
