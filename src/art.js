const t = require('./theme')

// Seven-pixel crests and badge silhouettes, one bit per column.
const crests = [
  [127,65,73,73,34,20,8], [8,28,62,107,8,28,8],
  [8,28,54,99,28,54,99], [28,62,127,85,85,54,20],
  [8,73,107,127,62,34,62], [8,93,127,62,28,20,8],
  [42,8,93,127,62,28,8]
]
const badges = [
  [8,12,14,127,56,24,8], [62,65,93,85,93,65,62],
  [8,12,46,63,119,54,28], [8,28,54,99,54,28,8],
  [3,7,14,92,56,36,66], [62,107,107,62,8,8,62]
]

function canvas(width, height, draw) {
  const context = new DrawContext()
  context.size = new Size(width, height)
  context.opaque = false
  context.respectScreenScale = true
  draw((x, y, w, h, color) => {
    context.setFillColor(new Color(color))
    context.fillRect(new Rect(x, y, w, h))
  })
  return context.getImage()
}

function glyph(box, rows, x, scale, color) {
  rows.forEach((bits, y) => {
    for (let i = 0; i < 7; i++) {
      if (bits & (64 >> i)) box(x + i * scale, y * scale, scale, scale, color)
    }
  })
}

function emblem(tier) {
  return canvas(28, 28, box => glyph(box, crests[tier], 0, 4, t.sage))
}

function trophies(items) {
  return canvas(67, 7, box => items.forEach((item, i) =>
    glyph(box, badges[i], i * 12, 1, item.unlocked ? t.sage : t.forest)))
}

function bar(xp) {
  return canvas(128, 6, box => {
    for (let i = 0; i < 10; i++) box(i * 13, 0, 11, 6, i * 50 < xp ? t.sage : t.track)
  })
}

function calendar(columns) {
  return canvas(106, 61, box => columns.forEach((week, x) => week.forEach((day, y) => {
    const color = { rest: t.track, future: t.future, today: t.sage, logged: t.sage }[day]
    box(x * 9, y * 9, 7, 7, color)
    if (day === 'today') box(x * 9 + 1, y * 9 + 1, 5, 5, t.background)
  })))
}

module.exports = { emblem, trophies, bar, calendar }
