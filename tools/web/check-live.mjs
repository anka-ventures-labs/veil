// Check a running local bundle one piece at a time. No browser save is touched.
import assert from 'node:assert/strict'

const origin = 'http://127.0.0.1:8766/'
async function check(url, mime) {
  const r = await fetch(url, { headers: { 'Accept-Encoding': 'br' } })
  assert.equal(r.status, 200, url)
  assert.equal(r.headers.get('content-encoding'), 'br', url)
  assert.ok(r.headers.get('content-type').startsWith(mime), url)
  if (url !== origin) assert.ok(r.headers.get('cache-control').includes('immutable'), url)
  return r
}
const html = await (await check(origin, 'text/html')).text()
assert.ok(html.includes('<title>Veil of the Mandate</title>'))
assert.ok(!html.includes('$GODOT_'))
const base = origin + html.match(/<base href="(v-[a-f0-9]{12}\/)"/)[1]
const config = JSON.parse(html.match(/^const config = (.*)$/m)[1])
assert.equal(config.executable, 'index')
for (const name of ['index.js', 'renderer.js', 'courier.js', 'steady.js', 'index.audio.worklet.js', 'index.audio.position.worklet.js']) {
  const text = await (await check(base + name, 'text/javascript')).text()
  new Function(text) // Parse only.
}
const wasm = await (await check(base + 'index.wasm', 'application/wasm')).arrayBuffer()
assert.equal(wasm.byteLength, config.fileSizes['index.wasm'])
assert.ok(WebAssembly.validate(wasm))
const manifest = await (await check(base + 'pieces.js', 'text/javascript')).text()
const pieces = JSON.parse(manifest.match(/^window\.veilPieces = (.*);/)[1])
let size = 0
for (const [i, [name, count]] of pieces.entries()) {
  assert.equal(name, `index.pck.${String(i).padStart(2, '0')}`)
  assert.equal(count, Math.min(16 * 1024 * 1024, config.fileSizes['index.pck'] - size))
  const bytes = Buffer.from(await (await check(base + name, 'application/octet-stream')).arrayBuffer())
  assert.equal(bytes.length, count, name)
  if (i === 0) assert.equal(bytes.toString('ascii', 0, 4), 'GDPC')
  size += count
}
assert.equal(size, config.fileSizes['index.pck'])
console.log(`${base} HTTP, Brotli, JS, WASM (${wasm.byteLength} bytes), ${pieces.length} pieces (${size} bytes) passed`)
