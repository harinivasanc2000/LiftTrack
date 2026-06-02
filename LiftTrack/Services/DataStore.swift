import Foundation
import SwiftUI
import Combine

@MainActor
class DataStore: ObservableObject {
    @Published var workoutSessions:  [WorkoutSession]  = []
    @Published var exercises:        [Exercise]         = []
    @Published var workoutPlans:     [WorkoutPlan]      = []
    @Published var folders:          [RoutineFolder]    = []
    @Published var achievements:     [Achievement]      = []
    @Published var savedRestTimes:   [String: RestTimes] = [:]
    @Published var availablePlates:  [PlateType]        = []
    @Published var defaultTrainingType: TrainingType    = .powerbuilding
    @Published var hasCompletedOnboarding: Bool         = false
    @Published var performanceMode:  Bool               = false
    @Published var reduceAnimations: Bool               = false
    @Published var activeWorkout:    WorkoutSession?
    @Published var workoutDraft:     WorkoutDraft?
    @Published var weightUnit:       WeightUnit         = .kg
    @Published var appearance:       AppAppearance      = .system
    @Published var compactUI:        Bool               = false
    @Published var restSoundsEnabled: Bool              = true
    @Published var newlyUnlockedAchievement: Achievement?

    // MARK: - Cached computed values (avoid recomputing on every render)
    private(set) var cachedStreak:      Int    = 0
    private(set) var cachedTotalVolume: Double = 0

    private let sessionsKey         = "workout_sessions"
    private let exercisesKey        = "exercises"
    private let plansKey            = "workout_plans"
    private let foldersKey          = "folders"
    private let achievementsKey     = "achievements"
    private let savedRestTimesKey   = "saved_rest_times"
    private let platesKey           = "available_plates"
    private let defaultTrainingTypeKey   = "default_training_type"
    private let hasCompletedOnboardingKey = "has_completed_onboarding"
    private let performanceModeKey  = "performance_mode"
    private let weightUnitKey       = "weight_unit"
    private let appearanceKey       = "app_appearance"
    private let compactUIKey        = "compact_ui"
    private let restSoundsKey       = "rest_sounds_enabled"
    private let workoutDraftKey     = "workout_draft"
    private let performanceHintKey  = "performance_hint_shown"
    
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init() {
        if let data = load([WorkoutSession].self, forKey: sessionsKey) { workoutSessions = data }
        if let data = load([Exercise].self, forKey: exercisesKey) { exercises = data } else { exercises = Exercise.predefined }
        if let data = load([WorkoutPlan].self, forKey: plansKey) { workoutPlans = data }
        if let data = load([RoutineFolder].self, forKey: foldersKey) { folders = data }
        if let data = load([Achievement].self, forKey: achievementsKey) { achievements = data } else { achievements = Achievement.predefined }
        if let data = load([String: RestTimes].self, forKey: savedRestTimesKey) { savedRestTimes = data }
        if let savedType = UserDefaults.standard.string(forKey: defaultTrainingTypeKey),
           let type = TrainingType(rawValue: savedType) {
            defaultTrainingType = type
        }
        
        // Load Custom Plates
        if let data = load([PlateType].self, forKey: platesKey) {
            availablePlates = data
        } else {
            availablePlates = [
                PlateType(weight: 25.0, colorHex: "#D32F2F", isEnabled: true), // Red
                PlateType(weight: 20.0, colorHex: "#1976D2", isEnabled: true), // Blue
                PlateType(weight: 15.0, colorHex: "#FBC02D", isEnabled: true), // Yellow
                PlateType(weight: 10.0, colorHex: "#388E3C", isEnabled: true), // Green
                PlateType(weight: 5.0,  colorHex: "#FFFFFF", isEnabled: true), // White
                PlateType(weight: 2.5,  colorHex: "#424242", isEnabled: true), // Black
                PlateType(weight: 1.25, colorHex: "#BDBDBD", isEnabled: true)  // Silver
            ]
        }
        
        hasCompletedOnboarding = UserDefaults.standard.bool(forKey: hasCompletedOnboardingKey)
        performanceMode = UserDefaults.standard.bool(forKey: performanceModeKey)
        if let raw = UserDefaults.standard.string(forKey: weightUnitKey),
           let unit = WeightUnit(rawValue: raw) { weightUnit = unit }
        if let raw = UserDefaults.standard.string(forKey: appearanceKey),
           let mode = AppAppearance(rawValue: raw) { appearance = mode }
        compactUI = UserDefaults.standard.bool(forKey: compactUIKey)
        if UserDefaults.standard.object(forKey: restSoundsKey) != nil {
            restSoundsEnabled = UserDefaults.standard.bool(forKey: restSoundsKey)
        }
        workoutDraft = load(WorkoutDraft.self, forKey: workoutDraftKey)
        reduceAnimations = performanceMode || ProcessInfo.processInfo.isLowPowerModeEnabled

        applyDeviceDefaultsIfNeeded()
        recalculateCaches()
    }

