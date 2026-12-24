import SwiftUI

struct ActiveWorkout: View {
  let run: WorkoutRun
  let history: History
  let unit: WeightUnit
  let logged: Bool
  let today: String
  let change: (Training.Action) -> Void
  let library: () -> Void
  let finish: () -> Void
  @Environment(\.dismiss) private var dismiss
  @Environment(\.verticalSizeClass) private var verticalSize
  @FocusState private var field: SetField?
  @State private var expanded: Set<UUID> = []
  @State private var addition = ""
  @State private var adding = false
  @State private var removing: WorkoutRun.Row?
  @State private var finishing = false
  @State private var discarding = false

  var body: some View {
    VStack(spacing: 0) {
      // In landscape the keyboard needs this height to keep the edited set visible.
      if verticalSize != .compact || field == nil {
        HStack {
          Button(action: library) {
            Label("Routines", systemImage: "chevron.left").touchTarget()
          }
          Spacer()
          Button {
            dismiss()
          } label: {
            Text("Minimize").touchTarget()
          }
        }.frame(minHeight: 48).padding(.horizontal, 22).padding(.top, 15)
      }
      ScrollView {
        VStack(alignment: .leading, spacing: 14) {
          HStack {
            VStack(alignment: .leading, spacing: 6) {
              Text("IN SESSION").font(.caption.monospaced().bold()).tracking(2).foregroundStyle(
                Color.ice)
              Text(run.routine.name).font(.title.bold())
            }
            Spacer()
            Relic(item: .firstRep, unlocked: true).frame(width: 56, height: 56).accessibilityHidden(
              true)
          }
          if (1...20).contains(run.rows.count) {
            HStack(spacing: 4) {
              ForEach(0..<run.rows.count, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1).fill(
                  index < run.completed ? Color.ice : Color.track)
              }
            }.frame(height: 6).accessibilityHidden(true)
          } else {
            ProgressView(value: Double(run.completed), total: Double(max(1, run.rows.count)))
              .accessibilityLabel("Workout progress")
          }
          Text("\(run.completed) / \(run.rows.count) completed")
            .font(.subheadline.monospacedDigit().bold()).foregroundStyle(Color.fog)
          VStack(spacing: 0) {
            ForEach(run.rows) { row in
              Divider()
              HStack(spacing: 0) {
                Button {
                  change(.toggle(row.id))
                } label: {
                  HStack(spacing: 14) {
                    Image(systemName: row.completed ? "checkmark.circle.fill" : "circle")
                      .font(.title2).foregroundStyle(row.completed ? Color.ice : Color.fog)
                    Text(row.exercise.name).font(.headline).multilineTextAlignment(.leading)
                      .foregroundStyle(row.completed ? Color.ice : .white)
                    Spacer()
                  }.frame(minHeight: 64).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel(row.exercise.name)
                  .accessibilityValue(
                    (row.completed ? "Completed" : "Incomplete") + ", " + row.setSummary)
                Button {
                  field = nil
                  if !expanded.insert(row.id).inserted { expanded.remove(row.id) }
                } label: {
                  HStack(spacing: 5) {
                    Text(row.sets.isEmpty ? "Sets" : row.setSummary)
                      .font(.caption.monospacedDigit().bold())
                    Image(systemName: expanded.contains(row.id) ? "chevron.up" : "chevron.down")
                      .font(.caption.bold())
                  }.padding(.horizontal, 6).frame(minWidth: 44, minHeight: 50).contentShape(
                    Rectangle())
                }.accessibilityLabel("Sets for " + row.exercise.name)
                  .accessibilityValue(expanded.contains(row.id) ? "Expanded" : "Collapsed")
                Button {
                  removing = row
                } label: {
                  Image(systemName: "minus.circle").frame(width: 44, height: 50).foregroundStyle(
                    Color.fog)
                }.accessibilityLabel("Remove " + row.exercise.name)
              }
              if expanded.contains(row.id) {
                SetTracker(
                  row: row, log: ExerciseLog(row.id, history: history), unit: unit, focus: $field
                ) { change(.sets(row.id, $0)) }
              }
            }
            Divider()
          }
          Button {
            addition = ""
            adding = true
          } label: {
            Label("Add exercise", systemImage: "plus").frame(minHeight: 44)
          }
          Button("Discard workout", role: .destructive) { discarding = true }
            .frame(maxWidth: .infinity, minHeight: 44)
        }.padding(.horizontal, 22).padding(.top, 18)
      }
      .scrollDismissesKeyboard(.interactively)
      if let field {
        HStack {
          Button {
            let order = run.rows.filter { expanded.contains($0.id) }.flatMap { $0.sets }.flatMap {
              [SetField.weight($0.id), .reps($0.id)]
            }
            self.field = order.drop(while: { $0 != field }).dropFirst().first
          } label: {
            Text("Next").touchTarget()
          }
          Spacer()
          Button {
            self.field = nil
          } label: {
            Text("Done").bold().touchTarget()
          }
        }.padding(.horizontal, 22)
      } else {
        VStack(spacing: 10) {
          if logged || run.startedDay != today {
            Text(logged ? "Already logged today · No extra XP" : "Counts toward today, \(today)")
              .font(.footnote).foregroundStyle(Color.fog)
          }
          Button {
            finishing = true
          } label: {
            Label("Finish workout", systemImage: "checkmark").primaryWorkoutAction()
          }
        }.padding(20)
      }
    }
    .alert("Add exercise", isPresented: $adding) {
      TextField("Exercise name", text: $addition)
      Button("Add") {
        change(.add(Exercise(name: addition.trimmingCharacters(in: .whitespacesAndNewlines))))
      }
      .disabled(addition.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
      Button("Cancel", role: .cancel) {}
    } message: {
      Text("Only for this workout.")
    }
    .alert(item: $removing) { row in
      Alert(
        title: Text("Remove \(row.exercise.name)?"),
        message: Text(
          row.sets.isEmpty
            ? "Your saved routine stays unchanged."
            : "This removes the exercise and its sets from this workout."),
        primaryButton: .destructive(Text("Remove")) { change(.remove(row.id)) },
        secondaryButton: .cancel())
    }
    .alert("Discard workout?", isPresented: $discarding) {
      Button("Discard", role: .destructive) { change(.discard) }
      Button("Cancel", role: .cancel) {}
    } message: {
      Text("This clears the checklist and keeps any separately logged attendance.")
    }
    .alert("Finish workout?", isPresented: $finishing) {
      Button("Finish") { finish() }
      Button("Cancel", role: .cancel) {}
    } message: {
      Text(
        "\(run.completed) of \(run.rows.count) completed. "
          + (run.partial ? "Unchecked exercises keep any recorded sets. " : "")
          + (logged ? "Save to today’s entry without extra XP." : "Log attendance for \(today)."))
    }
  }
}
