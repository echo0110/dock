import Cocoa

extension CGWindowID {
    func windowTitle() -> String? {
        guard let list = CGWindowListCopyWindowInfo([.optionIncludingWindow], self) as? [[String: AnyObject]],
              let first = list.first
        else { return nil }
        return first[kCGWindowName as String] as? String
    }
}
