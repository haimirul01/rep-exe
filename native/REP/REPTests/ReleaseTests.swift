import Foundation
import XCTest

@testable import REP

// End-to-end data checks for V2.2: the gym journey, migration, import and corrections.
final class ReleaseTests: XCTestCase {
  private let today = Day.key()

  private func folder() throws -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    addTeardownBlock { try FileManager.default.removeItem(at: url) }
    return url
  }

  private func file(_ store: Store) throws -> URL {
    try XCTUnwrap(store.folder).appendingPathComponent("history.json")
  }

  @discardableResult
  private func train(_ action: Training.Action, _ store: Store) throws -> History {
    let state = try store.read()
    return try store.commit(
      .train(action, expected: state.training.revision), day: today, revision: state.revision)
  }

  // Dates in the past need the model directly. Store only accepts the current day.
  private func perform(
    _ plan: Routine, _ kilograms: Decimal, reps: Int, on day: String, in state: inout History
  ) throws {
    func train(_ action: Training.Action) throws {
      try state.apply(.train(action, expected: state.training.revision), today: day)
    }
    try train(.save(plan))
    try train(.start(plan.id))
    let id = plan.exercises[0].id
    try train(.sets(id, .append))
    let set = try XCTUnwrap(state.training.active?.rows[0].sets.last?.id)
    try train(.sets(id, .weight(set, kilograms)))
    try train(.sets(id, .reps(set, reps)))
    try train(.sets(id, .toggle(set)))
    try state.apply(.finish(expected: state.training.revision, confirmPartial: true), today: day)
  }

  // Four weeks of detailed work under an edited goal, plus an unfinished session.
  private func complete() throws -> (state: History, bench: Exercise) {
    let bench = Exercise(name: "Bench press", plannedSets: 2)
    let push = Routine(name: "Push", exercises: [bench, Exercise(name: "Dips")])
    let monday = Day.monday(today)
    var state = History(days: [Day.shift(monday, -35)], targets: [Day.shift(monday, -28): 1])
    for (index, load) in [60, 62, 61, 65].enumerated() {
      let day = Day.shift(monday, -28 + 7 * index)
      let previous = state
      try perform(push, Decimal(load), reps: 8 - index, on: day, in: &state)
      state.trackMilestones(from: previous, edit: .workout(true), day: day)
    }
    func train(_ action: Training.Action) throws {
      try state.apply(.train(action, expected: state.training.revision), today: today)
    }
    try train(.unit(.lb))
    try train(.save(Routine(name: "Upper", exercises: [bench])))
    try train(.start(push.id))
    let set = try XCTUnwrap(state.training.active?.rows[0].sets.first?.id)
    try train(.sets(bench.id, .weight(set, WorkoutSet.weight("147.5", unit: .lb))))
    try train(.sets(bench.id, .toggle(set)))
    return (try state.checked(), bench)
  }

  func testGymJourney() throws {
    let dir = try folder()
    let app = Store(folder: dir)
    let widget = Store(folder: dir)
    let squat = Exercise(name: "Back squat", plannedSets: 2)
    let legs = Routine(name: "Legs", exercises: [squat, Exercise(name: "Calf raise")])
    try train(.save(legs), app)
    try train(.start(legs.id), app)
    func lift(_ load: Decimal, _ reps: Int, _ index: Int) throws {
      let set = try XCTUnwrap(app.read().training.active?.rows[0].sets[index].id)
      try train(.sets(squat.id, .weight(set, load)), app)
      try train(.sets(squat.id, .reps(set, reps)), app)
      try train(.sets(squat.id, .toggle(set)), app)
    }
    try lift(100, 5, 0)
    // Termination between sets loses nothing.
    let active = try app.read().training.active
    XCTAssertEqual(try Store(folder: dir).read().training.active, active)
    try lift(105, 3, 1)
    try train(.toggle(squat.id), app)

    // The widget logs first. Finishing enriches that day without a second credit.
    let logged = try widget.commit(.workout(true), day: today, revision: 0)
    XCTAssertEqual(Stats(logged).xp, 100)
    let first = try app.commit(
      .finish(expected: logged.training.revision, confirmPartial: true), day: today,
      revision: logged.revision)
    XCTAssertEqual(Stats(first).xp, 100)
    XCTAssertEqual(first.days, [today])
    XCTAssertTrue(Stats(first).detailed)
    XCTAssertThrowsError(
      try widget.commit(.workout(false), day: today, revision: first.revision))

    // A different routine reuses the exercise and sees its last sets.
    let full = Routine(name: "Full body", exercises: [squat])
    try train(.save(full), app)
    let started = try train(.start(full.id), app)
    let log = ExerciseLog(squat.id, history: started)
    XCTAssertEqual(log.previous?.routine, "Legs")
    XCTAssertEqual(log.previous?.measured.map(\.kilograms), [100, 105])
    XCTAssertEqual(log.heaviest?.kilograms, 105)
    try lift(105, 6, 0)
    var row = try XCTUnwrap(app.read().training.active?.rows[0])
    XCTAssertFalse(log.breaksRecord(row.sets[0], in: row))
    try lift(107.5, 1, 1)
    row = try XCTUnwrap(app.read().training.active?.rows[0])
    XCTAssertTrue(log.breaksRecord(row.sets[1], in: row))
    let state = try app.read()
    let second = try app.commit(
      .finish(expected: state.training.revision, confirmPartial: true), day: today,
      revision: state.revision)
    XCTAssertEqual(Stats(second).xp, 100)
    XCTAssertEqual(second.sessions.first?.runs?.map(\.routine.name), ["Legs", "Full body"])
    let final = ExerciseLog(squat.id, history: try widget.read())
    XCTAssertEqual(final.heaviest?.kilograms, 107.5)
    XCTAssertEqual(final.recordRuns.count, 1)
  }

  func testMigrationKeepsProgressAndAcknowledgements() throws {
    let monday = Day.monday(today)
    let days = (1...4).map { Day.shift(monday, -7 * $0) }
    let target = try XCTUnwrap(days.last)
    // An acknowledged streak and achievement no longer implied by a fresh calculation.
    let shared =
      #""revision":9,"targets":{"\#(target)":1},"evolution":{"presented":4},"#
      + #""achievements":{"seen":[0,1,2,3],"pending":[],"dates":{"2":"\#(days[0])"}}"#
    let sessions = days.map { #"{"id":"s-\#($0)","day":"\#($0)"}"# }.joined(separator: ",")
    let plan = Routine(name: "Old", exercises: [Exercise(name: "Plank")])
    let list = String(decoding: try JSONEncoder().encode([plan]), as: UTF8.self)
    let versions = [
      #"{"version":1,"days":["\#(days.joined(separator: #"",""#))"],\#(shared)}"#,
      #"{"version":2,"sessions":[\#(sessions)],\#(shared)}"#,
      #"{"version":3,"sessions":[\#(sessions)],"training":{"routines":\#(list)},\#(shared)}"#,
    ]
    for (index, json) in versions.enumerated() {
      let store = Store(folder: try folder())
      let url = try file(store)
      try Data(json.utf8).write(to: url)
      let before = try store.read()
      XCTAssertEqual(try Data(contentsOf: url), Data(json.utf8), "Reading must not rewrite")
      let stats = Stats(before, today)
      XCTAssertEqual([stats.xp, stats.total, stats.wins, stats.best], [1200, 4, 4, 4])
      let saved = try store.commit(.workout(true), day: today, revision: 9)
      let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
      XCTAssertEqual((object as? [String: Any])?["version"] as? Int, 4)
      XCTAssertEqual(Array(saved.sessions.prefix(4)), before.sessions)
      XCTAssertEqual(saved.targets, before.targets)
      XCTAssertEqual(saved.training.routines, index == 2 ? [plan] : [])
      XCTAssertEqual(saved.evolution, before.evolution)
      XCTAssertEqual(saved.achievements, before.achievements)
      XCTAssertEqual(try store.claimAchievements(revision: 10, day: today), [])
      XCTAssertNil(try store.claimEvolution(revision: 10, day: today))
      XCTAssertEqual(try Store(folder: store.folder).read(), saved)
    }
  }

  func testCompleteTransfer() throws {
    let (original, bench) = try complete()
    let source = Store(folder: try folder())
    let url = try file(source)
    try JSONEncoder().encode(original).write(to: url)
    // The saved file is the version 4 interchange format.
    let copy = try JSONDecoder().decode(History.self, from: Data(contentsOf: url))
    XCTAssertEqual(copy, original)
    let target = Store(folder: try folder())
    try target.commit(.restore(copy), day: today, revision: 0)
    let imported = try target.read()
    XCTAssertEqual(imported.sessions, original.sessions)
    XCTAssertEqual(imported.targets, original.targets)
    XCTAssertEqual(imported.training, original.training)
    XCTAssertEqual(imported.training.unit, .lb)
    XCTAssertNotNil(imported.training.active)
    XCTAssertEqual(Stats(imported, today).xp, Stats(original, today).xp)
    XCTAssertEqual(imported.unlockDays(), original.unlockDays())
    XCTAssertEqual(
      imported.achievements?.pending.isEmpty, true, "Imported rewards are already acknowledged")
    XCTAssertNil(try target.claimEvolution(revision: 1, day: today))
    let log = ExerciseLog(bench.id, history: imported)
    XCTAssertEqual(log.peaks.map(\.kilograms), [60, 62, 61, 65])
    XCTAssertEqual(log.recordRuns, ExerciseLog(bench.id, history: original).recordRuns)
    // The imported session can continue and finish.
    let finished = try target.commit(
      .finish(expected: imported.training.revision, confirmPartial: true), day: today, revision: 1)
    XCTAssertEqual(ExerciseLog(bench.id, history: finished).entries.count, 5)
  }

  func testImportKeepsAcknowledgedMilestonesSilent() throws {
    var state = History(days: [Day.shift(Day.monday(today), -70)])
    state.achievements = AchievementRecord(seen: [.firstRep, .onTarget], pending: [.momentum])
    state.evolution = EvolutionState(presented: 1, pending: 2, earnedWeek: Day.monday(today))
    let store = Store(folder: try folder())
    try store.commit(.restore(state), day: today, revision: 0)
    XCTAssertEqual(try store.claimAchievements(revision: 1, day: today), [])
    XCTAssertNil(try store.claimEvolution(revision: 1, day: today))
    try store.commit(.goal(1), day: today, revision: 1)
    // On Target and Ignited were celebrated before the transfer.
    let logged = try store.commit(.workout(true), day: today, revision: 2)
    XCTAssertEqual(logged.achievements?.pending, [])
    XCTAssertNil(logged.evolution?.pending)
  }

  func testMalformedImportsLeaveExistingRecords() throws {
    let (valid, _) = try complete()
    let encoded = try JSONEncoder().encode(valid)
    typealias Object = [String: Any]
    let base = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? Object)
    func change(_ value: Any, _ path: [Any], _ replacement: Any?) -> Any {
      guard let key = path.first else { return replacement ?? NSNull() }
      let rest = Array(path.dropFirst())
      if var list = value as? [Any], let index = key as? Int {
        list[index] = change(list[index], rest, replacement)
        return list
      }
      guard var object = value as? Object, let name = key as? String else { return value }
      if rest.isEmpty && replacement == nil {
        object[name] = nil
      } else {
        object[name] = change(object[name] ?? NSNull(), rest, replacement)
      }
      return object
    }
    let run: [Any] = ["sessions", 1, "runs", 0]
    let row = run + ["rows", 0]
    let runs = try XCTUnwrap((base["sessions"] as? [Object])?.dropFirst().first?["runs"] as? [Any])
    let cases: [(String, [Any], Any?)] = [
      ("newer version", ["version"], 5), ("text version", ["version"], "4"),
      ("no training", ["training"], nil), ("no sessions", ["sessions"], nil),
      ("mixed formats", ["days"], ["2025-01-01"]), ("negative revision", ["revision"], -1),
      ("bad goal", ["targets", Day.monday(today)], 8), ("midweek goal", ["targets", "2025-01-01"], 3),
      ("impossible date", ["sessions", 0, "day"], "2025-02-30"),
      ("blank session", ["sessions", 0, "id"], ""),
      ("repeated session", ["sessions", 0, "id"], valid.sessions[1].id),
      ("repeated day", ["sessions", 0, "day"], valid.sessions[1].day),
      ("run also active", ["training", "active"], runs[0]),
      ("bad start", run + ["startedDay"], "today"), ("no rows", run + ["rows"], nil),
      ("nameless exercise", row + ["exercise", "name"], " "),
      ("no checkmark", row + ["completed"], nil),
      ("zero plan", row + ["exercise", "plannedSets"], 0),
      ("negative load", row + ["sets", 2, "kilograms"], -5),
      ("huge load", row + ["sets", 2, "kilograms"], 1e9),
      ("fractional reps", row + ["sets", 2, "reps"], 1.5),
      ("huge reps", row + ["sets", 2, "reps"], 100_000),
      ("bad identity", row + ["sets", 2, "id"], "x"),
      ("unknown unit", ["training", "preferredUnit"], "stone"),
      ("empty routine", ["training", "routines", 0, "exercises"], [Any]()),
      ("unknown award", ["achievements", "seen"], [9]),
    ]
    for (name, path, replacement) in cases {
      let data = try JSONSerialization.data(withJSONObject: change(base, path, replacement))
      XCTAssertThrowsError(try JSONDecoder().decode(History.self, from: data), name)
    }
    XCTAssertThrowsError(try JSONDecoder().decode(History.self, from: encoded.dropLast(40)))
    XCTAssertThrowsError(try JSONDecoder().decode(History.self, from: Data()))

    // Even a valid file cannot replace existing records of any kind.
    let store = Store(folder: try folder())
    let url = try file(store)
    let future = History(days: [Day.shift(today, 1)])
    XCTAssertThrowsError(try store.commit(.restore(future), day: today, revision: 0))
    XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
    try train(.save(Routine(name: "Mine", exercises: [Exercise(name: "Row")])), store)
    let mine = try Data(contentsOf: url)
    XCTAssertThrowsError(try store.commit(.restore(valid), day: today, revision: 0))
    XCTAssertEqual(try Data(contentsOf: url), mine)
    // A damaged file is reported and never replaced by a fresh history.
    let damaged = mine.dropLast(9)
    try damaged.write(to: url)
    XCTAssertThrowsError(try store.commit(.workout(true), day: today, revision: 0))
    XCTAssertThrowsError(try store.commit(.restore(valid), day: today, revision: 0))
    XCTAssertEqual(try Data(contentsOf: url), Data(damaged))
  }

  func testCorrectionsKeepExerciseHistory() throws {
    let (state, bench) = try complete()
    let store = Store(folder: try folder())
    try JSONEncoder().encode(state).write(to: try file(store))
    let revision = state.revision
    func log(_ history: History) -> [String] {
      let log = ExerciseLog(bench.id, history: history)
      return log.entries.map { "\($0.id) \($0.day) \($0.row)" } + log.peaks.map { "\($0)" }
        + log.recordRuns.map(\.uuidString).sorted()
    }
    let detailed = state.sessions[2]
    let empty = Day.shift(detailed.day, 1)
    let added = try store.commit(.correction(day: empty, add: true), day: today, revision: revision)
    XCTAssertEqual(log(added), log(state))
    let removed = try store.commit(
      .correction(day: empty, add: false), day: today, revision: revision + 1)
    XCTAssertEqual(removed.sessions, state.sessions)
    XCTAssertEqual(removed.training, state.training)
    // Adding over a detailed day and removing it without its identity change nothing.
    let same = try store.commit(
      .correction(day: detailed.day, add: true), day: today, revision: revision + 2)
    XCTAssertEqual(same, removed)
    XCTAssertThrowsError(
      try store.commit(
        .correction(day: detailed.day, add: false), day: today, revision: revision + 2))
    XCTAssertEqual(try store.read(), removed)
    // A confirmed removal recalculates the record trail from what remains.
    let cut = try store.commit(
      .correction(day: detailed.day, add: false, deleting: detailed.id), day: today,
      revision: revision + 2)
    let corrected = ExerciseLog(bench.id, history: cut)
    XCTAssertEqual(corrected.peaks.map(\.kilograms), [60, 61, 65])
    XCTAssertEqual(corrected.recordRuns.count, 2)
    XCTAssertEqual(corrected.heaviest?.kilograms, 65)
    XCTAssertEqual(cut.training, state.training)
  }
}
