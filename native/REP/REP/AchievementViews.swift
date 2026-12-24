import SwiftUI

extension Achievement {
  var tint: Color {
    [.orange, .red, .mint, .purple, .cyan, .yellow][id]
  }

  func status(_ stats: Stats, day: String?) -> String {
    guard earned(stats) else { return "\(progress(stats)) / \(target)" }
    guard let day, let date = Day.parse(day) else { return "Unlocked" }
    return date.formatted(
      Date.FormatStyle(date: .abbreviated, time: .omitted, timeZone: Day.utc.timeZone))
  }
}

struct AchievementShelf: View {
  let stats: Stats
  let dates: [Achievement: String]
  @State private var selected: Achievement?
  @Environment(\.dynamicTypeSize) private var typeSize

  var body: some View {
    HStack {
      Text("Achievements").font(.title2.bold())
      Spacer()
      Text("\(stats.badges.filter { $0 }.count) / 6").font(.subheadline.monospacedDigit())
        .foregroundStyle(Color.ice)
    }
    LazyVGrid(
      columns: Array(repeating: GridItem(.flexible()), count: typeSize.isAccessibilitySize ? 1 : 3),
      spacing: 20
    ) {
      ForEach(Achievement.allCases) { item in
        let unlocked = item.earned(stats)
        Button {
          selected = item
        } label: {
          VStack(spacing: 4) {
            Relic(item: item, unlocked: unlocked).frame(height: 56)
              .shadow(color: unlocked ? item.tint.opacity(0.28) : .clear, radius: 10)
            Text(item.title).font(.subheadline.bold()).foregroundStyle(
              unlocked ? .white : Color.fog
            )
            .lineLimit(1).minimumScaleFactor(0.72)
            Text(item.requirement).font(.caption).foregroundStyle(Color.fog)
              .multilineTextAlignment(.center).lineLimit(2, reservesSpace: true)
            HStack(spacing: 4) {
              if !unlocked { Image(systemName: "lock.fill").font(.caption2) }
              Text(item.status(stats, day: dates[item])).monospacedDigit()
            }.font(.caption2.weight(.medium)).foregroundStyle(unlocked ? Color.ice : Color.fog)
          }.frame(maxWidth: .infinity).contentShape(Rectangle())
        }.buttonStyle(.plain)
          .accessibilityLabel(item.title + (unlocked ? ", unlocked" : ", locked"))
          .accessibilityValue(item.requirement + ", " + item.status(stats, day: dates[item]))
          .accessibilityHint("Shows a larger view")
      }
    }
    .sheet(item: $selected) { item in
      AchievementDetail(item: item, stats: stats, date: dates[item])
    }
  }
}

private struct AchievementDetail: View {
  let item: Achievement
  let stats: Stats
  let date: String?
  @Environment(\.dismiss) private var dismiss
  var body: some View {
    let earned = item.earned(stats)
    ScrollView {
      VStack(spacing: 14) {
        HStack {
          Text(earned ? "UNLOCKED" : "LOCKED").tracking(2).font(.caption.monospaced().bold())
            .foregroundStyle(earned ? Color.ice : Color.fog)
          Spacer()
          Button("Done") { dismiss() }.accessibilityIdentifier("closeRelic")
        }
        Relic(item: item, unlocked: earned).frame(height: 164)
          .shadow(color: earned ? item.tint.opacity(0.32) : .clear, radius: 25)
        Text(item.title).font(.title.bold())
        Text(item.requirement).foregroundStyle(Color.fog)
        if !earned {
          ProgressView(value: Double(item.progress(stats)), total: Double(item.target))
            .frame(maxWidth: 210).accessibilityLabel(item.title)
        }
        if !earned || date != nil {
          Text(item.status(stats, day: date)).font(.subheadline.monospacedDigit()).foregroundStyle(
            Color.ice)
        }
      }.padding(28)
    }.background(Color.night).presentationDetents([.height(430), .large])
      .presentationDragIndicator(.visible)
  }
}

struct AchievementNotice: View {
  let items: [Achievement]
  @Environment(\.accessibilityReduceMotion) private var reduced
  @Environment(\.accessibilityVoiceOverEnabled) private var spoken
  @State private var start = Date()

  var body: some View {
    let title = items.count == 1 ? "Achievement unlocked" : "Achievements unlocked"
    let names = items.map(\.title).joined(separator: " · ")
    TimelineView(.animation(minimumInterval: 1 / 24, paused: reduced || spoken)) { tick in
      let age = max(0, tick.date.timeIntervalSince(start))
      let step = reduced || spoken ? 1.0 : min(1, floor(age * 20) / 12)
      let pulse = sin(step * .pi)
      VStack(spacing: 6) {
        HStack(spacing: 10) {
          ForEach(items) { item in
            Relic(item: item, unlocked: true).frame(maxHeight: 60)
              .shadow(color: item.tint.opacity(0.3 + pulse * 0.45), radius: 10 + 6 * pulse)
              .brightness(pulse * 0.13)
              .overlay {
                if step < 1 {
                  Canvas { ctx, size in
                    for i in 0..<12 {
                      let a = Double(i) * .pi / 6
                      let r = (18 + step * 39) * (i % 2 == 0 ? 1 : 0.82)
                      let x = size.width / 2 + cos(a) * r
                      let y = size.height / 2 + sin(a) * r - step * 7
                      ctx.fill(
                        Path(CGRect(x: x.rounded(), y: y.rounded(), width: 3, height: 3)),
                        with: .color(item.tint.opacity(pulse)))
                    }
                  }.padding(-30)
                }
              }
          }
        }.frame(height: 60).offset(y: (1 - step) * 10)
        Text(title.uppercased()).font(.caption2.monospaced().bold()).tracking(1.8).foregroundStyle(
          Color.ice)
        Text(names).font(.headline.bold()).multilineTextAlignment(.center)
      }.padding(.vertical, 16).padding(.horizontal, 28)
        .background {
          let plate = RoundedRectangle(cornerRadius: 22)
          plate.fill(Color(red: 0.065, green: 0.11, blue: 0.2))
            .overlay(plate.strokeBorder(Color.ice.opacity(0.28), lineWidth: 1))
            .shadow(color: .black.opacity(0.6), radius: 18, y: 6)
        }
        .opacity(reduced || spoken ? 1 : min(1, max(0, (2.25 - age) / 0.3)))
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(title + ", " + names)
    .accessibilityIdentifier("achievementNotice")
    .onAppear { if spoken { AccessibilityNotification.Announcement(title + ", " + names).post() } }
    .padding(.horizontal, 18).allowsHitTesting(false)
  }
}
