const { monday, shift } = require('./calendar')
const { rankFor, achievements } = require('./achievements')

function initial() {
  return { version: 1, revision: 0, days: [], targets: {} }
}

function validTarget(value) {
  return Number.isInteger(value) && value >= 1 && value <= 7
}

function validDay(day) {
  return typeof day === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(day)
    && Number.isFinite(Date.parse(day)) && shift(day, 0) === day
}

function valid(state) {
  return !!state && state.version === 1 && Number.isSafeInteger(state.revision)
    && state.revision >= 0 && Array.isArray(state.days)
    && state.days.every(validDay) && new Set(state.days).size === state.days.length
    && !!state.targets && typeof state.targets === 'object' && !Array.isArray(state.targets)
    && Object.entries(state.targets).every(([week, goal]) =>
      validDay(week) && monday(week) === week && validTarget(goal))
}

function targetAt(state, week) {
  const key = Object.keys(state.targets).filter(date => date <= week).sort().pop()
  return key ? state.targets[key] : 4
}

function progress(state, today) {
  const week = monday(today)
  const days = new Set(state.days)
  const counts = new Map()
  for (const day of days) {
    const start = monday(day)
    counts.set(start, (counts.get(start) || 0) + 1)
  }
  const won = [...counts.keys()].sort().filter(start => counts.get(start) >= targetAt(state, start))
  let run = 0, best = 0, streak = 0
  won.forEach((start, i) => {
    run = won[i - 1] === shift(start, -7) ? run + 1 : 1
    best = Math.max(best, run)
    if (start === week || start === shift(week, -7)) streak = run
  })
  const total = days.size
  const xp = total * 100 + won.length * 200
  const level = 1 + Math.floor(xp / 500)
  const count = counts.get(week) || 0
  const target = targetAt(state, week)
  const heatmap = Array.from({ length: 12 }, (_, column) =>
    Array.from({ length: 7 }, (_, row) => {
      const day = shift(week, (column - 11) * 7 + row)
      return days.has(day) ? 'logged' : day === today ? 'today' : day > today ? 'future' : 'rest'
    }))
  return {
    total, xp, level, intoLevel: xp % 500, rank: rankFor(level), streak, best,
    count, target, complete: count >= target, logged: days.has(today), heatmap,
    nextTarget: targetAt(state, shift(week, 7)),
    badges: achievements({ total, wins: won.length, best, level })
  }
}

function change(state, today, action, value) {
  if (!validDay(today)) throw new Error('Invalid date')
  const next = { ...state, revision: state.revision + 1 }
  if (action === 'target' && validTarget(value)) {
    const week = monday(today)
    const following = shift(week, 7)
    next.targets = { ...state.targets }
    delete next.targets[following]
    next.targets[progress(state, today).complete ? following : week] = value
  } else if (action === 'log') {
    if (state.days.includes(today)) return state
    next.days = [...state.days, today]
  } else if (action === 'undo') {
    if (!state.days.includes(today)) return state
    next.days = state.days.filter(day => day !== today)
  } else {
    throw new Error('Invalid action or goal')
  }
  return next
}

module.exports = { initial, valid, progress, change }
