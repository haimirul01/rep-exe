// Regenerate from the unchanged Scriptable implementation.
const {initial,change,progress} = require('../../../src/progression')
const {shift} = require('../../../src/calendar')
const cases = []
let state = initial()
function step(day, action, value) {
  const before = state
  if(action) state = change(state,day,action,value)
  const p = progress(state,day)
  cases.push({before,day,action,value,after:state,...p,rank:p.rank.title,badges:p.badges.map(b=>b.unlocked)})
}
step('2024-02-29')
step('2024-12-30','target',2)
step('2024-12-30','log')
step('2024-12-30','log')
step('2025-01-05','log')
step('2025-01-05','target',7)
step('2025-01-06')
step('2025-01-06','log')
step('2025-01-06','target',1)
step('2025-01-06','undo')
step('2025-01-13')
state=initial()
for(let week=0;week<25;week++){
  const monday=shift('2025-01-06',week*7)
  for(let i=0;i<3;i++)state=change(state,shift(monday,i),'log')
  step(shift(monday,6),'log')
}
step('2025-06-29','undo')
require('node:fs').writeFileSync(__dirname+'/../REPTests/parity.json',JSON.stringify(cases)+'\n')
