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
  case unavailable, invalid, stale, nonempty
  var errorDescription: String? {
    switch self {
    case .unavailable: return "Shared storage unavailable. Check the App Group on both targets."
    case .invalid: return "Invalid REP.EXE history. Check the version, dates and weekly goals."
    case .stale: return "The day or your progress changed. Try again."
    case .nonempty: return "Import requires an empty history to protect your progress."
    }
  }
}

struct History: Codable, Equatable {
  var version = 1
  var revision = 0
  var days: [String] = []
  var targets: [String: Int] = [:]
  var evolution: EvolutionState?

  func checked() throws -> Self {
    guard version == 1, (0...9_007_199_254_740_991).contains(revision),
      Set(days).count == days.count, days.allSatisfy({ Day.parse($0) != nil }),
      targets.allSatisfy({
        Day.parse($0.key) != nil && Day.monday($0.key) == $0.key && (1...7).contains($0.value)
      })
    else { throw TrackerError.invalid }
    return self
  }

  func target(_ week: String) -> Int {
    targets.keys.filter { $0 <= week }.max().flatMap { targets[$0] } ?? 4
  }

  enum Edit {
    case workout(Bool)
    case goal(Int)
    case restore(History)
  }

  mutating func apply(_ edit: Edit, today: String) throws {
    guard Day.parse(today) != nil else { throw TrackerError.invalid }
    switch edit {
    case .workout(let add):
      guard days.contains(today) != add else { return }
      if add { days.append(today) } else { days.removeAll { $0 == today } }
    case .goal(let value):
      guard (1...7).contains(value) else { throw TrackerError.invalid }
      let week = Day.monday(today)
      let next = Day.shift(week, 7)
      targets[next] = nil
      targets[Stats(self, today).complete ? next : week] = value
    case .restore(let history):
      guard days.isEmpty && targets.isEmpty else { throw TrackerError.nonempty }
      let prior = revision
      self = try history.checked()
      revision = prior
    }
    revision += 1
  }
}

struct Stats {
  let today: String
  let total, xp, count, target, nextTarget, best, streak, wins: Int
  let logged: Bool
  let heatmap: [[String]]
  var intoLevel: Int { xp % 500 }
  var level: Int { 1 + xp / 500 }
  var complete: Bool { count >= target }
  var flame: Flame { .at(streak) }
  var rank: String {
    let tier = [3, 6, 10, 20, 35, 50].filter { level >= $0 }.count
    return ["Recruit", "Scout", "Ranger", "Knight", "Vanguard", "Guardian", "Legend"][tier]
  }
  static let names = [
    "First rep", "On target", "Momentum", "Quarter century", "Knightfall", "Centurion",
  ]
  static let goals = [
    "Log one workout", "Meet a weekly goal", "Meet 4 goals in a row", "Log 25 workouts",
    "Reach level 10", "Log 100 workouts",
  ]
  var badges: [Bool] { [total >= 1, wins >= 1, best >= 4, total >= 25, level >= 10, total >= 100] }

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
    xp = total * 100 + wins * 200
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
