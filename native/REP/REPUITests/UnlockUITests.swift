import XCTest

final class UnlockUITests: XCTestCase {
  @MainActor func testAnnouncementsFollowEvolution() throws {
    #if DEBUG && targetEnvironment(simulator)
      continueAfterFailure = false
      XCUIDevice.shared.orientation = .portrait
      let app = XCUIApplication()
      app.launchArguments = ["-sampleHistory", "-achievementDemo"]
      app.launch()
      let log = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Log workout'")).firstMatch
      XCTAssertTrue(log.waitForExistence(timeout: 8))
      XCTAssertTrue(log.label.contains("300"))
      log.tap()
      let skip = app.buttons["Skip"]
      let notice = app.descendants(matching: .any)["achievementNotice"]
      XCTAssertTrue(skip.waitForExistence(timeout: 5))
      XCTAssertFalse(notice.exists)
      skip.tap()
      XCTAssertTrue(notice.waitForExistence(timeout: 3))
      XCTAssertTrue(notice.label.contains("First Rep") && notice.label.contains("On Target"))
      let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
      shot.name = "AwardNotice"
      shot.lifetime = .keepAlways
      add(shot)
      app.buttons.matching(NSPredicate(format: "label CONTAINS 'Undo workout'")).firstMatch.tap()
      XCTAssertFalse(notice.exists)
    #else
      throw XCTSkip("Isolated simulator sample")
    #endif
  }
}
