import SwiftUI
import XCTest

@testable import REP

final class AchievementTests: XCTestCase {
  let today = Day.key()

  func testSimultaneousUnlockUndoAndAcknowledgement() throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let widget = Store(folder: folder)
    let app = Store(folder: folder)
    try widget.commit(.goal(1), day: today, revision: 0)
    let first = try widget.commit(.workout(true), day: today, revision: 1)
    XCTAssertEqual(first.achievements?.pending, [.firstRep, .onTarget])
    XCTAssertEqual(first.unlockDays()[.onTarget], today)
    XCTAssertEqual(Stats(first, today).xp, 300)
    let undo = try widget.commit(.workout(false), day: today, revision: 2)
    XCTAssertTrue(undo.unlockDays().isEmpty)
    XCTAssertTrue(try app.claimAchievements(revision: 3, day: today).isEmpty)
    try widget.commit(.workout(true), day: today, revision: 3)
    XCTAssertThrowsError(try app.claimAchievements(revision: 2, day: today))
    XCTAssertTrue(try app.claimAchievements(revision: 4, day: today).isEmpty)
    XCTAssertEqual(try app.claimEvolution(revision: 4, day: today), .ignited)
    XCTAssertEqual(try app.claimAchievements(revision: 4, day: today), [.firstRep, .onTarget])
    XCTAssertTrue(try Store(folder: folder).claimAchievements(revision: 4, day: today).isEmpty)
    XCTAssertEqual(Stats(try app.read(), today).xp, 300)
    try widget.commit(.workout(false), day: today, revision: 4)
    try widget.commit(.workout(true), day: today, revision: 5)
    XCTAssertTrue(try app.claimAchievements(revision: 6, day: today).isEmpty)
  }

  func testLegacyDatesAndProgress() throws {
    let days = (0..<100).map { Day.shift("2025-01-06", $0) }
    let legacy = History(days: days.reversed())
    let dates = legacy.unlockDays()
    XCTAssertEqual(dates[.firstRep], days[0])
    XCTAssertEqual(dates[.onTarget], days[3])
    XCTAssertEqual(dates[.momentum], days[24])
    XCTAssertEqual(dates[.quarterCentury], days[24])
    XCTAssertEqual(dates[.centurion], days[99])
    let levelDay = try XCTUnwrap(dates[.knightfall])
    XCTAssertFalse(
      Achievement.knightfall.earned(Stats(History(days: days.filter { $0 < levelDay }))))
    XCTAssertTrue(
      Achievement.knightfall.earned(Stats(History(days: days.filter { $0 <= levelDay }))))
    var changed = legacy
    changed.targets[days[0]] = 2
    XCTAssertNil(changed.unlockDays()[.onTarget])
    XCTAssertEqual(changed.unlockDays()[.centurion], days[99])
    try changed.apply(.workout(true), today: today)
    changed.trackMilestones(from: legacy, edit: .workout(true), day: today)
    XCTAssertEqual(changed.achievements?.seen.count, 6)
    XCTAssertTrue(changed.achievements?.pending.isEmpty == true)
  }

  @MainActor func testArtComparison() throws {
    var files = Set<Data>()
    for item in Achievement.allCases {
      for unlocked in [true, false] {
        let url = try XCTUnwrap(
          Bundle.main.url(forResource: item.asset(unlocked), withExtension: "png"))
        let data = try Data(contentsOf: url)
        XCTAssertEqual(UIImage(data: data)?.cgImage?.width, 32)
        files.insert(data)
      }
    }
    XCTAssertEqual(files.count, 12)
    let sheet = VStack(spacing: 24) {
      HStack {
        Wordmark()
        Spacer()
        Text("ACHIEVEMENTS").tracking(3).font(.caption.monospaced().bold()).foregroundStyle(
          Color.ice)
      }
      ForEach([true, false], id: \.self) { unlocked in
        Text(unlocked ? "UNLOCKED" : "LOCKED").tracking(2).font(.caption.bold()).foregroundStyle(
          Color.fog)
        HStack(spacing: 12) {
          ForEach(Achievement.allCases) { item in
            VStack(spacing: 10) {
              Relic(item: item, unlocked: unlocked).frame(width: 96, height: 96)
              Text(item.title).font(.subheadline.bold())
            }.frame(width: 132)
          }
        }
      }
    }.padding(30).background(Color.night).foregroundStyle(.white)
    let renderer = ImageRenderer(content: sheet)
    renderer.scale = 2
    let shot = XCTAttachment(image: try XCTUnwrap(renderer.uiImage))
    shot.name = "Collectibles"
    shot.lifetime = .keepAlways
    add(shot)
  }
}
