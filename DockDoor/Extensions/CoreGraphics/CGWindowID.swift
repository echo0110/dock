import Cocoa

extension CGWindowID {
    func cgsTitle() -> String? {
        #if APP_STORE
            guard let info = CGWindowListCopyWindowInfo([.optionIncludingWindow], self) as? [[String: Any]],
                  let first = info.first
            else {
                return nil
            }
            return first[kCGWindowName as String] as? String
        #else
            var value: CFTypeRef?
            let status = CGSCopyWindowProperty(CGSMainConnectionID(), UInt32(self), "kCGSWindowTitle" as CFString, &value)
            guard status == 0, let str = value as? String else { return nil }
            return str
        #endif
    }

    func cgsLevel() -> Int32 {
        #if APP_STORE
            guard let info = CGWindowListCopyWindowInfo([.optionIncludingWindow], self) as? [[String: Any]],
                  let first = info.first,
                  let level = first[kCGWindowLayer as String] as? NSNumber
            else {
                return Int32(CGWindowLevelForKey(.normalWindow))
            }
            return level.int32Value
        #else
            var lvl: Int32 = 0
            _ = CGSGetWindowLevel(CGSMainConnectionID(), UInt32(self), &lvl)
            return lvl
        #endif
    }

    func cgsSpaces() -> [UInt64] {
        #if APP_STORE
            return []
        #else
            let arr: CFArray = [NSNumber(value: UInt32(self))] as CFArray
            guard let spaces = CGSCopySpacesForWindows(CGSMainConnectionID(), kCGSAllSpacesMask, arr) as? [NSNumber] else { return [] }
            return spaces.map(\.uint64Value)
        #endif
    }
}
