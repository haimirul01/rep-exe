import Foundation

struct Exercise: Identifiable, Codable, Equatable {
  var id = UUID()
  var name: String
  var plannedSets: Int?
  static let planRange = 1...20
  var valid: Bool {
    !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
      && (plannedSets.map { Self.planRange.contains($0) } ?? true)
  }
}

struct Routine: Identifiable, Codable, Equatable {
  var id = UUID()
  var name: String
  var exercises: [Exercise] = []

  func duplicate() -> Routine {
    // Shared movements retain their identity across related plans.
    Routine(name: name + " copy", exercises: exercises)
  }

  var valid: Bool {
    !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !exercises.isEmpty
      && Set(exercises.map(\.id)).count == exercises.count
      && exercises.allSatisfy(\.valid)
  }
}

// Keep the original prescription and the actual checklist independent.
struct WorkoutRun: Identifiable, Codable, Equatable {
  struct Row: Identifiable, Codable, Equatable {
    let exercise: Exercise
    var id: UUID { exercise.id }
    var completed = false
    var sets: [WorkoutSet]

    init(exercise: Exercise) {
      self.exercise = exercise
      sets = (0..<(exercise.plannedSets ?? 0)).map { _ in WorkoutSet() }
    }

    init(from decoder: Decoder) throws {
      let values = try decoder.container(keyedBy: CodingKeys.self)
      exercise = try values.decode(Exercise.self, forKey: .exercise)
      completed = try values.decode(Bool.self, forKey: .completed)
      sets = try values.decodeIfPresent([WorkoutSet].self, forKey: .sets) ?? []
    }

    var valid: Bool {
      exercise.valid && Set(sets.map(\.id)).count == sets.count && sets.allSatisfy(\.valid)
    }
  }
  let id: UUID
  let routine: Routine
  let startedDay: String
  var rows: [Row]
  var completed: Int { rows.filter(\.completed).count }
  var partial: Bool { rows.isEmpty || completed < rows.count }

  init(routine: Routine, day: String) {
    id = UUID()
    self.routine = routine
    startedDay = day
    rows = routine.exercises.map { Row(exercise: $0) }
  }

  var valid: Bool {
    routine.valid && Day.parse(startedDay) != nil && Set(rows.map(\.id)).count == rows.count
      && rows.allSatisfy(\.valid)
  }
}

struct Training: Codable, Equatable {
  // Checklist writes must not invalidate a widget's attendance revision.
  private var preferredUnit: WeightUnit?
  var unit: WeightUnit { preferredUnit ?? .kg }
  private(set) var revision: UUID?
  private(set) var routines: [Routine] = []
  private(set) var active: WorkoutRun?

  enum Action {
    case unit(WeightUnit)
    case sets(UUID, WorkoutSet.Edit)
    case save(Routine)
    case delete(UUID)
    case start(UUID)
    case discard
    case toggle(UUID)
    case add(Exercise)
    case remove(UUID)
  }

  mutating func apply(_ action: Action, day: String) throws {
    switch action {
    case .unit(let value): preferredUnit = value
    case .sets(let id, let edit):
      guard let i = active?.rows.firstIndex(where: { $0.id == id }) else {
        throw TrackerError.stale
      }
      try active?.rows[i].editSets(edit)
    case .save(let routine):
      guard routine.valid else { throw TrackerError.invalid }
      if let index = routines.firstIndex(where: { $0.id == routine.id }) {
        routines[index] = routine
      } else {
        routines.append(routine)
      }
    case .delete(let id):
      routines.removeAll { $0.id == id }
    case .start(let id):
      guard active == nil, let routine = routines.first(where: { $0.id == id }) else {
        throw TrackerError.stale
      }
      active = WorkoutRun(routine: routine, day: day)
    case .discard:
      guard active != nil else { throw TrackerError.stale }
      active = nil
    case .toggle(let id):
      guard let i = active?.rows.firstIndex(where: { $0.id == id }) else {
        throw TrackerError.stale
      }
      active?.rows[i].completed.toggle()
    case .add(let exercise):
      guard active != nil, active?.rows.contains(where: { $0.id == exercise.id }) == false,
        exercise.valid
      else { throw TrackerError.invalid }
      active?.rows.append(.init(exercise: exercise))
    case .remove(let id):
      guard active?.rows.contains(where: { $0.id == id }) == true else { throw TrackerError.stale }
      active?.rows.removeAll { $0.id == id }
    }
    revision = UUID()
  }

  var valid: Bool {
    Set(routines.map(\.id)).count == routines.count && routines.allSatisfy(\.valid)
      && active?.valid != false
  }
}
