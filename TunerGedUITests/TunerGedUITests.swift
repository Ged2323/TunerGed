import XCTest

final class TunerGedUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testScreenshots() throws {
        let app = XCUIApplication()
        setupSnapshot(app)
        app.launchArguments = ["--disableAudio"]
        app.launch()

        snapshot("01_Tuner")

        app.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 3))

        snapshot("02_Settings")

        app.navigationBars["Settings"].buttons["Done"].tap()
    }
}
