import Foundation
import XCTest

@testable import REP

final class SetTests: XCTestCase {
  private let today = Day.key()
  private let exercise = Exercise(name: "Dumbbell press", plannedSets: 2)

  func testNumericValuesAndUnits() throws {
    XCTAssertNil(try WorkoutSet.weight("", unit: .kg))
    XCTAssertEqual(try WorkoutSet.weight("0", unit: .kg), 0)
    XCTAssertEqual(try WorkoutSet.weight("2,125", unit: .kg), Decimal(2125) / 1000)
    XCTAssertEqual(try WorkoutSet.weight(".5", unit: .kg), Decimal(5) / 10)
    XCTAssertEqual(try WorkoutSet.weight("1", unit: .lb), Decimal(45_359_237) / 100_000_000)
    XCTAssertNil(try WorkoutSet.repetitions(""))
    XCTAssertEqual(try WorkoutSet.repetitions("0"), 0)
    XCTAssertEqual(try WorkoutSet.repetitions("12"), 12)
    for entry in ["-1", "+2", "1e2", "NaN", "1.2345", "1,2.3", "1 2", "120000", "x"] {
      XCTAssertThrowsError(try WorkoutSet.weight(entry, unit: .kg), entry)
      XCTAssertThrowsError(try WorkoutSet.repetitions(entry), entry)
    }
    XCTAssertThrowsError(try WorkoutSet.repetitions("1.5"))
    let pounds = try XCTUnwrap(WorkoutSet.weight("22.5", unit: .lb))
    XCTAssertEqual(WeightUnit.lb.display(pounds).replacingOccurrences(of: ",", with: "."), "22.5")
    XCTAssertEqual(WeightUnit.kg.display(pounds).replacingOccurrences(of: ",", with: "."), "10.206")
  }

  func testOrderedEditsAndIndependentCompletion() throws {
    var row = WorkoutRun.Row(exercise: exercise)
    XCTAssertEqual(row.sets.count, 2)
    XCTAssertTrue(row.sets.allSatisfy { !$0.completed && $0.kilograms == nil && $0.reps == nil })
    let first = row.sets[0].id
    let second = row.sets[1].id
    XCTAssertNotEqual(first, second)
    try row.editSets(.weight(second, 0))
    try row.editSets(.reps(second, 10))
    try row.editSets(.toggle(second))
    try row.editSets(.duplicateLast)
    XCTAssertEqual(row.sets[2].kilograms, 0)
    XCTAssertEqual(row.sets[2].reps, 10)
    XCTAssertNotEqual(row.sets[2].id, second)
    XCTAssertFalse(row.sets[2].completed)
    XCTAssertFalse(row.completed)
    try row.editSets(.toggle(second))
    XCTAssertFalse(row.sets[1].completed)
    try row.editSets(.remove(first))
    XCTAssertEqual(row.sets.first?.id, second)
    try row.editSets(.weight(second, nil))
    try row.editSets(.reps(second, nil))
    XCTAssertNil(row.sets.first?.kilograms)
    XCTAssertNil(row.sets.first?.reps)
    try row.editSets(.append)
    let saved = row
    XCTAssertThrowsError(try row.editSets(.weight(second, -1)))
    XCTAssertThrowsError(try row.editSets(.reps(second, -1)))
    XCTAssertThrowsError(try row.editSets(.remove(first)))
    XCTAssertEqual(row, saved)
    XCTAssertFalse(Exercise(name: "Invalid", plannedSets: -1).valid)
    XCTAssertFalse(Exercise(name: "Invalid", plannedSets: 21).valid)
  }

