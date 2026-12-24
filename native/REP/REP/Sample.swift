#if DEBUG && targetEnvironment(simulator)
import Foundation

// A private temporary directory keeps UI tests away from the real app group.
enum Sample {
  static let store: Store = {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let store = Store(folder: folder)
    do {
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
      let today = Day.key()
      let week = Day.monday(today)
      if ProcessInfo.processInfo.arguments.contains("-achievementDemo") {
        try store.commit(.goal(1), day: today, revision: 0)
        return store
      }
      var days: [String] = []
      var targets: [String: Int] = [:]
      let evolving = ProcessInfo.processInfo.arguments.contains("-evolutionDemo")
      for i in 1...(evolving ? 11 : 12) {
        for offset in [0, 2, 4, 6] {
          days.append(Day.shift(week, -7 * i + (offset + i) % 7))
        }
      }
      if evolving {
        targets[week] = 1
        days.append(Day.shift(week, -5))
      }
      for offset in [0, 2] where !evolving && Day.shift(week, offset) < today {
        days.append(Day.shift(week, offset))
      }
      try store.commit(.restore(History(days: days, targets: targets)), day: today, revision: 0)
      if ProcessInfo.processInfo.arguments.contains("-routineDemo") {
        for (name, names) in [
          (
            "Push day",
            [
              "Bench press", "Incline dumbbell press", "Shoulder press", "Lateral raise",
              "Triceps pushdown",
            ]
          ), ("Pull day", ["Pull-up", "Barbell row", "Face pull", "Hammer curl"]),
          ("Leg day", ["Back squat", "Romanian deadlift", "Leg press", "Calf raise"]),
        ] {
          let routine = Routine(name: name, exercises: names.map { Exercise(name: $0) })
          let state = try store.read()
          try store.commit(
            .train(.save(routine), expected: state.training.revision), day: today,
            revision: state.revision)
        }
      }
    } catch { assertionFailure(error.localizedDescription) }
    return store
  }()
}
#endif
