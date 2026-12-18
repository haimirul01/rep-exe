const { localDay } = require('./calendar')
const { progress, change } = require('./progression')
const { storage } = require('./storage')
const { widget } = require('./widget')

async function dialog(title, message, options = [], destructive = false) {
  const alert = new Alert()
  alert.title = title
  alert.message = message
  options.forEach((option, i) => {
    if (destructive && i === 0) alert.addDestructiveAction(option)
    else alert.addAction(option)
  })
  if (!options.length) {
    alert.addAction('Done')
    return alert.presentAlert()
  }
  alert.addCancelAction('Cancel')
  return alert.presentSheet()
}

async function menu(db, state, today, p) {
  const summary = [
    p.total ? p.total + ' workouts · ' + p.xp + ' lifetime XP' : 'Log your first workout to earn 100 XP.',
    p.count + '/' + p.target + ' this week · ' + p.streak + ' week streak',
    p.complete ? 'Weekly bonus earned · +200 XP' : 'Meet your goal for +200 XP.',
    p.nextTarget !== p.target ? 'Next week’s goal is ' + p.nextTarget : ''
  ].filter(Boolean).join('\n')
  const choice = await dialog('Level ' + p.level + ' · ' + p.rank.title, summary,
    [p.logged ? 'Undo today’s workout' : 'Log workout · +100 XP', 'Weekly goal', 'Achievements', 'Preview widget'], p.logged)
  if (choice < 0) return
  if (choice === 3) return widget(p).presentMedium()
  if (choice === 2) {
    return dialog('Achievements', p.badges.map(b =>
      (b.unlocked ? '✓ ' : '○ ') + b.title + ' · ' + b.hint).join('\n\n'))
  }

  let action = p.logged ? 'undo' : 'log'
  let value
  if (choice === 1) {
    const when = p.complete ? 'next Monday' : 'this week'
    const selection = await dialog('Weekly goal', 'Choose workout days per week starting ' + when + '.',
      Array.from({ length: 7 }, (_, i) => (i + 1) + (i ? ' days' : ' day')))
    if (selection < 0) return
    action = 'target'
    value = selection + 1
  }
  if (today !== localDay()) throw new Error('The day changed. Open REP.EXE again.')
  const next = change(state, today, action, value)
  db.save(next)
  const result = progress(next, today)
  const delta = result.xp - p.xp
  const title = action === 'target' ? 'Goal saved' : result.logged ? 'Workout logged' : 'Workout removed'
  const messages = [
    action === 'target' ? value + ' days per week from ' + (p.complete ? 'next Monday' : 'this week') : '',
    delta ? (delta > 0 ? '+' : '') + delta + ' XP' : '',
    !p.complete && result.complete ? 'Weekly goal met · includes 200 bonus XP' : '',
    'Level ' + result.level + ' · ' + result.rank.title,
    ...result.badges.filter((b, i) => b.unlocked && !p.badges[i].unlocked).map(b => 'Unlocked · ' + b.title)
  ]
  await dialog(title, messages.filter(Boolean).join('\n'))
}

async function main() {
  try {
    const db = storage(FileManager.local())
    const state = db.load()
    const today = localDay()
    const p = progress(state, today)
    if (config.runsInWidget) Script.setWidget(widget(p))
    else await menu(db, state, today, p)
  } catch (error) {
    if (config.runsInWidget) Script.setWidget(widget(null, 'Open REP.EXE to check your progress data.'))
    else await dialog('REP.EXE', String(error))
  }
}

module.exports = { main }
