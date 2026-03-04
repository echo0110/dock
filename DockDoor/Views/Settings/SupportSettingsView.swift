import AppKit
import Defaults
import Foundation
import StoreKit
import SwiftUI

struct SupportSettingsView: View {
    @ObservedObject var updaterState: UpdaterState
    @StateObject private var permissionsChecker = PermissionsChecker()
    @EnvironmentObject private var storeManager: StoreManager
    @State private var showProUpgrade: Bool = false
    @Default(.autoOpenPermissionPagesOnLaunch) private var autoOpenPermissionPagesOnLaunch

    init(updaterState: UpdaterState) {
        self.updaterState = updaterState
    }

    var body: some View {
        let base = BaseSettingsView {
            VStack(alignment: .leading, spacing: 20) {
                #if !APP_STORE
                    proSection
                #endif
                permissionsSection
                updatesSection
//                acknowledgmentsSection
            }
        }

        #if APP_STORE
            base
        #else
            base
                .sheet(isPresented: $showProUpgrade) {
                    ProUpgradeView()
                }
                .task { storeManager.start() }
        #endif
    }

    private var proSection: some View {
        SettingsGroup(header: "DockDoor Pro", compact: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    SettingsIcon(systemName: "sparkles", color: .purple)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Status")
                            .font(.body)
                        Text(statusText)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    Button(storeManager.isPro ? "Manage" : "Upgrade") {
                        if storeManager.isPro {
                            if let url = URL(string: "https://apps.apple.com/account/subscriptions") {
                                NSWorkspace.shared.open(url)
                            }
                        } else {
                            showProUpgrade = true
                        }
                    }
                    .buttonStyle(AccentButtonStyle(small: true))
                }

                HStack(spacing: 10) {
                    Button("Restore Purchases") {
                        Task { await storeManager.restorePurchases() }
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button("View Plans") {
                        showProUpgrade = true
                    }
                    .buttonStyle(.plain)
                }

                if let message = storeManager.lastErrorMessage {
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
        }
    }

    private var statusText: String {
        switch storeManager.proState {
        case .none:
            "Not active. Start a 7-day free trial, then subscribe (monthly/yearly) or unlock Lifetime."
        case let .subscription(expiresAt):
            if let expiresAt {
                "Active until \(expiresAt.formatted(date: .abbreviated, time: .shortened))."
            } else {
                "Active subscription."
            }
        case .lifetime:
            "Lifetime unlocked."
        }
    }

    // MARK: - Permissions Section

    private var permissionsSection: some View {
        SettingsGroup(header: "Permissions", compact: true) {
            VStack(alignment: .leading, spacing: 0) {
                #if !APP_STORE
                    PermissionRow(
                        title: "Accessibility",
                        description: "Required for dock hover detection and window switcher hotkeys",
                        icon: "accessibility",
                        isGranted: permissionsChecker.accessibilityPermission,
                        action: { SystemPreferencesHelper.openAccessibilityPreferences() }
                    )

                    Divider().padding(.leading, 40)
                #endif

                PermissionRow(
                    title: "Screen Recording",
                    description: "Required for capturing window previews. Without this, only compact list view is available.",
                    icon: "record.circle",
                    isGranted: permissionsChecker.screenRecordingPermission,
                    action: { SystemPreferencesHelper.openScreenRecordingPreferences() }
                )
            }

            Divider().padding(.vertical, 10)

            VStack(alignment: .leading, spacing: 10) {
                Toggle("Auto-open permission pages on every launch", isOn: $autoOpenPermissionPagesOnLaunch)

                Text("When enabled, DockDoor prints the current app path in Console and opens Accessibility + Screen Recording settings every time it starts.")
                    .font(.caption)
                    .foregroundColor(.secondary)

                HStack {
                    Button("Run Now: Print Path + Open Permissions") {
                        SystemPreferencesHelper.printAppPathAndOpenPermissionPages()
                    }
                    .buttonStyle(AccentButtonStyle(small: true))

                    Spacer()
                }
            }

            Text("Changes to permissions require an app restart to take effect.")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.top, 8)
        }
    }

    // MARK: - Updates Section

