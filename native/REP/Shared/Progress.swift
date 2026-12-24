import Foundation

enum Day {
  static var utc: Calendar {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(secondsFromGMT: 0)!
    return cal
  }

  static func key(_ date: Date = Date(), zone: TimeZone = .current) -> String {
    var cal = utc
    cal.timeZone = zone
    let c = cal.dateComponents([.year, .month, .day], from: date)
    return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
  }

  static func parse(_ key: String) -> Date? {
    let parts = key.split(separator: "-").compactMap { Int($0) }
    guard key.utf8.count == 10, parts.count == 3,
      let date = utc.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])),
      self.key(date, zone: utc.timeZone) == key
    else { return nil }
    return date
  }

  // Arithmetic on civil dates stays independent of local daylight saving transitions.
  static func shift(_ day: String, _ n: Int) -> String {
    key(parse(day)!.addingTimeInterval(Double(n) * 86400), zone: utc.timeZone)
  }

  static func monday(_ day: String) -> String {
    shift(day, -((utc.component(.weekday, from: parse(day)!) + 5) % 7))
  }
}

enum Flame: Int, CaseIterable {
  case ember, ignited, blaze, inferno, spiritfire, eternal
  var name: String { String(describing: self).capitalized }
  var threshold: Int { [0, 1, 4, 8, 12, 24][rawValue] }
  static func at(_ weeks: Int) -> Flame {
    allCases.last { weeks >= $0.threshold } ?? .ember
  }
}

enum TrackerError: LocalizedError {
  case unavailable, invalid, stale, nonempty, protectedSession
  var errorDescription: String? {
    switch self {
    case .unavailable: return "Shared storage unavailable. Check the App Group on both targets."
    case .invalid: return "Invalid REP.EXE history. Check the version, dates and weekly goals."
    case .stale: return "The day or your progress changed. Try again."
    case .nonempty: return "Import requires empty history and no saved or active routines."
    case .protectedSession:
      return "Remove a saved checklist from Workout history after reviewing its details."
    }
  }
}

struct History: Codable, Equatable {
  enum CodingKeys: String, CodingKey {
    case version, revision, sessions, targets, evolution, achievements, training
  }
  static let defaultGoal = 4
  let version = 4
  private(set) var training = Training()
  var revision = 0
  private(set) var sessions: [WorkoutSession] = []
  var days: [String] { sessions.map(\.day) }
  var targets: [String: Int] = [:]
  var evolution: EvolutionState?
  var achievements: AchievementRecord?

  init(days: [String] = [], targets: [String: Int] = [:]) {
    sessions = days.map(WorkoutSession.legacy)
    self.targets = targets
  }

  func checked() throws -> Self {
    let days = self.days
    let runs = sessions.flatMap { $0.runs ?? [] } + [training.active].compactMap { $0 }
    guard training.valid, runs.allSatisfy(\.valid), Set(runs.map(\.id)).count == runs.count,
      Set(sessions.map(\.id)).count == sessions.count,
      sessions.allSatisfy({ !$0.id.isEmpty }), (0...9_007_199_254_740_991).contains(revision),
      Set(days).count == days.count, days.allSatisfy({ Day.parse($0) != nil }),
      targets.allSatisfy({
        Day.parse($0.key) != nil && Day.monday($0.key) == $0.key && (1...7).contains($0.value)
      })
    else { throw TrackerError.invalid }
    return self
  }

  func target(_ week: String) -> Int {
    targets.keys.filter { $0 <= week }.max().flatMap { targets[$0] } ?? Self.defaultGoal
  }

  enum Edit {
    case workout(Bool)
    case correction(day: String, add: Bool, deleting: String? = nil)
    case train(Training.Action, expected: UUID?)
    case finish(expected: UUID?, confirmPartial: Bool)
    case goal(Int)
    case restore(History)
  }

  mutating func apply(_ edit: Edit, today: String) throws {
    guard Day.parse(today) != nil else { throw TrackerError.invalid }
    switch edit {
    case .workout(let add):
      guard try updateAttendance(today, add: add) else { return }
    case .correction(let day, let add, let deleting):
      guard Day.parse(day) != nil, day < today || (day == today && deleting != nil && !add)
      else { throw TrackerError.invalid }
      guard try updateAttendance(day, add: add, deleting: deleting) else { return }
    case .train(let action, let expected):
      guard training.revision == expected else { throw TrackerError.stale }
      try training.apply(action, day: today)
      return
    case .finish(let expected, let confirmed):
      guard training.revision == expected, let run = training.active, !run.partial || confirmed
      else { throw TrackerError.stale }
      try training.apply(.discard, day: today)
      if let index = sessions.firstIndex(where: { $0.day == today }) {
        sessions[index].runs = (sessions[index].runs ?? []) + [run]
      } else {
        var session = WorkoutSession(day: today)
        session.runs = [run]
        sessions.append(session)
      }
    case .goal(let value):
      guard (1...7).contains(value) else { throw TrackerError.invalid }
      let week = Day.monday(today)
      let next = Day.shift(week, 7)
      targets[next] = nil
      targets[Stats(self, today).complete ? next : week] = value
    case .restore(let history):
      guard days.isEmpty && targets.isEmpty && training.routines.isEmpty && training.active == nil
      else { throw TrackerError.nonempty }
      guard history.days.allSatisfy({ $0 <= today }) else { throw TrackerError.invalid }
      let prior = revision
      self = try history.checked()
      revision = prior
    }
    revision += 1
  }

