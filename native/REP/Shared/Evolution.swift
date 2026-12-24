import Foundation

extension Flame {
  var predecessor: Flame? { Flame(rawValue: rawValue - 1) }

  func replayable(best: Int) -> Bool {
    predecessor != nil && best >= threshold
  }
}

// Stored with the workout in the same atomic replacement. A missing record is a
// legacy save, whose existing personal best is already available in the gallery.
struct EvolutionState: Codable, Equatable {
  var presented: Int
  var pending: Int?
  var earnedWeek: String?

  func eligible(_ stats: Stats) -> Flame? {
    guard let pending, pending > presented, let stage = Flame(rawValue: pending),
      let earnedWeek, Day.parse(earnedWeek) != nil, stats.streak >= stage.threshold
    else { return nil }
    // A later, unrelated streak must never revive an old notification.
    let lastWin = Day.shift(Day.monday(stats.today), stats.complete ? 0 : -7)
    let firstWin = Day.shift(lastWin, -7 * (stats.streak - 1))
    return (firstWin...lastWin).contains(earnedWeek) ? stage : nil
  }

  mutating func clear() {
    pending = nil
    earnedWeek = nil
  }
}

extension History {
  mutating func trackMilestones(from previous: History, edit: Edit, day: String) {
    if case .restore = edit {
      achievements = nil
      evolution = nil
      return
    }
    let before = Stats(previous, day)
    let after = Stats(self, day)
    trackAchievements(before: before, after: after, day: day)
    var state = previous.evolution ?? EvolutionState(presented: Flame.at(before.best).rawValue)
    if state.eligible(after) == nil { state.clear() }
    if after.flame.rawValue > before.flame.rawValue && after.flame.rawValue > state.presented {
      state.pending = after.flame.rawValue
      state.earnedWeek = Day.monday(day)
    }
    evolution = state
  }
}
