//
//  SoundService.swift
//  LiftTrack
//

import AudioToolbox
import Combine

enum SoundService {
    static func playTrophyUnlock() {
        AudioServicesPlaySystemSound(1025)
    }
}
