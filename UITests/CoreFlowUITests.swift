import XCTest

/// Core flow on the seeded demo store: open a group, add an expense with the VND keypad, see it in the feed.
final nonisolated class CoreFlowUITests: XCTestCase {
    @MainActor
    func testAddExpenseWithKeypad() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-hasCompletedOnboarding", "YES", "-seedDemo"]
        app.launch()

        let card = app.buttons["group.Lẩu thứ Sáu"]
        XCTAssertTrue(card.waitForExistence(timeout: 15))
        card.tap()
        app.buttons["group.add"].tap()

        let title = app.textFields["expense.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        title.tap()
        title.typeText("Cafe")
        app.navigationBars.firstMatch.tap()   // dismiss the keyboard so the keypad is hittable

        let keypad = app.otherElements["keypad"]
        XCTAssertTrue(keypad.waitForExistence(timeout: 5))
        app.buttons["key.5"].tap()
        app.buttons["key.000"].tap()
        XCTAssertTrue(app.staticTexts["expense.amount"].label.contains("5.000") || app.staticTexts["expense.amount"].label.contains("5,000"))
        XCTAssertTrue(app.buttons["expense.save"].isEnabled)
        app.buttons["expense.save"].tap()
        XCTAssertTrue(app.staticTexts["Cafe"].waitForExistence(timeout: 10))
    }

    /// Keyboard must release on tap outside the field and via the Done button above the keyboard.
    @MainActor
    func testKeyboardDismissesOnTapOutsideAndDone() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-hasCompletedOnboarding", "YES", "-seedDemo"]
        app.launch()

        let card = app.buttons["group.Lẩu thứ Sáu"]
        XCTAssertTrue(card.waitForExistence(timeout: 15))
        card.tap()
        app.buttons["group.add"].tap()

        let title = app.textFields["expense.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        title.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))

        app.navigationBars.firstMatch.tap()   // tap outside the field
        XCTAssertTrue(waitForKeyboardToHide(app), "keyboard stays after tapping outside the field")

        title.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        app.buttons["keyboard.done"].tap()
        XCTAssertTrue(waitForKeyboardToHide(app), "keyboard stays after Done")
    }

    @MainActor
    private func waitForKeyboardToHide(_ app: XCUIApplication) -> Bool {
        let gone = NSPredicate(format: "exists == false")
        let wait = XCTNSPredicateExpectation(predicate: gone, object: app.keyboards.firstMatch)
        return XCTWaiter().wait(for: [wait], timeout: 5) == .completed
    }
}
