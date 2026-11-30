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
}
