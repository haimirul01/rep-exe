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

  func read() throws -> History { try transaction(nil) }

  @discardableResult
  func commit(_ edit: History.Edit, day: String, revision: Int) throws -> History {
    try transaction((edit, day, revision))
  }

  // Use a stable lock file because atomic replacement changes the history inode.
  private func transaction(_ request: (History.Edit, String, Int)?) throws -> History {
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
    guard let (edit, day, revision) = request else { return state }
    guard day == Day.key(), revision == state.revision else { throw TrackerError.stale }
    try state.apply(edit, today: day)
    try JSONEncoder().encode(state.checked()).write(
      to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    return state
  }
}
