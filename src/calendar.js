function localDay(date = new Date()) {
  return [date.getFullYear(), date.getMonth() + 1, date.getDate()]
    .map(n => String(n).padStart(2, '0')).join('-')
}

function shift(day, offset) {
  const date = new Date(day + 'T00:00:00Z')
  date.setUTCDate(date.getUTCDate() + offset)
  return date.toISOString().slice(0, 10)
}

function monday(day) {
  const weekday = new Date(day + 'T00:00:00Z').getUTCDay()
  return shift(day, -((weekday + 6) % 7))
}

module.exports = { localDay, shift, monday }
