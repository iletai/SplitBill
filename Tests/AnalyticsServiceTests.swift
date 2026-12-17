import Foundation
import SplitBillCore
import Testing
@testable import SplitBill

@MainActor
private final class FakeBackend: AnalyticsBackend {
    var configured = 0
    var analytics: [Bool] = []
    var crash: [Bool] = []
    var logged: [(name: String, parameters: [String: String])] = []

    func configure() { configured += 1 }
    func setAnalyticsEnabled(_ enabled: Bool) { analytics.append(enabled) }
    func setCrashReportsEnabled(_ enabled: Bool) { crash.append(enabled) }
    func log(_ name: String, parameters: [String: String]) { logged.append((name, parameters)) }
}

@MainActor
struct AnalyticsServiceTests {
    private func defaults() throws -> UserDefaults {
        let suite = "analytics-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    @Test func withoutTheConfigFileEverythingIsANoOp() throws {
        let backend = FakeBackend()
        let service = AnalyticsService(backend: backend, hasConfigFile: false, defaults: try defaults())
        service.start()
        service.log(.scanStarted)
        service.setEnabled(false)
        service.setEnabled(true)
        #expect(backend.configured == 0)
        service.setCrashEnabled(false)
        #expect(backend.analytics.isEmpty)
        #expect(backend.crash.isEmpty)
        #expect(backend.logged.isEmpty)
    }

    @Test func startConfiguresOnceAndAppliesTheStoredChoice() throws {
        let store = try defaults()
        store.set(false, forKey: AnalyticsService.enabledKey)
        let backend = FakeBackend()
        let service = AnalyticsService(backend: backend, hasConfigFile: true, defaults: store)
        service.start()
        service.start()
        #expect(backend.configured == 1)
        #expect(backend.analytics == [false])
        #expect(backend.crash == [true])   // the two switches are independent
        service.log(.groupCreated)
        #expect(backend.logged.isEmpty)
    }

    @Test func optOutStopsEventsAndSwitchesCollectionOff() throws {
        let backend = FakeBackend()
        let service = AnalyticsService(backend: backend, hasConfigFile: true, defaults: try defaults())
        service.start()
        #expect(service.isEnabled)
        service.log(.paywallViewed)
        service.setEnabled(false)
        service.log(.settleQRShown)
        service.setEnabled(true)
        service.log(.groupCreated)
        #expect(backend.logged.map(\.name) == ["paywall_viewed", "group_created"])
        #expect(backend.analytics == [true, false, true])
        service.setCrashEnabled(false)
        #expect(backend.crash == [true, false])
        #expect(!service.isCrashEnabled)
        service.log(.groupCreated)
        #expect(backend.logged.count == 3)   // opting out of crash reports does not stop analytics
    }

    @Test func eventsCarryNoPersonalData() {
        let events: [AnalyticsEvent] = [.scanStarted, .scanSucceeded(itemCount: 12), .scanFailed, .expenseAdded(mode: .items),
                                        .groupCreated, .settleQRShown, .paywallViewed, .purchase(productID: "com.iletai.splitbill.pro.yearly")]
        #expect(events.map(\.name) == ["scan_started", "scan_succeeded", "scan_failed", "expense_added", "group_created",
                                       "settle_qr_shown", "paywall_viewed", "purchase"])
        #expect(events[1].parameters == ["items": "11+"])
        #expect(events[3].parameters == ["split_mode": "items"])
        #expect(events[7].parameters == ["plan": "yearly"])
        #expect(AnalyticsEvent.purchase(productID: "weird.id.with.name").parameters == ["plan": "other"])
        #expect(events.allSatisfy { $0.name.count <= 40 })
    }

    @Test func sharedServiceIsInactiveInTheTestHost() {
        // No GoogleService-Info.plist is bundled in this repo: the real service must not have configured Firebase.
        AnalyticsService.shared.log(.scanStarted)
        #expect(Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist") == nil)
    }
}
