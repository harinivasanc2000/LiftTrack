import SwiftUI

struct PlanView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var showNewPlan = false

    var body: some View {
        NavigationStack {
            Group {
                if dataStore.workoutPlans.isEmpty {
                    emptyState
                } else {
                    planList
                }
            }
            .ltPageBg()
            .navigationTitle("Plans")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink(destination: FolderView()) {
                        Image(systemName: "folder").foregroundStyle(Color.accent)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: { if dataStore.canAddRoutine { showNewPlan = true } }) {
                        Image(systemName: "plus").foregroundStyle(Color.accent)
                    }.disabled(!dataStore.canAddRoutine)
                }
            }
            .sheet(isPresented: $showNewPlan) { NewPlanView() }
        }
    }

    private var emptyState: some View {
        LTEmptyState(icon: "calendar.badge.plus", title: "No Plans Yet",
                     subtitle: "Build a weekly training plan to track your progress.")
            .padding(LT.pad)
    }

    private var planList: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(dataStore.workoutPlans) { plan in
                    NavigationLink(destination: PlanDetailView(plan: plan)) {
                        PlanCard(plan: plan)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(LT.pad)
        }
    }
}

struct PlanCard: View {
    @EnvironmentObject var dataStore: DataStore
    let plan: WorkoutPlan
    var body: some View {
        HStack(spacing: 14) {
            AccentBar(color: plan.isActive ? .accent : Color.primary.opacity(0.2))
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(plan.name).font(.system(size: 15, weight: .semibold))
                    if plan.isActive { LTBadge(text: "Active") }
                }
                let type = plan.trainingType ?? dataStore.defaultTrainingType
                Text("\(plan.schedule.count) days/week · \(type.rawValue)")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 11, weight: .medium)).foregroundStyle(.tertiary)
        }
        .ltCard(padding: 14)
    }
}

// MARK: - PlanDetailView
struct PlanDetailView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var plan: WorkoutPlan
    init(plan: WorkoutPlan) { _plan = State(initialValue: plan) }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        let type = plan.trainingType ?? dataStore.defaultTrainingType
                        Image(systemName: type.icon).foregroundStyle(Color.accent)
                        Text(type.rawValue).font(.system(size: 13)).foregroundStyle(.secondary)
                        if plan.isActive { Spacer(); LTBadge(text: "Active") }
                    }
                    if !plan.description.isEmpty {
                        Text(plan.description).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .ltCard()

                ForEach(plan.schedule.sorted { $0.dayOfWeek < $1.dayOfWeek }) { day in
                    DayDetailCard(day: day)
                }

                // Activate / deactivate
                Button(action: toggleActive) {
                    Text(plan.isActive ? "Deactivate Plan" : "Set as Active Plan")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(plan.isActive ? Color.lt_red.opacity(0.12) : Color.accent)
                        .foregroundStyle(plan.isActive ? Color.lt_red : .white)
                        .clipShape(RoundedRectangle(cornerRadius: LT.r))
                }
                .buttonStyle(LTButtonStyle())
                .padding(.top, 4)
            }
            .padding(LT.pad)
        }
        .ltPageBg()
        .navigationTitle(plan.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func toggleActive() {
        plan.isActive.toggle()
        dataStore.updatePlan(plan)
    }
}

struct DayDetailCard: View {
    let day: PlanDay
    private var dayName: String {
        ["Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"][day.dayOfWeek]
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(dayName).font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.accent)
                Spacer()
                Text(day.workoutTemplate.name).font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
            }
            ForEach(day.workoutTemplate.plannedExercises.sorted { $0.order < $1.order }) { ex in
                HStack {
                    Text(ex.exercise.name).font(.system(size: 14))
                    Spacer()
                    Text("\(ex.targetSets) × \(ex.targetReps)")
                        .font(.system(size: 13)).foregroundStyle(.secondary)
                }
                .padding(.leading, 4)
            }
        }
        .ltCard(padding: 14)
    }
}

