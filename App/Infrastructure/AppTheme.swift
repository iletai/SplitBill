import SwiftUI

/// Accent themes (Pro). Lantern is the default and free; the others tint controls and links.
enum AppTheme: String, CaseIterable, Identifiable {
    case lantern, jade, plum, sky

    static let storageKey = "appTheme"
    var id: String { rawValue }
    var isFree: Bool { self == .lantern }

    var tint: Color {
        switch self {
        case .lantern: Color(.lanternInk)
        case .jade: Color(.warn)
        case .plum: Color(.plum)
        case .sky: Color(.sky)
        }
    }

    var titleKey: LocalizedStringKey {
        switch self {
        case .lantern: "theme.lantern"
        case .jade: "theme.jade"
        case .plum: "theme.plum"
        case .sky: "theme.sky"
        }
    }
}
