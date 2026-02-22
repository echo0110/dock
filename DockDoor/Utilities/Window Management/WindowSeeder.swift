import ApplicationServices
import Cocoa

final class WindowSeeder {
    func run() {
        #if APP_STORE
            return
        #else
            let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            guard AXIsProcessTrustedWithOptions(opts) else { return }

            Task {
                let myPID = ProcessInfo.processInfo.processIdentifier
                let apps = NSWorkspace.shared.runningApplications
                    .filter { $0.activationPolicy == .regular && $0.processIdentifier != 0 && $0.processIdentifier != myPID }

                for app in apps {
                    await self.seedApp(app: app)
                }
            }
        #endif
    }

    private func seedApp(app: NSRunningApplication) async {
        _ = await WindowUtil.discoverWindowsViaAX(app: app)
    }
}
