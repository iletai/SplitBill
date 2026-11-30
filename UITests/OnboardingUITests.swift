import XCTest

/// Baseline flow: onboarding is first-run only; Settings reaches Help and About.
final nonisolated class OnboardingUITests: XCTestCase {
    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testSkipOnboardingReachesHome() throws {
        let app = XCUIApplication()
        // Clears the persisted flag so the app starts on the first-run tour.
        app.launchArguments += ["-resetOnboarding"]
        app.launch()

        XCTAssertTrue(app.buttons["onboarding.primary"].waitForExistence(timeout: 10))
        app.buttons["onboarding.skip"].tap()
        XCTAssertTrue(app.tabBars.buttons.element(boundBy: 2).waitForExistence(timeout: 10))
    }

    @MainActor
    func testSettingsOpensHelpAndAbout() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-hasCompletedOnboarding", "YES"]
        app.launch()

        app.tabBars.buttons.element(boundBy: 2).tap()
        reveal(app.buttons["settings.help"], in: app)
        app.buttons["settings.help"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["help.root"].waitForExistence(timeout: 10))

        app.buttons["BackButton"].tap()
        reveal(app.buttons["settings.about"], in: app)
        app.buttons["settings.about"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["about.root"].waitForExistence(timeout: 10))
    }

    /// Form rows below the fold are not in the accessibility tree until scrolled into view.
    @MainActor
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<5 where !element.exists || !element.isHittable { app.swipeUp() }
        XCTAssertTrue(element.waitForExistence(timeout: 5))
    }
}
