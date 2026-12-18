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
  @Environment(\.dismiss) private var dismiss
  let stats: Stats
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        HStack {
          Text("Flame evolution").font(.title.bold())
          Spacer()
          Button("Done") { dismiss() }
        }
        Text("Best streak · \(stats.best) weeks    /    \(stats.xp) XP").font(
          .subheadline.monospacedDigit()
        ).foregroundStyle(Color.fog)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 22) {
          ForEach(Flame.allCases, id: \.rawValue) { flame in
            VStack {
              Sprite(flame: flame).frame(height: 82)
              Text(flame.name).font(.subheadline.bold())
              Text(flame == stats.flame ? "Current" : "\(flame.threshold)+ weeks")
                .font(.caption).foregroundStyle(flame == stats.flame ? Color.ice : Color.fog)
            }
          }
        }
        Divider()
        Text("Achievements").font(.title2.bold())
        ForEach(0..<6) { i in
          HStack(spacing: 16) {
            Image(systemName: Awards.icons[i]).frame(width: 25).foregroundStyle(
              stats.badges[i] ? Color.ice : Color.fog)
            VStack(alignment: .leading) {
              Text(Stats.names[i]).font(.headline)
              Text(Stats.goals[i]).font(.subheadline).foregroundStyle(Color.fog)
            }
            Spacer()
            Image(systemName: stats.badges[i] ? "checkmark.circle.fill" : "lock").foregroundStyle(
              stats.badges[i] ? Color.ice : Color.fog)
          }
        }
      }.padding(24)
    }.background(Color.night).presentationDragIndicator(.visible)
  }
}
