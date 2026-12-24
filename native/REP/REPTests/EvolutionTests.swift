import XCTest

@testable import REP

final class EvolutionTests: XCTestCase {
  private let today = Day.key()
  private var week: String { Day.monday(today) }

  private func fixture(_ weeks: Int) -> History {
    History(
      days: (0..<weeks).map { Day.shift(week, -7 * ($0 + 1)) },
      targets: [Day.shift(week, -7 * weeks): 1])
  }

  func testEachThresholdAndReplayEligibility() throws {
    for flame in Flame.allCases.dropFirst() {
      let before = fixture(flame.threshold - 1)
      var after = before
      try after.apply(.workout(true), today: today)
      after.trackMilestones(from: before, edit: .workout(true), day: today)
      let stats = Stats(after, today)
      XCTAssertEqual(after.evolution?.eligible(stats), flame)
      XCTAssertFalse(flame.replayable(best: stats.best - 1))
      XCTAssertTrue(flame.replayable(best: stats.best))
      XCTAssertNil(after.evolution?.eligible(Stats(after, Day.shift(week, 14))))
    }
    XCTAssertFalse(Flame.ember.replayable(best: 24))
  }

  func testGoalCompletionAndLaterStreakDoNotDuplicate() throws {
    let previous = History(days: [today])
    var qualified = previous
    try qualified.apply(.goal(1), today: today)
    qualified.trackMilestones(from: previous, edit: .goal(1), day: today)
    XCTAssertEqual(qualified.evolution?.eligible(Stats(qualified, today)), .ignited)
    let later = Day.shift(week, 21)
    var restarted = qualified
    try restarted.apply(.workout(true), today: later)
    XCTAssertNil(qualified.evolution?.eligible(Stats(restarted, later)))
    XCTAssertTrue(Flame.ignited.replayable(best: Stats(qualified, later).best))
  }

  func testWidgetHandoffAndConsumption() throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let widget = Store(folder: folder)
    let app = Store(folder: folder)
    let legacy = fixture(3)
    try JSONEncoder().encode(legacy).write(to: folder.appendingPathComponent("history.json"))
    XCTAssertNil(try app.claimEvolution(revision: 0, day: today))
    let logged = try widget.commit(.workout(true), day: today, revision: 0)
    XCTAssertThrowsError(try app.claimEvolution(revision: 0, day: today))
    XCTAssertEqual(try app.claimEvolution(revision: 1, day: today), .blaze)
    XCTAssertNil(try Store(folder: folder).claimEvolution(revision: 1, day: today))
    let seen = try widget.read()
    XCTAssertEqual(seen.days, logged.days)
    XCTAssertEqual(seen.revision, logged.revision)
    XCTAssertEqual(Stats(seen, today).xp, Stats(logged, today).xp)
    try widget.commit(.workout(false), day: today, revision: 1)
    XCTAssertFalse(Flame.blaze.replayable(best: Stats(try app.read(), today).best))
    try widget.commit(.workout(true), day: today, revision: 2)
    XCTAssertNil(try app.claimEvolution(revision: 3, day: today))
  }

  func testUndoBeforeClaimAndImport() throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let store = Store(folder: folder)
    try store.commit(.restore(fixture(7)), day: today, revision: 0)
    XCTAssertNil(try store.claimEvolution(revision: 1, day: today))
    try store.commit(.workout(true), day: today, revision: 1)
    try store.commit(.workout(false), day: today, revision: 2)
    XCTAssertNil(try store.claimEvolution(revision: 3, day: today))
    try store.commit(.workout(true), day: today, revision: 3)
    XCTAssertEqual(try store.claimEvolution(revision: 4, day: today), .inferno)
  }
}
