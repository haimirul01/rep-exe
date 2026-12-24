import Foundation

// Attendance is a session even when the widget provides only a date.
// Several runs may enrich a single credited day.
struct WorkoutSession: Codable, Equatable, Identifiable {
  let id: String
  let day: String
  var runs: [WorkoutRun]?

  init(day: String, id: String = UUID().uuidString) {
    self.day = day
    self.id = id
  }

  static func legacy(_ day: String) -> Self {
    // Stable across independent app and widget reads before the first v2 write.
    Self(day: day, id: "legacy-" + day)
  }
}
