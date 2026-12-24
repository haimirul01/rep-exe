import SwiftUI

struct GoalView: View {
  let stats: Stats
  let save: (Int) -> Void
  @State private var value = 4

  var body: some View {
    VStack(spacing: 24) {
      Text("Weekly goal").font(.title.bold())
      Text(
        stats.complete
          ? "Your bonus is safe. Changes start next Monday."
          : "Starts this week. Reach your goal for 200 bonus XP."
      )
      .multilineTextAlignment(.center).foregroundStyle(Color.fog)
      Picker("Workout days", selection: $value) {
        ForEach(1...7, id: \.self) { n in Text("\(n)").tag(n) }
      }.pickerStyle(.segmented)
      Button("Save \(value) \(value == 1 ? "day" : "days") per week") { save(value) }
        .buttonStyle(.borderedProminent).foregroundStyle(Color.night)
    }.padding(24).presentationDragIndicator(.visible)
      .onAppear { value = stats.complete ? stats.nextTarget : stats.target }
  }
}

struct CollectionView: View {
  let dates: [Achievement: String]
  @State private var replay: Flame?
  @Environment(\.dismiss) private var dismiss
  let stats: Stats
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        HStack {
          Text("Flame evolution").font(.title.bold())
          Spacer()
          Button {
            dismiss()
          } label: {
            Text("Done").touchTarget()
          }
        }
        Text("Best streak · \(stats.best) weeks    /    \(stats.xp) XP").font(
          .subheadline.monospacedDigit()
        ).foregroundStyle(Color.fog)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 22) {
          ForEach(Flame.allCases, id: \.rawValue) { flame in
            let unlocked = flame.replayable(best: stats.best)
            Button {
              replay = flame
            } label: {
              VStack {
                Sprite(flame: flame).frame(height: 82)
                HStack(spacing: 4) {
                  if unlocked {
                    Image(systemName: "play.fill").font(.system(size: 9)).foregroundStyle(Color.ice)
                  }
                  Text(flame.name).font(.subheadline.bold())
                }.lineLimit(1).minimumScaleFactor(0.8)
                Text(flame == stats.flame ? "Current" : "\(flame.threshold)+ weeks")
                  .font(.caption).foregroundStyle(flame == stats.flame ? Color.ice : Color.fog)
              }
            }.buttonStyle(.plain).disabled(!unlocked)
              .accessibilityLabel(unlocked ? "Replay " + flame.name : flame.name)
              .accessibilityValue("\(flame.threshold) weeks")
          }
        }
        Divider()
        AchievementShelf(stats: stats, dates: dates)
      }.padding(24)
    }.background(Color.night).presentationDragIndicator(.visible)
      .fullScreenCover(item: $replay) { stage in EvolutionScene(stage: stage) }
      .onChange(of: stats.best) {
        if let replay, !replay.replayable(best: stats.best) { self.replay = nil }
      }
  }
}
