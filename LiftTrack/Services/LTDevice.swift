import UIKit

enum LTDevice {
    /// iPhone 11 / XR class (A13, 1792pt height) — recommend performance defaults.
    static var isA13ClassPhone: Bool {
        var systemInfo = utsname()
        uname(&systemInfo)
        let model = withUnsafePointer(to: &systemInfo.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) {
                String(validatingUTF8: $0) ?? ""
            }
        }
        if model == "iPhone12,1" || model == "iPhone11,8" { return true }
        return UIScreen.main.nativeBounds.height == 1792
    }
}