    private func applyDeviceDefaultsIfNeeded() {
        guard LTDevice.isA13ClassPhone else { return }
        if !UserDefaults.standard.bool(forKey: performanceHintKey) {
            if !performanceMode { performanceMode = true }
            UserDefaults.standard.set(true, forKey: performanceHintKey)
            savePerformanceMode()
        }
        if !UserDefaults.standard.bool(forKey: compactUIKey + "_set") {
            compactUI = true
            UserDefaults.standard.set(true, forKey: compactUIKey)
            UserDefaults.standard.set(true, forKey: compactUIKey + "_set")
        }
    }

    // MARK: - Core Actions
    func completeOnboarding(trainingType: TrainingType) {
        defaultTrainingType = trainingType
        hasCompletedOnboarding = true
        UserDefaults.standard.set(true, forKey: hasCompletedOnboardingKey)
    }

    func addSession(_ session: WorkoutSession) {
        workoutSessions.append(session)
        save(workoutSessions, forKey: sessionsKey)
        recalculateCaches()
        checkAchievements(after: session)
    }

    func updateSession(_ session: WorkoutSession) {
        if let idx = workoutSessions.firstIndex(where: { $0.id == session.id }) {
            workoutSessions[idx] = session
            save(workoutSessions, forKey: sessionsKey)
            recalculateCaches()
        }
    }

    func saveRestTimes(_ times: RestTimes, for exercise: String) {
        savedRestTimes[exercise] = times
        save(savedRestTimes, forKey: savedRestTimesKey)
    }
    
    func savePlates() {
        save(availablePlates, forKey: platesKey)
    }

    // MARK: - Plans & Folders
    var canAddRoutine: Bool { workoutPlans.count < SubscriptionTier.current.maxRoutines }
    var canAddFolder:  Bool { folders.count < SubscriptionTier.current.maxFolders }

    func addPlan(_ plan: WorkoutPlan) {
        if canAddRoutine { workoutPlans.append(plan); savePlans() }
    }
    func updatePlan(_ plan: WorkoutPlan) {
        if let i = workoutPlans.firstIndex(where: { $0.id == plan.id }) { workoutPlans[i] = plan; savePlans() }
    }
    func deletePlan(at offsets: IndexSet) {
        workoutPlans.remove(atOffsets: offsets); savePlans()
    }
    func savePlans() { save(workoutPlans, forKey: plansKey) }

    func addFolder(_ folder: RoutineFolder) {
        if canAddFolder { folders.append(folder); saveFolders() }
    }
    func saveFolders() { save(folders, forKey: foldersKey) }

    func savePerformanceMode() {
        UserDefaults.standard.set(performanceMode, forKey: performanceModeKey)
        reduceAnimations = performanceMode || ProcessInfo.processInfo.isLowPowerModeEnabled
    }

    func saveWeightUnit() {
        UserDefaults.standard.set(weightUnit.rawValue, forKey: weightUnitKey)
    }

    func saveAppearance() {
        UserDefaults.standard.set(appearance.rawValue, forKey: appearanceKey)
    }

    func saveCompactUI() {
        UserDefaults.standard.set(compactUI, forKey: compactUIKey)
        UserDefaults.standard.set(true, forKey: compactUIKey + "_set")
    }

    func saveRestSounds() {
        UserDefaults.standard.set(restSoundsEnabled, forKey: restSoundsKey)
    }

    func saveWorkoutDraft(_ draft: WorkoutDraft?) {
        workoutDraft = draft
        if let draft {
            save(draft, forKey: workoutDraftKey)
        } else {
            UserDefaults.standard.removeObject(forKey: workoutDraftKey)
        }
    }

    func clearWorkoutDraft() {
        saveWorkoutDraft(nil)
    }

    func repeatLastWorkoutTemplate() -> WorkoutSession? {
        LastWorkoutTemplate.fromLastSession(workoutSessions, dataStore: self)
    }