    private var updatesSection: some View {
        SettingsGroup(header: "Updates") {
            VStack(alignment: .leading, spacing: 12) {
                // Current version
                HStack(spacing: 12) {
                    SettingsIcon(systemName: "checkmark.seal.fill", color: .green)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Current Version")
                            .font(.body)
                        Text("Version \(updaterState.currentVersion)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    updateStatusBadge
                }

                Divider().padding(.leading, 40)

                // Update channel
                HStack(spacing: 12) {
                    SettingsIcon(systemName: "arrow.triangle.branch", color: .blue)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Update Channel")
                            .font(.body)
                        Text("Choose between stable releases and beta versions")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    Picker("", selection: $updaterState.updateChannel) {
                        ForEach(UpdateChannel.allCases, id: \.self) { channel in
                            Text(channel.displayName).tag(channel)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 100)
                }

                Divider().padding(.leading, 40)

                // Check for updates
                HStack(spacing: 12) {
                    SettingsIcon(systemName: "arrow.triangle.2.circlepath", color: .orange)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Check for Updates")
                            .font(.body)
                        Text(lastCheckDescription)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    Button("Check Now") {
                        updaterState.checkForUpdates()
                    }
                    .buttonStyle(AccentButtonStyle(small: true))
                    .disabled(!updaterState.canCheckForUpdates)
                }

                Divider().padding(.leading, 40)

                // Automatic updates toggle
                HStack(spacing: 12) {
                    SettingsIcon(systemName: "clock.arrow.2.circlepath", color: .purple)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Automatic Updates")
                            .font(.body)
                        Text("Automatically check for updates in the background")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    Toggle("", isOn: Binding(
                        get: { updaterState.isAutomaticChecksEnabled },
                        set: { _ in updaterState.toggleAutomaticChecks() }
                    ))
                    .labelsHidden()
                }

                Divider().padding(.leading, 40)

                // Debug logging
                DebugLoggingRow()
            }
        }
    }

    private var lastCheckDescription: String {
        if let lastCheck = updaterState.lastUpdateCheckDate {
            "Last checked: \(lastCheck.formatted(date: .abbreviated, time: .shortened))"
        } else {
            "No recent checks"
        }
    }

    @ViewBuilder
    private var updateStatusBadge: some View {
        switch updaterState.updateStatus {
        case .noUpdates:
            Label("Up to date", systemImage: "checkmark.circle.fill")
                .font(.caption)
                .foregroundColor(.green)
        case .checking:
            ProgressView()
                .scaleEffect(0.7)
                .frame(width: 20, height: 20)
        case let .available(version, _, _):
            Label("v\(version) available", systemImage: "arrow.down.circle.fill")
                .font(.caption)
                .foregroundColor(.blue)
        case let .error(message):
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .font(.caption2)
                .foregroundColor(.red)
                .lineLimit(1)
        }
    }

    // MARK: - Acknowledgments Section

    private var acknowledgmentsSection: some View {
        SettingsGroup(header: "Acknowledgments") {
            VStack(alignment: .leading, spacing: 12) {
                // Community Contributors
                Text("Community Contributors")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)

                ContributorRow(
                    name: "illavoluntas",
                    detail: "Website, documentation, Discord moderation",
                    icon: "person.fill"
                )

                Divider()

                // Translation Contributors
                Text("Translation Contributors")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)

                VStack(spacing: 2) {
                    TranslatorRow(name: "Rocco 'Roccobot' Casadei", language: "Italian", profile: "Roccobot")
                    TranslatorRow(name: "favorsjewelry5", language: "Chinese Traditional", profile: "favorsjewelry5")
                    TranslatorRow(name: "Денис Єгоров", language: "Ukrainian", profile: "makedonsky47")
                    TranslatorRow(name: "HuangxinDong", language: "Chinese Simplified", profile: "HuangxinDong")
                    TranslatorRow(name: "don.julien.7", language: "German", profile: "JuGro1332")
                    TranslatorRow(name: "awaustin", language: "Chinese Simplified", profile: "awaustin")
                    TranslatorRow(name: "illavoluntas", language: "French", profile: "illavoluntas")
                }
            }
        }
    }
}

// MARK: - Helper Views

