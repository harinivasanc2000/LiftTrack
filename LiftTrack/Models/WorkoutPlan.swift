//
//  WorkoutPlan.swift
//  LiftTrack
//
import Combine
import Foundation

struct WorkoutPlan: Identifiable, Codable {
    var id: UUID
    var name: String
    var description: String
    var schedule: [PlanDay]
    var startDate: Date?
    var isActive: Bool
    var trainingType: TrainingType?
    
    init(id: UUID = UUID(), name: String, description: String = "", schedule: [PlanDay] = [], startDate: Date? = nil, isActive: Bool = false, trainingType: TrainingType? = nil) {
        self.id = id
        self.name = name
        self.description = description
        self.schedule = schedule
        self.startDate = startDate
        self.isActive = isActive
        self.trainingType = trainingType
    }
    
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        description = try c.decode(String.self, forKey: .description)
        schedule = try c.decode([PlanDay].self, forKey: .schedule)
        startDate = try c.decodeIfPresent(Date.self, forKey: .startDate)
        isActive = try c.decode(Bool.self, forKey: .isActive)
        trainingType = try c.decodeIfPresent(TrainingType.self, forKey: .trainingType)
    }
    
    private enum CodingKeys: String, CodingKey {
        case id, name, description, schedule, startDate, isActive, trainingType
    }
}

struct PlanDay: Identifiable, Codable {
    var id: UUID
    var dayOfWeek: Int // 0 = Sunday, 1 = Monday, etc.
    var workoutTemplate: WorkoutTemplate
    
    init(id: UUID = UUID(), dayOfWeek: Int, workoutTemplate: WorkoutTemplate) {
        self.id = id
        self.dayOfWeek = dayOfWeek
        self.workoutTemplate = workoutTemplate
    }
}

struct WorkoutTemplate: Identifiable, Codable {
    var id: UUID
    var name: String
    var plannedExercises: [PlannedExercise]
    
    init(id: UUID = UUID(), name: String, plannedExercises: [PlannedExercise] = []) {
        self.id = id
        self.name = name
        self.plannedExercises = plannedExercises
    }
}

struct PlannedExercise: Identifiable, Codable {
    var id: UUID
    var exercise: Exercise
    var targetSets: Int
    var targetReps: String
    var targetWeight: Double?
    var restTimes: RestTimes
    var order: Int
    
    init(id: UUID = UUID(), exercise: Exercise, targetSets: Int, targetReps: String, targetWeight: Double? = nil, restTimes: RestTimes = .default, order: Int = 0) {
        self.id = id
        self.exercise = exercise
        self.targetSets = targetSets
        self.targetReps = targetReps
        self.targetWeight = targetWeight
        self.restTimes = restTimes
        self.order = order
    }
    
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        exercise = try c.decode(Exercise.self, forKey: .exercise)
        targetSets = try c.decode(Int.self, forKey: .targetSets)
        targetReps = try c.decode(String.self, forKey: .targetReps)
        targetWeight = try c.decodeIfPresent(Double.self, forKey: .targetWeight)
        restTimes = (try? c.decode(RestTimes.self, forKey: .restTimes)) ?? .default
        order = try c.decode(Int.self, forKey: .order)
    }
    
    private enum CodingKeys: String, CodingKey {
        case id, exercise, targetSets, targetReps, targetWeight, restTimes, order
    }
}
