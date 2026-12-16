import SwiftUI

/// Data and privacy: separate switches for usage analytics and crash reports (Firebase). Both default on.
struct DataPrivacyView: View {
    @AppStorage(AnalyticsService.enabledKey) private var analytics = true
    @AppStorage(AnalyticsService.crashKey) private var crash = true

    var body: some View {
        Form {
            Section {
                Text("dp.lead").foregroundStyle(Color(.inkSecondary))
            }
            Section {
                Toggle("dp.analytics", isOn: $analytics).frame(minHeight: 44).accessibilityIdentifier("dp.analytics")
            } footer: {
                Text("dp.analytics.note")
            }
            Section {
                Toggle("dp.crash", isOn: $crash).frame(minHeight: 44).accessibilityIdentifier("dp.crash")
            } footer: {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text("dp.crash.note")
                    Text("dp.crash.restart")
                }
            }
            Section {
                Label("dp.noads", systemImage: "eye.slash")
                Label("dp.local", systemImage: "iphone")
            }
            .font(.subheadline)
            .foregroundStyle(Color(.inkSecondary))
        }
        .scrollContentBackground(.hidden)
        .canvasBackground()
        .navigationTitle("dp.title")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
        .onChange(of: analytics) { _, value in AnalyticsService.shared.setEnabled(value) }
        .onChange(of: crash) { _, value in AnalyticsService.shared.setCrashEnabled(value) }
    }
}
