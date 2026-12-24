import SwiftUI

struct EvolutionScene: View {
  let stage: Flame
  @Environment(\.dismiss) private var dismiss
  @Environment(\.scenePhase) private var phase
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
  @State private var start = Date()
  @State private var art: EvolutionArt?
  private var still: Bool { reduceMotion || voiceOver }
  private var previous: Flame { stage.predecessor ?? .ember }

  var body: some View {
    ZStack {
      Color.night.ignoresSafeArea()
      if still {
        scene(4.6)
      } else if phase == .active {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { tick in
          scene(max(0, tick.date.timeIntervalSince(start)))
        }
      }
      VStack {
        HStack {
          Wordmark()
          Spacer()
          Button(still ? "Done" : "Skip") { dismiss() }
            .font(.subheadline.weight(.semibold)).foregroundStyle(Color.fog)
            .frame(minWidth: 54, minHeight: 44).contentShape(Rectangle())
        }.padding(.horizontal, 22)
        Spacer()
      }
    }
    .preferredColorScheme(.dark)
    .accessibilityAction(.escape) { dismiss() }
    .onChange(of: phase) { if phase == .background { dismiss() } }
    .task(id: still) {
      guard !still else { return }
      art = EvolutionArt(stage: stage)
      start = Date()
      do { try await Task.sleep(for: .milliseconds(4850)) } catch { return }
      dismiss()
    }
  }

  private func scene(_ time: Double) -> some View {
    GeometryReader { geo in
      let size = geo.size
      let center = CGPoint(x: size.width / 2, y: size.height * 0.45)
      let unit = min(size.width / 112, size.height / 169)
      let arriving = time >= 1.84
      let flame = arriving ? stage : previous
      let tick = still ? 0 : Int(time * 12)
      let lit = arriving ? ramp(time, 2.25, 3.12) : 1 - ramp(time, 0.46, 1.5)
      let reveal = ramp(time, 2.82, 3.23)
      let burst = max(0, 1 - abs(time - 1.84) / 0.29)
      ZStack {
        // Keep the original ridge aspect and pedestal aligned with the bottom cel.
        PixelArt.image(flame == .ember ? "ridge" : "ridge\(flame.rawValue)")
          .interpolation(.none).resizable()
          .frame(width: unit * 180, height: unit * 84)
          .mask(
            LinearGradient(
              colors: [.clear, .black, .black], startPoint: .top,
              endPoint: UnitPoint(x: 0.5, y: 0.27))
          )
          .opacity(lit).position(center)
        Circle().fill(
          RadialGradient(
            colors: [flame.light.opacity(0.22 + burst * 0.46), .clear],
            center: .center, startRadius: 0, endRadius: unit * 44)
        )
        .frame(width: unit * 90, height: unit * 90).position(center)
        Canvas { ctx, _ in
          ctx.translateBy(x: center.x, y: center.y)
          ctx.scaleBy(x: unit, y: unit)
          sky(&ctx, tick: tick, time: time, color: flame.light, stageIndex: flame.rawValue)
          if time >= 0.88 && time < 2.8 {
            art?.draw(&ctx, time: time, stage: stage)
          }
          if burst > 0 {
            let ray = 38 * burst * burst
            ctx.fill(
              Path(CGRect(x: -ray, y: -5, width: ray * 2, height: 1)),
              with: .color(.white.opacity(burst)))
            ctx.fill(
              Path(CGRect(x: -0.5, y: -5 - ray / 3, width: 1, height: ray * 2 / 3)),
              with: .color(.white.opacity(burst)))
          }
        }
        if time < 0.88 || time >= 2.8 {
          let frame = still ? 0 : Int(max(0, time - (arriving ? 2.8 : 0)) * (arriving ? 8 : 11)) % 8
          Sprite(flame: flame, frame: frame)
            .frame(width: 64 * unit, height: 64 * unit)
            .brightness(
              arriving ? 0.22 * (1 - ramp(time, 2.8, 3.22)) : 0.18 * sin(.pi * time / 0.88)
            )
            .position(center)
        }
      }.accessibilityHidden(true)

      VStack(spacing: 9) {
        Text("FLAME EVOLUTION").tracking(3).font(
          .system(size: 12, weight: .bold, design: .monospaced)
        )
        .foregroundStyle(Color.fog)
        HStack(spacing: 8) {
          ForEach(0..<6) { i in
            Rectangle().fill(i <= flame.rawValue ? flame.light : Color.track)
              .frame(width: 6, height: 6).rotationEffect(.degrees(45))
          }
        }
      }.position(x: center.x, y: center.y - unit * 53)
      VStack(spacing: 7) {
        Text(arriving ? stage.name : previous.name)
          .font(.system(size: min(46, unit * 13), weight: .bold, design: .rounded)).tracking(-1)
        Text(stage.threshold == 1 ? "1 WEEK" : "\(stage.threshold) WEEKS")
          .font(.system(size: 14, weight: .bold, design: .monospaced)).tracking(2)
          .foregroundStyle(stage.light).opacity(reveal)
      }
      .opacity(arriving ? reveal : 1 - ramp(time, 0.45, 0.87))
      .position(x: center.x, y: center.y + unit * 58)
      .accessibilityElement(children: .combine)
    }.clipped()
  }

  private func ramp(_ time: Double, _ from: Double, _ to: Double) -> Double {
    min(1, max(0, (time - from) / (to - from)))
  }

  private func sky(
    _ ctx: inout GraphicsContext, tick: Int, time: Double, color: Color, stageIndex: Int
  ) {
    for i in 0..<90 {
      let x = Double((i * 37) % 109 - 54)
      let y = Double((i * 71) % 145 - 75)
      let pulse = 0.25 + 0.18 * sin(Double(i + tick / 2))
      ctx.fill(
        Path(CGRect(x: x, y: y, width: 0.55, height: 0.55)), with: .color(Color.ice.opacity(pulse)))
    }
    let energy = min(ramp(time, 0, 0.66), 1 - ramp(time, 2.82, 3.75))
    for i in 0..<(18 + stageIndex * 5) {
      let age = (i * 7 + tick) % 23
      let side = i % 2 == 0 ? 1 : -1
      let x = side * (7 + i * 17 % 25 + age / 2)
      let y = 26 - age * 3 + (i * 9) % 8
      let alpha = sin(Double(age) * Double.pi / 23) * (0.24 + 0.76 * energy)
      let spark = CGRect(x: x, y: y, width: 1, height: i % 4 == 0 ? 2 : 1)
      ctx.fill(Path(spark), with: .color((i % 5 == 0 ? Color.white : color).opacity(alpha)))
    }
    // A stepped halo expands out of the newly assembled sprite.
    let ring = ramp(time, 2.54, 3.35)
    if ring > 0 && ring < 1 {
      let radius = 10 + 42 * ring
      for i in 0..<80 {
        let a = Double(i) * Double.pi / 40
        let mark = CGRect(
          x: (cos(a) * radius).rounded(), y: (sin(a) * radius).rounded(), width: 1, height: 1)
        ctx.fill(Path(mark), with: .color(color.opacity(1 - ring)))
      }
    }
  }
}
