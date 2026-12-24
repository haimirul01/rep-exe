import SwiftUI
import UIKit

enum PixelArt {
  static let cache = NSCache<NSString, UIImage>()
  static func image(_ name: String) -> Image {
    if let cached = cache.object(forKey: name as NSString) { return Image(uiImage: cached) }
    guard let url = Bundle.main.url(forResource: name, withExtension: "png"),
      let bitmap = UIImage(contentsOfFile: url.path)
    else { return Image(systemName: "flame.fill") }
    cache.setObject(bitmap, forKey: name as NSString)
    return Image(uiImage: bitmap)
  }
}

extension Color {
  static let night = Color(red: 8 / 255, green: 15 / 255, blue: 33 / 255)
  static let ice = Color(red: 0.42, green: 0.73, blue: 1)
  static let fog = Color(red: 0.61, green: 0.69, blue: 0.82)
  static let track = Color(red: 0.12, green: 0.19, blue: 0.32)
}

struct Wordmark: View {
  var body: some View {
    HStack(spacing: 0) {
      Text("REP")
      Text(".EXE").foregroundStyle(Color.ice)
    }.font(.system(size: 18, weight: .black, design: .monospaced)).italic().tracking(-0.6)
      .accessibilityElement(children: .combine)
  }
}

struct Sprite: View {
  let flame: Flame
  var frame = 0
  var body: some View {
    PixelArt.image("fire\(flame.rawValue)_\(frame)").interpolation(.none).resizable().scaledToFit()
      .accessibilityLabel(flame.name)
  }
}

struct Landscape: View {
  let flame: Flame
  var frame = 0
  var surge: Double = 0
  var body: some View {
    GeometryReader { geo in
      let h = geo.size.height
      let w = geo.size.width
      ZStack {
        let stage = flame.rawValue
        let hue: Color = [.orange, .orange, .red, .yellow, .cyan, .purple][stage]
        PixelArt.image(stage == 0 ? "ridge" : "ridge\(stage)").interpolation(.none).resizable()
        // The app supplies a discrete frame. Widgets and Reduce Motion keep frame zero.
        let count = [0, 10, 18, 24, 12, 18][stage]
        ForEach(0..<count, id: \.self) { i in
          let age = (frame + i * 3) % 8
          let direction = i.isMultiple(of: 2) ? 1 : -1
          let x = 120 + direction * (32 + (i * 17) % 44 + age / 3)
          let y = 32 + (i * 23) % 57 - age
          Rectangle()
            .fill(i.isMultiple(of: 4) ? Color.white : hue)
            .frame(width: h / 112, height: h / 112 * (i.isMultiple(of: 3) ? 2 : 1))
            .opacity([0.0, 0.32, 0.65, 0.95, 0.85, 0.6, 0.35, 0.13][age])
            .position(x: w * CGFloat(x) / 240, y: h * CGFloat(y) / 112)
        }
        Circle().fill(
          RadialGradient(
            colors: [hue.opacity(0.32), hue.opacity(0)], center: .center, startRadius: 2,
            endRadius: h * 0.42)
        )
        .frame(width: h * 0.9, height: h * 0.9)
        if surge > 0 {
          ForEach(0..<14) { i in
            let age = (frame + i * 5) % 8
            let dx = (i.isMultiple(of: 2) ? -1 : 1) * (18 + (i * 13) % 33 + age)
            let dy = 91 - (i * 11) % 38 - age * 6
            Rectangle().fill(i.isMultiple(of: 3) ? Color.white : hue)
              .frame(width: h / 90, height: h / 55)
              .opacity(surge * (1 - Double(age) / 9))
              .position(x: w / 2 + h * CGFloat(dx) / 112, y: h * CGFloat(dy) / 112)
          }
        }
        Sprite(flame: flame, frame: frame).frame(width: h * 0.8, height: h * 0.8)
          .scaleEffect(1 + (surge * 5).rounded() * 0.024, anchor: .bottom)
          .brightness(surge * 0.18)
          .offset(y: -h * 0.055)
      }.frame(width: w, height: h)
    }.accessibilityHidden(true)
  }
}