  func testPersistenceSnapshotsAndQuickLog() throws {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: dir) }
    let app = Store(folder: dir)
    let widget = Store(folder: dir)
    var state = try app.commit(.goal(1), day: today, revision: 0)
    func train(_ action: Training.Action) throws {
      state = try app.commit(
        .train(action, expected: state.training.revision), day: today, revision: state.revision)
    }
    XCTAssertEqual(state.training.unit, .kg)
    var plan = Routine(name: "Press", exercises: [exercise])
    try train(.save(plan))
    try train(.start(plan.id))
    plan.exercises[0].plannedSets = 4
    try train(.save(plan))
    let first = try XCTUnwrap(state.training.active?.rows.first?.sets.first?.id)
    try train(.unit(.lb))
    let weight = try WorkoutSet.weight("32.125", unit: state.training.unit)
    try train(.sets(exercise.id, .weight(first, weight)))
    try train(.sets(exercise.id, .reps(first, 8)))
    try train(.sets(exercise.id, .toggle(first)))
    let before = try XCTUnwrap(state.training.active?.rows.first?.sets)
    try train(.toggle(exercise.id))
    try train(.toggle(exercise.id))
    try train(.sets(exercise.id, .duplicateLast))
    XCTAssertEqual(state.training.routines[0].exercises[0].plannedSets, 4)
    XCTAssertEqual(state.training.active?.routine.exercises.first?.plannedSets, 2)
    XCTAssertEqual(state.training.active?.rows.first?.sets.count, 3)
    XCTAssertEqual(state.revision, 1)
    XCTAssertEqual(Stats(state).xp, 0)
    let reopened = try Store(folder: dir).read()
    XCTAssertEqual(reopened, state)
    XCTAssertEqual(reopened.training.unit, .lb)
    XCTAssertEqual(
      Array(try XCTUnwrap(reopened.training.active?.rows.first?.sets).prefix(2)), before)
    state = try widget.commit(.workout(true), day: today, revision: 1)
    let attendance = state
    try train(.unit(.kg))
    try train(.toggle(exercise.id))
    let snapshot = state.training.active
    state = try app.commit(
      .finish(expected: state.training.revision, confirmPartial: false), day: today, revision: 2)
    XCTAssertEqual(Stats(state).xp, 300)
    XCTAssertEqual(state.days, [today])
    XCTAssertEqual(state.sessions.first?.id, attendance.sessions.first?.id)
    XCTAssertEqual(state.achievements, attendance.achievements)
    XCTAssertEqual(state.evolution, attendance.evolution)
    try train(.delete(plan.id))
    let saved = try widget.read().sessions.first?.runs?.first
    XCTAssertEqual(saved, snapshot)
    XCTAssertEqual(saved?.rows.first?.sets.first?.kilograms, weight)
    XCTAssertEqual(saved?.rows.first?.sets.first?.reps, 8)
    XCTAssertEqual(saved?.rows.first?.sets.first?.completed, true)
  }

  func testChecklistOnlyMigration() throws {
    let plan = Routine(name: "Old", exercises: [Exercise(name: "Plank")])
    var state = History()
    try state.apply(.train(.save(plan), expected: nil), today: today)
    try state.apply(.train(.start(plan.id), expected: state.training.revision), today: today)
    try state.apply(
      .train(.toggle(plan.exercises[0].id), expected: state.training.revision), today: today)
    try state.apply(.finish(expected: state.training.revision, confirmPartial: false), today: today)
    try state.apply(.train(.start(plan.id), expected: state.training.revision), today: today)
    let encoded = try JSONEncoder().encode(state)
    // Remove all set arrays to reproduce a checklist-only v3 file, including
    // both the active and finished runs.
    func legacy(_ value: Any) -> Any {
      if var object = value as? [String: Any] {
        object.removeValue(forKey: "sets")
        return object.mapValues(legacy)
      }
      if let array = value as? [Any] { return array.map(legacy) }
      return value
    }
    var old = try XCTUnwrap(legacy(JSONSerialization.jsonObject(with: encoded)) as? [String: Any])
    old["version"] = 3
    let migrated = try JSONDecoder().decode(
      History.self, from: JSONSerialization.data(withJSONObject: old))
    XCTAssertEqual(migrated, state)
    XCTAssertEqual(migrated.sessions.first?.runs?.first?.rows.first?.completed, true)
    XCTAssertTrue(migrated.training.active?.rows.first?.sets.isEmpty == true)
    XCTAssertEqual(migrated.training.unit, .kg)
  }
}
