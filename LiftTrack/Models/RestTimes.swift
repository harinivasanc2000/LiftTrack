//
//  RestTimes.swift
//  LiftTrack
//
import Combine
import Foundation

struct RestTimes: Codable, Equatable {
    var warmupSeconds: Int
    var workingSeconds: Int
    var failureSeconds: Int
    
    init(warmupSeconds: Int = 30, workingSeconds: Int = 90, failureSeconds: Int = 180) {
        self.warmupSeconds = warmupSeconds
        self.workingSeconds = workingSeconds
        self.failureSeconds = failureSeconds
    }
    
    func restForSet(_ set: WorkoutSet) -> Int {
      
        if set.type == .warmup {
            return warmupSeconds
        }

        if set.type == .failure {
            return failureSeconds
        }
        return workingSeconds
    }
    
    static let `default` = RestTimes()
}
