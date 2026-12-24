import SwiftUI

struct RoutineLibrary: View {
  let history: History
  let stats: Stats
  let save: (History.Edit, Int) -> Void
  @Environment(\.dismiss) private var dismiss
  @State private var editing: Routine?
  @State private var deleting: Routine?
  @State private var browsing = false
  @State private var showLibrary = false
  private var training: Training { history.training }

  private func change(_ action: Training.Action) {
    save(.train(action, expected: training.revision), history.revision)
  }

  var body: some View {
    Group {
      if let run = training.active, !showLibrary {
        ActiveWorkout(
          run: run, history: history, unit: training.unit, logged: stats.logged, today: stats.today,
          change: change,
          library: { showLibrary = true },
          finish: {
            save(
              .finish(expected: training.revision, confirmPartial: run.partial), history.revision)
          })
      } else {
        library
      }
    }.background(Color.night).presentationDragIndicator(.visible)
  }

  private var library: some View {
    VStack(spacing: 0) {
      HStack {
        if !training.routines.isEmpty {
          Relic(item: .firstRep, unlocked: true).frame(width: 32, height: 32).accessibilityHidden(
            true)
        }
        Text("Routines").font(.title.bold())
        Spacer()
        Menu {
          Picker(
            "Weight unit", selection: Binding(get: { training.unit }, set: { change(.unit($0)) })
          ) {
            Text("Kilograms (kg)").tag(WeightUnit.kg)
            Text("Pounds (lb)").tag(WeightUnit.lb)
          }
        } label: {
          HStack(spacing: 4) {
            Text(training.unit.rawValue).font(.subheadline.monospaced().bold())
            Image(systemName: "chevron.down").font(.caption2)
          }.frame(minWidth: 48, minHeight: 44)
        }.accessibilityLabel("Weight unit").accessibilityValue(training.unit.rawValue)
        Button {
          dismiss()
        } label: {
          Text("Done").touchTarget()
        }
      }.padding(.horizontal, 22).padding(.top, 18)
      ScrollView {
        VStack(alignment: .leading, spacing: 0) {
          if let run = training.active {
            Button {
              showLibrary = false
            } label: {
              Label("Resume " + run.routine.name, systemImage: "play.fill")
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(Color.track, in: RoundedRectangle(cornerRadius: 14))
            }.padding(.vertical, 14)
          }
          if !history.sessions.isEmpty || !training.routines.isEmpty {
            Button {
              browsing = true
            } label: {
              HStack {
                Label("Exercise history", systemImage: "chart.xyaxis.line")
                Spacer()
                Image(systemName: "chevron.right").font(.caption)
              }.font(.subheadline.bold()).frame(minHeight: 48).contentShape(Rectangle())
            }
            Divider()
          }
          if training.routines.isEmpty {
            VStack(spacing: 14) {
              Relic(item: .firstRep, unlocked: true).frame(height: 86)
              Text("Build your first routine").font(.title3.bold())
              Text("Name your workout and add exercises in the order you like to train.")
                .foregroundStyle(Color.fog).multilineTextAlignment(.center)
            }.frame(maxWidth: .infinity).padding(.vertical, 60)
          }
          ForEach(Array(training.routines.enumerated()), id: \.element.id) { index, routine in
            VStack(alignment: .leading, spacing: 6) {
              HStack {
                Text(String(format: "%02d", index + 1)).font(.subheadline.monospaced().bold())
                  .foregroundStyle(Color.ice)
                Button {
                  editing = routine
                } label: {
                  Text(routine.name).font(.title3.bold()).foregroundStyle(.white)
                    .multilineTextAlignment(.leading).touchTarget()
                }
                Spacer()
                Menu {
                  Button("Edit routine", systemImage: "pencil") { editing = routine }
                  Button("Duplicate", systemImage: "plus.square.on.square") {
                    change(.save(routine.duplicate()))
                  }
                  Button("Delete", systemImage: "trash", role: .destructive) { deleting = routine }
                } label: {
                  Image(systemName: "ellipsis").frame(width: 44, height: 44).contentShape(
                    Rectangle())
                }.accessibilityLabel("Options for " + routine.name)
              }
              Text(routine.exercises.map(\.name).joined(separator: "  ·  "))
                .foregroundStyle(Color.fog).font(.subheadline).lineLimit(2)
              HStack {
                Text(
                  "\(routine.exercises.count) "
                    + (routine.exercises.count == 1 ? "exercise" : "exercises")
                )
                .font(.caption.monospaced().bold()).foregroundStyle(Color.ice)
                Spacer()
                if training.active == nil {
                  Button {
                    showLibrary = false
                    change(.start(routine.id))
                  } label: {
                    Label("Start", systemImage: "play.fill").font(.subheadline.bold())
                      .padding(.horizontal, 16).frame(minHeight: 44)
                      .background(Color.track, in: Capsule())
                  }.accessibilityLabel("Start " + routine.name)
                }
              }.padding(.top, 6)
            }.padding(.vertical, 16)
            Divider()
          }
        }.padding(.horizontal, 22)
      }
      Button {
        editing = Routine(name: "")
      } label: {
        Label("New routine", systemImage: "plus").primaryWorkoutAction()
      }.padding(20)
    }
    .sheet(isPresented: $browsing) { ExerciseBrowser(history: history) }
    .sheet(item: $editing) { routine in
      RoutineEditor(
        history: history, original: routine,
        isNew: !training.routines.contains { $0.id == routine.id }
      ) {
        change(.save($0))
      }
    }
    .alert(item: $deleting) { routine in
      Alert(
        title: Text("Delete \(routine.name)?"),
        message: Text("Active and saved workouts will stay intact."),
        primaryButton: .destructive(Text("Delete")) { change(.delete(routine.id)) },
        secondaryButton: .cancel())
    }
  }
}

