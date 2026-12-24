import XCTest

final class REPUITests: XCTestCase {
  @MainActor
  func testDashboard() throws {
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
      let log = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Log workout'")).firstMatch
      XCTAssertTrue(log.waitForExistence(timeout: 8))
      XCTAssertTrue(
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'SPIRITFIRE'")).firstMatch
          .exists)
      capture("Dashboard")
      log.tap()
      let award = app.staticTexts["workoutAward"]
      XCTAssertTrue(award.waitForExistence(timeout: 1))
      XCTAssertTrue(award.label.contains("+100 XP"))
      capture("WorkoutFeedback")
      let undo = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Undo workout'"))
        .firstMatch
      XCTAssertTrue(undo.waitForExistence(timeout: 3))
      undo.tap()
      XCTAssertFalse(award.exists)
      XCTAssertTrue(log.waitForExistence(timeout: 3))
      app.buttons["Options"].tap()
      app.buttons["Widget preview"].tap()
      XCTAssertTrue(app.staticTexts["Large widget"].waitForExistence(timeout: 3))
      capture("WidgetPreview")
      app.buttons["Done"].tap()
      app.buttons["Options"].tap()
      app.buttons["Flames & achievements"].tap()
      XCTAssertTrue(app.staticTexts["Flame evolution"].waitForExistence(timeout: 4))
      capture("Collection")
      app.buttons["First Rep, unlocked"].tap()
      XCTAssertTrue(app.buttons["closeRelic"].waitForExistence(timeout: 3))
      capture("Enlarged")
      app.buttons["closeRelic"].tap()
      app.buttons["Done"].tap()
      XCUIDevice.shared.orientation = .landscapeLeft
      defer { XCUIDevice.shared.orientation = .portrait }
      XCTAssertTrue(log.waitForExistence(timeout: 3))
      capture("Landscape")
      app.scrollViews.firstMatch.swipeUp()
      let achievements = app.buttons["achievements"]
      XCTAssertTrue(achievements.isHittable)
      XCTAssertLessThanOrEqual(achievements.frame.maxY, log.frame.minY)
      capture("LandscapeEnd")
    #else
      throw XCTSkip("Uses simulator-only sample data")
    #endif
  }
}
