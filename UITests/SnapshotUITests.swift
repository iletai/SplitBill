import XCTest

/// App Store screenshots (`bundle exec fastlane snapshot`); devices/languages in fastlane/Snapfile.
/// Each shot launches fresh with the demo groups (`-seedDemo`), so no state leaks and lists are never empty.
/// Not MainActor: default isolation would change the XCTestCase inits, which are nonisolated.
final nonisolated class SnapshotUITests: XCTestCase {
    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testCaptureScreenshots() throws {
        shot("01-home") { _ in }
        shot("02-scan") { app in
            self.openDemoGroup(app)
            app.buttons["group.scan"].tap()
            XCTAssertTrue(app.buttons["scan.manual"].waitForExistence(timeout: 10))
        }
        shot("03-review", extra: ["-scanDemo"]) { app in
            self.openDemoGroup(app)
            app.buttons["group.scan"].tap()
            XCTAssertTrue(app.buttons["review.splitItems"].waitForExistence(timeout: 10))
        }
        shot("04-assign", extra: ["-scanDemo"]) { app in
            self.openDemoGroup(app)
            app.buttons["group.scan"].tap()
            app.buttons["review.splitItems"].tap()
            XCTAssertTrue(app.buttons["assign.done"].waitForExistence(timeout: 10))
            let everyone = app.buttons.matching(identifier: "assign.everyone")
            for index in 0..<min(3, everyone.count) { everyone.element(boundBy: index).tap() }
        }
        shot("05-balances") { app in
            self.openDemoGroup(app)
            app.buttons["group.balances"].tap()
            XCTAssertTrue(app.buttons["balances.transfer"].firstMatch.waitForExistence(timeout: 10))
        }
        shot("06-settle") { app in
            self.openDemoGroup(app)
            app.buttons["group.balances"].tap()
            app.buttons["balances.transfer"].firstMatch.tap()
            XCTAssertTrue(app.buttons["settle.markPaid"].waitForExistence(timeout: 10))
        }
        shot("07-dark", appearance: "dark") { _ in }
    }

    @MainActor
    private func openDemoGroup(_ app: XCUIApplication) {
        let card = app.buttons["group.Lẩu thứ Sáu"]
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        card.tap()
        XCTAssertTrue(app.buttons["group.scan"].waitForExistence(timeout: 10))
    }

    @MainActor
    private func shot(_ name: String, extra: [String] = [], appearance: String = "light",
                      navigate: (XCUIApplication) -> Void) {
        let app = XCUIApplication()
        setupSnapshot(app)
        app.launchArguments += ["-seedDemo", "-appAppearance", appearance, "-hasCompletedOnboarding", "YES"]
        app.launchArguments += extra
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        navigate(app)
        snapshot(name)
        app.terminate()
    }
}
