import AppKit
import SwiftUI

struct SupportLinksSection: View {
    @EnvironmentObject private var storeManager: StoreManager
    @State private var showProUpgrade: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            SettingsActionRow(
                title: storeManager.isPro ? "Manage DockDoor Pro" : "Upgrade to DockDoor Pro",
                description: LocalizedStringKey(storeManager.proMarketingText ?? "Subscribe to unlock DockDoor Pro"),
                icon: "sparkles",
                iconColor: .purple
            ) {
                if storeManager.isPro {
                    if let url = URL(string: "https://apps.apple.com/account/subscriptions") {
                        NSWorkspace.shared.open(url)
                    }
                } else {
                    showProUpgrade = true
                }
            }

            Divider().padding(.leading, 40)

            SettingsActionRow(
                title: "Restore Purchases",
                description: "Use if you already purchased on this Apple ID",
                icon: "arrow.clockwise",
                iconColor: .blue
            ) {
                Task { await storeManager.restorePurchases() }
            }

            Divider().padding(.leading, 40)

            SettingsLinkRow(
                title: "Request a Feature",
                description: "Suggest new features to make DockDoor better",
                icon: "lightbulb.fill",
                destination: URL(string: "https://github.com/ejbills/DockDoor/issues/new?assignees=&labels=enhancement&projects=&template=feature_request.md&title=%5BFR%5D")!,
                iconColor: .yellow
            )

            Divider().padding(.leading, 40)

            SettingsLinkRow(
                title: "Contribute Translation",
                description: "Help make DockDoor available in your language",
                icon: "globe",
                destination: URL(string: "https://crowdin.com/project/dockdoor/invite?h=895e3c085646d3c07fa36a97044668e02149115")!,
                iconColor: .blue
            )
        }
        .sheet(isPresented: $showProUpgrade) {
            ProUpgradeView()
        }
        .task { storeManager.start() }
    }
}
