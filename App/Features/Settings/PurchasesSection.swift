import BaseNavigationStack
import StoreKit
import SwiftUI

/// `--with storekit` adds this section to Settings. Restore Purchases is required by App Review 3.1.1.
struct PurchasesSection: View {
    @Environment(\.isPro) private var isPro
    @Environment(AppRouter.self) private var router

    var body: some View {
        Section("settings.purchases") {
            if !isPro {
                Button("settings.viewPlans") { _ = router.present(cover: .paywall) }
                    .accessibilityIdentifier("settings.viewPlans")
            }
            Button("settings.restorePurchases") {
                Task { try? await AppStore.sync() }
            }
            if isPro, let url = URL(string: "https://apps.apple.com/account/subscriptions") {
                Link("settings.manageSubscription", destination: url)
            }
        }
    }
}
