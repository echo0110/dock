import ApplicationServices.HIServices.AXActionConstants
import ApplicationServices.HIServices.AXAttributeConstants
import ApplicationServices.HIServices.AXError
import ApplicationServices.HIServices.AXRoleConstants
import ApplicationServices.HIServices.AXUIElement
import ApplicationServices.HIServices.AXValue
import Cocoa

// NOTE: Borrows code from https://github.com/lwouis/alt-tab-macos/blob/master/src/api-wrappers/AXUIElement.swift

extension AXUIElement {
    func axCallWhichCanThrow<T>(_ result: AXError, _ successValue: inout T) throws -> T? {
        switch result {
        case .success: return successValue
        // .cannotComplete can happen if the app is unresponsive; we throw in that case to retry until the call succeeds
        case .cannotComplete: throw AxError.runtimeError
        // for other errors it's pointless to retry
        default: return nil
        }
    }

    func cgWindowId() throws -> CGWindowID? {
        #if APP_STORE
            guard let ownerPid = try pid() else { return nil }
            let cgAll = (CGWindowListCopyWindowInfo([.excludeDesktopElements], kCGNullWindowID) as? [[String: AnyObject]]) ?? []

            let axTitle = (try? title())?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let axPos = try? position()
            let axSize = try? size()

            // Prefer exact title + owner PID match when possible.
            if !axTitle.isEmpty, let match = cgAll.first(where: { desc in
                let pid = (desc[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value ?? 0
                let title = (desc[kCGWindowName as String] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let layer = (desc[kCGWindowLayer as String] as? NSNumber)?.intValue ?? 1
                return pid == ownerPid && layer == 0 && title == axTitle
            }) {
                return CGWindowID((match[kCGWindowNumber as String] as? NSNumber)?.uint32Value ?? 0)
            }

            // Geometry fallback.
            if let p = axPos, let s = axSize, s != .zero,
               let match = cgAll.first(where: { desc in
                   let pid = (desc[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value ?? 0
                   let layer = (desc[kCGWindowLayer as String] as? NSNumber)?.intValue ?? 1
                   guard pid == ownerPid, layer == 0 else { return false }
                   let bounds = desc[kCGWindowBounds as String] as? [String: AnyObject]
                   let rx = CGFloat((bounds?["X"] as? NSNumber)?.doubleValue ?? .infinity)
                   let ry = CGFloat((bounds?["Y"] as? NSNumber)?.doubleValue ?? .infinity)
                   let rw = CGFloat((bounds?["Width"] as? NSNumber)?.doubleValue ?? .infinity)
                   let rh = CGFloat((bounds?["Height"] as? NSNumber)?.doubleValue ?? .infinity)
                   let tol: CGFloat = 4.0
                   return abs(rx - p.x) <= tol && abs(ry - p.y) <= tol && abs(rw - s.width) <= tol && abs(rh - s.height) <= tol
               })
            {
                return CGWindowID((match[kCGWindowNumber as String] as? NSNumber)?.uint32Value ?? 0)
            }

            return nil
        #else
            var id = CGWindowID(0)
            return try axCallWhichCanThrow(_AXUIElementGetWindow(self, &id), &id)
        #endif
    }

    func pid() throws -> pid_t? {
        var pid = pid_t(0)
        return try axCallWhichCanThrow(AXUIElementGetPid(self, &pid), &pid)
    }

    func attribute<T>(_ key: String, _ _: T.Type) throws -> T? {
        var value: AnyObject?
        return try axCallWhichCanThrow(AXUIElementCopyAttributeValue(self, key as CFString, &value), &value) as? T
    }

    private func value<T>(_ key: String, _ target: T, _ type: AXValueType) throws -> T? {
        if let a = try attribute(key, AXValue.self) {
            var value = target
            let success = withUnsafeMutablePointer(to: &value) { ptr in
                AXValueGetValue(a, type, ptr)
            }
            return success ? value : nil
        }
        return nil
    }

    func position() throws -> CGPoint? {
        try value(kAXPositionAttribute, CGPoint.zero, .cgPoint)
    }

    func size() throws -> CGSize? {
        try value(kAXSizeAttribute, CGSize.zero, .cgSize)
    }

    func title() throws -> String? {
        try attribute(kAXTitleAttribute, String.self)
    }

    func parent() throws -> AXUIElement? {
        try attribute(kAXParentAttribute, AXUIElement.self)
    }

    func children() throws -> [AXUIElement]? {
        try attribute(kAXChildrenAttribute, [AXUIElement].self)
    }

    func windows() throws -> [AXUIElement]? {
        try attribute(kAXWindowsAttribute, [AXUIElement].self)
    }

    static func windowsByBruteForce(_ pid: pid_t) -> [AXUIElement] {
        #if APP_STORE
            []
        #else
            DebugLogger.measureSlow("windowsByBruteForce", thresholdMs: 100, details: "PID: \(pid)") {
                var token = Data(count: 20)
                token.replaceSubrange(0 ..< 4, with: withUnsafeBytes(of: pid) { Data($0) })
                token.replaceSubrange(4 ..< 8, with: withUnsafeBytes(of: Int32(0)) { Data($0) })
                token.replaceSubrange(8 ..< 12, with: withUnsafeBytes(of: Int32(0x636F_636F)) { Data($0) })

                var results: [AXUIElement] = []
                for axId: AXUIElementID in 0 ..< 1000 {
                    token.replaceSubrange(12 ..< 20, with: withUnsafeBytes(of: axId) { Data($0) })
                    if let el = _AXUIElementCreateWithRemoteToken(token as CFData)?.takeRetainedValue(),
                       let subrole = try? el.subrole(),
                       [kAXStandardWindowSubrole, kAXDialogSubrole].contains(subrole)
                    {
                        results.append(el)
                    }
                }
                return results
            }
        #endif
    }

    static func allWindows(_ pid: pid_t, appElement: AXUIElement) -> [AXUIElement] {
        DebugLogger.measureSlow("allWindows", thresholdMs: 200, details: "PID: \(pid)") {
            var set = Set<AXUIElement>()

            let windows = DebugLogger.measureSlow("appElement.windows()", thresholdMs: 50, details: "PID: \(pid)") {
                try? appElement.windows()
            }
            if let windows { set.formUnion(windows) }

            #if !APP_STORE
                let brute = windowsByBruteForce(pid)
                set.formUnion(brute)
            #endif

            return Array(set)
        }
    }

    func isMinimized() throws -> Bool {
        let result = try attribute(kAXMinimizedAttribute, Bool.self) == true
        return result
    }

    func isFullscreen() throws -> Bool {
        try attribute(kAXFullscreenAttribute, Bool.self) == true
    }

    func focusedWindow() throws -> AXUIElement? {
        try attribute(kAXFocusedWindowAttribute, AXUIElement.self)
    }

    func role() throws -> String? {
        try attribute(kAXRoleAttribute, String.self)
    }

    func subrole() throws -> String? {
        try attribute(kAXSubroleAttribute, String.self)
    }

    func appIsRunning() throws -> Bool? {
        try attribute(kAXIsApplicationRunningAttribute, Bool.self)
    }

    func closeButton() throws -> AXUIElement? {
        try attribute(kAXCloseButtonAttribute, AXUIElement.self)
    }

    func minimizeButton() throws -> AXUIElement? {
        try attribute(kAXMinimizeButtonAttribute, AXUIElement.self)
    }

    func zoomButton() throws -> AXUIElement? {
        try attribute(kAXZoomButtonAttribute, AXUIElement.self)
    }

    func fullscreenButton() throws -> AXUIElement? {
        try attribute(kAXFullscreenAttribute, AXUIElement.self)
    }

    func subscribeToNotification(_ axObserver: AXObserver, _ notification: String, _ callback: (() -> Void)? = nil) throws {
        let result = AXObserverAddNotification(axObserver, self, notification as CFString, nil)
        if result == .success || result == .notificationAlreadyRegistered {
            callback?()
        } else if result != .notificationUnsupported, result != .notImplemented {
            throw AxError.runtimeError
        }
    }

    func setAttribute(_ key: String, _ value: Any) throws {
        var unused: Void = ()
        try axCallWhichCanThrow(AXUIElementSetAttributeValue(self, key as CFString, value as CFTypeRef), &unused)
    }

    func performAction(_ action: String) throws {
        var unused: Void = ()
        try axCallWhichCanThrow(AXUIElementPerformAction(self, action as CFString), &unused)
    }
}

enum AxError: Error {
    case runtimeError
}

typealias AXUIElementID = UInt64
