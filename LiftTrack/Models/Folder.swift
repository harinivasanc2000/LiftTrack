//
//  Folder.swift
//  LiftTrack
//

import Foundation
import Combine

struct RoutineFolder: Identifiable, Codable {
    var id: UUID
    var name: String
    var routineIds: [UUID]
    var trainingType: TrainingType?
    
    init(id: UUID = UUID(), name: String, routineIds: [UUID] = [], trainingType: TrainingType? = nil) {
        self.id = id
        self.name = name
        self.routineIds = routineIds
        self.trainingType = trainingType
    }
    
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        routineIds = try c.decode([UUID].self, forKey: .routineIds)
        trainingType = try c.decodeIfPresent(TrainingType.self, forKey: .trainingType)
    }
    
    private enum CodingKeys: String, CodingKey {
        case id, name, routineIds, trainingType
    }
}
