import XCTest

/// One continuous walk through the app for App Review's screen recording (appstore-screenshots.yml mode=record).
/// Skipped unless `REVIEW_DEMO=1` (passed as TEST_RUNNER_REVIEW_DEMO), so normal test runs never pay for it.
/// Not MainActor: default isolation would change the XCTestCase inits, which are nonisolated.
final nonisolated class ReviewDemoUITests: XCTestCase {
    @MainActor
    override func setUp() async throws {
        continueAfterFailure = true   // a missed anchor should not cut the recording short
        try XCTSkipUnless(ProcessInfo.processInfo.environment["REVIEW_DEMO"] == "1", "recording runs only in CI")
    }

    @MainActor
    func testWalkthrough() {
        let app = XCUIApplication()
        app.launchArguments += ["-seedDemo", "-scanDemo", "-resetOnboarding",
                                "-AppleLanguages", "(en)", "-AppleLocale", "en_VN"]
        app.launch()
        pause(2)

        // First run: the short intro, then Home.
        let primary = app.buttons["onboarding.primary"]
        for _ in 0..<5 where primary.waitForExistence(timeout: 3) { primary.tap(); pause(1.2) }
        pause(2)

        // Group -> scan a receipt (demo receipt stands in for the camera) -> check items.
        let group = app.buttons["group.Lẩu thứ Sáu"]
        if group.waitForExistence(timeout: 10) { group.tap() }
        pause(2)
        tap(app.buttons["group.scan"]); pause(3)
        app.swipeUp(); pause(1.5); app.swipeDown(); pause(1.5)

        // Split by item: tap who had what.
        tap(app.buttons["review.splitItems"]); pause(2)
        let everyone = app.buttons.matching(identifier: "assign.everyone")
        for index in 0..<min(6, everyone.count) { everyone.element(boundBy: index).tap(); pause(0.6) }
        app.swipeUp(); pause(2)
        tap(app.buttons["assign.done"]); pause(2)
        if app.buttons["finish.save"].waitForExistence(timeout: 5) { app.buttons["finish.save"].tap() }
        pause(2.5)

        // Balances -> settle with a VietQR code.
        if app.buttons["group.balances"].waitForExistence(timeout: 5) { app.buttons["group.balances"].tap() }
        pause(2.5)
        tap(app.buttons["balances.transfer"].firstMatch); pause(3)
        app.navigationBars.buttons.element(boundBy: 0).tap(); pause(1)
        app.navigationBars.buttons.element(boundBy: 0).tap(); pause(1)
        app.navigationBars.buttons.element(boundBy: 0).tap(); pause(1.5)

        // Settings: language, appearance, Pro plans with Restore Purchases, help.
        app.tabBars.buttons.element(boundBy: 2).tap(); pause(2)
        app.swipeUp(); pause(1.5)
        let plans = app.buttons["settings.viewPlans"]
        for _ in 0..<4 where !(plans.exists && plans.isHittable) { app.swipeUp() }
        tap(plans); pause(3)
        app.swipeUp(); pause(2)
        tap(app.buttons["paywall.close"]); pause(1.5)
        let help = app.buttons["settings.help"]
        for _ in 0..<4 where !(help.exists && help.isHittable) { app.swipeUp() }
        tap(help); pause(3)
    }

    @MainActor
    private func tap(_ element: XCUIElement) {
        if element.waitForExistence(timeout: 8) { element.tap() }
    }

    @MainActor
    private func pause(_ seconds: TimeInterval) {
        _ = XCTWaiter.wait(for: [XCTestExpectation(description: "pause")], timeout: seconds)
    }
}
