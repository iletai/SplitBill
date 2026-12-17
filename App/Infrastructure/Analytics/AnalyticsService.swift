import FirebaseAnalytics
import FirebaseCore
import FirebaseCrashlytics
import Foundation
import SplitBillCore

/// What the app reports. Names and parameters never carry PII: no amounts, member/group names, notes or ids.
enum AnalyticsEvent: Equatable {
    case scanStarted
    case scanSucceeded(itemCount: Int)
    case scanFailed
    case expenseAdded(mode: SplitMode)
    case groupCreated
    case settleQRShown
    case paywallViewed
    case purchase(productID: String)

    var name: String {
        switch self {
        case .scanStarted: "scan_started"
        case .scanSucceeded: "scan_succeeded"
        case .scanFailed: "scan_failed"
        case .expenseAdded: "expense_added"
        case .groupCreated: "group_created"
        case .settleQRShown: "settle_qr_shown"
        case .paywallViewed: "paywall_viewed"
        case .purchase: "purchase"
        }
    }

    var parameters: [String: String] {
        switch self {
        case .scanSucceeded(let count): ["items": count <= 5 ? "1-5" : count <= 10 ? "6-10" : "11+"]
        case .expenseAdded(let mode): ["split_mode": mode.rawValue]
        // "<bundle id>.pro.monthly" -> "monthly"; anything unexpected is not forwarded verbatim.
        case .purchase(let id): ["plan": ["monthly", "yearly", "lifetime"].first { id.hasSuffix(".pro.\($0)") } ?? "other"]
        default: [:]
        }
    }
}

/// Seam over the Firebase SDK so the opt-out and no-op rules are testable without it.
@MainActor
protocol AnalyticsBackend {
    func configure()
    func setAnalyticsEnabled(_ enabled: Bool)
    func setCrashReportsEnabled(_ enabled: Bool)
    func log(_ name: String, parameters: [String: String])
}

@MainActor
struct FirebaseBackend: AnalyticsBackend {
    func configure() { FirebaseApp.configure() }

    func setAnalyticsEnabled(_ enabled: Bool) { Analytics.setAnalyticsCollectionEnabled(enabled) }

    func setCrashReportsEnabled(_ enabled: Bool) { Crashlytics.crashlytics().setCrashlyticsCollectionEnabled(enabled) }

    func log(_ name: String, parameters: [String: String]) {
        Analytics.logEvent(name, parameters: parameters)
    }
}

/// Analytics + Crashlytics behind one switch. A safe no-op until `GoogleService-Info.plist` is in the bundle
/// (it is owner-provided and gitignored), and silent whenever the user opted out in Settings.
@MainActor
final class AnalyticsService {
    static let enabledKey = "analyticsEnabled"
    static let crashKey = "crashReportsEnabled"
    static let shared = AnalyticsService(backend: FirebaseBackend(),
                                         hasConfigFile: Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist") != nil)

    private let backend: AnalyticsBackend
    private let hasConfigFile: Bool
    private let defaults: UserDefaults
    private var started = false

    init(backend: AnalyticsBackend, hasConfigFile: Bool, defaults: UserDefaults = .standard) {
        self.backend = backend
        self.hasConfigFile = hasConfigFile
        self.defaults = defaults
    }

    /// Opt-out: collection is on until the user turns it off.
    var isEnabled: Bool { defaults.object(forKey: Self.enabledKey) as? Bool ?? true }
    var isCrashEnabled: Bool { defaults.object(forKey: Self.crashKey) as? Bool ?? true }

    /// Call once at launch. Firebase is configured only when the plist exists (`configure()` would crash without it).
    func start() {
        guard hasConfigFile, !started else {
            if !hasConfigFile { Log.analytics.info("Analytics off: GoogleService-Info.plist missing") }
            return
        }
        backend.configure()
        started = true
        backend.setAnalyticsEnabled(isEnabled)
        backend.setCrashReportsEnabled(isCrashEnabled)
    }

    func setEnabled(_ enabled: Bool) {
        defaults.set(enabled, forKey: Self.enabledKey)
        if started { backend.setAnalyticsEnabled(enabled) }
    }

    /// Crashlytics applies a change on the next launch (the Settings screen says so).
    func setCrashEnabled(_ enabled: Bool) {
        defaults.set(enabled, forKey: Self.crashKey)
        if started { backend.setCrashReportsEnabled(enabled) }
    }

    func log(_ event: AnalyticsEvent) {
        guard started, isEnabled else { return }
        backend.log(event.name, parameters: event.parameters)
    }
}