    /// Lightweight weekly insight for Home (no ML cost on device).
    var weeklyInsight: String? {
        let cal = Calendar.current
        guard let weekStart = cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date())) else {
            return nil
        }
        let thisWeek = workoutSessions.filter { $0.startDate >= weekStart }
        guard !thisWeek.isEmpty else { return nil }
        let count = thisWeek.count
        let vol = thisWeek.reduce(0.0) { $0 + $1.totalVolume }
        let unit = weightUnit.symbol
        let volText = WeightFormat.shortVolume(vol, unit: weightUnit)
        if count >= 4 { return "Strong week — \(count) sessions, \(volText) \(unit) logged." }
        if count >= 2 { return "You're on track — \(count) workouts this week." }
        return "First workout this week — keep the momentum going."
    }

    // MARK: - Fast Stat Lookups
    func maxPR(for exerciseName: String) -> Double {
        var maxW: Double = 0
        for s in workoutSessions {
            for e in s.entries where e.exercise.name == exerciseName {
                for set in e.sets where set.isDone && set.weight > maxW { maxW = set.weight }
            }
        }
        return maxW
    }

    private func recalculateCaches() {
        cachedTotalVolume = workoutSessions.reduce(0) { $0 + $1.totalVolume }
        
        let cal = Calendar.current
        let dates = workoutSessions.map { cal.startOfDay(for: $0.startDate) }
        let uniqueDates = Array(Set(dates)).sorted(by: >)
        var streak = 0
        var current = cal.startOfDay(for: Date())
        
        if !uniqueDates.contains(current) {
            current = cal.date(byAdding: .day, value: -1, to: current)!
        }
        
        for d in uniqueDates {
            if d == current {
                streak += 1
                current = cal.date(byAdding: .day, value: -1, to: current)!
            } else { break }
        }
        cachedStreak = streak
    }

    var currentStreak: Int { cachedStreak }
    var totalVolumeAllTime: Double { cachedTotalVolume }

    // MARK: - Achievements
    private func checkAchievements(after session: WorkoutSession) {
        var unlockedAny = false
        for i in achievements.indices where !achievements[i].isUnlocked {
            if isRequirementMet(achievements[i].requirement, session: session) {
                achievements[i].unlockedAt = Date()
                unlockedAny = true
                if newlyUnlockedAchievement == nil { newlyUnlockedAchievement = achievements[i] }
            }
        }
        if unlockedAny { saveAchievements() }
    }

    func saveAchievements() { save(achievements, forKey: achievementsKey) }

    private func isRequirementMet(_ req: AchievementRequirement, session: WorkoutSession) -> Bool {
        switch req {
        case .workoutCount(let c): return workoutSessions.count >= c
        case .streak(let s):       return currentStreak >= s
        case .totalVolume(let v):  return totalVolumeAllTime >= v
        case .singleLiftWeight(let name, let target): return maxPR(for: name) >= target
        case .workoutDuration(let d): return (session.duration ?? 0) >= d
        case .exerciseMastery(let name, let count):
            return workoutSessions.filter { $0.entries.contains { $0.exercise.name == name } }.count >= count
        case .phaseCompletion(let tier):
            let tierTrophies = achievements.filter { $0.tier == tier && $0.category != .phaseCompletion }
            return !tierTrophies.isEmpty && tierTrophies.allSatisfy { $0.isUnlocked }
        }
    }

    var workoutsThisMonth: Int {
        let start = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: Date()))!
        return workoutSessions.filter { $0.startDate >= start }.count
    }

    func resetAllData() {
        workoutSessions = []; exercises = Exercise.predefined
        workoutPlans = []; folders = []; achievements = Achievement.predefined
        savedRestTimes = [:]; hasCompletedOnboarding = false
        workoutDraft = nil
        cachedStreak = 0; cachedTotalVolume = 0
        let ud = UserDefaults.standard
        for key in [sessionsKey, plansKey, foldersKey, achievementsKey, savedRestTimesKey, workoutDraftKey] {
            ud.removeObject(forKey: key)
        }
        ud.set(false, forKey: hasCompletedOnboardingKey)
        save(workoutSessions, forKey: sessionsKey)
        savePlans(); saveFolders(); saveAchievements()
    }

    private func save<T: Encodable>(_ value: T, forKey key: String) {
        if let data = try? encoder.encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func load<T: Decodable>(_ type: T.Type, forKey key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? decoder.decode(type, from: data)
    }
    // MARK: - Achievement Progress Math
        func progressTowardAchievement(_ achievement: Achievement) -> (progress: Double, text: String) {
            if achievement.isUnlocked {
                return (1.0, "Completed")
            }
            
            switch achievement.requirement {
            case .workoutCount(let target):
                let current = workoutSessions.count
                return (min(Double(current) / Double(target), 1.0), "\(current) / \(target) Workouts")
                
            case .streak(let target):
                let current = currentStreak
                return (min(Double(current) / Double(target), 1.0), "\(current) / \(target) Days")
                
            case .totalVolume(let target):
                let current = totalVolumeAllTime
                return (min(current / target, 1.0), "\(Int(current)) / \(Int(target)) kg")
                
            case .singleLiftWeight(let name, let target):
                let current = maxPR(for: name)
                return (min(current / target, 1.0), "\(Int(current)) / \(Int(target)) kg")
                
            case .workoutDuration(let target):
                let maxDur = workoutSessions.compactMap { $0.duration }.max() ?? 0
                return (min(maxDur / target, 1.0), "\(Int(maxDur / 60)) / \(Int(target / 60)) mins")
                
            case .exerciseMastery(let name, let target):
                let current = workoutSessions.filter { $0.entries.contains { $0.exercise.name == name } }.count
                return (min(Double(current) / Double(target), 1.0), "\(current) / \(target) Sessions")
                
            case .phaseCompletion(let tier):
                let tierTrophies = achievements.filter { $0.tier == tier && $0.category != .phaseCompletion }
                let completed = tierTrophies.filter { $0.isUnlocked }.count
                let total = tierTrophies.count
                guard total > 0 else { return (0, "0 / 0 Trophies") }
                return (min(Double(completed) / Double(total), 1.0), "\(completed) / \(total) Trophies")
            }
        }
    // MARK: - Settings Updates
        func setDefaultTrainingType(_ type: TrainingType) {
            defaultTrainingType = type
            UserDefaults.standard.set(type.rawValue, forKey: defaultTrainingTypeKey)
        }
}
