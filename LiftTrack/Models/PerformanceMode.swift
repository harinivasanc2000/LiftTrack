import Foundation

enum PerformanceMode: String, Codable, CaseIterable {
    case efficient
    case visual
}

var isLowPowerMode: Bool {
    ProcessInfo.processInfo.isLowPowerModeEnabled
}
