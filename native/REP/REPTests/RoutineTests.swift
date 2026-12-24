import XCTest

@testable import REP

final class RoutineTests: XCTestCase {
  let plan = Routine(name: "Pull", exercises: [Exercise(name: "Row"), Exercise(name: "Curl")])
  let today = Day.key()

  private func temporaryStore() throws -> Store {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    addTeardownBlock { try FileManager.default.removeItem(at: url) }
    return Store(folder: url)
  }

  func testLibraryAndIndependentSnapshot() throws {
    var state = History()
    func change(_ action: Training.Action) throws {
      try state.apply(.train(action, expected: state.training.revision), today: today)
    }
    XCTAssertThrowsError(try change(.save(Routine(name: "  "))))
    try change(.save(plan))
    let copy = plan.duplicate()
    try change(.save(copy))
    XCTAssertNotEqual(copy.id, plan.id)
    XCTAssertEqual(copy.exercises, plan.exercises)
    try change(.start(plan.id))
    XCTAssertThrowsError(try change(.start(copy.id)))
    var edited = plan
    edited.name = "Back"
    edited.exercises.reverse()
    edited.exercises[0].name = "Hammer curl"
    try change(.save(edited))
    XCTAssertEqual(state.training.routines, [edited, copy])
    XCTAssertEqual(edited.exercises.first?.id, plan.exercises.last?.id)
    try change(.delete(plan.id))
    XCTAssertEqual(state.training.active?.routine, plan)
    let extra = Exercise(name: "Carry")
    try change(.add(extra))
    try change(.remove(plan.exercises[0].id))
    XCTAssertEqual(state.training.active?.rows.map(\.exercise), [plan.exercises[1], extra])
    XCTAssertEqual(state.training.routines, [copy])
    try change(.discard)
    XCTAssertNil(state.training.active)
    XCTAssertEqual(Stats(state).xp, 0)
  }

  func testRestorationTogglesAndPartialFinish() throws {
    let store = try temporaryStore()
    let created = try store.commit(.train(.save(plan), expected: nil), day: today, revision: 0)
    let started = try store.commit(
      .train(.start(plan.id), expected: created.training.revision), day: today, revision: 0)
    let id = plan.exercises[0].id
    let checked = try store.commit(
      .train(.toggle(id), expected: started.training.revision), day: today, revision: 0)
    let relaunched = Store(folder: store.folder)
    XCTAssertEqual(try relaunched.read(), checked)
    XCTAssertEqual(Stats(checked).xp, 0)
    XCTAssertEqual(checked.training.active?.completed, 1)
    XCTAssertThrowsError(
      try relaunched.commit(
        .train(.discard, expected: started.training.revision), day: today, revision: 0))
    let undo = try relaunched.commit(
      .train(.toggle(id), expected: checked.training.revision), day: today, revision: 0)
    XCTAssertEqual(undo.training.active?.completed, 0)
    let again = try relaunched.commit(
      .train(.toggle(id), expected: undo.training.revision), day: today, revision: 0)
    let token = again.training.revision
    XCTAssertThrowsError(
      try store.commit(.finish(expected: token, confirmPartial: false), day: today, revision: 0))
    XCTAssertEqual(try store.read(), again)
    let finished = try store.commit(
      .finish(expected: token, confirmPartial: true), day: today, revision: 0)
    XCTAssertNil(finished.training.active)
    XCTAssertEqual(Stats(finished).xp, 100)
    XCTAssertEqual(finished.achievements?.pending, [.firstRep])
    let deleted = try store.commit(
      .train(.delete(plan.id), expected: finished.training.revision), day: today, revision: 1)
    XCTAssertEqual(try relaunched.read().sessions.first?.runs?.first, again.training.active)
    XCTAssertTrue(deleted.training.routines.isEmpty)
    XCTAssertThrowsError(try store.commit(.workout(false), day: today, revision: 1))
    XCTAssertEqual(try store.read(), deleted)
  }

