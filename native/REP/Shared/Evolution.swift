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
      // Keep imported acknowledgements and unlock dates. Everything already earned
      // stays silent. Files without these records infer them on the next edit.
      let stats = Stats(self, day)
      if var record = achievements {
        record.pending = []
        for item in Achievement.allCases where item.earned(stats) && !record.seen.contains(item) {
          record.seen.append(item)
        }
        achievements = record
      }
      if var state = evolution {
        let peak = Flame.at(stats.best).rawValue
        state.presented = min(max(state.presented, peak), Flame.eternal.rawValue)
        state.clear()
        evolution = state
      }
      return
    }
    let before = Stats(previous, day)
    let after = Stats(self, day)
    trackAchievements(before: before, after: after, day: day)
    var state = previous.evolution ?? EvolutionState(presented: Flame.at(before.best).rawValue)
    if state.eligible(after) == nil { state.clear() }
    if case .correction(let changedDay, _, _) = edit {
      // Keep eligible queued widget events, silently acknowledge only new awards.
      if var record = achievements {
        for item in Achievement.allCases {
          if item.earned(after) && !item.earned(before) {
            record.pending.removeAll { $0 == item }
            if !record.seen.contains(item) { record.seen.append(item) }
          }
          // Re-derive affected dates from attendance where reliable.
          if let date = record.dates[String(item.id)], date >= changedDay {
            record.dates[String(item.id)] = nil
          }
        }
        achievements = record
      }
      let peak = Flame.at(after.best)
      if peak.rawValue > Flame.at(before.best).rawValue {
        state.presented = max(state.presented, peak.rawValue)
        state.clear()
      }
      evolution = state
      return
    }
    if after.flame.rawValue > before.flame.rawValue && after.flame.rawValue > state.presented {
      state.pending = after.flame.rawValue
      state.earnedWeek = Day.monday(day)
    }
    evolution = state
  }
}
