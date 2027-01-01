// What a phone gets in place of whole packs in memory: lighter textures and a
// shelf on the disk. Run by test.mjs.
import assert from 'node:assert/strict'
import { createHash } from 'node:crypto'
import { readFileSync } from 'node:fs'
import { runInNewContext } from 'node:vm'
import { cap, lighten, md5 } from './lighten.mjs'

// A texture of 1024 with its steps, each filled with its own number.
const area = n => Math.ceil(n / 4) ** 2 * 16
function image(n, format = 35) {
  const head = Buffer.alloc(16), steps = []
  for (let w = n, i = 1; ; w >>= 1, i++) { steps.push(Buffer.alloc(area(w), i)); if (w === 1) break }
  head.writeUInt16LE(n, 4); head.writeUInt16LE(n, 6); head.writeUInt32LE(steps.length - 1, 8); head.writeUInt32LE(format, 12)
  return Buffer.concat([head, ...steps])
}
const own = magic => { const b = Buffer.alloc(36); b.write(magic); return b }
const cutDown = async (name, file) => {
  const read = async (at, n) => file.subarray(at, at + n), less = await lighten(name, file.length, read)
  if (!less) return null
  const out = Buffer.concat(await Promise.all(less.parts.map(p => p.bytes ?? read(p.start, p.size))))
  assert.equal(out.length, less.size)
  assert.deepEqual(await md5(less.parts, read), createHash('md5').update(out).digest())
  return out
}
// The half-size file is what an import at that size would have given, but for
// the numbers the steps are filled with.
const small = await cutDown('a/wall.webp-1.astc.ctex', Buffer.concat([own('GST2'), image(1024)]))
assert.equal(small.length, 36 + image(512).length)
assert.deepEqual(small.subarray(36, 52), image(512).subarray(0, 16))
assert.equal(small[52], 2)
const layers = await cutDown('a/walls.webp-1.astc.ctexarray', Buffer.concat([own('GSTL'), image(1024), image(1024)]))
assert.equal(layers.length, 36 + 2 * image(512).length)
assert.equal(layers[36 + image(512).length + 16], 2)
// Small ones, pictures of the menus, other formats and broken files stay as they are.
assert.equal(await cutDown('a/wall.ctex', Buffer.concat([own('GST2'), image(512)])), null)
assert.equal(await cutDown('a/wall.ctex', Buffer.concat([own('GST2'), image(1024, 5)])), null)
assert.equal(await cutDown('a/wall.ctex', Buffer.concat([own('GST2'), image(1024)]).subarray(0, 9000)), null)
assert.equal(await cutDown('a/wall.res', Buffer.concat([own('GST2'), image(1024)])), null)
assert.equal(cap('x/chassis_rifle_base_colour.webp', 2048), 1024)
assert.equal(cap('x/sprigs_albedo.webp', 4096), 1024)
assert.equal(cap('x/daybed_albedo.webp', 2048), 512)

// The shelf: nothing on a desktop. On a phone every read is right wherever it
// starts, memory stays within its room, and a piece that is gone is an error.
const source = readFileSync(new URL('shelf.js', import.meta.url), 'utf8')
const desk = {}; desk.window = desk
runInNewContext(source, desk)
assert.equal(desk.veilShelf, undefined)
const MB = 1024 * 1024, whole = Buffer.alloc(50 * MB + 777)
for (let i = 0; i < whole.length; i += 97) whole[i] = (i * 31) >> 3
const parts = []
for (let at = 0; at < whole.length; at += MB) parts.push([`index.pck.${parts.length}`, Math.min(MB, whole.length - at)])
let asked = 0, gone = false, flaky = 1, fetched = []
class XMLHttpRequest {
  open(method, url, wait) { assert.equal(wait, false); this.at = Number(url.split('.').at(-1)) * MB }
  overrideMimeType(type) { assert.match(type, /x-user-defined/) }
  setRequestHeader() {}
  send() {
    asked++
    if (gone || flaky-- > 0) throw Error('offline')
    this.status = 200
    // As the browser does: bytes above 127 become U+F780 to U+F7FF.
    const b = Uint16Array.from(whole.subarray(this.at, this.at + MB), v => v < 128 ? v : 0xf700 + v)
    this.responseText = Buffer.from(b.buffer).toString('utf16le')
  }
}
const errors = []
const phone = { veilMobile: true, veilSteady: {}, XMLHttpRequest, performance, console: { error: m => errors.push(m) }, setTimeout: f => setTimeout(f, 0),
  async veilCourier(name, size, retry) { fetched.push(name); if (name.endsWith('.3') && !retry) throw Error('cut'); return new Uint8Array(size) } }
