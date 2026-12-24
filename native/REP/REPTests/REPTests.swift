import SwiftUI
import XCTest

@testable import REP

final class REPTests: XCTestCase {
  struct Fixture: Decodable {
    let before, after: History
    let day, rank: String
    let action: String?
    let value: Int?
    let xp, level, intoLevel, total, streak, best, count, target, nextTarget: Int
    let complete, logged: Bool
    let badges: [Bool]
    let heatmap: [[String]]
  }

  func testJavaScriptParity() throws {
    let url = try XCTUnwrap(
      Bundle(for: Self.self).url(forResource: "parity", withExtension: "json"))
    let fixtures = try JSONDecoder().decode([Fixture].self, from: Data(contentsOf: url))
    XCTAssertEqual(fixtures.count, 37)
    for f in fixtures {
      var state = try f.before.checked()
      if let action = f.action {
        try state.apply(
          action == "target" ? .goal(f.value!) : .workout(action == "log"), today: f.day)
      }
      // JavaScript exports attendance only, without native session identities.
      XCTAssertEqual(state.days, f.after.days, f.day)
      XCTAssertEqual(state.targets, f.after.targets, f.day)
      XCTAssertEqual(state.revision, f.after.revision, f.day)
      let s = Stats(state, f.day)
      XCTAssertEqual(
        [s.xp, s.level, s.intoLevel, s.total, s.streak, s.best, s.count, s.target, s.nextTarget],
        [f.xp, f.level, f.intoLevel, f.total, f.streak, f.best, f.count, f.target, f.nextTarget],
        f.day)
      XCTAssertEqual(s.rank, f.rank)
      XCTAssertEqual(s.logged, f.logged)
      XCTAssertEqual(s.complete, f.complete)
      XCTAssertEqual(s.badges, f.badges)
      XCTAssertEqual(s.heatmap, f.heatmap)
    }
  }

  func testCalendarAndStages() throws {
    let instant = try XCTUnwrap(ISO8601DateFormatter().date(from: "2025-03-10T05:00:00Z"))
    XCTAssertEqual(
      Day.key(instant, zone: TimeZone(identifier: "America/Los_Angeles")!), "2025-03-09")
    XCTAssertEqual(Day.key(instant, zone: TimeZone(identifier: "Asia/Singapore")!), "2025-03-10")
    XCTAssertEqual(Day.monday("2025-03-09"), "2025-03-03")
    XCTAssertEqual(
      [0, 1, 3, 4, 7, 8, 11, 12, 23, 24].map { Flame.at($0).rawValue },
      [0, 1, 1, 2, 2, 3, 3, 4, 4, 5])
    XCTAssertThrowsError(try History(days: ["2025-02-29"]).checked())
    XCTAssertThrowsError(try History(targets: ["2025-03-09": 4]).checked())
    XCTAssertThrowsError(try Store(folder: nil).read())
  }

