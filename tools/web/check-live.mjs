// Check a running local bundle one piece at a time. No browser save is touched.
import assert from 'node:assert/strict'
import { readdirSync } from 'node:fs'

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
assert.ok(html.includes('<title>Veil of the Mandate V25 Freeflow</title>'))
assert.ok(!html.includes('$GODOT_'))
const base = origin + html.match(/<base href="(v-[a-f0-9]{12}\/)"/)[1]
const config = JSON.parse(html.match(/^const config = (.*)$/m)[1])
assert.equal(config.executable, 'index')
for (const name of ['index.js', 'renderer.js', 'occlusion.js', 'courier.js', 'steady.js', 'index.audio.worklet.js', 'index.audio.position.worklet.js']) {
  const text = await (await check(base + name, 'text/javascript')).text()
  new Function(text) // Parse only.
}
const wasm = await (await check(base + 'index.wasm', 'application/wasm')).arrayBuffer()
assert.equal(wasm.byteLength, config.fileSizes['index.wasm'])
assert.ok(WebAssembly.validate(wasm))
const manifest = await (await check(base + 'pieces.js', 'text/javascript')).text()
const pieces = JSON.parse(manifest.match(/^window\.veilPieces = (.*);/)[1])
let size = 0
let directoryOffset
const directory = []
for (const [i, [name, count]] of pieces.entries()) {
  assert.equal(name, `index.pck.${String(i).padStart(2, '0')}`)
  assert.equal(count, Math.min(16 * 1024 * 1024, config.fileSizes['index.pck'] - size))
  const bytes = Buffer.from(await (await check(base + name, 'application/octet-stream')).arrayBuffer())
  assert.equal(bytes.length, count, name)
  if (i === 0) {
    assert.equal(bytes.toString('ascii', 0, 4), 'GDPC')
    assert.equal(bytes.readUInt32LE(4), 4, 'Check the PCK directory layout after upgrading Godot')
    directoryOffset = Number(bytes.readBigUInt64LE(32))
    assert.ok(directoryOffset > 0 && directoryOffset < config.fileSizes['index.pck'])
  }
  if (size + count > directoryOffset) directory.push(bytes.subarray(Math.max(0, directoryOffset - size)))
  size += count
}
assert.equal(size, config.fileSizes['index.pck'])
// Godot 4.7.2 writes the directory at the end. Check that the published
// version includes the private cast, practice code, story and raw sound data.
const index = Buffer.concat(directory)
const files = new Set()
let offset = 4
for (let i = 0; i < index.readUInt32LE(0); i++) {
  const length = index.readUInt32LE(offset)
  offset += 4
  files.add(index.toString('utf8', offset, offset + length).replace(/\0+$/, ''))
  offset += length + 36 // payload offset, size, digest, flags
}
const cast = readdirSync(new URL('../../people/v25/', import.meta.url)).filter(f => /\.(res|txt)$/.test(f))
assert.ok(cast.includes('lead_body.res'))
for (const name of [...cast.map(f => `people/v25/${f}`), 'people/v32/lead_groom.res', 'people/v32/lead_run.res',
  'ui/practice.gdc', 'game/people/practice_ring.gdc',
  'game/story/missions.json', 'sound/guns/sounds.bin', 'sound/guns/sounds.json']) {
  assert.ok(files.has(name) || files.has(name + '.remap'), `Missing ${name}`)
}
console.log(`${base} HTTP, Brotli, JS, WASM (${wasm.byteLength} bytes), ${pieces.length} pieces (${size} bytes) passed`)
