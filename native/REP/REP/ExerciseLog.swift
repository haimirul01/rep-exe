import Foundation

// Reads only finished runs. Array order disambiguates finishes on the same civil day.
struct ExerciseLog {
  struct Entry: Identifiable {
    let id: UUID
    let day: String
    let routine: String
    let row: WorkoutRun.Row
    var completed: [WorkoutSet] { row.sets.filter(\.completed) }
    var measured: [WorkoutSet] { completed.filter { $0.kilograms != nil || $0.reps != nil } }
  }
  struct Peak: Identifiable {
    let day: String
    let kilograms: Decimal
    let reps: Int?
    var id: String { day }
  }

  let entries: [Entry]
  let previous: Entry?
  let peaks: [Peak]
  let heaviest: Peak?
  let completedCount: Int
  let recordRuns: Set<UUID>

  init(_ exerciseID: UUID, history: History) {
    var results: [Entry] = []
    var daily: [Peak] = []
    var count = 0
    for session in history.sessions.sorted(by: { $0.day > $1.day }) {
      var best: Peak?
      for run in (session.runs ?? []).reversed() {
        guard let row = run.rows.first(where: { $0.id == exerciseID }) else { continue }
        let entry = Entry(id: run.id, day: session.day, routine: run.routine.name, row: row)
        results.append(entry)
        for set in entry.completed {
          count += 1
          guard let kg = set.kilograms, set.reps != 0 else { continue }
          let candidate = Peak(day: session.day, kilograms: kg, reps: set.reps)
          if let current = best, !Self.exceeds(candidate, current) { continue }
          best = candidate
        }
      }
      if let best { daily.append(best) }
    }
    var records = Set<UUID>()
    var prior: Decimal?
    for entry in results.reversed() {
      let loads = entry.completed.filter { $0.reps != 0 }.compactMap(\.kilograms)
      guard let top = loads.max() else { continue }
      if let prior, top > prior { records.insert(entry.id) }
      prior = max(prior ?? top, top)
    }
    recordRuns = records
    entries = results
    completedCount = count
    previous = results.first { !$0.measured.isEmpty }
    peaks = daily.reversed()
    heaviest = daily.max { Self.exceeds($1, $0) }
  }

  private static func exceeds(_ lhs: Peak, _ rhs: Peak) -> Bool {
    if lhs.kilograms != rhs.kilograms { return lhs.kilograms > rhs.kilograms }
    return (lhs.reps ?? -1) > (rhs.reps ?? -1)
  }

  // Only a deliberate check-off can trigger feedback. A first measurement is a baseline.
  func breaksRecord(_ set: WorkoutSet, in row: WorkoutRun.Row) -> Bool {
    guard set.completed, set.reps != 0, let kg = set.kilograms, let baseline = heaviest,
      kg > baseline.kilograms
    else { return false }
    return !row.sets.contains {
      $0.id != set.id && $0.completed && $0.reps != 0 && ($0.kilograms ?? -1) >= kg
    }
  }
}

struct ExerciseChoice: Identifiable {
  let exercise: Exercise
  let source: String
  var id: UUID { exercise.id }

  static func catalog(_ history: History) -> [Self] {
    var choices: [Self] = []
    var seen = Set<UUID>()
    func include(_ exercise: Exercise, _ source: String) {
      if seen.insert(exercise.id).inserted {
        choices.append(Self(exercise: exercise, source: source))
      }
    }
    for routine in history.training.routines {
      for exercise in routine.exercises { include(exercise, routine.name) }
    }
    for session in history.sessions.sorted(by: { $0.day > $1.day }) {
      for run in (session.runs ?? []).reversed() {
        for row in run.rows { include(row.exercise, run.routine.name + " · " + session.day) }
      }
    }
    return choices.sorted {
      $0.exercise.name.localizedStandardCompare($1.exercise.name) == .orderedAscending
    }
  }
}