  private mutating func updateAttendance(_ day: String, add: Bool, deleting: String? = nil) throws
    -> Bool
  {
    guard sessions.contains(where: { $0.day == day }) != add else { return false }
    if add {
      sessions.append(WorkoutSession(day: day))
    } else {
      if let session = sessions.first(where: { $0.day == day }), session.runs?.isEmpty == false,
        deleting != session.id
      {
        throw TrackerError.protectedSession
      }
      sessions.removeAll { $0.day == day }
    }
    return true
  }
}

extension History {
  private enum LegacyKeys: String, CodingKey { case days }

  init(from decoder: Decoder) throws {
    let values = try decoder.container(keyedBy: CodingKeys.self)
    let legacy = try decoder.container(keyedBy: LegacyKeys.self)
    let version = try values.decode(Int.self, forKey: .version)
    switch version {
    case 1 where !values.contains(.sessions):
      sessions = try legacy.decode([String].self, forKey: .days).map(WorkoutSession.legacy)
    case 2, 3, 4:
      guard !legacy.contains(.days) else { throw TrackerError.invalid }
      if version >= 3 { training = try values.decode(Training.self, forKey: .training) }
      sessions = try values.decode([WorkoutSession].self, forKey: .sessions)
    default: throw TrackerError.invalid
    }
    guard version >= 3 || (!values.contains(.training) && sessions.allSatisfy({ $0.runs == nil }))
    else { throw TrackerError.invalid }
    revision = try values.decode(Int.self, forKey: .revision)
    targets = try values.decode([String: Int].self, forKey: .targets)
    evolution = try values.decodeIfPresent(EvolutionState.self, forKey: .evolution)
    achievements = try values.decodeIfPresent(AchievementRecord.self, forKey: .achievements)
    _ = try checked()
  }
}

struct Stats {
  let today: String
  let total, xp, count, target, nextTarget, best, streak, wins: Int
  let logged: Bool
  let detailed: Bool
  let heatmap: [[String]]
  var intoLevel: Int { xp % 500 }
  static func experience(workouts: Int, wins: Int) -> Int { workouts * 100 + wins * 200 }
  static func level(for xp: Int) -> Int { 1 + xp / 500 }
  var level: Int { Self.level(for: xp) }
  var complete: Bool { count >= target }
  var flame: Flame { .at(streak) }
  var rank: String {
    let tier = [3, 6, 10, 20, 35, 50].filter { level >= $0 }.count
    return ["Recruit", "Scout", "Ranger", "Knight", "Vanguard", "Guardian", "Legend"][tier]
  }
  var badges: [Bool] { Achievement.allCases.map { $0.earned(self) } }

  init(_ history: History, _ today: String = Day.key()) {
    self.today = today
    let week = Day.monday(today)
    let days = Set(history.days)
    let counts = Dictionary(grouping: days, by: Day.monday).mapValues(\.count)
    let won = counts.keys.sorted().filter { counts[$0]! >= history.target($0) }
    var run = 0
    var peak = 0
    var active = 0
    var previous: String?
    for start in won {
      run = previous == Day.shift(start, -7) ? run + 1 : 1
      peak = max(peak, run)
      if start == week || start == Day.shift(week, -7) { active = run }
      previous = start
    }
    best = peak
    streak = active
    wins = won.count
    total = days.count
    logged = days.contains(today)
    detailed = history.sessions.contains { $0.day == today && $0.runs?.isEmpty == false }
    xp = Self.experience(workouts: total, wins: wins)
    count = counts[week] ?? 0
    target = history.target(week)
    nextTarget = history.target(Day.shift(week, 7))
    heatmap = (0..<12).map { column in
      (0..<7).map { row in
        let d = Day.shift(week, (column - 11) * 7 + row)
        if days.contains(d) { return "logged" }
        return d == today ? "today" : d > today ? "future" : "rest"
      }
    }
  }
}
