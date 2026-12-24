import Foundation

// Attendance is a session even when the widget provides only a date.
// Future routine snapshots and ordered exercises belong to this identity.
struct WorkoutSession: Codable, Equatable, Identifiable {
  let id: String
  let day: String

  init(day: String, id: String = UUID().uuidString) {
    self.day = day
    self.id = id
  }

  static func legacy(_ day: String) -> Self {
    // Stable across independent app and widget reads before the first v2 write.
    Self(day: day, id: "legacy-" + day)
  }
}
