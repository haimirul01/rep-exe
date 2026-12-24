import Charts
import SwiftUI

extension WeightUnit {
  func summary(_ set: WorkoutSet) -> String {
    let weight = set.kilograms.map(display) ?? "—"
    return weight + " " + rawValue + " × " + (set.reps.map(String.init) ?? "—")
  }
}

extension Day {
  static func performanceDate(_ key: String) -> String {
    parse(key)!.formatted(
      Date.FormatStyle(date: .abbreviated, time: .omitted, calendar: utc, timeZone: utc.timeZone))
  }
}

struct ExerciseBrowser: View {
  let history: History
  var excluded: Set<UUID> = []
  var reuse: ((Exercise) -> Void)?
  @Environment(\.dismiss) private var dismiss
  @State private var query = ""
  @State private var selection: Exercise?

  var body: some View {
    let matches = ExerciseChoice.catalog(history).filter {
      !excluded.contains($0.id)
        && (query.isEmpty || $0.exercise.name.localizedCaseInsensitiveContains(query))
    }
    let names = Dictionary(grouping: matches, by: { $0.exercise.name.lowercased() })
    NavigationStack {
      List {
        if matches.isEmpty {
          Text("No matching exercises. Create a new exercise in a routine.").foregroundStyle(
            Color.fog
          )
          .listRowBackground(Color.clear)
        }
        ForEach(matches) { choice in
          let ambiguous = (names[choice.exercise.name.lowercased()]?.count ?? 0) > 1
          let suffix = ambiguous ? " · " + String(choice.id.uuidString.prefix(6)) : ""
          Button {
            if let reuse {
              reuse(choice.exercise)
              dismiss()
            } else {
              selection = choice.exercise
            }
          } label: {
            HStack {
              VStack(alignment: .leading, spacing: 5) {
                Text(choice.exercise.name).font(.headline).foregroundStyle(.white)
                Text(choice.source + suffix)
                  .font(.caption).foregroundStyle(Color.fog)
              }
              Spacer()
              Image(systemName: reuse == nil ? "chevron.right" : "plus.circle")
            }.frame(minHeight: 50).contentShape(Rectangle())
          }.listRowBackground(Color.clear)
            .accessibilityLabel(choice.exercise.name)
            .accessibilityValue(choice.source + suffix)
        }
      }.listStyle(.plain).scrollContentBackground(.hidden).background(Color.night)
        .searchable(text: $query, prompt: "Find exercise")
        .navigationTitle(reuse == nil ? "Exercise history" : "Reuse exercise")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        .sheet(item: $selection) { exercise in
          ExerciseHistory(
            exercise: exercise, log: ExerciseLog(exercise.id, history: history),
            unit: history.training.unit)
        }
    }.tint(.ice)
  }
}

struct ExerciseHistory: View {
  let exercise: Exercise
  let log: ExerciseLog
  let unit: WeightUnit
  @Environment(\.dismiss) private var dismiss
  @AppStorage("showLoadRecords") private var feedback = true

  var body: some View {
    ScrollView {
      LazyVStack(alignment: .leading, spacing: 18) {
        HStack {
          Text("EXERCISE HISTORY").tracking(2).font(.caption.monospaced().bold()).foregroundStyle(
            Color.ice)
          Spacer()
          Button {
            dismiss()
          } label: {
            Text("Done").touchTarget()
          }
        }
        Text(exercise.name).font(.largeTitle.bold())
        HStack(spacing: 24) {
          metric("Sessions", log.entries.count)
          metric("Completed sets", log.completedCount)
        }
        if let best = log.heaviest {
          Divider()
          record(best)
          if log.peaks.count > 1 {
            LoadChart(peaks: log.peaks, unit: unit)
          } else {
            Text("Record a load on another day to see the chart.").font(.footnote).foregroundStyle(
              Color.fog)
          }
        } else {
          Text(
            log.entries.isEmpty
              ? "Finish a workout with this exercise to start its history."
              : "No completed sets with a recorded load yet."
          ).foregroundStyle(Color.fog)
        }
        Toggle("Show new load records", isOn: $feedback).font(.subheadline).tint(.blue)
        if !log.entries.isEmpty {
          Divider()
          Text("Sessions").font(.title2.bold())
          ForEach(log.entries) { entry in
            session(entry)
          }
        }
      }.padding(22).frame(maxWidth: 560).frame(maxWidth: .infinity)
    }.background(Color.night).presentationDragIndicator(.visible)
  }

