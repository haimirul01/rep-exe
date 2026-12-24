import XCTest

final class RoutineUITests: XCTestCase {
  @MainActor func testCreateAndModifyChecklist() throws {
    #if DEBUG && targetEnvironment(simulator)
      continueAfterFailure = false
      XCUIDevice.shared.orientation = .portrait
      let app = XCUIApplication()
      app.launchArguments = ["-sampleHistory"]
      app.launch()
      func tap(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 5))
        element.tap()
      }
      tap(app.buttons["routines"])
      tap(app.buttons["New routine"])
      let name = app.textFields["Routine name"]
      tap(name)
      name.typeText("Core")
      let addition = app.textFields["Add exercise"]
      tap(addition)
      addition.typeText("Plank")
      tap(app.buttons["Insert exercise"])
      tap(app.buttons["Save"])
      tap(app.buttons["Start Core"])
      tap(app.buttons["Add exercise"])
      let alert = app.alerts.firstMatch
      let extra = alert.textFields.firstMatch
      tap(extra)
      extra.typeText("Crunch")
      tap(alert.buttons["Add"])
      tap(app.buttons["Crunch"])
      tap(app.buttons["Remove Plank"])
      tap(alert.buttons["Remove"])
      XCTAssertTrue(app.staticTexts["1 / 1 completed"].waitForExistence(timeout: 3))
      tap(app.buttons["Discard workout"])
      tap(alert.buttons["Discard"])
      XCTAssertTrue(app.buttons["Start Core"].waitForExistence(timeout: 4))
      XCTAssertTrue(app.staticTexts["Plank"].exists)
    #else
      throw XCTSkip("Isolated sample")
    #endif
  }

  @MainActor func testRoutineFlow() throws {
    #if DEBUG && targetEnvironment(simulator)
      continueAfterFailure = false
      XCUIDevice.shared.orientation = .portrait
      let app = XCUIApplication()
      app.launchArguments = ["-sampleHistory", "-routineDemo"]
      app.launch()
      func tap(_ label: String) {
        let button = app.buttons[label]
        XCTAssertTrue(button.waitForExistence(timeout: 5), label)
        button.tap()
      }
      func capture(_ name: String) {
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
      }
      tap("routines")
      XCTAssertTrue(app.buttons["Start Push day"].waitForExistence(timeout: 5))
      capture("Routines")
      tap("Push day")
      XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 4))
      capture("RoutineEditor")
      tap("Cancel")
      tap("Start Push day")
      tap("Bench press")
      tap("Incline dumbbell press")
      tap("Shoulder press")
      tap("Minimize")
      let resume = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Resume workout'"))
        .firstMatch
      XCTAssertTrue(resume.waitForExistence(timeout: 4))
      resume.tap()
      XCTAssertTrue(app.staticTexts["3 / 5 completed"].waitForExistence(timeout: 4))
      capture("ActiveWorkout")
      tap("Finish workout")
      app.alerts.firstMatch.buttons["Finish"].tap()
      tap("journal")
      XCTAssertTrue(app.staticTexts["Push day"].waitForExistence(timeout: 5))
      app.scrollViews.firstMatch.swipeUp()
      capture("RoutineHistory")
      tap("editDay")
      XCTAssertTrue(
        app.alerts.firstMatch.staticTexts.matching(
          NSPredicate(format: "label CONTAINS 'permanently deletes'")
        ).firstMatch.waitForExistence(timeout: 4))
      app.alerts.firstMatch.buttons["Cancel"].tap()
    #else
      throw XCTSkip("Isolated sample")
    #endif
  }
}