// MARK: - NewPlanView (full form)
struct NewPlanView: View {
    @EnvironmentObject var dataStore: DataStore
    @Environment(\.dismiss) var dismiss
    @State private var name = ""
    @State private var description = ""
    @State private var trainingType: TrainingType?
    @State private var schedule: [PlanDay] = []
    @State private var showAddDay = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Plan Details") {
                    TextField("Plan Name", text: $name)
                    TextField("Description (optional)", text: $description, axis: .vertical).lineLimit(2...4)
                    Picker("Training Type", selection: $trainingType) {
                        Text("Default (\(dataStore.defaultTrainingType.rawValue))").tag(nil as TrainingType?)
                        ForEach(TrainingType.allCases) { Text($0.rawValue).tag($0 as TrainingType?) }
                    }
                }
                Section("Schedule (\(schedule.count) days)") {
                    ForEach(schedule.sorted { $0.dayOfWeek < $1.dayOfWeek }) { day in
                        HStack {
                            Text(weekdayName(day.dayOfWeek))
                            Spacer()
                            Text(day.workoutTemplate.name).foregroundStyle(.secondary)
                        }
                    }.onDelete { schedule.remove(atOffsets: $0) }
                    Button("Add Workout Day") { showAddDay = true }
                }
            }
            .navigationTitle("New Plan").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        dataStore.addPlan(WorkoutPlan(name: name, description: description, schedule: schedule, trainingType: trainingType))
                        dismiss()
                    }.disabled(name.isEmpty || schedule.isEmpty)
                }
            }
            .sheet(isPresented: $showAddDay) { AddWorkoutDayView(schedule: $schedule) }
        }
    }
    private func weekdayName(_ d: Int) -> String { ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"][d] }
}

struct AddWorkoutDayView: View {
    @EnvironmentObject var dataStore: DataStore
    @Binding var schedule: [PlanDay]
    @Environment(\.dismiss) var dismiss
    @State private var selectedDay = 1
    @State private var workoutName = ""
    @State private var exercises: [PlannedExercise] = []
    @State private var showAddEx = false
    let weekdays = ["Monday","Tuesday","Wednesday","Thursday","Friday","Saturday","Sunday"]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Day", selection: $selectedDay) {
                        ForEach(0..<7, id: \.self) { Text(weekdays[$0]).tag($0) }
                    }
                    TextField("Workout Name", text: $workoutName)
                }
                Section("Exercises (\(exercises.count))") {
                    ForEach(exercises) { ex in
                        HStack { Text(ex.exercise.name); Spacer(); Text("\(ex.targetSets) × \(ex.targetReps)").foregroundStyle(.secondary) }
                    }.onDelete { exercises.remove(atOffsets: $0) }
                    Button("Add Exercise") { showAddEx = true }
                }
            }
            .navigationTitle("Add Workout Day").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let t = WorkoutTemplate(name: workoutName.isEmpty ? "Workout" : workoutName, plannedExercises: exercises)
                        schedule.append(PlanDay(dayOfWeek: selectedDay, workoutTemplate: t))
                        dismiss()
                    }.disabled(workoutName.isEmpty || exercises.isEmpty)
                }
            }
            .sheet(isPresented: $showAddEx) { AddPlannedExerciseView(exercises: $exercises) }
        }
    }
}

struct AddPlannedExerciseView: View {
    @EnvironmentObject var dataStore: DataStore
    @Binding var exercises: [PlannedExercise]
    @Environment(\.dismiss) var dismiss
    @State private var selected: Exercise?
    @State private var targetSets = 3
    @State private var targetReps = "8-12"
    @State private var targetWeight = ""
    @State private var search = ""
    var filtered: [Exercise] {
        search.isEmpty ? dataStore.exercises : dataStore.exercises.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }
    var body: some View {
        NavigationStack {
            Form {
                Section("Select Exercise") {
                    Picker("Exercise", selection: $selected) {
                        Text("Select").tag(nil as Exercise?)
                        ForEach(filtered) { Text($0.name).tag($0 as Exercise?) }
                    }
                }
                if selected != nil {
                    Section("Details") {
                        Stepper("Sets: \(targetSets)", value: $targetSets, in: 1...10)
                        TextField("Reps (e.g. 8-12)", text: $targetReps)
                        TextField("Target Weight (kg, optional)", text: $targetWeight).keyboardType(.decimalPad)
                    }
                }
            }
            .searchable(text: $search)
            .navigationTitle("Add Exercise").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        if let ex = selected {
                            exercises.append(PlannedExercise(exercise: ex, targetSets: targetSets, targetReps: targetReps, targetWeight: Double(targetWeight), order: exercises.count))
                            dismiss()
                        }
                    }.disabled(selected == nil)
                }
            }
        }
    }
}
