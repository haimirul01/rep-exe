import Foundation
import XCTest

@testable import REP

final class JournalTests: XCTestCase {
  private let today = Day.key()
  private let legacy = Data(
    #"{"version":1,"revision":8,"days":["2024-12-31"],"targets":{"2024-12-30":2},"evolution":{"presented":2},"achievements":{"seen":[0],"pending":[],"dates":{"0":"2024-12-31"}}}"#
      .utf8)

  private func folder() throws -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    addTeardownBlock { try FileManager.default.removeItem(at: url) }
    return url
  }

  func testLazyMigrationAndSharedRevision() throws {
    let dir = try folder()
    let file = dir.appendingPathComponent("history.json")
    try legacy.write(to: file)
    let app = Store(folder: dir)
    let widget = Store(folder: dir)
    let original = try app.read()
    XCTAssertEqual(original, try widget.read())
    XCTAssertEqual(try Data(contentsOf: file), legacy)
    let changed = try app.commit(.correction(day: "2025-01-01", add: true), day: today, revision: 8)
    XCTAssertEqual(try widget.read(), changed)
    XCTAssertEqual(changed.sessions.first, original.sessions.first)
    XCTAssertEqual(changed.evolution?.presented, 2)
    XCTAssertEqual(changed.unlockDays()[.firstRep], "2024-12-31")
    let json = try XCTUnwrap(
      JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any])
    XCTAssertEqual(json["version"] as? Int, 4)
    XCTAssertNil(json["days"])
    XCTAssertThrowsError(try widget.commit(.workout(true), day: today, revision: 8))
    let logged = try widget.commit(.workout(true), day: today, revision: 9)
    XCTAssertEqual(try app.read(), logged)
    XCTAssertThrowsError(
      try app.commit(.correction(day: "2024-12-31", add: false), day: today, revision: 9))
    let undone = try widget.commit(.workout(false), day: today, revision: 10)
    XCTAssertEqual(undone.sessions, changed.sessions)
  }

  func testLegacyImportAndRoundTrip() throws {
    let exported = Data(
      #"{"version":1,"revision":11,"days":["2024-02-29"],"targets":{"2024-02-26":1}}"#.utf8)
    let copy = try JSONDecoder().decode(History.self, from: exported)
    var history = History()
    try history.apply(.restore(copy), today: "2024-03-01")
    XCTAssertEqual(history.revision, 1)
    XCTAssertEqual(Stats(history, "2024-03-01").xp, 300)
    XCTAssertEqual(
      try JSONDecoder().decode(History.self, from: JSONEncoder().encode(history)), history)
    for json in [
      #"{"version":5,"revision":1,"sessions":[],"targets":{}}"#,
      #"{"version":1,"revision":1,"days":["2024-02-29","2024-02-29"],"targets":{}}"#,
      #"{"version":2,"revision":1,"sessions":[{"id":"x","day":"2024-02-28"},{"id":"x","day":"2024-02-29"}],"targets":{}}"#,
      #"{"version":2,"revision":1,"sessions":[],"days":["2024-02-29"],"targets":{}}"#,
    ] {
      XCTAssertThrowsError(try JSONDecoder().decode(History.self, from: Data(json.utf8)))
    }
  }

  func testCalendarAndValidation() throws {
    var state = History(days: ["2024-02-29", "2024-03-01"])
    let leap = JournalMonth(selected: "2024-02-29", history: state)
    XCTAssertEqual(leap.offset, 3)
    XCTAssertEqual(leap.days.count, 29)
    XCTAssertEqual(leap.workouts, ["2024-02-29"])
    XCTAssertEqual(leap.adjacent(1), "2024-03-01")
    XCTAssertEqual(JournalMonth(selected: "2025-01-01", history: state).adjacent(-1), "2024-12-01")
    XCTAssertEqual(JournalMonth(selected: "2024-12-31", history: state).adjacent(1), "2025-01-01")
    let original = state
    for day in ["2024-02-30", "2024-03-02", "2024-03-03"] {
      XCTAssertThrowsError(try state.apply(.correction(day: day, add: true), today: "2024-03-02"))
    }
    try state.apply(.correction(day: "2024-02-29", add: true), today: "2024-03-02")
    try state.apply(.correction(day: "2024-02-28", add: false), today: "2024-03-02")
    XCTAssertEqual(state, original)
    var empty = History()
    XCTAssertThrowsError(try empty.apply(.restore(original), today: "2024-02-28"))
  }

  func testRepairAcrossGoalChangeAndYear() throws {
    let now = "2025-01-13"
    var state = History(
      days: ["2024-12-16", "2024-12-23", "2024-12-31", "2025-01-06", "2025-01-07"],
      targets: ["2024-12-16": 1, "2024-12-30": 2])
    let before = Stats(state, now)
    XCTAssertEqual([before.xp, before.level, before.streak, before.best], [1100, 3, 1, 2])
    func correct(_ add: Bool) throws {
      let prior = state
      let edit = History.Edit.correction(day: "2025-01-01", add: add)
      try state.apply(edit, today: now)
      state.trackMilestones(from: prior, edit: edit, day: now)
    }
    try correct(true)
    let after = Stats(state, now)
    XCTAssertEqual([after.xp, after.wins, after.streak, after.best], [1400, 4, 4, 4])
    XCTAssertEqual(after.flame, .blaze)
    XCTAssertTrue(Achievement.momentum.earned(after))
    XCTAssertEqual(state.achievements?.pending, [])
    XCTAssertNil(state.evolution?.pending)
    try correct(false)
    XCTAssertFalse(Achievement.momentum.earned(Stats(state, now)))
    XCTAssertEqual(Stats(state, now).xp, before.xp)
    XCTAssertEqual(Stats(state, now).flame, .ignited)
    try correct(true)
    XCTAssertEqual(state.achievements?.pending, [])
    XCTAssertNil(state.evolution?.pending)
    XCTAssertEqual(state.targets, ["2024-12-16": 1, "2024-12-30": 2])
  }

  func testCorrectionInvalidatesPendingWidgetEvolution() throws {
    let store = Store(folder: try folder())
    let monday = Day.monday(today)
    let prior = (1...3).map { Day.shift(monday, -7 * $0) }
    let old = History(days: prior, targets: [prior.last!: 1])
    try store.commit(.restore(old), day: today, revision: 0)
    let logged = try store.commit(.workout(true), day: today, revision: 1)
    XCTAssertEqual(logged.evolution?.pending, Flame.blaze.rawValue)
    XCTAssertEqual(logged.achievements?.pending, [.momentum])
    let removed = try store.commit(.correction(day: prior[1], add: false), day: today, revision: 2)
    XCTAssertNil(removed.evolution?.pending)
    XCTAssertEqual(removed.achievements?.pending, [])
    let repaired = try store.commit(.correction(day: prior[1], add: true), day: today, revision: 3)
    XCTAssertEqual(Stats(repaired, today).flame, .blaze)
    XCTAssertNil(try store.claimEvolution(revision: 4, day: today))
    XCTAssertEqual(try store.claimAchievements(revision: 4, day: today), [])
  }

  func testSilentCorrectionAndLevelChange() throws {
    let store = Store(folder: try folder())
    for i in 1...4 {
      let result = try store.commit(
        .correction(day: Day.shift("2024-01-01", i - 1), add: true), day: today, revision: i - 1)
      XCTAssertEqual(result.achievements?.pending, [])
      XCTAssertNil(result.evolution?.pending)
    }
    let state = try store.read()
    XCTAssertEqual(Stats(state, today).level, 2)
    XCTAssertEqual(state.unlockDays()[.onTarget], "2024-01-04")
    let removed = try store.commit(
      .correction(day: "2024-01-01", add: false), day: today, revision: 4)
    XCTAssertEqual(Stats(removed, today).level, 1)
    XCTAssertEqual(removed.unlockDays()[.firstRep], "2024-01-02")
    XCTAssertNil(removed.unlockDays()[.onTarget])
    XCTAssertEqual(try store.claimAchievements(revision: 5, day: today), [])
  }
}
