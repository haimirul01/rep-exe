const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const vm = require('node:vm')

const script = new vm.Script('(async () => {\n' +
  fs.readFileSync(require.resolve('../dist/REP.EXE.js'), 'utf8') + '\n})()')

function device() {
  const files = new Map()
  const fm = {
    libraryDirectory: () => 'lib', joinPath: (a,b) => a + '/' + b,
    fileExists: path => files.has(path), readString: path => files.get(path),
    writeString: (path, data) => files.set(path, data)
  }

  return async function run(widget, ...choices) {
    const labels = [], alerts = [], images = []
    let rendered, completed = false
    class Stack {
      addStack() { return new Stack() }
      addSpacer() {}
      layoutVertically() {}
      layoutHorizontally() {}
      centerAlignContent() {}
      setPadding() {}
      addText(text) { labels.push(text); return {} }
      addImage(image) { images.push(image); return {} }
      presentMedium() { rendered = this }
    }
    class Alert {
      addAction() {}
      addDestructiveAction() {}
      addCancelAction() {}
      presentSheet() { alerts.push(this); return choices.shift() }
      presentAlert() { alerts.push(this); return 0 }
    }
    class DrawContext {
      setFillColor() {}
      fillRect() {}
      getImage() { return this.size }
    }
    await script.runInNewContext({
      config: { runsInWidget: widget }, FileManager: { local: () => fm },
      Script: { setWidget(w) { rendered = w }, complete() { completed = true } },
      URLScheme: { forRunningScript: () => 'scriptable:///run/test' },
      ListWidget: Stack, Alert, DrawContext, Color: class {}, Rect: class {},
      Size: class { constructor(w,h) { this.width = w; this.height = h } },
      Font: { boldMonospacedSystemFont() {}, semiboldSystemFont() {} }
    })
    assert.ok(completed)
    assert.equal(choices.length, 0)
    return { labels, alerts, rendered, images }
  }
}

test('built widget opens app, persists a log and reverses the weekly award', async () => {
  const run = device()
  const empty = await run(true)
  assert.equal(empty.rendered.url, 'scriptable:///run/test')
  assert.ok(empty.labels.includes('0/4'))
  assert.equal(empty.images.length, 4)
  assert.equal(empty.alerts.length, 0)
  await run(false, 1, 0)
  const log = await run(false, 0)
  assert.match(log.alerts[1].message, /\+300 XP/)
  assert.match(log.alerts[1].message, /Unlocked · On target/)
  const saved = await run(true)
  assert.ok(saved.labels.includes('1/1'))
  assert.ok(saved.labels.includes('1w'))
  assert.ok(saved.labels.includes('300 / 500 XP'))
  await run(false, -1)
  await run(false, 1, -1)
  assert.match((await run(false, 2)).alerts[1].message, /✓ First rep/)
  assert.ok((await run(false, 3)).rendered)
  assert.match((await run(false, 0)).alerts[1].message, /-300 XP/)
  assert.ok((await run(true)).labels.includes('0/1'))
  assert.match((await run(false, 2)).alerts[1].message, /○ First rep/)
})
