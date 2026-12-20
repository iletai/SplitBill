import SwiftUI

/// In-app language: follow the phone, or force Vietnamese / English. SwiftUI text switches at once through the
/// environment locale; strings built in code follow `AppleLanguages`, which the system reads on the next launch.
enum AppLanguage: String, CaseIterable, Identifiable {
    case system, vi, en

    static let storageKey = "appLanguage"
    var id: String { rawValue }

    var locale: Locale? {
        switch self {
        case .system: nil
        case .vi: Locale(identifier: "vi_VN")
        case .en: Locale(identifier: "en_US")
        }
    }

    var titleKey: LocalizedStringKey {
        switch self {
        case .system: "language.system"
        case .vi: "language.vi"
        case .en: "language.en"
        }
    }

    /// Writes the per-app language the system uses for `String(localized:)` and system UI on the next launch.
    func apply() {
        switch self {
        case .system: UserDefaults.standard.removeObject(forKey: "AppleLanguages")
        case .vi, .en: UserDefaults.standard.set([rawValue], forKey: "AppleLanguages")
        }
    }
}
