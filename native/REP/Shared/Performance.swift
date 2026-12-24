import Foundation

enum WeightUnit: String, Codable, CaseIterable {
  case kg, lb

  private var factor: Decimal {
    self == .kg ? 1 : Decimal(45_359_237) / 100_000_000
  }

  func kilograms(_ value: Decimal) -> Decimal { value * factor }

  func display(_ kilograms: Decimal) -> String {
    let load = kilograms / factor
    // A small positive converted value must never look like explicit bodyweight.
    let digits = load > 0 && load < Decimal(1) / 1000 ? 6 : 3
    return load.formatted(.number.grouping(.never).precision(.fractionLength(0...digits)))
  }
}

struct WorkoutSet: Identifiable, Codable, Equatable {
  var id = UUID()
  var kilograms: Decimal?
  var reps: Int?
  var completed = false

  static let maxKilograms = Decimal(99_999_999) / 1000
  var valid: Bool {
    (kilograms.map { (0...Self.maxKilograms).contains($0) } ?? true)
      && (reps.map { (0...99999).contains($0) } ?? true)
  }

  // Empty input clears the value. Never accept a partial parse of pasted text.
  static func weight(_ text: String, unit: WeightUnit) throws -> Decimal? {
    if text.isEmpty { return nil }
    let raw = text.replacingOccurrences(of: ",", with: ".")
    guard raw.wholeMatch(of: #/(?:[0-9]{1,6}(?:\.[0-9]{0,3})?|\.[0-9]{1,3})/#) != nil,
      let value = Decimal(string: raw, locale: Locale(identifier: "en_US_POSIX")),
      unit.kilograms(value) <= maxKilograms
    else { throw TrackerError.invalid }
    return unit.kilograms(value)
  }

  static func repetitions(_ text: String) throws -> Int? {
    if text.isEmpty { return nil }
    guard text.wholeMatch(of: #/[0-9]{1,5}/#) != nil, let count = Int(text) else {
      throw TrackerError.invalid
    }
    return count
  }

  enum Edit {
    case append, duplicateLast
    case copyPrevious([WorkoutSet], append: Bool)
    case remove(UUID)
    case toggle(UUID)
    case weight(UUID, Decimal?)
    case reps(UUID, Int?)
  }
}

extension WorkoutRun.Row {
  var setSummary: String {
    "\(sets.filter(\.completed).count)/\(sets.count) sets"
  }

  var hasSetEntries: Bool {
    sets.contains { $0.completed || $0.kilograms != nil || $0.reps != nil }
  }

  mutating func editSets(_ edit: WorkoutSet.Edit) throws {
    switch edit {
    case .append: sets.append(WorkoutSet())
    case .copyPrevious(let source, let append):
      guard append || !hasSetEntries else { throw TrackerError.stale }
      let start = append ? sets.count : 0
      let values = source.filter { $0.completed && ($0.kilograms != nil || $0.reps != nil) }
      guard !values.isEmpty, values.allSatisfy(\.valid) else { throw TrackerError.invalid }
      for (offset, value) in values.enumerated() {
        let index = start + offset
        if index == sets.count { sets.append(WorkoutSet()) }
        sets[index].kilograms = value.kilograms
        sets[index].reps = value.reps
      }
    case .duplicateLast:
      guard let last = sets.last else { throw TrackerError.stale }
      sets.append(WorkoutSet(kilograms: last.kilograms, reps: last.reps))
    case .remove(let id), .toggle(let id), .weight(let id, _), .reps(let id, _):
      guard let index = sets.firstIndex(where: { $0.id == id }) else { throw TrackerError.stale }
      var set = sets[index]
      switch edit {
      case .remove:
        sets.remove(at: index)
        return
      case .toggle: set.completed.toggle()
      case .weight(_, let kg): set.kilograms = kg
      case .reps(_, let count): set.reps = count
      default: throw TrackerError.invalid
      }
      guard set.valid else { throw TrackerError.invalid }
      sets[index] = set
    }
  }
}
