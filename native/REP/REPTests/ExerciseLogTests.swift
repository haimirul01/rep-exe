import XCTest

@testable import REP

final class ExerciseLogTests: XCTestCase {
  let exercise = Exercise(name: "Press")
  let day = "2026-01-12"
  let later = "2026-01-19"

  private func train(_ action: Training.Action, in state: inout History, day: String) throws {
    try state.apply(.train(action, expected: state.training.revision), today: day)
  }

  private func perform(
    _ plan: Routine, _ sets: [WorkoutSet], day: String, state: inout History, finish: Bool = true
  ) throws {
    try train(.save(plan), in: &state, day: day)
    try train(.start(plan.id), in: &state, day: day)
    let id = plan.exercises[0].id
    for item in sets {
      try train(.sets(id, .append), in: &state, day: day)
      let set = try XCTUnwrap(state.training.active?.rows.first?.sets.last)
      try train(.sets(id, .weight(set.id, item.kilograms)), in: &state, day: day)
      try train(.sets(id, .reps(set.id, item.reps)), in: &state, day: day)
      if item.completed { try train(.sets(id, .toggle(set.id)), in: &state, day: day) }
    }
    if finish {
      try state.apply(.finish(expected: state.training.revision, confirmPartial: true), today: day)
    }
  }

  func testIdentityOrderingAndExclusion() throws {
    var state = History()
    let plan = Routine(name: "Upper", exercises: [exercise])
    try perform(
      plan, [WorkoutSet(kilograms: 60, reps: 9, completed: true)], day: day, state: &state)
    var copy = plan.duplicate()
    copy.exercises[0].name = "Barbell press"
    try perform(
      copy, [WorkoutSet(kilograms: 65, reps: 8, completed: true)], day: day, state: &state)
    let unrelated = Routine(name: "Other", exercises: [Exercise(name: "Press")])
    try perform(
      unrelated, [WorkoutSet(kilograms: 99, reps: 1, completed: true)], day: later, state: &state)
    let choices = ExerciseChoice.catalog(state)
    XCTAssertEqual(choices.count, 2)
    let reused = try XCTUnwrap(choices.first { $0.id == exercise.id })
    try perform(
      Routine(name: "New", exercises: [reused.exercise]),
      [WorkoutSet(kilograms: 100, reps: 4, completed: true)], day: later, state: &state,
      finish: false)
    let log = ExerciseLog(exercise.id, history: state)
    XCTAssertEqual(log.entries.map { $0.row.exercise.name }, ["Barbell press", "Press"])
    XCTAssertEqual(log.previous?.routine, copy.name)
    XCTAssertEqual(log.peaks.count, 1)
    XCTAssertEqual(log.heaviest?.kilograms, 65)
    XCTAssertEqual(log.completedCount, 2)
    XCTAssertEqual(Stats(state, later).xp, 200)
  }

  func testCopyProtectsEditsAndDoesNotAwardXP() throws {
    var state = History()
    let plan = Routine(name: "Upper", exercises: [exercise])
    let values = [
      WorkoutSet(kilograms: 0, reps: 12, completed: true), WorkoutSet(kilograms: 85, reps: 1),
      WorkoutSet(reps: 7, completed: true),
    ]
    try perform(plan, values, day: day, state: &state)
    try perform(plan, [WorkoutSet()], day: later, state: &state, finish: false)
    let log = ExerciseLog(exercise.id, history: state)
    let source = try XCTUnwrap(log.previous)
    let action = Training.Action.sets(exercise.id, .copyPrevious(source.row.sets, append: false))
    let revision = state.revision
    try train(action, in: &state, day: later)
    let row = try XCTUnwrap(state.training.active?.rows.first)
    XCTAssertEqual(row.sets.map(\.reps), [12, 7])
    XCTAssertEqual(row.sets.map(\.kilograms), [0, nil])
    XCTAssertFalse(row.completed)
    XCTAssertTrue(row.sets.allSatisfy { !$0.completed })
    XCTAssertTrue(Set(row.sets.map(\.id)).isDisjoint(with: source.row.sets.map(\.id)))
    XCTAssertThrowsError(try train(action, in: &state, day: later))
    try train(
      .sets(exercise.id, .copyPrevious(source.measured, append: true)), in: &state, day: later)
    XCTAssertEqual(state.training.active?.rows.first?.sets.map(\.reps), [12, 7, 12, 7])
    XCTAssertEqual(state.revision, revision)
    XCTAssertEqual(Stats(state, later).xp, 100)
    try state.apply(.finish(expected: state.training.revision, confirmPartial: true), today: later)
    let saved = ExerciseLog(exercise.id, history: state)
    XCTAssertEqual(saved.previous?.day, day)
    XCTAssertEqual(saved.completedCount, 2)
    XCTAssertEqual(saved.heaviest?.kilograms, 0)
    XCTAssertEqual(Stats(state, later).xp, 200)
  }

