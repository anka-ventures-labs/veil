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
const MB = 1024 * 1024
let asked = 0, gone = false, flaky = 1, fetched = [], openedUrls = []
let whole = Buffer.alloc(1)
class XMLHttpRequest {
  open(method, url, wait) { assert.equal(wait, false); openedUrls.push(url); this.at = Number(url.split('?')[0].split('.').at(-1)) * MB }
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
const phone = { veilMobile: true, veilSteady: {}, XMLHttpRequest, AbortController, performance, console: { error: m => errors.push(m), warn() {} }, setTimeout: f => setTimeout(f, 0),
  async veilCourier(name, size, retry) { fetched.push(name); if (name.endsWith('.3') && !retry) throw Error('cut'); return new Uint8Array(size) } }
phone.window = phone
runInNewContext(source, phone)
const totalMB = Math.ceil(phone.veilShelf.room / MB) + 2
whole = Buffer.alloc(totalMB * MB + 777)
for (let i = 0; i < whole.length; i += 97) whole[i] = (i * 31) >> 3
const parts = []
for (let at = 0; at < whole.length; at += MB) parts.push([`index.pck.${parts.length}`, Math.min(MB, whole.length - at)])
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

// The database keeps every piece. The second visit downloads nothing, the game never
// waits for the network, a new version removes what it does not use, and an address
// that died is made again.
{
  const disk = new Map(), blobs = new Map(), request = make => { const r = {}; setTimeout(() => { try { r.result = make(); r.onsuccess() } catch (e) { r.error = e; r.onerror() } }); return r }
  let fails = 0, sent = 0, far = []
  const db = { transaction: () => ({ objectStore: () => ({
    put: (v, k) => request(() => { if (fails-- > 0) throw new Error('Connection lost'); disk.set(k, v) }), get: k => request(() => disk.get(k)),
    delete: k => request(() => disk.delete(k)), getAllKeys: () => request(() => [...disk.keys()]) }) }) }
  const visit = (version, list) => {
    const page = { veilMobile: true, veilSteady: {}, performance, AbortController, Blob, setTimeout: (f, ms) => setTimeout(f, ms ?? 0), navigator: {}, console: { error: m => errors.push(m), warn() {} },
      document: { baseURI: `https://x/${version}/` }, indexedDB: { open: () => request(() => db) }, veilPieces: list, veilVolumes: {},
      URL: Object.assign(function (...a) { return new URL(...a) }, { createObjectURL: b => { const u = 'blob:' + blobs.size; blobs.set(u, b); return u }, revokeObjectURL: u => blobs.delete(u) }),
      async veilCourier(name, size) { sent++; const i = list.findIndex(([n]) => n === name); return new Uint8Array(whole.subarray(i * MB, i * MB + size)) },
      XMLHttpRequest: class { open(_, url) { this.url = url } overrideMimeType() {} setRequestHeader() {}
        send() { const i = list.findIndex(([n]) => n === this.url), b = blobs.get(this.url); if (i >= 0) far.push(i); else if (!b) throw Error('gone')
          const at = i >= 0 ? i : list.findIndex(([n]) => b === disk.get(new URL(n, page.document.baseURI).pathname))
          this.status = 200; this.responseText = Buffer.from(Uint16Array.from(whole.subarray(at * MB, at * MB + MB), v => v < 128 ? v : 0xf700 + v).buffer).toString('utf16le') } } }
    page.window = page; runInNewContext(source, page); return page
  }
  const list = parts.slice(0, 5).map(([, size], i) => ['../p/' + i, size])
  fails = 1 // as when the phone was in another app for a moment
  await visit('v-1', list).veilShelf.fill(list, () => {})
  assert.equal(sent, 5); assert.equal(disk.size, 5)
  const again = visit('v-2', list.slice(0, 4))
  await again.veilShelf.fill(list.slice(0, 4), () => {})
  assert.equal(sent, 5, 'nothing is downloaded twice'); assert.equal(disk.size, 4, 'the old piece made room')
  const f = {}, F = { ErrnoError: class extends Error {}, writeFile(p) { f[p] = { stream_ops: {} } }, lookupPath: p => ({ node: f[p] }) }
  again.veilShelf.book(list.slice(0, 4)).veilMount(F, 'index.pck')
  const read = i => { const b = Buffer.alloc(64); f['index.pck'].stream_ops.read({}, b, 0, 64, i * MB + 9); assert.ok(b.equals(whole.subarray(i * MB + 9, i * MB + 73))) }
  read(0); read(1)
  assert.deepEqual(far, [])
  blobs.clear()
  read(2)
  assert.deepEqual(far, [2])
  await new Promise(r => setTimeout(r, 60))
  read(3)
  assert.deepEqual(far, [2], 'the addresses were made again')
}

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

// A sync read aborts any in-flight async prefetch for the same piece and uses
// a distinct cache key (?s=1) on attempt 0 so neither Chrome nor WebKit can deadlock.
let abortedUrl = null
const phone2 = {
  veilMobile: true, veilSteady: {}, XMLHttpRequest, AbortController, performance,
  console: { error: m => errors.push(m), warn() {} }, setTimeout: f => setTimeout(f, 0),
  fetch(url, opts) {
    return new Promise((resolve, reject) => {
      opts?.signal?.addEventListener('abort', () => { abortedUrl = url; reject(new Error('aborted')) })
    })
  }
}
phone2.window = phone2
runInNewContext(source, phone2)
const files2 = {}, FS2 = { ErrnoError: class extends Error {}, writeFile(p) { files2[p] = { stream_ops: {} } }, lookupPath: p => ({ node: files2[p] }), unlink(p) { delete files2[p] } }
const mini = parts.slice(0, 4)
phone2.veilShelf.book(mini).veilMount(FS2, 'index.pck')
phone2.veilShelf.book(ling).veilMount(FS2, '/tmp/veil-lingzhou.pck')
FS2.unlink('/tmp/veil-lingzhou.pck')
await new Promise(r => setTimeout(r, 20))
openedUrls.length = 0
flaky = 0
gone = false
assert.equal(files2['index.pck'].stream_ops.read({}, tmp, 0, 16, 3 * MB), 16)
assert.equal(abortedUrl, 'index.pck.3')
assert.equal(openedUrls[0], 'index.pck.3?s=1')
