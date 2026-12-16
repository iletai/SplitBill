import StoreKit
import SwiftUI

/// Apple's SubscriptionStoreView (monthly / yearly, restore, offers) with SplitBill marketing on top and the
/// lifetime unlock underneath. Prices always come from StoreKit. Privacy and Terms are required by App Review 3.1.2.
struct PaywallView: View {
    var limitReached = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.isPro) private var isPro
    @State private var availability = Availability.loading
    @State private var attempt = 0

    private enum Availability { case loading, ready, unavailable }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    hero
                    if limitReached {
                        Text("pw.limit \(ScanQuotaStore.policy.freeScansPerMonth) \(ScanQuotaStore.policy.freeScansPerMonth)")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(Color(.lanternInk))
                            .multilineTextAlignment(.center)
                    }
                    features
                    plans
                    Text("pw.autorenew").font(.footnote).foregroundStyle(Color(.inkMeta)).multilineTextAlignment(.center)
                    legalLinks
                }
                .padding(Spacing.lg)
            }
            .canvasBackground()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("common.close") { dismiss() }.accessibilityIdentifier("paywall.close")
                }
            }
            .onChange(of: isPro) { _, nowPro in if nowPro { dismiss() } }
            .task(id: attempt) { await loadProducts() }
            .onAppear { AnalyticsService.shared.log(.paywallViewed) }
            .onInAppPurchaseCompletion { product, result in
                if case .success(.success) = result { AnalyticsService.shared.log(.purchase(productID: product.id)) }
            }
        }
    }

    @ViewBuilder
    private var plans: some View {
        switch availability {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, minHeight: 160).accessibilityLabel("common.loading")
        case .unavailable:
            VStack(spacing: Spacing.md) {
                Image(systemName: "bag.badge.questionmark").font(.largeTitle).foregroundStyle(Color(.inkMeta)).accessibilityHidden(true)
                Text("pw.unavail.title").font(.headline)
                Text("pw.unavail.body").font(.subheadline).foregroundStyle(Color(.inkSecondary))
                    .multilineTextAlignment(.center)
                Button("common.retry") { attempt += 1 }.buttonStyle(.lantern).accessibilityIdentifier("paywall.retry")
                Button("pw.restore") { Task { try? await AppStore.sync() } }.buttonStyle(.soft)
            }
            .frame(maxWidth: .infinity)
            .card()
        case .ready:
            SubscriptionStoreView(groupID: Store.groupID)
                .subscriptionStoreControlStyle(.prominentPicker)
                .subscriptionStoreButtonLabel(.multiline)
                .storeButton(.visible, for: .restorePurchases)
                .storeButton(.hidden, for: .cancellation)
                .containerBackground(.clear, for: .subscriptionStore)
                .frame(minHeight: 420)
            ProductView(id: Store.lifetimeID) { Image(systemName: "infinity").font(.title) }
                .productViewStyle(.compact)
                .card()
        }
    }

    /// Prices come from StoreKit; no products (offline, not configured) shows a localized error with Try again.
    private func loadProducts() async {
        availability = .loading
        let base = AppConfiguration.bundleIdentifier
        let products = try? await Product.products(for: ["monthly", "yearly", "lifetime"].map { "\(base).pro.\($0)" })
        availability = (products ?? []).isEmpty ? .unavailable : .ready
    }

    private var hero: some View {
        VStack(spacing: Spacing.sm) {
            Image(.paywallHero).resizable().scaledToFit().frame(maxHeight: 180).accessibilityHidden(true)
            Text("pw.title").displayFont(.largeTitle)
            Text("pw.subtitle").foregroundStyle(Color(.inkSecondary)).multilineTextAlignment(.center)
        }
    }

    private var features: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            ForEach(["pw.f1", "pw.f2", "pw.f3", "pw.f4", "pw.f5", "pw.f6"], id: \.self) { key in
                Label {
                    Text(LocalizedStringKey(key)).foregroundStyle(Color(.ink))
                } icon: {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Color(.owed))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    @ViewBuilder
    private var legalLinks: some View {
        HStack(spacing: Spacing.lg) {
            if let url = AppConfiguration.privacyURL { Link("pw.privacy", destination: url) }
            if let url = AppConfiguration.termsURL { Link("pw.terms", destination: url) }
        }
        .font(.footnote)
        .frame(minHeight: 44)
    }
}

#Preview {
    PaywallView()
}
