import Cocoa
import Defaults

enum DockPosition {
    case top
    case bottom
    case left
    case right
    case cmdTab
    case cli
    case unknown

    var isHorizontalFlow: Bool {
        switch self {
        case .top, .bottom, .cmdTab, .cli:
            true
        case .left, .right:
            false
        case .unknown:
            true
        }
    }
}

class DockUtils {
    private static let dockDefaults = UserDefaults(suiteName: "com.apple.dock")

    /// Reads the Dock's orientation from preferences. Values are typically "left", "bottom", or "right".
    private static func preferredOrientation() -> DockPosition? {
        guard let raw = dockDefaults?.string(forKey: "orientation")?.lowercased() else { return nil }
        switch raw {
        case "left": return .left
        case "right": return .right
        case "top": return .top
        case "bottom": return .bottom
        default: return nil
        }
    }

    static func isDockMagnificationEnabled() -> Bool {
        dockDefaults?.object(forKey: "magnification") as? Bool ?? false
    }

    static func getDockPosition() -> DockPosition {
        guard let screen = NSScreen.main else { return preferredOrientation() ?? .unknown }
        let frame = screen.frame
        let visible = screen.visibleFrame

        let leftInset = visible.minX - frame.minX
        let rightInset = frame.maxX - visible.maxX
        let bottomInset = visible.minY - frame.minY
        let topInset = frame.maxY - visible.maxY

        let insets: [(DockPosition, CGFloat)] = [
            (.left, leftInset),
            (.right, rightInset),
            (.bottom, bottomInset),
            (.top, topInset),
        ]

        if let best = insets.max(by: { $0.1 < $1.1 }), best.1 >= 1 {
            return best.0
        }

        // When Dock is auto-hidden, visibleFrame may not reflect its position; fall back to preferences.
        return preferredOrientation() ?? .unknown
    }

    /// Returns the dock size in pixels based on the screen's visible frame.
    static func getDockSize() -> CGFloat {
        guard let screen = NSScreen.main else { return 0 }
        let dockPosition = getDockPosition()
        switch dockPosition {
        case .right:
            return screen.frame.width - screen.visibleFrame.width
        case .left:
            return screen.visibleFrame.origin.x
        case .bottom:
            return screen.visibleFrame.origin.y
        case .top:
            return screen.frame.height - screen.visibleFrame.maxY
        case .cmdTab, .cli, .unknown:
            return 0
        }
    }
}

final class DockAutoHideManager {
    private var wasAutoHideEnabled: Bool?
    private var isManagingDock: Bool = false

    func preventDockHiding(_ windowSwitcherActive: Bool = false) {
        // App Store builds must not call private Dock APIs.
        // Keep this as a no-op; we still respect the user's setting elsewhere.
        _ = windowSwitcherActive
        guard Defaults[.preventDockHide] else { return }
    }

    func restoreDockState() {
        wasAutoHideEnabled = nil
        isManagingDock = false
    }

    func cleanup() {
        restoreDockState()
    }
}