struct XPBar: View {
  let stats: Stats
  var progress: Int? = nil
  var interactive = false
  @Environment(\.accessibilityReduceMotion) private var reduced
  var body: some View {
    VStack(spacing: 8) {
      HStack(spacing: 7) {
        Text("LV \(stats.level)").foregroundStyle(Color.ice)
        Text(stats.rank).fontDesign(.default)
        Spacer()
        Text("\(progress ?? stats.intoLevel) / 500 XP").foregroundStyle(Color.fog)
      }.font(.system(size: 13, weight: .bold, design: .monospaced)).lineLimit(1).minimumScaleFactor(
        0.7)
      HStack(spacing: 3) {
        ForEach(0..<20) { i in
          RoundedRectangle(cornerRadius: 1).fill(
            i * 25 < (progress ?? stats.intoLevel) ? Color.ice : Color.track)
        }
      }.frame(height: 6)
    }
    .contentTransition(interactive && !reduced ? .numericText() : .identity)
    .animation(interactive && !reduced ? .easeOut(duration: 0.35) : nil, value: stats.xp)
    .accessibilityElement(children: .combine)
  }
}

struct ActivityGrid: View {
  let stats: Stats
  var compact = false
  var body: some View {
    HStack(spacing: compact ? 3 : 5) {
      ForEach(0..<12) { x in
        VStack(spacing: compact ? 3 : 4) {
          ForEach(0..<7) { y in
            let cell = stats.heatmap[x][y]
            let shape = RoundedRectangle(cornerRadius: compact ? 1.5 : 3)
            shape.fill(
              cell == "logged" ? Color.ice : Color.track.opacity(cell == "future" ? 0.36 : 1)
            )
            .overlay { if cell == "today" { shape.strokeBorder(Color.ice, lineWidth: 1.3) } }
          }
        }
      }
    }.accessibilityElement(children: .ignore)
      .accessibilityLabel("Workouts by week, oldest first")
      .accessibilityValue(
        stats.heatmap.map { String($0.filter { $0 == "logged" }.count) }.joined(separator: ", "))
  }
}

struct Relic: View {
  let item: Achievement
  let unlocked: Bool
  var body: some View {
    PixelArt.image(item.asset(unlocked)).interpolation(.none).resizable().scaledToFit()
      .accessibilityLabel(item.title + (unlocked ? " unlocked" : " locked"))
  }
}

struct Awards: View {
  let stats: Stats
  var body: some View {
    HStack(spacing: 2) {
      ForEach(Achievement.allCases) { item in
        Relic(item: item, unlocked: item.earned(stats))
      }
    }.frame(height: 19)
  }
}

struct WorkoutLabel: View {
  let stats: Stats
  var compact = false
  var body: some View {
    HStack(spacing: 8) {
      Image(
        systemName: stats.detailed
          ? "checkmark.circle.fill" : stats.logged ? "arrow.uturn.backward" : "plus")
      Text(
        stats.detailed
          ? (compact ? "Workout saved" : "View workout")
          : stats.logged ? "Undo workout" : "Log workout")
      Spacer()
      Text(stats.logged ? "Logged today" : stats.count + 1 == stats.target ? "+300 XP" : "+100 XP")
        .font(.system(size: 12, weight: .bold, design: .monospaced))
    }.font(.system(size: compact ? 15 : 18, weight: .bold))
      .padding(.horizontal, 18).frame(maxWidth: .infinity).frame(height: compact ? 42 : 56)
      .foregroundStyle(stats.logged ? Color.ice : Color.white)
      .background(
        stats.logged ? Color.track : Color(red: 0.13, green: 0.37, blue: 0.9),
        in: RoundedRectangle(cornerRadius: compact ? 14 : 18))
  }
}
