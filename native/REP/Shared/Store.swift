import Darwin
import Foundation

struct Store {
  static let group = "group.com.haimirulhakim.REP"
  let folder: URL?
  init(
    folder: URL? = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
  ) {
    self.folder = folder
  }

  func read() throws -> History { try transaction { _ in } }

  // Claim exactly once across app scenes. Presentation metadata does not invalidate
  // a widget action that still references the same workout revision.
  func claimEvolution(revision: Int, day: String) throws -> Flame? {
    var result: Flame?
    _ = try transaction { state in
      guard revision == state.revision, day == Day.key() else { throw TrackerError.stale }
      guard var event = state.evolution, event.pending != nil else { return }
      result = event.eligible(Stats(state, day))
      if let result { event.presented = result.rawValue }
      event.clear()
      state.evolution = event
    }
    return result
  }

  func claimAchievements(revision: Int, day: String) throws -> [Achievement] {
    var batch: [Achievement] = []
    _ = try transaction { state in
      guard state.revision == revision, day == Day.key() else { throw TrackerError.stale }
      guard state.evolution?.pending == nil, var record = state.achievements,
        !record.pending.isEmpty
      else { return }
      let stats = Stats(state, day)
      batch = Achievement.allCases.filter {
        record.pending.contains($0) && !record.seen.contains($0) && $0.earned(stats)
      }
      record.seen += batch
      record.pending = []
      state.achievements = record
    }
    return batch
  }

  @discardableResult
  func commit(_ edit: History.Edit, day: String, revision: Int) throws -> History {
    try transaction { state in
      guard day == Day.key(), revision == state.revision else { throw TrackerError.stale }
      let previous = state
      try state.apply(edit, today: day)
      if state.revision != revision {
        state.trackMilestones(from: previous, edit: edit, day: day)
      }
    }
  }

  // Use a stable lock file because atomic replacement changes the history inode.
  private func transaction(_ update: (inout History) throws -> Void) throws -> History {
    guard let folder else { throw TrackerError.unavailable }
    let fd = open(folder.appendingPathComponent("rep.lock").path, O_CREAT | O_RDWR, 0o600)
    guard fd >= 0 else { throw TrackerError.unavailable }
    defer { close(fd) }
    guard flock(fd, LOCK_EX) == 0 else { throw TrackerError.unavailable }
    defer { flock(fd, LOCK_UN) }
    let url = folder.appendingPathComponent("history.json")
    var state: History
    do {
      state = try JSONDecoder().decode(History.self, from: Data(contentsOf: url)).checked()
    } catch CocoaError.fileReadNoSuchFile {
      state = History()
    }
    let original = state
    try update(&state)
    guard state != original else { return state }
    try JSONEncoder().encode(state.checked()).write(
      to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    return state
  }
}
