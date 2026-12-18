import AppIntents
import WidgetKit

struct WorkoutIntent: AppIntent {
  static var title: LocalizedStringResource = "Update today’s workout"
  static var isDiscoverable: Bool = false

  @Parameter(title: "Log workout") var add: Bool
  @Parameter(title: "Local day") var day: String
  @Parameter(title: "Revision") var revision: Int

  init() {}
  init(_ stats: Stats, revision: Int) {
    add = !stats.logged
    day = stats.today
    self.revision = revision
  }

  func perform() async throws -> some IntentResult {
    defer { WidgetCenter.shared.reloadTimelines(ofKind: "REPFlame") }
    try Store().commit(.workout(add), day: day, revision: revision)
    return .result()
  }
}
