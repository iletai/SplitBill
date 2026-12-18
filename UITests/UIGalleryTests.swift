import XCTest

/// Feeds the CI "UI Screenshot Gallery" (`.github/workflows/ui-gallery.yml`): every screen in light and dark,
/// attached as `<screen>--<variant>` (parsed by `scripts/ui-gallery/gallery.py`).
/// Add one `shoot("name")` per screen you want to see on every run page; keep the list short.
/// Skipped unless `TEST_RUNNER_UI_GALLERY=1` is set, so the normal unit/UI test run does not pay for it.
/// Not MainActor: default isolation would change the XCTestCase inits, which are nonisolated.
final nonisolated class UIGalleryTests: XCTestCase {
    @MainActor
    override func setUp() async throws {
        continueAfterFailure = true  // a missing anchor still leaves the screenshot showing the bug
        try XCTSkipUnless(ProcessInfo.processInfo.environment["UI_GALLERY"] == "1", "gallery runs only in ui-gallery.yml")
    }

    // MARK: Screens (one shoot per screen; ids are accessibilityIdentifiers in App/Features)

    @MainActor
    func testGroups() {
        shoot("groups") { _ in }
    }

    @MainActor
    func testGroupDetail() {
        shoot("group-detail") { app in openDemoGroup(app) }
    }

    @MainActor
    func testGroupEdit() {
        shoot("group-edit") { app in
            app.buttons["groups.add"].tap()
            XCTAssertTrue(app.textFields["group.name"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testExpenseNew() {
        shoot("expense-new") { app in
            openDemoGroup(app)
            app.buttons["group.add"].tap()
            XCTAssertTrue(app.buttons["expense.save"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testExpenseDetail() {
        shoot("expense-detail") { app in
            openDemoGroup(app)
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Lẩu thứ Sáu,'")).firstMatch.tap()
            XCTAssertTrue(app.buttons["expense.edit"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testActivity() {
        shoot("activity") { app in
            app.tabBars.buttons.element(boundBy: 1).tap()
            XCTAssertTrue(app.navigationBars.firstMatch.waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testSettings() {
        shoot("settings") { app in
            app.tabBars.buttons.element(boundBy: 2).tap()
            XCTAssertTrue(app.navigationBars.firstMatch.waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testHelp() {
        shoot("help") { app in
            app.tabBars.buttons.element(boundBy: 2).tap()
            let help = app.buttons["settings.help"]
            for _ in 0..<5 where !(help.exists && help.isHittable) { app.swipeUp() }
            help.tap()
            XCTAssertTrue(app.descendants(matching: .any)["help.root"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testAbout() {
        shoot("about") { app in
            app.tabBars.buttons.element(boundBy: 2).tap()
            let about = app.buttons["settings.about"]
            for _ in 0..<3 where !about.isHittable { app.swipeUp() }
            about.tap()
            XCTAssertTrue(app.descendants(matching: .any)["about.root"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testOnboarding() {
        shoot("onboarding", extra: ["-resetOnboarding"]) { app in
            XCTAssertTrue(app.buttons["onboarding.primary"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testBalances() {
        shoot("balances") { app in
            openDemoGroup(app)
            app.buttons["group.balances"].tap()
            XCTAssertTrue(app.buttons["balances.transfer"].firstMatch.waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testSettle() {
        shoot("settle") { app in
            openDemoGroup(app)
            app.buttons["group.balances"].tap()
            app.buttons["balances.transfer"].firstMatch.tap()
            XCTAssertTrue(app.buttons["settle.markPaid"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testSettlePaid() {
        shoot("settle-paid") { app in
            openDemoGroup(app)
            app.buttons["group.balances"].tap()
            app.buttons["balances.transfer"].firstMatch.tap()
            app.buttons["settle.markPaid"].tap()
            app.alerts.buttons.element(boundBy: 0).tap()   // confirm
            _ = XCTWaiter.wait(for: [XCTestExpectation(description: "stamp")], timeout: 1)
        }
    }

    @MainActor
    func testPerson() {
        shoot("person") { app in
            openDemoGroup(app)
            app.buttons["Bình"].firstMatch.tap()
            XCTAssertTrue(app.navigationBars.firstMatch.waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testInvite() {
        shoot("invite") { app in
            openDemoGroup(app)
            app.buttons["group.invite"].tap()
            XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'link' OR label CONTAINS[c] 'liên kết'")).firstMatch.waitForExistence(timeout: 10)
                          || app.navigationBars.firstMatch.waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testScan() {
        shoot("scan") { app in
            openDemoGroup(app)
            app.buttons["group.scan"].tap()
            XCTAssertTrue(app.buttons["scan.manual"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testReview() {
        shoot("review", extra: ["-scanDemo"]) { app in
            openDemoGroup(app)
            app.buttons["group.scan"].tap()
            XCTAssertTrue(app.buttons["review.splitItems"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testAssign() {
        shoot("assign", extra: ["-scanDemo"]) { app in
            openDemoGroup(app)
            app.buttons["group.scan"].tap()
            app.buttons["review.splitItems"].tap()
            XCTAssertTrue(app.buttons["assign.done"].waitForExistence(timeout: 10))
            let everyone = app.buttons.matching(identifier: "assign.everyone")
            for index in 0..<min(2, everyone.count) { everyone.element(boundBy: index).tap() }
        }
    }

    @MainActor
    func testEqualSplit() {
        shoot("equal-split", extra: ["-scanDemo"]) { app in
            openDemoGroup(app)
            app.buttons["group.scan"].tap()
            app.buttons["review.splitEqual"].tap()
            XCTAssertTrue(app.buttons["equal.next"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testPaywall() {
        shoot("paywall") { app in
            app.tabBars.buttons.element(boundBy: 2).tap()
            let plans = app.buttons["settings.viewPlans"]
            for _ in 0..<5 where !(plans.exists && plans.isHittable) { app.swipeUp() }
            plans.tap()
            XCTAssertTrue(app.buttons["paywall.close"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testExport() {
        shoot("export", extra: ["-forcePro", "YES"]) { app in
            openDemoGroup(app)
            app.buttons["group.menu"].tap()
            app.buttons["group.export"].tap()
            XCTAssertTrue(app.buttons["export.prepare"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    private func openDemoGroup(_ app: XCUIApplication) {
        let card = app.buttons["group.Lẩu thứ Sáu"]
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        card.tap()
        XCTAssertTrue(app.buttons["group.scan"].waitForExistence(timeout: 10))
    }

    /// Fresh launch per variant so no state leaks between shots; `navigate` drives the app to the screen.
    @MainActor
    private func shoot(_ screen: String, extra: [String] = [], navigate: (XCUIApplication) -> Void) {
        let locale = ProcessInfo.processInfo.environment["UI_GALLERY_LOCALE"] ?? "vi"
        for variant in ["light", "dark"] {
            let app = XCUIApplication()
            app.launchArguments += [
                "-seedDemo",                       // in-memory store with the demo groups
                "-appAppearance", variant,         // AppAppearance.storageKey
                "-AppleLanguages", "(\(locale))",
                "-AppleLocale", locale
            ]
            // The argument domain beats the reset flag, so the tour is only skipped when the shot is not the tour itself.
            if !extra.contains("-resetOnboarding") { app.launchArguments += ["-hasCompletedOnboarding", "YES"] }
            app.launchArguments += extra
            app.launch()
            XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
            navigate(app)
            _ = XCTWaiter.wait(for: [XCTestExpectation(description: "settle")], timeout: 1)  // bounded, lets transitions end

            let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            attachment.name = "\(screen)--\(variant)"
            attachment.lifetime = .keepAlways
            add(attachment)
        }
    }
}
