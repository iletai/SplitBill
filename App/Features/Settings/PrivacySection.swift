import SwiftUI

/// Opt-out for anonymous usage statistics and crash reports (Firebase). On by default, off means nothing is sent.
struct PrivacySection: View {
    @AppStorage(AnalyticsService.enabledKey) private var enabled = true

    var body: some View {
        Section {
            Toggle("settings.analytics", isOn: $enabled)
                .frame(minHeight: 44)
                .accessibilityIdentifier("settings.analytics")
        } header: {
            Text("settings.privacy.header")
        } footer: {
            Text("settings.analytics.hint")
        }
        .onChange(of: enabled) { _, newValue in AnalyticsService.shared.setEnabled(newValue) }
    }
}
