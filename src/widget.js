const t = require('./theme')
const art = require('./art')

function stack(parent, vertical = false) {
  const s = parent.addStack()
  if (vertical) s.layoutVertically()
  else {
    s.layoutHorizontally()
    s.centerAlignContent()
  }
  return s
}

function label(parent, value, size, color = t.text, mono = false) {
  const text = parent.addText(String(value))
  text.font = mono ? Font.boldMonospacedSystemFont(size) : Font.semiboldSystemFont(size)
  text.textColor = new Color(color)
  text.lineLimit = 1
  text.minimumScaleFactor = 0.75
}

function picture(parent, image, w, h) {
  parent.addImage(image).imageSize = new Size(w, h)
}

function widget(p, error) {
  const w = new ListWidget()
  w.backgroundColor = new Color(t.background)
  w.setPadding(10, 15, 10, 15)
  w.url = URLScheme.forRunningScript()
  const midnight = new Date()
  midnight.setHours(24, 0, 1, 0)
  w.refreshAfterDate = new Date(Math.min(midnight.getTime(), Date.now() + 15 * 60 * 1000))

  const header = stack(w)
  label(header, 'REP', 14, t.text, true)
  label(header, '.EXE', 14, t.sage, true)
  if (error) {
    w.addSpacer(10)
    w.addText(error).textColor = new Color(t.text)
    return w
  }
  header.addSpacer()
  const action = stack(header)
  action.backgroundColor = new Color(p.logged ? t.track : t.sage)
  action.cornerRadius = 10
  action.setPadding(3, 9, 3, 9)
  label(action, p.logged ? '✓  Logged today' : p.total ? '+  Log today' : '+  First workout',
    11, p.logged ? t.sage : t.ink)

  w.addSpacer()
  const body = stack(w)
  const profile = stack(body, true)
  const identity = stack(profile)
  picture(identity, art.emblem(p.rank.tier), 28, 28)
  identity.addSpacer(9)
  const rank = stack(identity, true)
  label(rank, 'LV ' + String(p.level).padStart(2, '0'), 10, t.sage, true)
  label(rank, p.rank.title, 16)
  profile.addSpacer(7)
  picture(profile, art.bar(p.intoLevel), 128, 6)
  profile.addSpacer(4)
  label(profile, p.intoLevel + ' / 500 XP', 10, t.muted, true)
  body.addSpacer()
  picture(body, art.calendar(p.heatmap), 106, 61)

  w.addSpacer()
  const footer = stack(w)
  function metric(value, caption, highlight) {
    const col = stack(footer, true)
    label(col, value, 14, highlight ? t.sage : t.text, true)
    label(col, caption, 10, t.muted)
    footer.addSpacer()
  }
  metric(p.count + '/' + p.target, 'This week', p.complete)
  metric(p.streak + 'w', 'Streak')
  metric(p.total, 'Workouts')
  const awards = stack(footer, true)
  awards.addSpacer(5)
  picture(awards, art.trophies(p.badges), 67, 7)
  awards.addSpacer(5)
  label(awards, 'Badges', 10, t.muted)
  return w
}

module.exports = { widget }
