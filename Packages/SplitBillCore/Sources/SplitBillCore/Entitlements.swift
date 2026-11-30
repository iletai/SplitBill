import Foundation

public enum ProFeature: String, Sendable, CaseIterable {
    case unlimitedScans, liveSharedScan, exportCSV, exportPDF, charts, multiCurrency, themes
    case households, manualExpenses   // always free
}

/// Free-vs-Pro rules, independent of StoreKit (the app passes `isPro`).
public struct EntitlementPolicy: Sendable {
    public var freeScansPerMonth: Int

    public init(freeScansPerMonth: Int = 5) {
        self.freeScansPerMonth = freeScansPerMonth
    }

    public func isAvailable(_ feature: ProFeature, isPro: Bool) -> Bool {
        switch feature {
        case .households, .manualExpenses: true
        default: isPro
        }
    }

    public func remainingScans(quota: ScanQuota, isPro: Bool, now: Date, calendar: Calendar) -> Int {
        isPro ? .max : max(0, freeScansPerMonth - quota.used(in: now, calendar: calendar))
    }

    public func canScan(quota: ScanQuota, isPro: Bool, now: Date, calendar: Calendar) -> Bool {
        remainingScans(quota: quota, isPro: isPro, now: now, calendar: calendar) > 0
    }
}

/// Scans used per calendar month ("yyyy-MM" in the injected calendar's time zone). Persist as JSON.
public struct ScanQuota: Codable, Equatable, Sendable {
    public private(set) var counts: [String: Int] = [:]

    public init() {}

    public func used(in date: Date, calendar: Calendar) -> Int { counts[Self.key(date, calendar)] ?? 0 }

    public mutating func record(_ date: Date, calendar: Calendar) {
        counts[Self.key(date, calendar), default: 0] += 1
    }

    private static func key(_ date: Date, _ calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.year, .month], from: date)
        return String(format: "%04d-%02d", parts.year ?? 0, parts.month ?? 0)
    }
}