extension View {
  // Use inside a button label. A frame around the button leaves only its text tappable.
  func touchTarget() -> some View {
    frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
  }

  func primaryWorkoutAction() -> some View {
    font(.headline).foregroundStyle(.white).padding(.horizontal, 12)
      .frame(maxWidth: .infinity, minHeight: 54)
      .background(Color(red: 0.13, green: 0.37, blue: 0.9), in: RoundedRectangle(cornerRadius: 16))
  }
}

private struct RoutineEditor: View {
  @Environment(\.dismiss) private var dismiss
  @State private var draft: Routine
  @State private var addition = ""
  @FocusState private var entering: Bool
  @State private var choosing = false
  let history: History
  let isNew: Bool
  let save: (Routine) -> Void

  init(history: History, original: Routine, isNew: Bool, save: @escaping (Routine) -> Void) {
    self.history = history
    _draft = State(initialValue: original)
    self.isNew = isNew
    self.save = save
  }

  private var clean: Routine {
    var copy = draft
    copy.name = copy.name.trimmingCharacters(in: .whitespacesAndNewlines)
    for i in copy.exercises.indices {
      copy.exercises[i].name = copy.exercises[i].name.trimmingCharacters(
        in: .whitespacesAndNewlines)
    }
    let name = addition.trimmingCharacters(in: .whitespacesAndNewlines)
    if !name.isEmpty { copy.exercises.append(Exercise(name: name)) }
    return copy
  }

  private func append() {
    let name = addition.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !name.isEmpty else { return }
    draft.exercises.append(Exercise(name: name))
    addition = ""
    entering = true
  }

  var body: some View {
    NavigationStack {
      List {
        Section("Routine name") {
          TextField("e.g. Upper body", text: $draft.name).font(.headline)
            .accessibilityLabel("Routine name").submitLabel(.next).onSubmit { entering = true }
        }.listRowBackground(Color.track.opacity(0.55))
        Section {
          ForEach($draft.exercises) { $exercise in
            HStack {
              TextField("Exercise name", text: $exercise.name).frame(minHeight: 44)
              Menu {
                Button("No planned sets") { exercise.plannedSets = nil }
                ForEach(Exercise.planRange, id: \.self) { count in
                  Button(count == 1 ? "1 set" : "\(count) sets") { exercise.plannedSets = count }
                }
              } label: {
                Text(exercise.plannedSets.map { $0 == 1 ? "1 set" : "\($0) sets" } ?? "+ Sets")
                  .font(.subheadline.monospacedDigit()).frame(minWidth: 56, minHeight: 44)
              }.buttonStyle(.borderless).accessibilityLabel("Planned sets for " + exercise.name)
                .accessibilityValue(exercise.plannedSets.map(String.init) ?? "None")
            }
          }.onDelete { draft.exercises.remove(atOffsets: $0) }
            .onMove { draft.exercises.move(fromOffsets: $0, toOffset: $1) }
        } header: {
          Text("Exercises · \(draft.exercises.count)")
        }
        .listRowBackground(Color.track.opacity(0.55))
        Section {
          HStack {
            TextField("Add exercise", text: $addition).focused($entering).submitLabel(.done)
              .onSubmit(append)
            Button(action: append) {
              Image(systemName: "plus.circle.fill").font(.title2).frame(width: 44, height: 44)
            }.buttonStyle(.borderless).accessibilityLabel("Insert exercise")
          }
          Button {
            choosing = true
          } label: {
            Label("Reuse exercise", systemImage: "list.bullet").frame(minHeight: 44)
          }.buttonStyle(.borderless)
        } footer: {
          Text(
            "Reuse an exercise to keep its history. Typing a new name creates a separate exercise. Drag to reorder."
          )
        }
        .listRowBackground(Color.track.opacity(0.55))
      }.scrollContentBackground(.hidden).background(Color.night)
        .environment(\.editMode, .constant(.active))
        .navigationTitle(isNew ? "New routine" : "Edit routine").navigationBarTitleDisplayMode(
          .inline
        )
        .toolbar {
          ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
          ToolbarItem(placement: .confirmationAction) {
            Button("Save") {
              save(clean)
              dismiss()
            }.disabled(!clean.valid)
          }
        }
    }.tint(.ice).interactiveDismissDisabled()
      .sheet(isPresented: $choosing) {
        ExerciseBrowser(history: history, excluded: Set(draft.exercises.map(\.id))) { exercise in
          draft.exercises.append(exercise)
        }
      }
  }
}
