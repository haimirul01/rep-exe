import XCTest

final class EvolutionUITests: XCTestCase {
  @MainActor func testEvolution() throws {
    #if DEBUG && targetEnvironment(simulator)
      continueAfterFailure = false
      XCUIDevice.shared.orientation = .portrait
      let app = XCUIApplication()
      app.launchArguments = ["-sampleHistory", "-evolutionDemo"]
      app.launch()
      let log = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Log workout'")).firstMatch
      XCTAssertTrue(log.waitForExistence(timeout: 8))
      XCTAssertTrue(log.label.contains("300"))
      log.tap()
      let award = app.staticTexts["workoutAward"]
      XCTAssertTrue(award.waitForExistence(timeout: 1))
      XCTAssertTrue(award.label.contains("Weekly goal met") && award.label.contains("Level 15"))
      let skip = app.buttons["Skip"]
      XCTAssertTrue(skip.waitForExistence(timeout: 4))
      sleep(3)
      let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
      shot.name = "Spiritfire"
      shot.lifetime = .keepAlways
      add(shot)
      XCTAssertTrue(app.buttons["Options"].waitForExistence(timeout: 4))
      app.buttons["Options"].tap()
      app.buttons["Flames & achievements"].tap()
      let replay = app.buttons["Replay Spiritfire"]
      XCTAssertTrue(replay.waitForExistence(timeout: 3))
      replay.tap()
      XCTAssertTrue(skip.waitForExistence(timeout: 3))
      skip.tap()
      XCTAssertTrue(replay.waitForExistence(timeout: 3))
      XCTAssertTrue(
        app.staticTexts.matching(
          NSPredicate(format: "label CONTAINS '7,000 XP' OR label CONTAINS '7000 XP'")
        ).firstMatch.exists)
    #else
      throw XCTSkip("Simulator-only sample")
    #endif
  }
}
