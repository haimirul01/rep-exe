import XCTest

final class PerformanceUITests: XCTestCase {
  @MainActor func testReuse() throws {
    #if DEBUG && targetEnvironment(simulator)
      continueAfterFailure = false
      XCUIDevice.shared.orientation = .portrait
      let app = XCUIApplication()
      app.launchArguments = ["-sampleHistory", "-performanceDemo"]
      app.launch()
      func tap(_ name: String) {
        let button = app.buttons[name]
        XCTAssertTrue(button.waitForExistence(timeout: 5), name)
        button.tap()
      }
      tap("routines")
      tap("Exercise history")
      tap("Bench press")
      XCTAssertTrue(app.staticTexts["Heaviest set"].waitForExistence(timeout: 5))
      // Nested sheets expose both the browser and detail dismissal buttons.
      app.scrollViews.buttons["Done"].tap()
      app.navigationBars["Exercise history"].buttons["Done"].tap()
      tap("New routine")
      tap("Reuse exercise")
      tap("Bench press")
      let field = app.textFields["Routine name"]
      field.tap()
      field.typeText("Upper")
      tap("Save")
      tap("Start Upper")
      tap("Sets for Bench press")
      XCTAssertTrue(app.buttons["Copy previous sets"].waitForExistence(timeout: 4))
    #else
      throw XCTSkip("Simulator samples")
    #endif
  }

  @MainActor func testReferenceAndRecord() throws {
    #if DEBUG && targetEnvironment(simulator)
      continueAfterFailure = false
      XCUIDevice.shared.orientation = .portrait
      let app = XCUIApplication()
      app.launchArguments = ["-sampleHistory", "-performanceDemo"]
      app.launch()
      func tap(_ label: String) {
        let button = app.buttons[label]
        XCTAssertTrue(button.waitForExistence(timeout: 5), label)
        button.tap()
      }
      func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
      }
      tap("routines")
      tap("Start Push day")
      tap("Sets for Bench press")
      XCTAssertTrue(app.buttons["Copy previous sets"].waitForExistence(timeout: 4))
      capture("PreviousPerformance")
      tap("History")
      XCTAssertTrue(app.staticTexts["Heaviest set"].waitForExistence(timeout: 4))
      capture("ExerciseHistory")
      tap("Done")
      tap("Copy previous sets")
      XCTAssertEqual(app.textFields["weight1"].value as? String, "65")
      XCTAssertEqual(app.textFields["reps2"].value as? String, "8")
      XCTAssertEqual(app.buttons["Set 1 completed"].value as? String, "No")
      tap("Copy previous sets")
      app.alerts.firstMatch.buttons["Cancel"].tap()
      XCTAssertFalse(app.textFields["weight4"].exists)
      let third = app.textFields["weight3"]
      third.tap()
      third.typeText("72.5")
      tap("Next")
      app.textFields["reps3"].typeText("6")
      tap("Done")
      tap("Set 3 completed")
      let notice = app.descendants(matching: .any)["loadRecord"]
      XCTAssertTrue(notice.waitForExistence(timeout: 2))
      capture("LoadRecord")
      tap("Set 3 completed")
      XCTAssertFalse(notice.exists)
    #else
      throw XCTSkip("Simulator samples")
    #endif
  }
}
