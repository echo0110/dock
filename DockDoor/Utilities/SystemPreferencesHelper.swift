import AppKit

class SystemPreferencesHelper {
    static func openAccessibilityPreferences() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    static func openScreenRecordingPreferences() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!)
    }

    static func printAppPathAndOpenPermissionPages() {
        let appPath = Bundle.main.bundlePath
        print("[DockDoor] Current app path: \(appPath)")

        openAccessibilityPreferences()
        openScreenRecordingPreferences()
    }
}
