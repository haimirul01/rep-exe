import SwiftUI

struct WorkoutJournal: View {
  let history: History
  let stats: Stats
  let save: (History.Edit, Int) -> Void
  @Environment(\.dismiss) private var dismiss
  @Environment(\.dynamicTypeSize) private var type
  @State private var selected = Day.key()
  @State private var pending: Change?

  private struct Change: Identifiable {
    let day: String
    let add: Bool
    let revision: Int
    let delta: Int
    let detailedID: String?
    var id: String { day }
    var action: String { add ? "Add workout" : "Remove workout" }
  }

  private func dateLabel(_ key: String, monthOnly: Bool = false) -> String {
    let style = Date.FormatStyle(calendar: Day.utc, timeZone: Day.utc.timeZone)
    let format =
      monthOnly ? style.month(.wide).year() : style.weekday(.wide).day().month(.wide).year()
    return Day.parse(key)!.formatted(format)
  }

  var body: some View {
    let month = JournalMonth(selected: selected, history: history)
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        HStack {
          Text("Workout history").font(.title2.bold())
          Spacer()
          Button {
            dismiss()
          } label: {
            Text("Done").touchTarget()
          }
        }
        let layout =
          type.isAccessibilitySize
          ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
        layout {
          metric(
            Day.parse(month.first)!.formatted(
              Date.FormatStyle(calendar: Day.utc, timeZone: Day.utc.timeZone).month(.wide)),
            month.workouts.count)
          metric("Lifetime", stats.total)
          HStack(spacing: 5) {
            Sprite(flame: .at(stats.best)).frame(width: 30, height: 36).accessibilityHidden(true)
            metric("Best streak", stats.best, weeks: true)
          }
        }
        Divider()
        VStack(spacing: 10) {
          HStack(spacing: 0) {
            Text(dateLabel(month.first, monthOnly: true)).font(.title3.bold())
            Spacer()
            Button {
              selected = stats.today
            } label: {
              Text("Today").font(.subheadline.bold()).touchTarget()
            }
            monthButton(-1, month)
            monthButton(1, month)
          }
          LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 2
          ) {
            ForEach(0..<7, id: \.self) { i in
              Text(["M", "T", "W", "T", "F", "S", "S"][i]).font(.caption.monospaced().bold())
                .foregroundStyle(Color.fog).padding(.bottom, 6).accessibilityHidden(true)
            }
            ForEach(0..<month.offset, id: \.self) { _ in Color.clear.frame(height: 1) }
            ForEach(month.days, id: \.self) { key in
              dayButton(key, done: month.workouts.contains(key))
            }
          }.dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        Divider()
        details(done: month.workouts.contains(selected))
      }.padding(.horizontal, 20).padding(.vertical, 18).frame(maxWidth: 560).frame(
        maxWidth: .infinity)
    }.background(Color.night).presentationDragIndicator(.visible)
      .alert(item: $pending) { change in
        let confirm = {
          guard history.revision == change.revision else { return }
          let edit: History.Edit =
            change.day == stats.today && change.detailedID == nil
            ? .workout(change.add)
            : .correction(day: change.day, add: change.add, deleting: change.detailedID)
          if change.day == stats.today { dismiss() }
          save(edit, change.revision)
        }
        let label = Text(change.action)
        let bonus =
          abs(change.delta) > Stats.experience(workouts: 1, wins: 0)
          ? " including the weekly bonus" : ""
        let warning =
          change.detailedID == nil
          ? "" : "\nThis permanently deletes all saved exercise checklists for this day."
        return Alert(
          title: Text(change.action + "?"),
          message: Text(
            dateLabel(change.day) + "\n" + (change.add ? "+" : "−")
              + "\(abs(change.delta)) XP\(bonus). Streaks and achievements will update." + warning),
          primaryButton: change.add
            ? .default(label, action: confirm) : .destructive(label, action: confirm),
          secondaryButton: .cancel())
      }
      .onChange(of: history.revision) { pending = nil }
  }

  private func metric(_ title: String, _ value: Int, weeks: Bool = false) -> some View {
    VStack(alignment: .leading, spacing: 3) {
      HStack(alignment: .firstTextBaseline, spacing: 4) {
        Text("\(value)").font(.title2.monospaced().bold())
        if weeks { Text("wk").font(.caption.monospaced().bold()) }
      }.foregroundStyle(Color.ice)
      Text(title).font(.caption.weight(.medium)).foregroundStyle(Color.fog)
    }.frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .ignore).accessibilityLabel(title)
      .accessibilityValue("\(value)" + (weeks ? " weeks" : " workouts"))
  }

  private func monthButton(_ delta: Int, _ month: JournalMonth) -> some View {
    let next = month.adjacent(delta)
    return Button {
      let destination = JournalMonth(selected: next, history: history)
      selected = destination.workouts.max() ?? min(destination.days.last!, stats.today)
    } label: {
      Image(systemName: delta < 0 ? "chevron.left" : "chevron.right").font(.headline).frame(
        width: 44, height: 44)
    }.disabled(next > stats.today || next == month.first)
      .accessibilityLabel(delta < 0 ? "Previous month" : "Next month")
  }

  private func dayButton(_ key: String, done: Bool) -> some View {
    let chosen = selected == key
    let today = stats.today == key
    let shape = RoundedRectangle(cornerRadius: 9)
    return Button {
      selected = key
    } label: {
      Text(String(Int(key.suffix(2))!)).font(
        .body.monospacedDigit().weight(done || today ? .bold : .medium)
      )
      .foregroundStyle(done ? Color.night : today ? Color.ice : .white)
      .lineLimit(1).minimumScaleFactor(0.7)
      .frame(maxWidth: .infinity, minHeight: 44)
      .background {
        if done {
          shape.fill(Color.ice).padding(5)
        } else if chosen {
          shape.fill(Color.track).padding(2)
        }
      }
      .overlay { if chosen { shape.strokeBorder(Color.ice, lineWidth: 2).padding(1) } }
      .overlay(alignment: .bottom) {
        if today {
          Capsule().fill(done ? Color.night : Color.ice).frame(width: 12, height: 3).padding(
            .bottom, 7)
        }
      }.contentShape(Rectangle())
    }.buttonStyle(.plain).disabled(key > stats.today).opacity(key > stats.today ? 0.28 : 1)
      .accessibilityIdentifier("day-" + key)
      .accessibilityLabel((today ? "Today, " : "") + dateLabel(key))
      .accessibilityValue(done ? "Workout completed" : key > stats.today ? "Future" : "No workout")
      .accessibilityAddTraits(chosen ? .isSelected : [])
  }

  private func details(done: Bool) -> some View {
    let session = history.sessions.first { $0.day == selected }
    let runs = session?.runs ?? []
    let week = Day.monday(selected)
    let end = Day.shift(week, 7)
    let count = history.days.filter { $0 >= week && $0 < end }.count
    let target = history.target(week)
    let bonus = done ? count == target : count + 1 == target
    let xp = Stats.experience(workouts: 1, wins: bonus ? 1 : 0)
    let weekLabel = Day.parse(week)!.formatted(
      Date.FormatStyle(calendar: Day.utc, timeZone: Day.utc.timeZone).month(.abbreviated).day())
    return VStack(alignment: .leading, spacing: 12) {
      Text(dateLabel(selected)).font(.headline)
      HStack {
        Label(
          done ? "Workout completed" : "No workout logged",
          systemImage: done ? "checkmark.circle.fill" : "circle"
        )
        .foregroundStyle(done ? Color.ice : Color.fog)
        Spacer()
        if done { Text("+100 XP").monospaced().bold() }
      }.font(.subheadline)
      Text(
        "Week of \(weekLabel)  ·  \(count) / \(target) workouts"
          + (count >= target ? "  ·  +200 XP" : "")
      )
      .font(.footnote.monospacedDigit()).foregroundStyle(Color.fog)
      ForEach(runs) { run in
        VStack(alignment: .leading, spacing: 10) {
          HStack {
            Text(run.routine.name).font(.headline)
            Spacer()
            Text("\(run.completed)/\(run.rows.count)").font(.subheadline.monospaced().bold())
              .foregroundStyle(Color.ice)
          }
          ForEach(run.rows) { row in
            Label(
              row.exercise.name,
              systemImage: row.completed ? "checkmark.circle.fill" : "minus.circle"
            )
            .font(.subheadline).foregroundStyle(row.completed ? Color.ice : Color.fog)
            .accessibilityLabel(row.exercise.name + (row.completed ? ", completed" : ", skipped"))
            RecordedSets(sets: row.sets, unit: history.training.unit)
          }
        }.padding(.vertical, 6)
      }
      if stats.total == 0 {
        Text("Select a past day to add a missed workout, or log your first workout today.").font(
          .subheadline
        ).foregroundStyle(Color.fog)
      } else if !history.days.contains(where: { $0.prefix(7) == selected.prefix(7) }) {
        Text("No workouts this month. Select a day to add a missed workout.")
          .font(.subheadline).foregroundStyle(Color.fog)
      }
      Button {
        pending = Change(
          day: selected, add: !done, revision: history.revision,
          delta: done ? -xp : xp, detailedID: runs.isEmpty ? nil : session?.id)
      } label: {
        Label(
          done ? "Remove workout" : "Add workout",
          systemImage: done ? "minus.circle" : "plus.circle.fill"
        )
        .font(.subheadline.bold()).frame(maxWidth: .infinity, minHeight: 46)
        .foregroundStyle(done ? Color(red: 1, green: 0.57, blue: 0.56) : Color.ice)
        .background(Color.track.opacity(0.55), in: RoundedRectangle(cornerRadius: 13))
      }.accessibilityIdentifier("editDay")
    }
  }
}