  private func record(_ best: ExerciseLog.Peak) -> some View {
    let reps = best.reps.map { String($0) } ?? "—"
    let label = unit.display(best.kilograms) + " " + unit.rawValue + " × " + reps
    return HStack {
      Relic(item: .firstRep, unlocked: true).frame(width: 46, height: 46).accessibilityHidden(
        true)
      VStack(alignment: .leading, spacing: 4) {
        Text("Heaviest set").font(.subheadline.bold())
        Text(Day.performanceDate(best.day)).font(.caption).foregroundStyle(Color.fog)
      }
      Spacer()
      Text(label)
        .font(.headline.monospacedDigit()).foregroundStyle(Color.ice)
    }
  }

  private func session(_ entry: ExerciseLog.Entry) -> some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Text(Day.performanceDate(entry.day)).font(.headline)
        if log.recordRuns.contains(entry.id) {
          Image(systemName: "trophy.fill").font(.caption).foregroundStyle(.yellow)
            .accessibilityLabel("New load record on this workout")
        }
        Spacer()
        Text(entry.row.setSummary).font(.caption.monospaced().bold()).foregroundStyle(
          Color.ice)
      }
      Text(entry.routine + " · " + entry.row.exercise.name).font(.subheadline)
        .foregroundStyle(Color.fog)
      if entry.row.sets.isEmpty {
        Text(
          entry.row.completed
            ? "Exercise completed · No sets logged" : "Exercise unchecked · No sets logged"
        )
        .font(.footnote).foregroundStyle(Color.fog)
      } else {
        RecordedSets(sets: entry.row.sets, unit: unit)
      }
      Divider().padding(.top, 6)
    }
  }

  private func metric(_ title: String, _ count: Int) -> some View {
    VStack(alignment: .leading, spacing: 3) {
      Text("\(count)").font(.title2.bold().monospacedDigit()).foregroundStyle(Color.ice)
      Text(title).font(.caption).foregroundStyle(Color.fog)
    }.accessibilityElement(children: .combine)
  }
}

private struct LoadChart: View {
  let peaks: [ExerciseLog.Peak]
  let unit: WeightUnit
  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text("Daily heaviest set · " + unit.rawValue).font(.subheadline.bold())
      Chart(peaks) { peak in
        let date = Day.parse(peak.day)!
        let load = NSDecimalNumber(decimal: peak.kilograms / unit.kilograms(1)).doubleValue
        LineMark(x: .value("Day", date), y: .value("Load", load))
          .lineStyle(StrokeStyle(lineWidth: 2))
        PointMark(x: .value("Day", date), y: .value("Load", load))
          .symbol(.square).symbolSize(26)
          .accessibilityLabel(Day.performanceDate(peak.day))
          .accessibilityValue(unit.display(peak.kilograms) + " " + unit.rawValue)
      }.foregroundStyle(Color.ice)
        .chartYScale(domain: .automatic(includesZero: false))
        .chartYAxis { AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) }
        .chartXScale(range: .plotDimension(padding: 5))
        .chartXAxis(.hidden)
        .frame(height: 130)
      HStack {
        Text(Day.performanceDate(peaks[0].day))
        Spacer()
        Text(Day.performanceDate(peaks[peaks.count - 1].day))
      }.font(.caption.monospacedDigit()).foregroundStyle(Color.fog)
    }.padding(.vertical, 8)
  }
}
