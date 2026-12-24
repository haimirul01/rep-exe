import SwiftUI

enum SetField: Hashable {
  case weight(UUID)
  case reps(UUID)
}

struct SetTracker: View {
  let row: WorkoutRun.Row
  let log: ExerciseLog
  let unit: WeightUnit
  let focus: FocusState<SetField?>.Binding
  let edit: (WorkoutSet.Edit) -> Void
  @Environment(\.dynamicTypeSize) private var type
  @AppStorage("showLoadRecords") private var feedback = true
  @State private var record: WorkoutSet?
  @State private var historyOpen = false
  @State private var confirming = false
  @State private var removing: WorkoutSet?

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      reference
      ForEach(Array(row.sets.enumerated()), id: \.element.id) { index, set in
        let number = index + 1
        let layout =
          type.isAccessibilitySize
          ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 6))
        layout {
          HStack(spacing: 4) {
            Button {
              edit(.toggle(set.id))
            } label: {
              Image(systemName: set.completed ? "checkmark.circle.fill" : "circle")
                .font(.title3).foregroundStyle(set.completed ? Color.ice : Color.fog)
                .frame(width: 44, height: 46).contentShape(Rectangle())
            }.accessibilityLabel("Set \(number) completed")
              .accessibilityValue(set.completed ? "Yes" : "No")
            Text(String(format: "%02d", number)).font(.caption.monospaced().bold())
              .foregroundStyle(set.completed ? Color.ice : Color.fog)
          }
          HStack(spacing: 6) {
            NumericEntry(
              set: set, number: number, unit: unit, weight: true, focus: focus, edit: edit)
            NumericEntry(
              set: set, number: number, unit: unit, weight: false, focus: focus, edit: edit)
          }
          Button {
            removing = set
          } label: {
            Image(systemName: "xmark").font(.subheadline).foregroundStyle(Color.fog)
              .frame(width: 44, height: 46).contentShape(Rectangle())
          }.accessibilityLabel("Remove set \(number)")
        }
        if let sets = log.previous?.measured, sets.indices.contains(index) {
          Text("Last  " + unit.summary(sets[index])).font(.caption.monospacedDigit())
            .foregroundStyle(Color.fog).padding(.leading, 66)
        }
      }
      if let sets = log.previous?.measured, sets.count > row.sets.count {
        ForEach(Array(sets.enumerated().dropFirst(row.sets.count)), id: \.element.id) {
          index, item in
          Text("Last set \(index+1)   " + unit.summary(item)).font(.caption.monospacedDigit())
            .foregroundStyle(Color.fog)
        }
      }
      ViewThatFits(in: .horizontal) {
        HStack { actions }
        VStack(alignment: .leading) { actions }
      }
      Text(
        "For dumbbells, enter the weight per hand. Use 0 for bodyweight. Leave blank to skip."
      )
      .font(.caption).foregroundStyle(Color.fog)
    }.padding(.bottom, 16)
      .sheet(isPresented: $historyOpen) {
        ExerciseHistory(exercise: row.exercise, log: log, unit: unit)
      }
      .onChange(of: row.sets) { old, new in
        record = nil
        guard feedback,
          let checked = new.first(where: { item in
            item.completed && old.contains { $0.id == item.id && !$0.completed }
          }), log.breaksRecord(checked, in: row)
        else { return }
        record = checked
      }
      .task(id: record?.id) {
        guard record != nil else { return }
        do { try await Task.sleep(for: .seconds(4)) } catch { return }
        record = nil
      }
      .alert("Append previous sets?", isPresented: $confirming) {
        Button("Append") { copyPrevious(append: true) }
        Button("Cancel", role: .cancel) {}
      } message: {
        Text("Keep all current sets and add the previous values as unchecked sets at the end.")
      }
      .alert(item: $removing) { set in
        Alert(
          title: Text("Remove set?"), message: Text("This also removes its recorded values."),
          primaryButton: .destructive(Text("Remove")) { edit(.remove(set.id)) },
          secondaryButton: .cancel())
      }
  }

  private func copyPrevious(append: Bool) {
    guard let previous = log.previous else { return }
    edit(.copyPrevious(previous.measured, append: append))
  }

  private var reference: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack {
        if let previous = log.previous {
          Text("Previous · " + Day.performanceDate(previous.day))
            .font(.subheadline.monospacedDigit()).foregroundStyle(Color.fog)
        } else {
          Text("No previous sets").font(.subheadline).foregroundStyle(Color.fog)
        }
        Spacer()
        Button {
          focus.wrappedValue = nil
          historyOpen = true
        } label: {
          Label("History", systemImage: "chart.xyaxis.line").font(.subheadline.bold()).frame(
            minHeight: 44)
        }
      }
      if log.previous != nil {
        HStack {
          Button {
            focus.wrappedValue = nil
            if row.hasSetEntries { confirming = true } else { copyPrevious(append: false) }
          } label: {
            Label("Copy previous sets", systemImage: "arrow.down.doc").font(.subheadline.bold())
              .frame(minHeight: 44)
          }.layoutPriority(1)
          Spacer(minLength: 0)
          if let record, feedback, let kg = record.kilograms {
            let value = unit.display(kg) + " " + unit.rawValue
            ViewThatFits(in: .horizontal) {
              Label("Load PR · " + value, systemImage: "trophy.fill")
              Label("PR", systemImage: "trophy.fill")
              Image(systemName: "trophy.fill")
            }
            .font(.caption.bold()).foregroundStyle(Color(red: 1, green: 0.81, blue: 0.39))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("New load record, " + value)
            .accessibilityIdentifier("loadRecord")
          }
        }
      }
    }
  }

  @ViewBuilder private var actions: some View {
    Button {
      edit(.append)
    } label: {
      Label("Add set", systemImage: "plus").font(.subheadline.bold()).frame(minHeight: 44)
    }
    if !row.sets.isEmpty {
      Spacer()
      Button {
        edit(.duplicateLast)
      } label: {
        Label("Copy last", systemImage: "square.on.square").font(.subheadline.bold()).frame(
          minHeight: 44)
      }.accessibilityHint("Adds an unchecked set with the previous weight and repetitions")
    }
  }
}

