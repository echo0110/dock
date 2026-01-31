import ApplicationServices.HIServices.AXUIElement
import Cocoa
import Defaults

#if APP_STORE

    struct ApplicationInfo: Sendable {
        let processIdentifier: pid_t
        let bundleIdentifier: String?
        let localizedName: String?

        func app() -> NSRunningApplication? {
            NSRunningApplication(processIdentifier: processIdentifier)
        }
    }

    struct ApplicationReturnType {
        enum Status: Equatable {
            case success(NSRunningApplication)
            case notRunning(bundleIdentifier: String)
            case notFound
        }

        let status: Status
        let dockItemElement: AXUIElement?
    }

    final class DockObserver {
        weak static var activeInstance: DockObserver?
        static var isCmdTabSwitcherActive = false

        init(previewCoordinator _: SharedPreviewWindowCoordinator) {
            // No-op for Mac App Store builds (no Accessibility usage).
        }

        func teardownCmdTabObserver() {}
        func startCmdTabPolling() {}
        func stopCmdTabPolling() {}

        func getHoveredApplicationDockItem() -> AXUIElement? { nil }

        func getDockItemAppStatusUnderMouse() -> ApplicationReturnType {
            ApplicationReturnType(status: .notFound, dockItemElement: nil)
        }

        static func getMousePosition() -> CGPoint {
            // NSEvent.mouseLocation uses a flipped coordinate system; convert to CG where origin is top-left per screen.
            // Many call sites only need a reasonable global mouse position.
            let nsPoint = NSEvent.mouseLocation
            return CGPoint(x: nsPoint.x, y: nsPoint.y)
        }

        static func nsPointFromCGPoint(_ point: CGPoint, forScreen _: NSScreen?) -> NSPoint {
            NSPoint(x: point.x, y: point.y)
        }

        static func cgPointFromNSPoint(_ point: CGPoint, forScreen _: NSScreen?) -> CGPoint {
            point
        }
    }

#endif
