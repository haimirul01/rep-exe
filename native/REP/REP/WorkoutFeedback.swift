import SwiftUI

// Created only from a successful local log. Nothing is stored or inferred on launch.
struct WorkoutFeedback: Identifiable {
  let id: Int
  let before: Stats
  let awarded: Int
  let goal: Bool
  let newLevel: Int?
  let start = Date()

  init?(before: Stats, after: Stats, revision: Int) {
    guard !before.logged, after.logged, after.today == before.today, after.xp > before.xp else {
      return nil
    }
    id = revision
    self.before = before
    awarded = after.xp - before.xp
    goal = !before.complete && after.complete
    newLevel = after.level > before.level ? after.level : nil
  }

  var milestone: Bool { goal || newLevel != nil }
  var duration: Double { milestone ? 2.2 : 1.55 }
  var message: String {
    var parts = ["+\(awarded) XP"]
    if goal { parts.append("Weekly goal met") }
    if let newLevel { parts.append("Level \(newLevel)") }
    return parts.joined(separator: "  ·  ")
  }

  // Advance one segment per step. Hold a full bar briefly before the level resets.
  func bar(at elapsed: Double) -> (value: Int, advanced: Bool) {
    let step = awarded > 100 ? 0.05 : 0.085
    let initial = before.intoLevel
    let fullAt = Double((500 - initial) / 25) * step
    let time = max(0, elapsed - 0.05)
    let advanced = newLevel != nil && time >= fullAt + 0.16
    let gain = min(awarded, Int((time - (advanced ? 0.16 : 0)) / step) * 25)
    let value = initial + gain
    return (advanced ? max(0, value - 500) : min(500, value), advanced)
  }

  func surge(at date: Date) -> Double {
    let t = date.timeIntervalSince(start) / (milestone ? 0.9 : 0.66)
    return max(0, min(t / 0.22, (1 - t) / 0.78)) * (milestone ? 1 : 0.72)
  }
}

struct AwardIndicator: View {
  let feedback: WorkoutFeedback
  @Environment(\.accessibilityReduceMotion) private var reduced

  var body: some View {
    TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduced)) { tick in
      let t = max(0, tick.date.timeIntervalSince(feedback.start)) / feedback.duration
      Text(feedback.message)
        .font(.system(size: 14, weight: .bold, design: .rounded)).monospacedDigit()
        .lineLimit(1).minimumScaleFactor(0.75)
        .foregroundStyle(feedback.milestone ? Color.white : Color.ice)
        .padding(.horizontal, 16).padding(.vertical, 9)
        .background(Color.track, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.ice.opacity(feedback.milestone ? 0.7 : 0.3)))
        .offset(y: reduced ? 0 : -32 * (1 - pow(1 - min(t, 1), 2)))
        .opacity(reduced ? 1 : min(1, max(0, (1 - t) / 0.26)))
        .accessibilityIdentifier("workoutAward")
    }
    .padding(.horizontal, 12).allowsHitTesting(false)
  }
}