private struct NumericEntry: View {
  let set: WorkoutSet
  let number: Int
  let unit: WeightUnit
  let weight: Bool
  let focus: FocusState<SetField?>.Binding
  let edit: (WorkoutSet.Edit) -> Void
  @State private var draft: String?
  @State private var invalid = false
  private var key: SetField { weight ? .weight(set.id) : .reps(set.id) }
  private var stored: String {
    if weight { return set.kilograms.map(unit.display) ?? "" }
    return set.reps.map(String.init) ?? ""
  }

  private func update(_ text: String) {
    do {
      if weight {
        if text == "." || text == "," {
          draft = "0" + text
          invalid = false
          return
        }
        let value = try WorkoutSet.weight(text, unit: unit)
        edit(.weight(set.id, value))
      } else {
        let value = try WorkoutSet.repetitions(text)
        edit(.reps(set.id, value))
      }
      draft = text
      invalid = false
    } catch {
      invalid = true
    }
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 3) {
      HStack(spacing: 3) {
        TextField("—", text: Binding(get: { draft ?? stored }, set: update))
          .focused(focus, equals: key)
          .keyboardType(weight ? .decimalPad : .numberPad)
          .font(.body.monospacedDigit().weight(.medium))
          .foregroundStyle(.white)
          .accessibilityLabel("Set \(number) " + (weight ? "weight in " + unit.rawValue : "reps"))
          .accessibilityIdentifier((weight ? "weight" : "reps") + String(number))
          .frame(minHeight: 46)
        Text(weight ? unit.rawValue : "reps").font(.caption.bold()).foregroundStyle(Color.fog)
      }.padding(.horizontal, 9)
        .background(Color.track.opacity(0.65), in: RoundedRectangle(cornerRadius: 10))
        .overlay {
          if invalid || focus.wrappedValue == key {
            RoundedRectangle(cornerRadius: 10).strokeBorder(
              invalid ? Color.orange : Color.ice, lineWidth: 1.5)
          }
        }
      if invalid {
        Text(weight ? "Use up to 3 decimals" : "Use 0–99999")
          .font(.caption).foregroundStyle(.orange)
      }
    }.onChange(of: focus.wrappedValue) {
      if focus.wrappedValue != key {
        draft = nil
        invalid = false
      }
    }
  }
}

struct RecordedSets: View {
  let sets: [WorkoutSet]
  let unit: WeightUnit
  var body: some View {
    ForEach(Array(sets.enumerated()), id: \.element.id) { index, set in
      record(set, number: index + 1)
    }
  }

  private func record(_ set: WorkoutSet, number: Int) -> some View {
    let load = set.kilograms.map(unit.display) ?? "—"
    let weight = load + " " + unit.rawValue
    let reps = set.reps.map(String.init) ?? "—"
    let status = set.completed ? "completed" : "incomplete"
    return HStack {
      Image(systemName: set.completed ? "checkmark.circle.fill" : "circle")
        .foregroundStyle(set.completed ? Color.ice : Color.fog)
      Text("Set \(number)").foregroundStyle(Color.fog)
      Spacer()
      Text(weight + "  ×  " + reps + " reps").monospacedDigit().foregroundStyle(
        set.completed ? Color.white : Color.fog)
    }.font(.footnote).padding(.leading, 22)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel("Set \(number), \(status), \(weight), \(reps) reps")
  }
}
