import Foundation
import Testing
@testable import SplitBillCore

struct EntitlementTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh") ?? .gmt
        return calendar
    }

    private func date(_ iso: String) -> Date { ISO8601DateFormatter().date(from: iso) ?? .distantPast }

    @Test func freeUserHasScanAllowanceThenIsBlocked() {
        let policy = EntitlementPolicy(freeScansPerMonth: 3)
        var quota = ScanQuota()
        let now = date("2026-11-10T10:00:00+07:00")
        for _ in 0..<3 {
            #expect(policy.canScan(quota: quota, isPro: false, now: now, calendar: calendar))
            quota.record(now, calendar: calendar)
        }
        #expect(!policy.canScan(quota: quota, isPro: false, now: now, calendar: calendar))
        #expect(policy.remainingScans(quota: quota, isPro: false, now: now, calendar: calendar) == 0)
    }

    @Test func proIsUnlimited() {
        let policy = EntitlementPolicy(freeScansPerMonth: 1)
        var quota = ScanQuota()
        let now = date("2026-11-10T10:00:00+07:00")
        for _ in 0..<5 { quota.record(now, calendar: calendar) }
        #expect(policy.canScan(quota: quota, isPro: true, now: now, calendar: calendar))
    }

    @Test func quotaResetsOnNewMonthInLocalTimezone() {
        let policy = EntitlementPolicy(freeScansPerMonth: 1)
        var quota = ScanQuota()
        // 2026-11-30 16:30Z is 23:30 on Nov 30 in Vietnam; 17:10Z is already Dec 1 there (still Nov in UTC).
        quota.record(date("2026-11-30T16:30:00Z"), calendar: calendar)
        #expect(!policy.canScan(quota: quota, isPro: false, now: date("2026-11-30T16:45:00Z"), calendar: calendar))
        #expect(policy.canScan(quota: quota, isPro: false, now: date("2026-11-30T17:10:00Z"), calendar: calendar))
    }

    @Test func featureGating() {
        let policy = EntitlementPolicy()
        for feature in [ProFeature.liveSharedScan, .exportCSV, .exportPDF, .charts, .multiCurrency, .themes] {
            #expect(!policy.isAvailable(feature, isPro: false))
            #expect(policy.isAvailable(feature, isPro: true))
        }
        #expect(policy.isAvailable(.households, isPro: false))
        #expect(policy.isAvailable(.manualExpenses, isPro: false))
    }

    @Test func quotaRoundTripsThroughJSON() throws {
        var quota = ScanQuota()
        quota.record(date("2026-11-10T10:00:00+07:00"), calendar: calendar)
        let data = try JSONEncoder().encode(quota)
        #expect(try JSONDecoder().decode(ScanQuota.self, from: data) == quota)
    }
}
