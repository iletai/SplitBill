import XCTest

/// App Store screenshots (`bundle exec fastlane screenshots`); devices/languages in fastlane/Snapfile.
/// Not MainActor: default isolation would change the XCTestCase inits, which are nonisolated.
final nonisolated class SnapshotUITests: XCTestCase {
    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testCaptureScreenshots() throws {
        let app = XCUIApplication()
        setupSnapshot(app)
        // Skip onboarding: store screenshots show the app, not the first-run tour.
        app.launchArguments += ["-hasCompletedOnboarding", "YES"]
        app.launch()

        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        snapshot("01-home")
        // Seed meaningful data before capturing (no empty lists in store screenshots).
        // Add one snapshot("NN-name") per store screenshot; drive tabs by index so every language works.
    }
}
