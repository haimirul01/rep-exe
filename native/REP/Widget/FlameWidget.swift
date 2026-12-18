import SwiftUI
import WidgetKit

struct Entry: TimelineEntry {
  let date: Date
  let history: History?
}

struct Provider: TimelineProvider {
  func placeholder(in context: Context) -> Entry {
    Entry(date: Date(), history: History())
  }
  func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
    completion(Entry(date: Date(), history: try? Store().read()))
  }
  func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
    let now = Date()
    let calendar = Calendar.current
    let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))!
    let history = try? Store().read()
    completion(
      Timeline(
        entries: [Entry(date: now, history: history)],
        policy: .after(history == nil ? now.addingTimeInterval(1800) : tomorrow)))
  }
}

@main
struct FlameWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "REPFlame", provider: Provider()) { entry in
      Group {
        if let history = entry.history {
          LargeFace(stats: Stats(history, Day.key(entry.date)), revision: history.revision)
        } else {
          Text("Open REP.EXE to check shared storage.")
        }
      }.containerBackground(for: .widget) { Color.night }
    }.configurationDisplayName("REP.EXE")
      .description("Log a workout and grow your streak flame.")
      .supportedFamilies([.systemLarge]).contentMarginsDisabled()
  }
}