  func testWidgetDuringWorkoutAndSameDayRuns() throws {
    let app = try temporaryStore()
    let widget = Store(folder: app.folder)
    let goal = try app.commit(.goal(1), day: today, revision: 0)
    let created = try app.commit(
      .train(.save(plan), expected: nil), day: today, revision: goal.revision)
    let started = try app.commit(
      .train(.start(plan.id), expected: created.training.revision), day: today, revision: 1)
    let log = try widget.commit(.workout(true), day: today, revision: goal.revision)
    XCTAssertEqual(log.training, started.training)
    let undo = try widget.commit(.workout(false), day: today, revision: 2)
    XCTAssertEqual(undo.training, started.training)
    let relog = try widget.commit(.workout(true), day: today, revision: 3)
    let finish = History.Edit.finish(expected: started.training.revision, confirmPartial: true)
    XCTAssertThrowsError(try app.commit(finish, day: today, revision: 1))
    let saved = try app.commit(finish, day: today, revision: 4)
    XCTAssertEqual(saved.sessions.first?.id, relog.sessions.first?.id)
    XCTAssertEqual(saved.achievements, relog.achievements)
    XCTAssertEqual(saved.evolution, relog.evolution)
    XCTAssertEqual(saved.sessions.first?.runs?.first, started.training.active)
    let next = try app.commit(
      .train(.start(plan.id), expected: saved.training.revision), day: today, revision: 5)
    let twice = try app.commit(
      .finish(expected: next.training.revision, confirmPartial: true), day: today, revision: 5)
    XCTAssertEqual(twice.sessions.first?.runs?.count, 2)
    XCTAssertEqual(Stats(twice).xp, 300)
    XCTAssertEqual(twice.days, [today])
    XCTAssertThrowsError(try widget.commit(.workout(false), day: today, revision: 4))
    XCTAssertEqual(try widget.read(), twice)
  }

  func testMidnightAndHistoricalProtection() throws {
    let start = "2025-12-31"
    let finish = "2026-01-01"
    var state = History()
    try state.apply(.train(.save(plan), expected: nil), today: start)
    try state.apply(.train(.start(plan.id), expected: state.training.revision), today: start)
    for exercise in plan.exercises {
      try state.apply(.train(.toggle(exercise.id), expected: state.training.revision), today: start)
    }
    try state.apply(
      .finish(expected: state.training.revision, confirmPartial: false), today: finish)
    XCTAssertEqual(state.days, [finish])
    let session = try XCTUnwrap(state.sessions.first)
    XCTAssertEqual(session.runs?.first?.startedDay, start)
    XCTAssertEqual(session.runs?.first?.completed, 2)
    let tomorrow = "2026-01-02"
    XCTAssertThrowsError(try state.apply(.correction(day: finish, add: false), today: tomorrow))
    XCTAssertThrowsError(
      try state.apply(.correction(day: finish, add: false, deleting: "wrong"), today: tomorrow))
    try state.apply(.correction(day: start, add: true), today: tomorrow)
    XCTAssertEqual(state.sessions.first, session)
    try state.apply(.correction(day: finish, add: false, deleting: session.id), today: tomorrow)
    XCTAssertEqual(state.days, [start])
  }

  func testV2AttendanceRoundTripAndImportGuard() throws {
    let bytes = Data(
      #"{"version":2,"revision":4,"sessions":[{"id":"existing","day":"2024-01-01"}],"targets":{}}"#
        .utf8)
    var history = try JSONDecoder().decode(History.self, from: bytes)
    XCTAssertNil(history.training.active)
    XCTAssertEqual(history.sessions.first?.id, "existing")
    XCTAssertEqual(Stats(history).xp, 100)
    try history.apply(.train(.save(plan), expected: nil), today: today)
    XCTAssertEqual(
      try JSONDecoder().decode(History.self, from: JSONEncoder().encode(history)), history)
    var empty = History()
    try empty.apply(.train(.save(plan), expected: nil), today: today)
    XCTAssertThrowsError(try empty.apply(.restore(history), today: today))
  }
}