  @MainActor
  func testEnvironmentArtwork() throws {
    let stages = Flame.allCases
    let backgrounds = try stages.map { flame in
      let name = flame == .ember ? "ridge" : "ridge\(flame.rawValue)"
      let url = try XCTUnwrap(Bundle.main.url(forResource: name, withExtension: "png"))
      return try Data(contentsOf: url)
    }
    XCTAssertEqual(Set(backgrounds).count, stages.count)

    // Use the same still as WidgetKit, rendered at the app's aspect ratio.
    let sheet = VStack(spacing: 18) {
      ForEach(0..<3) { row in
        HStack(spacing: 20) {
          ForEach(0..<2) { column in
            let flame = stages[row * 2 + column]
            VStack(spacing: 6) {
              Landscape(flame: flame).frame(width: 410, height: 200)
              Text(flame.name.uppercased()).tracking(2)
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.ice)
            }
          }
        }
      }
    }.padding(20).background(Color.night)
    let renderer = ImageRenderer(content: sheet)
    renderer.scale = 2
    let capture = XCTAttachment(image: try XCTUnwrap(renderer.uiImage))
    capture.name = "Environments"
    capture.lifetime = .keepAlways
    add(capture)
  }

  func testWorkoutFeedback() throws {
    let day = "2026-12-18"
    func award(_ days: [String], target: Int = 4) throws -> WorkoutFeedback {
      var history = History(days: days, targets: [Day.monday(day): target])
      let before = Stats(history, day)
      try history.apply(.workout(true), today: day)
      let after = Stats(history, day)
      XCTAssertNil(WorkoutFeedback(before: after, after: after, revision: 2))
      XCTAssertNil(WorkoutFeedback(before: after, after: before, revision: 2))
      let event = try XCTUnwrap(WorkoutFeedback(before: before, after: after, revision: 1))
      XCTAssertEqual(event.bar(at: 0).value, before.intoLevel)
      XCTAssertEqual(event.bar(at: 1).value, after.intoLevel)
      return event
    }
    let ordinary = try award([])
    XCTAssertEqual(ordinary.message, "+100 XP")
    XCTAssertFalse(ordinary.milestone)
    let goal = try award([], target: 1)
    XCTAssertTrue(goal.goal)
    XCTAssertNil(goal.newLevel)
    let week = ["2026-12-14", "2026-12-15", "2026-12-16"]
    let both = try award(week)
    XCTAssertEqual(both.awarded, 300)
    XCTAssertTrue(both.goal)
    XCTAssertEqual(both.newLevel, 2)
    XCTAssertEqual(both.bar(at: 0.5).value, 500)
    XCTAssertTrue(both.bar(at: 0.9).advanced)
    let level = try award(week + ["2026-12-17"], target: 6)
    XCTAssertFalse(level.goal)
    XCTAssertEqual(level.newLevel, 2)
    XCTAssertEqual(level.bar(at: 0.45).value, 500)
  }

  func testAnimationAndReduceMotion() throws {
    for tick in 0..<24 {
      let time = (Double(tick) + 0.5) * FlameCycle.interval
      XCTAssertEqual(FlameCycle.frame(at: time, reduceMotion: false), tick % 8)
      XCTAssertEqual(FlameCycle.frame(at: time, reduceMotion: true), 0)
    }
    for stage in Flame.allCases {
      let images = try (0..<8).map { index in
        let url = try XCTUnwrap(
          Bundle.main.url(forResource: "fire\(stage.rawValue)_\(index)", withExtension: "png"))
        return try Data(contentsOf: url)
      }
      XCTAssertEqual(Set(images).count, 8)
    }
  }

  #if DEBUG && targetEnvironment(simulator)
    func testSampleIsolation() throws {
      let original = try Store().read()
      let sample = Sample.store
      XCTAssertNotEqual(sample.folder, Store().folder)
      let history = try sample.read()
      XCTAssertEqual(Stats(history).streak, 12)
      let edited = try sample.commit(.workout(true), day: Day.key(), revision: history.revision)
      try sample.commit(.workout(false), day: Day.key(), revision: edited.revision)
      XCTAssertEqual(try Store().read(), original)
    }
  #endif

  func testAppGroup() throws {
    XCTAssertNotNil(Store().folder)
    _ = try Store().read().checked()
  }

  func testCompetingWritesAndImport() throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let day = Day.key()
    let store = Store(folder: folder)
    DispatchQueue.concurrentPerform(iterations: 16) { _ in
      _ = try? Store(folder: folder).commit(.workout(true), day: day, revision: 0)
    }
    let state = try store.read()
    XCTAssertEqual(state.days, [day])
    XCTAssertEqual(state.revision, 1)
    XCTAssertThrowsError(try store.commit(.workout(false), day: day, revision: 0))
    XCTAssertThrowsError(try store.commit(.restore(History()), day: day, revision: 1))
    XCTAssertThrowsError(try store.commit(.workout(false), day: Day.shift(day, -1), revision: 1))
    try store.commit(.workout(false), day: day, revision: 1)
    try store.commit(.restore(state), day: day, revision: 2)
    XCTAssertEqual(try store.read().days, [day])
    try Data("broken".utf8).write(to: folder.appendingPathComponent("history.json"))
    XCTAssertThrowsError(try store.read())
  }
}
