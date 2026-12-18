const ranks = [
  [1, 'Recruit'], [3, 'Scout'], [6, 'Ranger'], [10, 'Knight'],
  [20, 'Vanguard'], [35, 'Guardian'], [50, 'Legend']
]

function rankFor(level) {
  const tier = ranks.filter(([start]) => level >= start).length - 1
  return { tier, title: ranks[tier][1] }
}

function achievements({ total, wins, best, level }) {
  return [
    ['First rep', 'Log one workout', total >= 1],
    ['On target', 'Meet a weekly goal', wins >= 1],
    ['Momentum', 'Meet 4 goals in a row', best >= 4],
    ['Quarter century', 'Log 25 workouts', total >= 25],
    ['Knightfall', 'Reach level 10', level >= 10],
    ['Centurion', 'Log 100 workouts', total >= 100]
  ].map(([title, hint, unlocked]) => ({ title, hint, unlocked }))
}

module.exports = { rankFor, achievements }
