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
    @Published var defaultTrainingType: TrainingType    = .powerbuilding
    @Published var hasCompletedOnboarding: Bool         = false
    @Published var performanceMode:  Bool               = false
    @Published var reduceAnimations: Bool               = false
    @Published var activeWorkout:    WorkoutSession?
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
    private let defaultTrainingTypeKey   = "default_training_type"
    private let hasCompletedOnboardingKey = "has_completed_onboarding"
    private let performanceModeKey  = "performanceMode"

    // Reuse encoder/decoder — don't allocate per call
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    // MARK: - Init
    init() {
        loadData()
        if exercises.isEmpty    { exercises    = Exercise.predefined }
        if achievements.isEmpty { achievements = Achievement.predefined }
        savedRestTimes             = load([String: RestTimes].self, forKey: savedRestTimesKey) ?? [:]
        hasCompletedOnboarding     = UserDefaults.standard.bool(forKey: hasCompletedOnboardingKey)
        performanceMode            = UserDefaults.standard.bool(forKey: performanceModeKey)
        if let raw = UserDefaults.standard.string(forKey: defaultTrainingTypeKey),
           let type = TrainingType(rawValue: raw) {
            defaultTrainingType = type
        }
        rebuildCaches()
        NotificationCenter.default.addObserver(
            self, selector: #selector(powerModeChanged),
            name: NSNotification.Name.NSProcessInfoPowerStateDidChange, object: nil)
    }

    @objc private func powerModeChanged() {
        if ProcessInfo.processInfo.isLowPowerModeEnabled { performanceMode = true }
    }

    var isPerformanceMode: Bool { performanceMode || ProcessInfo.processInfo.isLowPowerModeEnabled }

    // MARK: - Caches
    private func rebuildCaches() {
        cachedTotalVolume = workoutSessions.reduce(0) { $0 + $1.totalVolume }
        cachedStreak      = computeStreak()
    }

    private func computeStreak() -> Int {
        let calendar = Calendar.current
        var streak   = 0
        var check    = calendar.startOfDay(for: Date())
        // Build a set of day-start dates for O(1) lookup
        let sessionDays = Set(workoutSessions.map { calendar.startOfDay(for: $0.startDate) })
        while sessionDays.contains(check) {
            streak += 1
            check = calendar.date(byAdding: .day, value: -1, to: check) ?? check
        }
        return streak
    }

    // Public accessors — use cached values
    var currentStreak:      Int    { cachedStreak }
    var totalVolumeAllTime: Double { cachedTotalVolume }

    // MARK: - Onboarding
    func completeOnboarding(trainingType: TrainingType) {
        hasCompletedOnboarding = true
        defaultTrainingType    = trainingType
        UserDefaults.standard.set(true,                forKey: hasCompletedOnboardingKey)
        UserDefaults.standard.set(trainingType.rawValue, forKey: defaultTrainingTypeKey)
    }

    func setDefaultTrainingType(_ type: TrainingType) {
        defaultTrainingType = type
        UserDefaults.standard.set(type.rawValue, forKey: defaultTrainingTypeKey)
    }

    func savePerformanceMode() {
        UserDefaults.standard.set(performanceMode, forKey: performanceModeKey)
    }

    // MARK: - Load / Save
    func loadData() {
        workoutSessions = load([WorkoutSession].self, forKey: sessionsKey) ?? []
        exercises       = load([Exercise].self,       forKey: exercisesKey) ?? []
        workoutPlans    = load([WorkoutPlan].self,     forKey: plansKey) ?? []
        folders         = load([RoutineFolder].self,   forKey: foldersKey) ?? []
        achievements    = load([Achievement].self,     forKey: achievementsKey) ?? []
    }

    // Batched save — one UserDefaults write per call
    func saveSessions() {
        save(workoutSessions, forKey: sessionsKey)
        rebuildCaches()
        checkAchievements()
    }
    func saveExercises()    { save(exercises,    forKey: exercisesKey) }
    func savePlans()        { save(workoutPlans, forKey: plansKey) }
    func saveFolders()      { save(folders,      forKey: foldersKey) }
    func saveAchievements() { save(achievements, forKey: achievementsKey) }

    // MARK: - Sessions
    func addSession(_ session: WorkoutSession) {
        workoutSessions.insert(session, at: 0)   // already newest-first
        saveSessions()
    }

    func updateSession(_ session: WorkoutSession) {
        if let i = workoutSessions.firstIndex(where: { $0.id == session.id }) {
            workoutSessions[i] = session
            saveSessions()
        }
    }

    func deleteSession(_ session: WorkoutSession) {
        workoutSessions.removeAll { $0.id == session.id }
        saveSessions()
    }

    // MARK: - Exercises / Plans / Folders
    func addExercise(_ exercise: Exercise) { exercises.append(exercise); saveExercises() }

    var canAddRoutine: Bool { workoutPlans.count < SubscriptionTier.current.maxRoutines }
    var canAddFolder:  Bool { folders.count       < SubscriptionTier.current.maxFolders }

    func addPlan(_ plan: WorkoutPlan) {
        guard canAddRoutine else { return }
        workoutPlans.append(plan); savePlans()
    }

    func updatePlan(_ plan: WorkoutPlan) {
        if let i = workoutPlans.firstIndex(where: { $0.id == plan.id }) {
            workoutPlans[i] = plan; savePlans()
        }
    }

    func addFolder(_ folder: RoutineFolder) {
        guard canAddFolder else { return }
        folders.append(folder); saveFolders()
    }

    // MARK: - Rest Times
    func saveRestTimes(_ times: RestTimes, for exerciseName: String) {
        savedRestTimes[exerciseName] = times
        save(savedRestTimes, forKey: savedRestTimesKey)
    }
    func restTimesForExercise(_ name: String) -> RestTimes? { savedRestTimes[name] }

    // MARK: - PRs
    func maxPR(for exerciseName: String) -> Double {
        var maxWeight: Double = 0
        for session in workoutSessions {
            for entry in session.entries where entry.exercise.name == exerciseName {
                for set in entry.sets where !set.isWarmup {
                    if set.weight > maxWeight { maxWeight = set.weight }
                }
            }
        }
        return maxWeight
    }

    // MARK: - Achievement Progress
    func progressTowardAchievement(_ a: Achievement) -> Double {
        if a.isUnlocked { return 1 }
        switch a.requirement {
        case .workoutCount(let n):           return min(1, Double(workoutSessions.count) / Double(n))
        case .streak(let n):                 return min(1, Double(cachedStreak) / Double(n))
        case .totalVolume(let v):            return min(1, cachedTotalVolume / v)
        case .singleLiftWeight(let name, let w): return min(1, maxPR(for: name) / w)
        case .workoutDuration(let s):
            return workoutSessions.contains { ($0.duration ?? 0) >= s } ? 1 : 0
        case .exerciseMastery(let name, let n):
            let c = workoutSessions.filter { $0.entries.contains { $0.exercise.name == name } }.count
            return min(1, Double(c) / Double(n))
        case .phaseCompletion: return 0
        }
    }

    func currentValueForAchievement(_ a: Achievement) -> Double? {
        guard let name = a.exerciseName else { return nil }
        return maxPR(for: name)
    }

    // MARK: - Achievement Checking — only runs after a session save
    private func checkAchievements() {
        var unlocked: Achievement?
        for i in achievements.indices where achievements[i].unlockedAt == nil {
            if isRequirementMet(achievements[i].requirement) {
                achievements[i].unlockedAt = Date()
                if unlocked == nil { unlocked = achievements[i] }
            }
        }
        guard let just = unlocked else { return }
        saveAchievements()
        SoundService.playTrophyUnlock()
        newlyUnlockedAchievement = just
    }

    private func isRequirementMet(_ req: AchievementRequirement) -> Bool {
        switch req {
        case .workoutCount(let n):  return workoutSessions.count >= n
        case .streak(let d):        return cachedStreak >= d
        case .totalVolume(let v):   return cachedTotalVolume >= v
        case .singleLiftWeight(let name, let weight):
            for session in workoutSessions {
                for entry in session.entries where entry.exercise.name == name {
                    if (entry.sets.map(\.weight).max() ?? 0) >= weight { return true }
                }
            }
            return false
        case .workoutDuration(let s):
            return workoutSessions.contains { ($0.duration ?? 0) >= s }
        case .exerciseMastery(let name, let count):
            return workoutSessions.filter { $0.entries.contains { $0.exercise.name == name } }.count >= count
        case .phaseCompletion(let tier):
            let tierTrophies = achievements.filter {
                guard $0.tier == tier, $0.category == .strength else { return false }
                if case .singleLiftWeight = $0.requirement { return true }
                return false
            }
            return !tierTrophies.isEmpty && tierTrophies.allSatisfy { $0.isUnlocked }
        }
    }

    // MARK: - Month stats (memoised per call — cheap with sorted array)
    var workoutsThisMonth: Int {
        let start = Calendar.current.date(from:
            Calendar.current.dateComponents([.year, .month], from: Date()))!
        return workoutSessions.filter { $0.startDate >= start }.count
    }

    // MARK: - Reset
    func resetAllData() {
        workoutSessions = []; exercises = Exercise.predefined
        workoutPlans = []; folders = []; achievements = Achievement.predefined
        savedRestTimes = [:]; hasCompletedOnboarding = false
        cachedStreak = 0; cachedTotalVolume = 0
        let ud = UserDefaults.standard
        for key in [sessionsKey, plansKey, foldersKey, achievementsKey, savedRestTimesKey] {
            ud.removeObject(forKey: key)
        }
        ud.set(false, forKey: hasCompletedOnboardingKey)
        // Batch-save reset state
        save(workoutSessions, forKey: sessionsKey)
        savePlans(); saveFolders(); saveAchievements()
    }

    // MARK: - Private helpers
    private func save<T: Encodable>(_ value: T, forKey key: String) {
        if let data = try? encoder.encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func load<T: Decodable>(_ type: T.Type, forKey key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? decoder.decode(T.self, from: data)
    }
}
