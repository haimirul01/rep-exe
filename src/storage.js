const { initial, valid } = require('./progression')

function storage(fm) {
  const paths = [0, 1].map(i => fm.joinPath(fm.libraryDirectory(), 'rep-exe-' + i + '.json'))

  function read(path) {
    const raw = fm.readString(path)
    if (typeof raw !== 'string') throw new Error('Cannot read REP.EXE data')
    try {
      const state = JSON.parse(raw)
      return valid(state) ? state : null
    } catch {
      return null
    }
  }

  function load() {
    const files = paths.filter(path => fm.fileExists(path))
    if (!files.length) return initial()
    const states = files.map(read).filter(Boolean)
    if (!states.length) throw new Error('No valid REP.EXE snapshot. Preserve the files for recovery.')
    return states.sort((a, b) => b.revision - a.revision)[0]
  }

  function save(state) {
    if (!valid(state) || state.revision !== load().revision + 1) {
      throw new Error('Progress changed. Reopen REP.EXE to try again.')
    }
    const path = paths[state.revision % 2]
    const json = JSON.stringify(state)
    fm.writeString(path, json)
    if (JSON.stringify(read(path)) !== json) throw new Error('Could not verify saved progress.')
  }

  return { load, save }
}

module.exports = { storage }
