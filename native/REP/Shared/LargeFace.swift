import AppIntents
import SwiftUI
import WidgetKit

struct LargeFace: View {
  @Environment(\.accessibilityReduceMotion) private var reduced
  let stats: Stats
  // App previews never construct a live intent, including in sample mode.
  let revision: Int?
  var body: some View {
    GeometryReader { geo in
      let side: CGFloat = geo.size.height < 340 ? 14 : 19
      let hero = max(100, geo.size.height * 0.39)
      VStack(spacing: 0) {
        ZStack(alignment: .top) {
          Landscape(flame: stats.flame)
          VStack {
            HStack {
              Wordmark()
              Spacer()
              Text(stats.flame.name.uppercased()).tracking(1.6)
                .font(.system(size: 11, weight: .heavy, design: .monospaced)).foregroundStyle(
                  Color.ice)
            }
            Spacer()
            HStack {
              VStack(alignment: .leading, spacing: 0) {
                Text("\(stats.streak)").font(.system(size: 36, weight: .heavy, design: .rounded))
                Text("WEEK STREAK")
              }
              Spacer()
              VStack(alignment: .trailing, spacing: 0) {
                Text("\(stats.count)/\(stats.target)").font(
                  .system(size: 28, weight: .bold, design: .rounded))
                Text("THIS WEEK")
              }
            }.font(.system(size: 10, weight: .bold, design: .monospaced))
          }.padding(.horizontal, side).padding(.top, 14).padding(.bottom, hero * 0.22)
        }.frame(height: hero)
        VStack(spacing: 0) {
          XPBar(stats: stats, interactive: revision != nil)
          let gap = min(20, max(10, geo.size.height * 0.05))
          HStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 5) {
              Text("LAST 12 WEEKS").font(.system(size: 10, weight: .bold, design: .monospaced))
                .tracking(1).foregroundStyle(Color.fog).lineLimit(1).minimumScaleFactor(0.8)
                .fixedSize(horizontal: false, vertical: true)
              ActivityGrid(stats: stats, compact: true)
            }
            VStack(alignment: .leading, spacing: 6) {
              Text(stats.total == 1 ? "1 workout" : "\(stats.total) workouts").font(
                .system(size: 14, weight: .semibold))
              Awards(stats: stats)
            }.frame(width: 122)
          }.padding(.vertical, gap)
          if let revision, !stats.detailed {
            Button(intent: WorkoutIntent(stats, revision: revision)) {
              WorkoutLabel(stats: stats, compact: true)
            }.buttonStyle(.plain)
          } else {
            WorkoutLabel(stats: stats, compact: true)
          }
        }.padding(.horizontal, side).padding(.bottom, 14)
      }
    }
    .contentTransition(reduced ? .identity : .numericText())
    .animation(reduced || revision == nil ? nil : .easeOut(duration: 0.35), value: stats.total)
    .foregroundStyle(.white).background(Color.night).dynamicTypeSize(...DynamicTypeSize.large)
  }
}
