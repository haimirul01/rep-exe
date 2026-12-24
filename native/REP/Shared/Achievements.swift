import Foundation

// Stable IDs also select the paired full-colour and cold-steel sprites.
enum Achievement: Int, CaseIterable, Codable, Identifiable {
  case firstRep = 0
  case onTarget = 1
  case momentum = 2
  case quarterCentury = 3
  case knightfall = 4
  case centurion = 5
  var id: Int { rawValue }
  var title: String {
    ["First Rep", "On Target", "Momentum", "Quarter Century", "Knightfall", "Centurion"][id]
  }
  var requirement: String {
    [
      "Log one workout", "Meet a weekly goal", "Meet 4 goals in a row", "Log 25 workouts",
      "Reach level 10", "Log 100 workouts",
    ][id]
  }
  var target: Int { [1, 1, 4, 25, 10, 100][id] }
  func progress(_ s: Stats) -> Int {
    switch self {
    case .firstRep, .quarterCentury, .centurion: return s.total
    case .onTarget: return s.wins
    case .momentum: return s.best
    case .knightfall: return s.level
    }
  }
  func earned(_ stats: Stats) -> Bool { progress(stats) >= target }
  func asset(_ unlocked: Bool) -> String { "relic\(id)" + (unlocked ? "" : "Locked") }
}

struct AchievementRecord: Codable, Equatable {
  var seen: [Achievement]
  var pending: [Achievement] = []
  var dates: [String: String] = [:]
}

extension History {
  mutating func trackAchievements(before: Stats, after: Stats, day: String) {
    var record =
      achievements ?? AchievementRecord(seen: Achievement.allCases.filter { $0.earned(before) })
    for item in Achievement.allCases {
      if !item.earned(after) {
        record.pending.removeAll { $0 == item }
        record.dates[String(item.id)] = nil
      } else if !item.earned(before) {
        record.dates[String(item.id)] = day
        if !record.seen.contains(item) && !record.pending.contains(item) {
          record.pending.append(item)
        }
      }
    }
    achievements = record
  }

  // Older saves have no timestamps for target edits. Only infer a goal-based
  // date when the effective target never changed before that milestone.
  func unlockDays() -> [Achievement: String] {
    let sorted = days.sorted()
    var result: [Achievement: String] = [:]
    for item in [Achievement.firstRep, .quarterCentury, .centurion]
    where sorted.count >= item.target {
      result[item] = sorted[item.target - 1]
    }
    let firstEdit = targets.keys.min()
    let goal = Self.defaultGoal
    var lastWin: String?
    var week = ""
    var count = 0
    var run = 0
    var wins = 0
    for (index, day) in sorted.enumerated() {
      if let firstEdit, day >= firstEdit { break }
      let monday = Day.monday(day)
      if week != monday {
        week = monday
        count = 0
      }
      count += 1
      if count == goal {
        wins += 1
        run = lastWin == Day.shift(week, -7) ? run + 1 : 1
        lastWin = week
        if wins == 1 { result[.onTarget] = day }
        if run == Achievement.momentum.target && result[.momentum] == nil {
          result[.momentum] = day
        }
      }
      let xp = Stats.experience(workouts: index + 1, wins: wins)
      if Stats.level(for: xp) >= Achievement.knightfall.target && result[.knightfall] == nil {
        result[.knightfall] = day
      }
      if result[.knightfall] != nil && result[.momentum] != nil { break }
    }
    for item in Achievement.allCases {
      if let day = achievements?.dates[String(item.id)], Day.parse(day) != nil {
        result[item] = day
      }
    }
    return result
  }
}
