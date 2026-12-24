import XCTest

final class JournalUITests: XCTestCase {
  @MainActor func testHistory() throws {
    #if DEBUG && targetEnvironment(simulator)
      continueAfterFailure = false
      XCUIDevice.shared.orientation = .portrait
      let app = XCUIApplication()
      app.launchArguments = ["-sampleHistory"]
      app.launch()
      func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
      }
      let button = app.buttons["journal"]
      XCTAssertTrue(button.waitForExistence(timeout: 8))
      button.tap()
      let previous = app.buttons["Previous month"]
      XCTAssertTrue(previous.waitForExistence(timeout: 4))
      capture("Journal")
      previous.tap()
      let completed = app.buttons.matching(
        NSPredicate(format: "identifier BEGINSWITH 'day-' AND value == 'Workout completed'")
      ).firstMatch
      XCTAssertTrue(completed.waitForExistence(timeout: 3))
      completed.tap()
      XCTAssertTrue(completed.isSelected)
      let edit = app.buttons["editDay"]
      XCTAssertTrue(edit.waitForExistence(timeout: 3))
      XCTAssertEqual(edit.label, "Remove workout")
      capture("WorkoutDetails")
      edit.tap()
      let alert = app.alerts.firstMatch
      XCTAssertTrue(alert.waitForExistence(timeout: 3))
      capture("Correction")
      alert.buttons["Cancel"].tap()
      XCTAssertEqual(edit.label, "Remove workout")
      edit.tap()
      alert.buttons["Remove workout"].tap()
      XCTAssertTrue(edit.wait(for: \.label, toEqual: "Add workout", timeout: 3))
      edit.tap()
      alert.buttons["Add workout"].tap()
      XCTAssertTrue(edit.wait(for: \.label, toEqual: "Remove workout", timeout: 3))
      app.buttons["Next month"].tap()
      XCTAssertFalse(app.buttons["Next month"].isEnabled)
      app.buttons["Done"].tap()
      XCTAssertTrue(button.waitForExistence(timeout: 3))
      XCTAssertFalse(app.staticTexts["workoutAward"].exists)
      XCTAssertFalse(app.buttons["Skip"].exists)
    #else
      throw XCTSkip("Simulator-only sample")
    #endif
  }
}