phone.window = phone
runInNewContext(source, phone)
const seen = []
await phone.veilShelf.fill(parts, f => seen.push(f))
assert.equal(seen.at(-1), 1)
assert.equal(fetched.length, parts.length + 1)
assert.equal(phone.veilSteady.waiting, false)
const files = {}, FS = { ErrnoError: class extends Error {}, writeFile(p) { files[p] = { stream_ops: { llseek: 1 } } }, lookupPath: p => ({ node: files[p] }) }
phone.veilShelf.book(parts).veilMount(FS, 'index.pck')
const { usedBytes, stream_ops: ops } = files['index.pck']
assert.equal(usedBytes, whole.length)
assert.equal(ops.llseek, 1)
const heap = new Uint8Array(3 * MB)
for (const [at, n] of [[0, 112], [MB - 5, 10], [7 * MB + 3, 2 * MB + 9], [whole.length - 40, 400], [whole.length, 5]]) {
  const want = whole.subarray(at, at + n)
  assert.equal(ops.read(null, heap, 64, n, at), want.length)
  assert.ok(want.equals(heap.subarray(64, 64 + want.length)), `read ${n} at ${at}`)
}
for (let i = 0; i < parts.length; i++) ops.read(null, heap, 0, 16, i * MB)
assert.ok(phone.veilShelf.held <= phone.veilShelf.room)
const before = asked
ops.read(null, heap, 0, 16, whole.length - 20)
assert.equal(asked, before, 'an open piece is not read again')
gone = true
assert.throws(() => ops.read(null, heap, 0, 16, 0), FS.ErrnoError)
assert.match(errors[0], /unavailable/)

// What the start needs is at hand without asking the disk, once, and the rest is not kept.
asked = 0
gone = false
phone.veilCourier = async (name, size) => { const at = Number(name.split('.').at(-1)) * MB; return new Uint8Array(whole.subarray(at, at + size)) }
const two = parts.slice(0, 2).map(([name, size]) => ['x' + name, size])
await phone.veilShelf.fill(two, () => {}, two)
phone.veilShelf.book(two).veilMount(FS, 'two.pck')
const quick = Buffer.alloc(MB)
assert.equal(files['two.pck'].stream_ops.read({}, quick, 0, MB, 500), MB)
assert.ok(quick.equals(whole.subarray(500, 500 + MB)))
assert.equal(asked, 0)
assert.ok(phone.veilShelf.held <= phone.veilShelf.room)
phone.veilShelf.clear()

// Evicting a mounted volume frees its pieces from the LRU cache immediately,
// and pinned PCK directories survive eviction of older unpinned pieces.
const unlinked = []
FS.unlink = p => { unlinked.push(p); delete files[p] }
const ling = parts.slice(0, 4).map(([name, size]) => ['ling.' + name, size])
await phone.veilShelf.fill(ling, () => {}, ling)
phone.veilShelf.book(ling).veilMount(FS, '/tmp/veil-lingzhou.pck')
const tmp = Buffer.alloc(64)
files['/tmp/veil-lingzhou.pck'].stream_ops.read({}, tmp, 0, 16, 0)
files['/tmp/veil-lingzhou.pck'].stream_ops.read({}, tmp, 0, 16, MB)
const heldBefore = phone.veilShelf.held
FS.unlink('/tmp/veil-lingzhou.pck')
assert.equal(unlinked[0], '/tmp/veil-lingzhou.pck')
assert.equal(phone.veilShelf.held, heldBefore - 2 * MB)
