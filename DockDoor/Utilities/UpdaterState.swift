import AppKit
import SwiftUI

enum UpdateChannel: String, CaseIterable {
    case stable
    case beta

    var displayName: String {
        switch self {
        case .stable:
            String(localized: "Stable")
        case .beta:
            String(localized: "Beta")
        }
    }
}

final class UpdaterState: ObservableObject {
    @Published var canCheckForUpdates: Bool = true
    @Published var lastUpdateCheckDate: Date?
    @Published var currentVersion: String
    @Published var isAutomaticChecksEnabled: Bool = false
    @Published var updateChannel: UpdateChannel = .stable {
        didSet {
            if updateChannel != oldValue {
                switchUpdateChannel(to: updateChannel)
            }
        }
    }

    @Published var updateStatus: UpdateStatus = .noUpdates {
        didSet {
            print("UpdaterState: updateStatus changed to: \(updateStatus)")
        }
    }

    enum UpdateStatus: Equatable {
        case noUpdates
        case checking
        case available(version: String, publishedDate: Date?, releaseNotes: String?)
        case error(String)

        static func == (lhs: UpdateStatus, rhs: UpdateStatus) -> Bool {
            switch (lhs, rhs) {
            case (.noUpdates, .noUpdates):
                true
            case (.checking, .checking):
                true
            case let (.available(lVersion, _, _), .available(rVersion, _, _)):
                lVersion == rVersion
            case let (.error(lMsg), .error(rMsg)):
                lMsg == rMsg
            default:
                false
            }
        }
    }

    var anUpdateIsAvailable: Bool {
        if case .available = updateStatus {
            return true
        }
        return false
    }

    init() {
        currentVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "Unknown"
        canCheckForUpdates = true

        if let savedChannelRaw = UserDefaults.standard.string(forKey: "updateChannel"),
           let savedChannel = UpdateChannel(rawValue: savedChannelRaw)
        {
            updateChannel = savedChannel
        }
    }

    func checkForUpdates() {
        lastUpdateCheckDate = Date()
        let opened = NSWorkspace.shared.open(URL(string: "macappstore://showUpdatesPage")!)
        updateStatus = opened
            ? .error(String(localized: "Opened the App Store Updates page."))
            : .error(String(localized: "Open the App Store and check updates manually."))
    }

    func toggleAutomaticChecks() {
        // No-op: Mac App Store builds are updated via the App Store.
    }

    private func switchUpdateChannel(to channel: UpdateChannel) {
        UserDefaults.standard.set(channel.rawValue, forKey: "updateChannel")
        updateStatus = .noUpdates

        print("UpdaterState: Switched to \(channel.displayName) channel")
    }
}
