import SwiftUI
import UniformTypeIdentifiers
import WidgetKit

enum FlameCycle {
  static let interval = 0.14
  static func frame(at time: TimeInterval, reduceMotion: Bool) -> Int {
    reduceMotion ? 0 : Int(time / interval) % 8
  }
}

struct ContentView: View {
  @Environment(\.verticalSizeClass) private var verticalSize
  @Environment(\.scenePhase) private var phase
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var unlocks: [Achievement] = []
  @State private var feedback: WorkoutFeedback?
  @State private var evolution: Flame?
  @State private var history: History?
  @State private var today = Day.key()
  @State private var issue: String?
  @State private var panel: Panel?
  @State private var importing = false
  @State private var candidate: History?
  private let store: Store = {
    #if DEBUG && targetEnvironment(simulator)
      if ProcessInfo.processInfo.arguments.contains("-sampleHistory") {
        return Sample.store
      }
    #endif
    return Store()
  }()
  enum Panel: String, Identifiable {
    case goal, collection, widget, journal, routines
    var id: String { rawValue }
  }

  var body: some View {
    ZStack {
      Color.night.ignoresSafeArea()
      if let history {
        let stats = Stats(history, today)
        dashboard(stats, history.revision)
          .sheet(item: $panel) { item in
            switch item {
            case .routines:
              RoutineLibrary(history: history, stats: stats) { edit, revision in
                // Rapid keystrokes can share a rendered view. Use the latest local token
                // for this run only. Store still checks both revisions under the lock.
                if case .train(.sets(let row, let mutation), _) = edit {
                  guard let current = self.history?.training,
                    current.active?.id == history.training.active?.id,
                    current.unit == history.training.unit
                  else { return }
                  save(.train(.sets(row, mutation), expected: current.revision), revision: revision)
                } else {
                  save(edit, revision: revision)
                }
              }
            case .journal:
              WorkoutJournal(history: history, stats: stats, save: save)
            case .collection: CollectionView(dates: history.unlockDays(), stats: stats)
            case .goal:
              GoalView(stats: stats) { value in
                panel = nil
                save(.goal(value), revision: history.revision)
              }.presentationDetents([.height(330)])
            case .widget:
              VStack(spacing: 24) {
                HStack {
                  Text("Large widget").font(.headline)
                  Spacer()
                  Button {
                    panel = nil
                  } label: {
                    Text("Done").touchTarget()
                  }
                }
                LargeFace(stats: stats, revision: nil)
                  .aspectRatio(0.96, contentMode: .fit).clipShape(
                    RoundedRectangle(cornerRadius: 30)
                  )
                  .allowsHitTesting(false)
                Text("Add REP.EXE from the Home Screen widget gallery.").font(.footnote)
              }.padding().presentationDragIndicator(.visible)
            }
          }
      } else {
        Button("Retry shared storage", action: refresh)
      }
    }
    .fullScreenCover(item: $evolution) { stage in
      EvolutionScene(stage: stage)
    }
    .preferredColorScheme(.dark).tint(.ice)
    .onAppear(perform: refresh)
    .onChange(of: panel) { unlocks = [] }
    .task(id: unlocks) {
      guard !unlocks.isEmpty else { return }
      do { try await Task.sleep(for: .milliseconds(2250)) } catch { return }
      unlocks = []
    }
    .sensoryFeedback(.success, trigger: unlocks) { _, items in !items.isEmpty }
    .onChange(of: phase) {
      unlocks = []
      feedback = nil
      if phase == .background { evolution = nil }
      if phase == .active { refresh() }
    }
    .task(id: readyRevision) {
      guard let revision = readyRevision else { return }
      do {
        if let stage = try store.claimEvolution(revision: revision, day: today) {
          evolution = stage
        } else {
          unlocks = try store.claimAchievements(revision: revision, day: today)
        }
        history = try store.read()
      } catch TrackerError.stale {
        refresh()
      } catch { issue = error.localizedDescription }
    }
    .task(id: feedback?.id) {
      guard let current = feedback else { return }
      do { try await Task.sleep(for: .seconds(current.duration)) } catch { return }
      if feedback?.id == current.id { feedback = nil }
    }
    .sensoryFeedback(trigger: feedback?.id) { _, id in
      guard let id, let feedback, feedback.id == id else { return nil }
      return feedback.milestone ? .success : .impact(weight: .light, intensity: 0.7)
    }
    .onReceive(
      NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)
    ) { _ in
      panel = nil
      evolution = nil
      refresh()
      WidgetCenter.shared.reloadAllTimelines()
    }
    .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
      do {
        let url = try result.get()
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        candidate = try JSONDecoder().decode(History.self, from: Data(contentsOf: url))
      } catch { issue = error.localizedDescription }
    }
    .alert(
      "Import history?",
      isPresented: Binding(get: { candidate != nil }, set: { if !$0 { candidate = nil } }),
      presenting: candidate
    ) { data in
      Button("Import") { save(.restore(data), revision: history?.revision ?? -1) }
      Button("Cancel", role: .cancel) {}
    } message: { data in
      Text(importSummary(data))
    }
    .alert("REP.EXE", isPresented: Binding(get: { issue != nil }, set: { _ in issue = nil })) {
      Button("OK") {}
    } message: {
      Text(issue ?? "")
    }
  }

  // Kept out of body, where the concatenation is too slow to type-check.
  private func importSummary(_ data: History) -> String {
    var parts = ["\(data.days.count) workouts and \(data.targets.count) goal changes."]
    if !data.training.routines.isEmpty {
      parts.append("Saved routines: \(data.training.routines.count).")
    }
    if data.training.active != nil { parts.append("Includes an unfinished workout.") }
    parts.append("This is a one-time copy.")
    return parts.joined(separator: " ")
  }

  // Wait for the existing XP announcement or a sheet to finish. An undo in
  // that interval cancels the pending milestone in the shared store.
  private var readyRevision: Int? {
    guard phase == .active, feedback == nil, panel == nil, evolution == nil,
      let history,
      history.evolution?.pending != nil || history.achievements?.pending.isEmpty == false
    else { return nil }
    return history.revision
  }

  func refresh() {
    feedback = nil
    do {
      today = Day.key()
      history = try store.read()
      if let evolution, let history, Stats(history, today).streak < evolution.threshold {
        self.evolution = nil
      }
    } catch { issue = error.localizedDescription }
  }

  func save(_ edit: History.Edit, revision: Int) {
    do {
      guard let previous = history, previous.revision == revision else { return }
      let saved = try store.commit(edit, day: today, revision: revision)
      if case .train = edit {
        history = saved
        return
      }
      guard saved.revision != revision else { return }
      unlocks = []
      history = saved
      feedback = nil
      if case .finish = edit { panel = nil }
      switch edit {
      case .workout(true), .finish:
        feedback = WorkoutFeedback(
          before: Stats(previous, today), after: Stats(saved, today), revision: saved.revision)
      default: break
      }
      WidgetCenter.shared.reloadTimelines(ofKind: "REPFlame")
    } catch {
      panel = nil
      refresh()
      issue = error.localizedDescription
    }
  }

  func dashboard(_ s: Stats, _ revision: Int) -> some View {
    VStack(spacing: 0) {
      ScrollView {
        VStack(spacing: 0) {
          HStack {
            Wordmark()
            Spacer()
            Button {
              panel = .routines
            } label: {
              Label("Routines", systemImage: "checklist").font(.subheadline.bold()).frame(
                minHeight: 44)
            }.accessibilityIdentifier("routines")
            Menu {
              Button("Workout history", systemImage: "calendar") { panel = .journal }
              Button("Weekly goal", systemImage: "target") { panel = .goal }
              Button("Flames & achievements", systemImage: "trophy") { panel = .collection }
              Button("Widget preview", systemImage: "square.grid.2x2") { panel = .widget }
              Button("Import Scriptable JSON", systemImage: "square.and.arrow.down") {
                importing = true
              }
            } label: {
              Image(systemName: "ellipsis").frame(width: 44, height: 44).contentShape(Rectangle())
            }.accessibilityLabel("Options")
          }.padding(.leading, 24).padding(.trailing, 14)
          Button {
            panel = .collection
          } label: {
            // Keep the outgoing artwork through XP feedback and the cover transition.
            let pending = evolution ?? history?.evolution?.eligible(s)
            let displayed = pending?.predecessor ?? s.flame
            let compact = verticalSize == .compact
            let layout =
              compact ? AnyLayout(HStackLayout(spacing: 16)) : AnyLayout(VStackLayout(spacing: 0))
            layout {
              Group {
                if reduceMotion {
                  Landscape(flame: displayed)
                } else {
                  TimelineView(
                    .animation(
                      minimumInterval: feedback == nil ? FlameCycle.interval : 0.065,
                      paused: phase != .active || panel != nil || evolution != nil)
                  ) { time in
                    let surge = feedback?.surge(at: time.date) ?? 0
                    let index = FlameCycle.frame(
                      at: time.date.timeIntervalSinceReferenceDate, reduceMotion: reduceMotion)
                    Landscape(flame: displayed, frame: index, surge: surge)
                  }
                }
              }.aspectRatio(2.05, contentMode: .fit)
                .frame(maxWidth: compact ? 260 : .infinity)
              VStack(spacing: 0) {
                HStack(spacing: 6) {
                  Text(displayed.name.uppercased()).tracking(3)
                  Image(systemName: "chevron.right").font(.caption2)
                }.font(.system(size: 13, weight: .bold, design: .monospaced)).foregroundStyle(
                  Color.ice)
                Text(s.streak == 0 ? "Start your streak" : "\(s.streak)-week streak").font(
                  .system(size: compact ? 28 : 36, weight: .bold, design: .rounded)
                )
                .tracking(-1.2).padding(.top, 4)
              }
            }
          }.buttonStyle(.plain)
          VStack(spacing: 22) {
            if let feedback, !reduceMotion {
              TimelineView(.animation(minimumInterval: 1.0 / 25)) { tick in
                let bar = feedback.bar(at: tick.date.timeIntervalSince(feedback.start))
                XPBar(stats: bar.advanced ? s : feedback.before, progress: bar.value)
              }
            } else {
              XPBar(stats: s)
            }
            if s.total == 0 {
              Text("Log \(s.target) workout days this week to ignite your flame.")
                .font(.subheadline).foregroundStyle(Color.fog).multilineTextAlignment(.center)
            } else {
              Divider()
            }
            Button {
              panel = .goal
            } label: {
              VStack(spacing: 14) {
                HStack {
                  Text("This week").font(.headline)
                  if s.complete {
                    Text("+200 XP").font(.caption.bold()).foregroundStyle(Color.ice)
                  }
                  Image(systemName: "chevron.right").font(.caption2).foregroundStyle(Color.fog)
                  Spacer()
                  Text("\(s.count) / \(s.target)").font(
                    .system(.subheadline, design: .monospaced, weight: .bold)
                  ).foregroundStyle(Color.ice)
                }
                HStack {
                  ForEach(0..<7) { i in
                    let done = s.heatmap[11][i] == "logged"
                    let current = Day.shift(Day.monday(s.today), i) == s.today
                    VStack(spacing: 7) {
                      Text(["M", "T", "W", "T", "F", "S", "S"][i]).font(.caption2.bold())
                        .foregroundStyle(current ? Color.ice : Color.fog)
                      Circle().fill(done ? Color.ice : Color.track)
                        .overlay {
                          if done {
                            Image(systemName: "checkmark").bold().foregroundStyle(Color.night)
                          }
                        }
                        .overlay {
                          if current { Circle().stroke(Color.ice, lineWidth: 2).padding(-3) }
                        }
                        .frame(width: 29, height: 29)
                    }.frame(maxWidth: .infinity)
                  }
                }
              }
            }.buttonStyle(.plain)
            Button {
              panel = .journal
            } label: {
              VStack(spacing: 12) {
                HStack {
                  Text("Last 12 weeks").font(.headline)
                  Image(systemName: "chevron.right").font(.caption2).foregroundStyle(Color.fog)
                  Spacer()
                  Text(s.total == 1 ? "1 all-time workout" : "\(s.total) all-time workouts").font(
                    .caption.monospacedDigit()
                  ).foregroundStyle(
                    Color.fog)
                }
                ActivityGrid(stats: s).frame(height: 104)
              }.contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityLabel("Workout history")
              .accessibilityValue("\(s.total) lifetime workouts")
              .accessibilityHint("Opens the monthly calendar")
              .accessibilityIdentifier("journal")
            Button {
              panel = .collection
            } label: {
              HStack {
                Text("Achievements").font(.headline)
                Spacer()
                Awards(stats: s).frame(width: 145)
                Image(systemName: "chevron.right").font(.caption2)
              }.frame(minHeight: 44)
            }.buttonStyle(.plain).accessibilityIdentifier("achievements")
          }.padding(.horizontal, 24).padding(.top, 22)
        }.frame(maxWidth: 600)
      }
      .clipped()
      .overlay(alignment: .center) {
        if !unlocks.isEmpty {
          AchievementNotice(items: unlocks)
        }
      }
      .overlay(alignment: .bottom) {
        if let feedback {
          AwardIndicator(feedback: feedback).id(feedback.id).padding(.bottom, 4)
        }
      }
      Button {
        if history?.training.active != nil {
          panel = .routines
        } else if s.detailed {
          panel = .journal
        } else {
          save(.workout(!s.logged), revision: revision)
        }
      } label: {
        if let active = history?.training.active {
          HStack {
            Label("Resume workout", systemImage: "play.fill")
            Spacer()
            Text("\(active.completed)/\(active.rows.count)").monospacedDigit()
          }.primaryWorkoutAction()
        } else {
          WorkoutLabel(stats: s)
        }
      }
      .buttonStyle(.plain).padding(.horizontal, 22).padding(
        .vertical, verticalSize == .compact ? 6 : 10
      )
      .frame(maxWidth: 600).background(Color.night)

    }
  }
}
