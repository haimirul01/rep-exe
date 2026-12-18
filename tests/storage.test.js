const test = require('node:test')
const assert = require('node:assert/strict')
const { storage } = require('../src/storage')
const { change } = require('../src/progression')

test('reopen, stale save, damaged newest file and total corruption', () => {
  const files = new Map()
  const fm = {
    libraryDirectory: () => 'lib', joinPath: (a,b) => a + '/' + b,
    fileExists: p => files.has(p), readString: p => files.get(p),
    writeString: (p,data) => files.set(p,data)
  }
  const db = storage(fm)
  const first = change(db.load(), '2026-12-18', 'log')
  db.save(first)
  assert.deepEqual(storage(fm).load(), first)
  assert.throws(() => db.save(first))
  db.save(change(first, '2026-12-19', 'log'))
  files.set('lib/rep-exe-0.json', '{')
  assert.deepEqual(db.load(), first)
  files.set('lib/rep-exe-1.json', '{}')
  assert.throws(db.load)
})
