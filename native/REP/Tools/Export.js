// Paste in a separate Scriptable script. Select a destination in Files.
const fm = FileManager.local()
const snapshots = []
for (const slot of [0, 1]) {
  const path = fm.joinPath(fm.libraryDirectory(), 'rep-exe-' + slot + '.json')
  if (!fm.fileExists(path)) continue
  try {
    const history = JSON.parse(fm.readString(path))
    if (history.version === 1 && Number.isSafeInteger(history.revision) &&
        Array.isArray(history.days) && history.targets) snapshots.push(history)
  } catch {}
}
if (!snapshots.length) throw new Error('No readable REP.EXE history found.')
const latest = snapshots.sort((a, b) => b.revision - a.revision)[0]
await DocumentPicker.exportString(JSON.stringify(latest), 'REP-history.json')
Script.complete()
