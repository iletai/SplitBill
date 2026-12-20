import SplitBillCore
import SwiftUI

/// Language, and how bills are split by default: rounding step for VND.
struct SplitSettingsSection: View {
    @AppStorage(AppLanguage.storageKey) private var language = AppLanguage.system.rawValue
    @AppStorage(ExpenseDraft.roundingKey) private var rounding = 1000

    var body: some View {
        Section {
            Picker(selection: $language) {
                ForEach(AppLanguage.allCases) { Text($0.titleKey).tag($0.rawValue) }
            } label: {
                Label("settings.language", systemImage: "globe")
            }
            .onChange(of: language) { _, value in AppLanguage(rawValue: value)?.apply() }
            .accessibilityIdentifier("settings.language")
            Picker(selection: $rounding) {
                Text("settings.rounding.none").tag(1)
                Text(verbatim: "500 đ").tag(500)
                Text(verbatim: "1.000 đ").tag(1000)
                Text(verbatim: "5.000 đ").tag(5000)
            } label: {
                Label("settings.rounding", systemImage: "plusminus")
            }
            .accessibilityIdentifier("settings.rounding")
        } header: {
            Text("settings.general")
        } footer: {
            Text("settings.rounding.footer")
        }
    }
}
