import Foundation
import SplitBillCore

/// Persists the monthly scan counter in UserDefaults (on device only).
enum ScanQuotaStore {
    private static let key = "scanQuota"
    static let policy = EntitlementPolicy()

    static func load(_ defaults: UserDefaults = .standard) -> ScanQuota {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(ScanQuota.self, from: $0) } ?? ScanQuota()
    }

    static func recordScan(_ defaults: UserDefaults = .standard, now: Date = Date()) {
        var quota = load(defaults)
        quota.record(now, calendar: .current)
        defaults.set(try? JSONEncoder().encode(quota), forKey: key)
    }

    static func remaining(isPro: Bool, now: Date = Date()) -> Int {
        policy.remainingScans(quota: load(), isPro: isPro, now: now, calendar: .current)
    }
}