private struct PermissionRow: View {
    let title: LocalizedStringKey
    let description: LocalizedStringKey
    let icon: String
    let isGranted: Bool
    let action: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            SettingsIcon(systemName: icon, color: isGranted ? .green : .orange)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body)
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            HStack(spacing: 8) {
                Image(systemName: isGranted ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundColor(isGranted ? .green : .red)
                    .font(.callout)

                if !isGranted {
                    Button("Grant") {
                        action()
                    }
                    .buttonStyle(AccentButtonStyle(small: true))
                }
            }
        }
        .padding(.vertical, 2)
    }
}

private struct DebugLoggingRow: View {
    @Default(.debugMode) var debugMode

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                SettingsIcon(systemName: "ant.fill", color: .orange)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Debug Logging")
                        .font(.body)
                    Text("Capture performance metrics for troubleshooting")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Toggle("", isOn: $debugMode)
                    .labelsHidden()
            }

            if debugMode {
                HStack(spacing: 12) {
                    Button("Export Logs") {
                        if let url = DebugLogger.exportLogs() {
                            NSWorkspace.shared.activateFileViewerSelecting([url])
                        }
                    }
                    .buttonStyle(AccentButtonStyle(small: true))

                    Button("Clear Logs") {
                        DebugLogger.clearLogs()
                    }
                    .buttonStyle(AccentButtonStyle(small: true))
                }
                .padding(.leading, 40)
            }
        }
    }
}

private struct ContributorRow: View {
    let name: String
    let detail: String
    let icon: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(width: 16)

            Text(name)
                .font(.body)

            Spacer()

            Text(detail)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(1)
        }
        .padding(.vertical, 2)
    }
}

private struct TranslatorRow: View {
    let name: String
    let language: String
    let profile: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "globe")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(width: 16)

            Text(name)
                .font(.body)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(language)
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 120, alignment: .leading)

            Link(destination: URL(string: "https://crowdin.com/profile/\(profile)")!) {
                Image(systemName: "arrow.up.right.square")
                    .font(.system(size: 12))
                    .foregroundColor(.accentColor)
            }
        }
        .padding(.vertical, 2)
    }
}

enum StoreProductIDs {
    static let proMonthly = "com.ethanbills.DockDoor.pro.monthly"
    static let proYearly = "com.ethanbills.DockDoor.pro.yearly"
    static let proLifetime = "com.ethanbills.DockDoor.pro.lifetime"

    static let all: [String] = [
        proMonthly,
        proYearly,
        proLifetime,
    ]
}

@MainActor
final class StoreManager: ObservableObject {
    static let shared = StoreManager()

    enum ProState: Equatable {
        case none
        case subscription(expiresAt: Date?)
        case lifetime
    }

    @Published private(set) var products: [Product] = []
    @Published private(set) var proState: ProState = .none
    @Published private(set) var isLoadingProducts: Bool = false
    @Published private(set) var lastErrorMessage: String?

    private var updatesTask: Task<Void, Never>?

    var isPro: Bool {
        switch proState {
        case .none:
            false
        case .subscription, .lifetime:
            true
        }
    }

    func start() {
        guard updatesTask == nil else { return }

        updatesTask = Task { [weak self] in
            guard let self else { return }
            await listenForTransactions()
        }

        Task { [weak self] in
            guard let self else { return }
            await refresh()
        }
    }

    func refresh() async {
        await loadProducts()
        await refreshEntitlements()
    }

