import XCTest

final class SetUITests: XCTestCase {
  @MainActor func testSetFlow() throws {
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
      tap("Push day")
      tap("Planned sets for Bench press")
      tap("2 sets")
      capture("SetPlan")
      tap("Save")
      tap("Start Push day")
      tap("Sets for Bench press")
      let weight = app.textFields["weight1"]
      XCTAssertTrue(weight.waitForExistence(timeout: 4))
      weight.tap()
      weight.typeText("62.5")
      tap("Next")
      let reps = app.textFields["reps1"]
      reps.typeText("10")
      capture("SetEntry")
      tap("Done")
      tap("Set 1 completed")
      app.textFields["weight2"].tap()
      app.textFields["weight2"].typeText("65")
      tap("Next")
      app.textFields["reps2"].typeText("8")
      tap("Done")
      tap("Set 2 completed")
      tap("Copy last")
      XCTAssertTrue(app.textFields["weight3"].waitForExistence(timeout: 3))
      XCTAssertEqual(app.textFields["weight3"].value as? String, "65")
      capture("SetsExpanded")
      tap("Sets for Bench press")
      tap("Bench press")
      capture("SetsCollapsed")
      tap("Sets for Bench press")
      XCTAssertEqual(weight.value as? String, "62.5")
      XCTAssertEqual(reps.value as? String, "10")
      tap("Finish workout")
      app.alerts.firstMatch.buttons["Finish"].tap()
      tap("journal")
      XCTAssertTrue(app.staticTexts["Push day"].waitForExistence(timeout: 4))
      app.scrollViews.firstMatch.swipeUp()
      XCTAssertTrue(app.staticTexts["62.5 kg  ×  10 reps"].exists)
      capture("SetHistory")
    #else
      throw XCTSkip("Simulator samples")
    #endif
  }
}