  func testMissingDataUnitsAndRecordEligibility() throws {
    var state = History()
    let plan = Routine(name: "Upper", exercises: [exercise])
    let kg = try XCTUnwrap(WorkoutSet.weight("100", unit: .lb))
    try perform(
      plan,
      [
        WorkoutSet(kilograms: kg, completed: true),
        WorkoutSet(kilograms: 100, reps: 0, completed: true), WorkoutSet(kilograms: 150, reps: 5),
      ], day: day, state: &state)
    try perform(
      plan, [WorkoutSet(completed: true), WorkoutSet(reps: 8, completed: true)], day: later,
      state: &state)
    let log = ExerciseLog(exercise.id, history: state)
    XCTAssertEqual(log.previous?.day, later)
    XCTAssertEqual(log.previous?.measured.count, 1)
    XCTAssertEqual(log.peaks.count, 1)
    XCTAssertNil(log.heaviest?.reps)
    XCTAssertEqual(WeightUnit.lb.display(try XCTUnwrap(log.heaviest?.kilograms)), "100")
    var row = WorkoutRun.Row(exercise: exercise)
    var new = WorkoutSet(kilograms: 50, reps: 6)
    XCTAssertFalse(log.breaksRecord(new, in: row))
    new.completed = true
    XCTAssertFalse(ExerciseLog(exercise.id, history: History()).breaksRecord(new, in: row))
    XCTAssertTrue(log.breaksRecord(new, in: row))
    row.sets = [WorkoutSet(kilograms: 50, reps: 5, completed: true)]
    XCTAssertFalse(log.breaksRecord(new, in: row))
  }

  func testHistoricalRemovalAndLegacyHistory() throws {
    var state = History(days: ["2026-01-01"])
    let plan = Routine(name: "Upper", exercises: [exercise])
    try perform(plan, [], day: "2026-01-05", state: &state)
    XCTAssertNil(ExerciseLog(exercise.id, history: state).previous)
    try perform(
      plan,
      [
        WorkoutSet(kilograms: 60, reps: 5, completed: true),
        WorkoutSet(kilograms: 60, reps: 7, completed: true),
      ], day: day, state: &state)
    try perform(
      plan, [WorkoutSet(kilograms: 75, reps: 6, completed: true)], day: later, state: &state)
    let log = ExerciseLog(exercise.id, history: state)
    XCTAssertEqual(log.peaks.map(\.kilograms), [60, 75])
    XCTAssertEqual(log.recordRuns, [try XCTUnwrap(log.entries.first?.id)])
    let id = try XCTUnwrap(state.sessions.last?.id)
    let edit = History.Edit.correction(day: later, add: false, deleting: id)
    let previous = state
    try state.apply(edit, today: "2026-01-22")
    state.trackMilestones(from: previous, edit: edit, day: "2026-01-22")
    let reloaded = try JSONDecoder().decode(History.self, from: JSONEncoder().encode(state))
    let corrected = ExerciseLog(exercise.id, history: reloaded)
    XCTAssertEqual(corrected.heaviest?.kilograms, 60)
    XCTAssertEqual(corrected.heaviest?.reps, 7)
    XCTAssertEqual(corrected.previous?.day, day)
    XCTAssertEqual(corrected.entries.count, 2)
    XCTAssertTrue(corrected.recordRuns.isEmpty)
    XCTAssertTrue(state.achievements?.pending.isEmpty == true)
  }
}
