import XCTest

/// Scan -> review -> assign -> finish on the demo bill (`-scanDemo` bypasses the camera, which the simulator lacks).
final nonisolated class ScanFlowUITests: XCTestCase {
    @MainActor
    func testScanDemoBillToSavedExpense() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-hasCompletedOnboarding", "YES", "-seedDemo", "-scanDemo"]
        app.launch()

        let card = app.buttons["group.Lẩu thứ Sáu"]
        XCTAssertTrue(card.waitForExistence(timeout: 15))
        card.tap()
        app.buttons["group.scan"].tap()

        XCTAssertTrue(app.buttons["review.splitItems"].waitForExistence(timeout: 10))
        app.buttons["review.splitItems"].tap()

        // Assign every item to everyone, then finish.
        XCTAssertTrue(app.buttons["assign.done"].waitForExistence(timeout: 10))
        let everyone = app.buttons.matching(identifier: "assign.everyone")
        let visibleLimit = app.frame.height - 280   // keep taps above the totals tray
        for index in 0..<everyone.count {
            let button = everyone.element(boundBy: index)
            for _ in 0..<6 where !(button.isHittable && button.frame.maxY < visibleLimit) { app.swipeUp(velocity: .slow) }
            button.tap()
        }
        XCTAssertTrue(app.buttons["assign.done"].isEnabled)
        app.buttons["assign.done"].tap()

        let title = app.textFields["finish.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        title.tap()
        title.clearAndType("Lẩu quét")
        app.buttons["finish.save"].tap()
        XCTAssertTrue(app.staticTexts["Lẩu quét"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testScanDemoBillSplitEqually() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-hasCompletedOnboarding", "YES", "-seedDemo", "-scanDemo"]
        app.launch()

        let card = app.buttons["group.Lẩu thứ Sáu"]
        XCTAssertTrue(card.waitForExistence(timeout: 15))
        card.tap()
        app.buttons["group.scan"].tap()

        XCTAssertTrue(app.buttons["review.splitEqual"].waitForExistence(timeout: 10))
        app.buttons["review.splitEqual"].tap()

        XCTAssertTrue(app.buttons["equal.next"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["equal.next"].isEnabled)
        app.buttons["equal.next"].tap()

        let title = app.textFields["finish.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        title.tap()
        title.clearAndType("Lẩu chia đều")
        app.buttons["finish.save"].tap()
        XCTAssertTrue(app.staticTexts["Lẩu chia đều"].waitForExistence(timeout: 10))
    }
}

private extension XCUIElement {
    func clearAndType(_ text: String) {
        if let current = value as? String, !current.isEmpty {
            typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count))
        }
        typeText(text)
    }
}
