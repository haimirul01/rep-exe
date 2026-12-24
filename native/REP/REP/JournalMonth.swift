import Foundation

// Calendar arithmetic uses civil dates, independent of device timezone and DST.
struct JournalMonth {
  let first: String
  let days: [String]
  let offset: Int
  let workouts: Set<String>

  init(selected: String, history: History) {
    let start = String(selected.prefix(8)) + "01"
    let date = Day.parse(start)!
    let range = Day.utc.range(of: .day, in: .month, for: date)!
    first = start
    days = range.map { String(start.prefix(8)) + String(format: "%02d", $0) }
    offset = (Day.utc.component(.weekday, from: date) + 5) % 7
    workouts = Set(history.days).intersection(days)
  }

  func adjacent(_ delta: Int) -> String {
    let date = Day.utc.date(byAdding: .month, value: delta, to: Day.parse(first)!)!
    return Day.key(date, zone: Day.utc.timeZone)
  }
}
