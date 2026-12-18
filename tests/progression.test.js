const test = require('node:test')
const assert = require('node:assert/strict')
const { monday, localDay, shift } = require('../src/calendar')
const { initial, progress, change, valid } = require('../src/progression')

const start = '2024-12-30'
const day = n => shift(start, n)
const log = (s, ...dates) => dates.reduce((state, n) => change(state, day(n), 'log'), s)
const at = (s, n) => progress(s, day(n))

test('local midnight, leap day and year boundary', () => {
  assert.equal(localDay(new Date(2024, 1, 29, 0, 1)), '2024-02-29')
  assert.equal(shift('2024-03-01', -1), '2024-02-29')
  assert.equal(monday('2025-01-05'), start)
  assert.equal(monday('2025-01-06'), '2025-01-06')
})

test('empty, duplicate, goal, extra day and level boundaries', () => {
  const empty = at(initial(), 0)
  assert.equal(empty.target, 4)
  assert.equal(empty.level, 1)
  assert.equal(empty.xp, 0)
  assert.ok(empty.badges.every(b => !b.unlocked))
  const first = log(initial(), 0)
  assert.equal(log(first, 0), first)
  assert.equal(at(first, 0).xp, 100)
  const week = log(first, 1, 2, 3)
  assert.equal(at(week, 3).xp, 600)
  assert.equal(at(week, 3).level, 2)
  assert.equal(at(log(week, 4), 4).xp, 700)
  const exact = at(log(week, 7, 8, 9, 14), 14)
  assert.equal(exact.intoLevel, 0)
  assert.equal(exact.rank.title, 'Scout')
})

test('open week preserves streak, missed week retains best, undo reverses awards', () => {
  let s = change(initial(), start, 'target', 1)
  s = log(s, 0, 7, 14, 21)
  assert.equal(at(s, 34).streak, 4)
  assert.equal(at(s, 35).streak, 0)
  assert.equal(at(s, 35).best, 4)
  assert.ok(at(s, 35).badges[2].unlocked)
  const undone = change(s, day(21), 'undo')
  assert.equal(at(undone, 21).streak, 3)
  assert.equal(at(undone, 21).xp, 900)
  assert.equal(at(undone, 21).badges[2].unlocked, false)
  assert.equal(at(undone, 21).level, 2)
  assert.equal(change(undone, day(21), 'undo'), undone)
})

test('target changes protect earned and historical goals', () => {
  let s = log(initial(), 0, 1, 2, 3, 7, 8)
  s = change(s, day(8), 'target', 2)
  assert.equal(at(s, 8).xp, 1000)
  s = change(s, day(8), 'target', 7)
  assert.equal(at(s, 8).target, 2)
  assert.equal(at(s, 8).nextTarget, 7)
  assert.equal(at(s, 14).target, 7)
  assert.equal(at(s, 14).streak, 2)
  assert.equal(at(s, 14).xp, 1000)
  assert.throws(() => change(s, day(14), 'target', 8))
})

test('heatmap is Monday first and clips only display history', () => {
  const p = at(log(initial(), -78, -77, 1), 2)
  assert.equal(p.total, 3)
  assert.equal(p.heatmap.length, 12)
  assert.equal(p.heatmap[0][0], 'logged')
  assert.deepEqual(p.heatmap[11], ['rest','logged','today','future','future','future','future'])
})

test('reject impossible dates, duplicates and invalid target history', () => {
  assert.ok(valid(initial()))
  assert.ok(!valid({ ...initial(), days: ['2025-02-29'] }))
  assert.ok(!valid({ ...initial(), days: [start, start] }))
  assert.ok(!valid({ ...initial(), targets: { [day(1)]: 3 } }))
})

test('a hundred workouts unlock every badge and undo removes only the last milestone', () => {
  const s = log(initial(), ...Array.from({ length: 100 }, (_, i) => i))
  const p = at(s, 99)
  assert.ok(p.badges.every(b => b.unlocked))
  assert.equal(p.xp, 12800)
  assert.equal(p.streak, 14)
  const previous = at(change(s, day(99), 'undo'), 99)
  assert.equal(previous.total, 99)
  assert.equal(previous.badges.filter(b => b.unlocked).length, 5)
  assert.equal(previous.xp, 12700)
})

test('local calendar keys survive daylight saving transitions', () => {
  for (const month of [2, 10]) {
    const date = new Date(2025, month, month === 2 ? 9 : 2, 0, 30)
    const key = localDay(date)
    date.setDate(date.getDate() + 1)
    assert.equal(localDay(date), shift(key, 1))
    assert.equal(monday(localDay(date)), shift(key, 1))
  }
})