    func loadProducts() async {
        isLoadingProducts = true
        defer { isLoadingProducts = false }

        do {
            products = try await Product.products(for: StoreProductIDs.all)
            products.sort { lhs, rhs in
                StoreProductIDs.all.firstIndex(of: lhs.id) ?? 999 < (StoreProductIDs.all.firstIndex(of: rhs.id) ?? 999)
            }
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func purchase(_ product: Product) async {
        do {
            let result = try await product.purchase()
            switch result {
            case let .success(verificationResult):
                let transaction = try checkVerified(verificationResult)
                await transaction.finish()
                await refreshEntitlements()
            case .userCancelled, .pending:
                break
            @unknown default:
                break
            }
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func restorePurchases() async {
        do {
            try await AppStore.sync()
            await refreshEntitlements()
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func refreshEntitlements() async {
        var hasLifetime = false
        var latestExpiration: Date?

        for await result in Transaction.currentEntitlements {
            guard let transaction = try? checkVerified(result) else { continue }
            guard transaction.revocationDate == nil else { continue }

            switch transaction.productID {
            case StoreProductIDs.proLifetime:
                hasLifetime = true
            case StoreProductIDs.proMonthly, StoreProductIDs.proYearly:
                if let expiration = transaction.expirationDate {
                    if latestExpiration == nil || expiration > latestExpiration! {
                        latestExpiration = expiration
                    }
                } else {
                    latestExpiration = nil
                }
            default:
                break
            }
        }

        if hasLifetime {
            proState = .lifetime
            return
        }

        if let latestExpiration, latestExpiration > Date() {
            proState = .subscription(expiresAt: latestExpiration)
            return
        }

        proState = .none
    }

    private func listenForTransactions() async {
        for await result in Transaction.updates {
            guard let transaction = try? checkVerified(result) else { continue }
            await transaction.finish()
            await refreshEntitlements()
        }
    }
}

private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
    switch result {
    case let .verified(safe):
        safe
    case let .unverified(_, error):
        throw error
    }
}

struct SettingsActionRow: View {
    let title: LocalizedStringKey
    let description: LocalizedStringKey
    let icon: String
    var iconColor: Color = .accentColor
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                SettingsIcon(systemName: icon, color: iconColor)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)

                    Text(description)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 2)
        }
        .buttonStyle(.plain)
    }
}

struct ProUpgradeView: View {
    @EnvironmentObject private var storeManager: StoreManager

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("DockDoor Pro")
                    .font(.title2)
                    .fontWeight(.semibold)
                Text("7-day free trial, then subscription. Or unlock forever with Lifetime.")
                    .foregroundStyle(.secondary)
            }

            SettingsGroup(header: "Plans", compact: true) {
                VStack(alignment: .leading, spacing: 0) {
                    if storeManager.isLoadingProducts {
                        HStack(spacing: 12) {
                            SettingsIcon(systemName: "cart.fill", color: .purple)
                            Text("Loading plans?")
                                .foregroundStyle(.secondary)
                            Spacer()
                            ProgressView().scaleEffect(0.8)
                        }
                        .padding(.vertical, 8)
                    } else {
                        ForEach(storeManager.products) { product in
                            planRow(for: product)
                            if product.id != storeManager.products.last?.id {
                                Divider().padding(.leading, 40)
                            }
                        }
                    }
                }
            }

            SettingsGroup(header: "Manage", compact: true) {
                VStack(alignment: .leading, spacing: 0) {
                    SettingsActionRow(
                        title: "Restore Purchases",
                        description: "Use if you already purchased on this Apple ID",
                        icon: "arrow.clockwise",
                        iconColor: .blue
                    ) {
                        Task { await storeManager.restorePurchases() }
                    }

                    Divider().padding(.leading, 40)

                    SettingsActionRow(
                        title: "Manage Subscription",
                        description: "Change, cancel, or view your renewal date",
                        icon: "creditcard.fill",
                        iconColor: .green
                    ) {
                        if let url = URL(string: "https://apps.apple.com/account/subscriptions") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                }
            }

            if let message = storeManager.lastErrorMessage {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .padding(18)
        .frame(width: 520)
        .task { storeManager.start() }
    }

    private func planRow(for product: Product) -> some View {
        HStack(spacing: 12) {
            SettingsIcon(systemName: icon(for: product.id), color: iconColor(for: product.id))

            VStack(alignment: .leading, spacing: 2) {
                Text(product.displayName)
                    .font(.body)
                    .fontWeight(.medium)
                Text(product.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 6) {
                Text(product.displayPrice)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Button("Start") {
                    Task { await storeManager.purchase(product) }
                }
                .buttonStyle(AccentButtonStyle(small: true))
            }
        }
        .padding(.vertical, 8)
    }

    private func icon(for productID: String) -> String {
        switch productID {
        case StoreProductIDs.proMonthly:
            "calendar"
        case StoreProductIDs.proYearly:
            "calendar.badge.clock"
        case StoreProductIDs.proLifetime:
            "infinity"
        default:
            "cart.fill"
        }
    }

    private func iconColor(for productID: String) -> Color {
        switch productID {
        case StoreProductIDs.proMonthly:
            .purple
        case StoreProductIDs.proYearly:
            .indigo
        case StoreProductIDs.proLifetime:
            .orange
        default:
            .accentColor
        }
    }
}
