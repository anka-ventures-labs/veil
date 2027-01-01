import assert from 'node:assert/strict'
import './visibility.test.mjs'
import './measure.test.mjs'
import './phone.test.mjs'
import { createServer } from 'node:http'
import { mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { brotliDecompressSync } from 'node:zlib'
import { join, posix } from 'node:path'
import { tmpdir } from 'node:os'
import { runInNewContext } from 'node:vm'
import { computeFrameStats, formatReport, frameSamplerScript } from './bench.mjs'
import { connectAudio, ownPack, pack, trackFailures } from './pack.mjs'
import { publish } from './publish.mjs'
import { handler } from './serve.mjs'
import { choosePack } from './dual.mjs'
import { volumes, blocks } from './regions.mjs'

// Godot GLES3 allocates texture units in declaration order, even for samplers
// optimized out by the driver. Count guarded includes only once.
function samplers(file, seen = new Set()) {
  if (seen.has(file)) return []
  seen.add(file)
  const source = readFileSync(new URL('../../' + file, import.meta.url), 'utf8')
  const declarations = /^\s*#include "([^"]+)"|^\s*uniform (?:highp )?sampler\w+ (\w+)/gm
  return Array.from(source.matchAll(declarations)).flatMap(([, include, name]) =>
    include ? samplers(include.startsWith('res://') ? include.slice(6) : posix.join(posix.dirname(file), include), seen) : [name])
}
for (const file of ['world/country.gdshader', 'world/dryland.gdshader']) {
  const units = samplers(file)
  assert.ok(units.includes('dusk_b') && units.indexOf('dusk_b') < 13, file)
  // Unit 13 belongs to directional_shadow_atlas. Only inactive sky maps
  // (the ground samples just the atmospheric LUT) may overlap it.
  for (const name of units.slice(13))
    assert.ok(['anka_cloud_map', 'anka_high_map', 'anka_overcast_map'].includes(name), `${file}: ${name}`)
}
for (const dir of ['people', 'people/v25', 'game/sets', 'ui']) {
  for (const file of readdirSync(new URL(`../../${dir}/`, import.meta.url))) {
    if (!file.endsWith('.gdshader')) continue
    const units = samplers(`${dir}/${file}`)
    assert.ok(units.length <= 13, `${dir}/${file}: ${units.join(', ')}`)
  }
}

const gpu = features => ({getExtension: ext => features.includes(ext)})
const phoneGPU = ['WEBGL_compressed_texture_astc','WEBGL_compressed_texture_etc']
const laptopGPU = ['EXT_texture_compression_bptc','WEBGL_compressed_texture_s3tc']
assert.equal(choosePack(null, true), '')
assert.equal(choosePack(gpu(phoneGPU), false), 'mobile')
assert.equal(choosePack(gpu(laptopGPU), true), 'desktop')
assert.equal(choosePack(gpu([...phoneGPU,...laptopGPU]), true), 'mobile')
assert.equal(choosePack(gpu([...phoneGPU,...laptopGPU]), false), 'desktop')

// A small standalone v4 export. Interleaved payloads and tiny chunks force
// the packer to cross both directory and resource boundaries.
if (process.env.VEIL_WEB_SINGLE !== '1') {
  // Reused scene furniture is safe to evict only while every region
  // loads it during construction, before any story can request it.
  const json = name => JSON.parse(readFileSync(new URL('../../' + name, import.meta.url)))
  const aliases = {hay_cart:'cart_hay', jar_small:'wine_jar_one', wooden_barrel:'barrel', wicker_basket_01:'basket_lidded'}
  const scripts = Object.values(json('game/story/scenes.json'))
  const loose = new Set(scripts.flatMap(row => [
    ...(row.furniture || []).map(f => f[0]),
    ...(row.things || []).map(t => t.prop).filter(Boolean)
  ]))
  loose.delete('ginger') // resident campaign pack
  for (const name of ['city/plan.json', 'places/border/plan.json', 'places/capital/plan.json']) {
    const plan = json(name)
    const warmed = new Set(plan.props.map(p => aliases[p.name] || p.name))
    if (plan.marks.some(m => m.kind === 'chest')) warmed.add('chest_iron')
    for (const prop of loose) assert.ok(warmed.has(prop), name + ' must warm ' + prop + ' or move it to a resident pack')
  }
  const names = ['people/v32/lead_run.res', '.godot/imported/pistol.gltf-abcd.scn',
    'project.binary', '.godot/imported/chassis_rifle_normal.webp-dead.ctex']
  const header = Buffer.alloc(112), count = Buffer.alloc(4)
  header.write('GDPC')
  header.writeUInt32LE(4, 4)
  header.writeUInt32LE(2, 20)
  header.writeBigUInt64LE(112n, 24)
  header.writeBigUInt64LE(176n, 32)
  count.writeUInt32LE(names.length)
  const data = names.map((_, i) => Buffer.alloc(16, i + 1))
  const directory = names.map((name, i) => {
    const padded = Math.ceil(name.length / 4) * 4, entry = Buffer.alloc(padded + 40)
    entry.writeUInt32LE(padded)
    entry.write(name, 4)
    entry.writeBigUInt64LE(BigInt(i * 16), padded + 4)
    entry.writeBigUInt64LE(13n, padded + 12)
    return entry
  })
  const bytes = Buffer.concat([header, ...data, count, ...directory])
  const file = { async read(out, dest, n, start) {
    return { bytesRead: bytes.copy(out, dest, start, start + Math.min(n, 5)) }
  } }
  // Menu and practice can show local characters and horses before any
  // campaign download. A regional face may first be needed after arrival.
  const split = await volumes(file, bytes.length)
  assert.deepEqual(split.map(v => v.id), ['index', 'campaign'])
  for (const [path, expected] of [
    ['art/people/meshes/head_f13.res', 'index'],
    ['art/people/meshes/head_f19.res', 'campaign'],
    ['art/people/meshes/head_f21.res', 'campaign'],
    ['art/animals/pony.glb', 'index'],
    ['art/props/target_butt.res', 'lingzhou'],
    ['art/props/chest_iron.res', 'lingzhou'],
  ]) {
    // Substitute a same-size directory field in a fresh PCK.
    const copy = Buffer.from(bytes)
    const field = copy.indexOf(names[3])
    copy.fill(0, field, field + names[3].length)
    copy.write(path, field)
    const reader = { async read(out, dest, n, start) {
      return { bytesRead: copy.copy(out, dest, start, start + n) }
    } }
    const result = await volumes(reader, copy.length)
    const owner = result.find(v => v.ranges.at(-1).bytes.includes(Buffer.from(path)))
    assert.equal(owner?.id, expected, path)
  }
  for (const [i, volume] of split.entries()) {
    const output = []
    for await (const part of blocks(file, volume, 17)) output.push(part)
    const b = Buffer.concat(output)
    assert.equal(b.readBigUInt64LE(32), 144n)
    assert.deepEqual(b.subarray(112, 144), Buffer.concat([data[i], data[i+2]]))
    assert.equal(b.readUInt32LE(144), 2)
    let offset = 148
    for (const index of [i, i+2]) {
      const entry = Buffer.from(directory[index])
      entry.writeBigUInt64LE(index === i ? 0n : 16n, entry.length - 36)
      assert.deepEqual(b.subarray(offset, offset + entry.length), entry)
      offset += entry.length
    }
    assert.equal(offset, b.length)
  }
}

const temp = mkdtempSync(join(tmpdir(), 'veil-test.web-'))
const page = join(temp, 'page'), packed = join(temp, 'packed')
const server = createServer()
try {
  const data = Buffer.alloc(16777216 + 17, 12)
  data[data.length - 1] = 45
  writeFileSync(join(temp, 'index.pck'), data)
  writeFileSync(join(temp, 'index.html'), '<html><head></head></html>')
  const wrapper = `GodotAudio.ctx=ctx;
  function writeFile(path, buffer) { FS.writeFile(path,new Uint8Array(buffer)) }
  new ReadableStream({
    start(controller) {
				onloadprogress(reader, controller).then(() => controller.close())
    }
  })`
  writeFileSync(join(temp, 'index.js'), wrapper)
  writeFileSync(join(temp, 'index.audio.worklet.js'), `registerProcessor('godot-processor', class {
    process(inputs, outputs, level) {
      outputs[0][0].fill(level)
      outputs[0][1].fill(-level)
      return true
    }
  })`)
  for (const suffix of ['wasm', 'audio.position.worklet.js', 'icon.png', 'apple-touch-icon.png', 'png'])
    writeFileSync(join(temp, 'index.' + suffix), suffix)
  const pieces = await pack(temp, packed, true)
  assert.deepEqual(pieces, [['index.pck.00', 16777216], ['index.pck.01', 17]])
  // Where a piece would begin like a text in UTF-16, the pack is cut shorter: a
  // phone would read that piece wrong and the game would never start.
  const odd = Buffer.from(data)
  odd.set([0xff, 0xfe], 16777216)
  writeFileSync(join(temp, 'index.pck'), odd)
  const cut = await pack(temp, join(temp, 'cut'), true)
  assert.deepEqual(cut, [['index.pck.00', 16777216 - 4096], ['index.pck.01', 4096 + 17]])
  assert.ok(Buffer.concat(cut.map(([name]) => brotliDecompressSync(readFileSync(join(temp, 'cut', name + '.br'))))).equals(odd))
  writeFileSync(join(temp, 'index.pck'), data)
  const version = publish(packed, page, true)
  assert.equal(version, publish(packed, page, true))
  // A phone's page: an update that changes one piece asks for that piece only.
  const sharing = join(temp, 'sharing')
  const listed = () => {
    const base = readFileSync(join(sharing, 'index.html'), 'utf8').match(/<base href="(.+?)"/)[1], list = { window: {} }
    runInNewContext(brotliDecompressSync(readFileSync(join(sharing, base, 'pieces.js.br'))).toString(), list)
    return list.window.veilPieces.map(([name, size]) => [name, brotliDecompressSync(readFileSync(join(sharing, base, name + '.br'))), size])
  }
  publish(packed, sharing, true, true)
  const before = listed()
  assert.ok(before.every(([name, , size]) => /^\.\.\/p\/[0-9a-f]{20}$/.test(name) && size))
  assert.ok(Buffer.concat(before.map(([, bytes]) => bytes)).equals(data))
  const newer = Buffer.from(data)
  newer[newer.length - 1] ^= 1
  writeFileSync(join(temp, 'index.pck'), newer)
  await pack(temp, join(temp, 'newer'), true)
  writeFileSync(join(temp, 'index.pck'), data)
  publish(join(temp, 'newer'), sharing, true, true)
  const after = listed()
  assert.ok(Buffer.concat(after.map(([, bytes]) => bytes)).equals(newer))
  assert.equal(after[0][0], before[0][0])
  assert.notEqual(after[1][0], before[1][0])
  const shelf = createServer(handler(sharing))
  await new Promise(resolve => shelf.listen(0, '127.0.0.1', resolve))
  const piece = await fetch(`http://127.0.0.1:${shelf.address().port}/v-000000000000/${after[1][0]}`)
  assert.equal(piece.status, 200)
  assert.ok(piece.headers.get('cache-control').includes('immutable'))
  assert.ok(Buffer.from(await piece.arrayBuffer()).equals(after[1][1]))
  shelf.closeAllConnections(); shelf.close()
  server.on('request', handler(page))
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve))
  const url = `http://127.0.0.1:${server.address().port}/`, baseURI = `${url}${version}/`
  const root = await fetch(url)
  assert.equal(root.headers.get('cache-control'), 'no-cache')
  assert.ok((await root.text()).includes(`<base href="${version}/">`))
  const headers = { 'Accept-Encoding': 'br' }
  mkdirSync(join(page, 'cast'))
  const actor = 'cast/p016-123456abcdef.zip'
  writeFileSync(join(page, actor), 'actor')
  writeFileSync(join(page, 'cast/index.json'), 'private')
  const costume = await fetch(url + actor, { headers })
  assert.equal(costume.headers.get('content-type'), 'application/zip')
  assert.equal(costume.headers.get('content-encoding'), null)
  assert.match(costume.headers.get('cache-control'), /^private,/i)
  assert.equal(await costume.text(), 'actor')
  for (const name of ['cast/index.json', actor + '.tmp', 'cast/unknown.zip', 'cast/%2findex.html'])
    assert.equal((await fetch(url + name)).status, 404)
  const audio = await fetch(baseURI + 'index.audio.worklet.js', { headers })
  assert.match(audio.headers.get('content-type'), /^text\/javascript/)
  let player
  runInNewContext(await audio.text(), {
    sampleRate: 48000,
    registerProcessor(name, Player) {
      assert.equal(name, 'godot-processor')
      player = new Player()
    }
  })
  function block(level) {
    const stereo = [new Float32Array(128), new Float32Array(128)]
    assert.equal(player.process([], [stereo], level), true)
    return stereo
  }
  assert.ok(block(0)[0].every(v => v === 0))
  for (let i = 0; i < 70; i++) block(0.5)
  const gap = block(0)
  assert.equal(gap[0][0], 0.5)
  assert.equal(gap[1][0], -0.5)
  assert.ok(gap[0][127] > 0 && gap[0][127] < 0.5)
  assert.ok(block(1)[0][0] < 0.5)
  assert.equal(block(1)[0][127], 1)
  for (let i = 0; i < 135; i++) block(0)
  assert.ok(block(0)[0].every(v => v === 0))
  assert.equal(await (await fetch(baseURI + 'index.audio.position.worklet.js')).text(), 'audio.position.worklet.js')
  for (const [name, type] of [['index.wasm', 'application/wasm'], ['index.js', 'text/javascript'], ['index.pck.00', 'application/octet-stream']]) {
    const r = await fetch(baseURI + name, { headers, method: 'HEAD' })
    assert.equal(r.status, 200)
    assert.equal(r.headers.get('content-encoding'), 'br')
    assert.ok(r.headers.get('content-type').startsWith(type))
    assert.ok(r.headers.get('cache-control').includes('immutable'))
    assert.equal(r.headers.get('vary'), 'Accept-Encoding')
    const again = await fetch(baseURI + name, { headers: { ...headers, 'If-None-Match': r.headers.get('etag') } })
    assert.equal(again.status, 304)
  }
  assert.equal((await fetch(url + '%2e%2e%2fsecret')).status, 404)
  const raw = await fetch(baseURI + 'index.js', { headers: { 'Accept-Encoding': '*;q=1, br;q=0' } })
  assert.equal(raw.headers.get('content-encoding'), null)
  const patched = await raw.text()
  assert.equal(patched, ownPack(connectAudio(trackFailures(wrapper))))
  assert.throws(() => ownPack('unknown template'))
  const writes = [], unlinked = [], memfs = {}
  const write = new Function('FS', 'HEAPU8', 'path', 'buffer', ownPack('FS.writeFile(path,new Uint8Array(buffer))'))
  const fs = {
    writeFile(...args) { writes.push(args); memfs[args[0]] = { contents: args[1] } },
    lookupPath(p) { return { node: memfs[p] } },
    unlink(p) { unlinked.push(p); delete memfs[p] }
  }
  const heap = new Uint8Array(16), city = new Uint8Array(10), world = new Uint8Array(12)
  write(fs, heap, 'index.pck', city)
  write(fs, heap, 'index.pck', heap)
  write(fs, heap, 'index.pck', city.subarray(1))
  write(fs, heap, 'save', city)
  write(fs, heap, 'index.pck', heap.buffer)
  write(fs, heap, 'save', city.buffer)
  write(fs, heap, '/tmp/veil-lingzhou.pck', world)
  write(fs, heap, '/tmp/veil-lingzhou.pck', null)
  write(fs, heap, 'save', null)
  assert.equal(writes[0][1], city)
  assert.deepEqual(writes.map(w => !!w[2]?.canOwn), [true, false, false, false, false, false, true, false])
  assert.deepEqual(unlinked, ['/tmp/veil-lingzhou.pck'])
  assert.equal(world.buffer.byteLength, 0)
  assert.throws(() => trackFailures(patched))
  assert.throws(() => connectAudio('unknown template'))
  const ctx = {}, GodotAudio = {}
  let linked
  const stream = runInNewContext(patched, { ctx, GodotAudio, window: { veilAudio(audio) { linked = audio } },
    ReadableStream, reader: {}, async onloadprogress() { throw new Error('interrupted') } })
  assert.equal(linked, ctx)
  assert.equal(GodotAudio.ctx, ctx)
  await assert.rejects(stream.getReader().read(), /interrupted/)

  const courierSrc = await (await fetch(baseURI + 'courier.js')).text()
  const piecesSrc = await (await fetch(baseURI + 'pieces.js')).text()
  const steadySrc = await (await fetch(baseURI + 'steady.js')).text()

  let attempts = 0
  const context = {
    document: { baseURI }, URL, Response, ReadableStream, AbortController, Uint8Array, clearTimeout, setTimeout,
    fetch(name, options) {
      if (name === 'index.pck.01' && !attempts++) return Promise.resolve(new Response('truncated'))
      return fetch(new URL(name, baseURI), options)
    }
  }
  context.window = context
  for (const src of [courierSrc, piecesSrc, steadySrc]) runInNewContext(src, context)
  const assembled = await context.fetch('index.pck')
  assert.equal(assembled.headers.get('content-length'), String(data.length))
  assert.deepEqual(Buffer.from(await assembled.arrayBuffer()), data)
  assert.equal(context.veilSteady.retries, 1)
  assert.equal(context.veilSteady.waiting, false)
  assert.equal(context.veilSteady.concurrency, 6)

  // Verify 6-way sliding-window prefetch pipeline: bounded concurrency, out-of-order
  // network completion reassembled strictly in order, and mid-stream retry recovery.
  const synthCount = 12, synthSize = 64
  const synthPieces = Array.from({ length: synthCount }, (_, i) => [
    `index.pck.${String(i).padStart(2, '0')}`,
    synthSize
  ])
  const synthBuffers = synthPieces.map(([, sz], i) => Buffer.alloc(sz, i + 1))
  let active = 0, maxActive = 0, midFailed = false
  const pipeCtx = {
    document: { baseURI }, URL, Response, ReadableStream, AbortController, Uint8Array, clearTimeout,
    setTimeout(fn, ms) { return setTimeout(fn, Math.min(ms, 5)) },
    veilPieces: synthPieces,
    async fetch(name) {
      const idx = Number(name.split('.').at(-1))
      active++
      maxActive = Math.max(maxActive, active)
      try {
        // Earlier pieces finish slower than later pieces to force out-of-order completion.
        await new Promise(resolve => setTimeout(resolve, (synthCount - idx) * 3))
        if (idx === 7 && !midFailed) {
          midFailed = true
          return new Response(Buffer.alloc(10))
        }
        return new Response(synthBuffers[idx])
      } finally {
        active--
      }
    }
  }
  const phone = { ...pipeCtx, veilMobile: true }
  phone.window = phone
  pipeCtx.window = pipeCtx
  runInNewContext(courierSrc, pipeCtx)
  runInNewContext(steadySrc, pipeCtx)
  const piped = await pipeCtx.fetch('index.pck')
  const pipedBytes = Buffer.from(await piped.arrayBuffer())
  assert.deepEqual(pipedBytes, Buffer.concat(synthBuffers))
  assert.equal(maxActive, 6, `Expected 6-way bounded concurrency, got ${maxActive}`)
  assert.equal(pipeCtx.veilSteady.retries, 1)
  assert.equal(pipeCtx.veilSteady.waiting, false)
  maxActive = 0
  runInNewContext(courierSrc, phone)
  runInNewContext(steadySrc, phone)
  const progress = [], totalBytes = synthCount * synthSize
  const read = n => phone.veilSteady.readPack('index.pck', n, fraction => progress.push(fraction))
  assert.deepEqual(Buffer.from(await read(totalBytes)), Buffer.concat(synthBuffers))
  assert.equal(maxActive, 2)
  assert.equal(progress.at(-1), 1)
  await assert.rejects(read(totalBytes + 1), /Truncated/)
  await assert.rejects(read(totalBytes - 1), /Oversized/)

  // Verify permanent mid-stream failure propagates cleanly with no unhandled rejections.
  const failCtx = {
    document: { baseURI }, URL, Response, ReadableStream, AbortController, Uint8Array, clearTimeout,
    setTimeout(fn) { return setTimeout(fn, 0) },
    veilPieces: [['index.pck.00', 8], ['index.pck.01', 8], ['index.pck.02', 8]],
    fetch(name) {
      if (name === 'index.pck.01') return Promise.resolve(new Response(null, { status: 503 }))
      return Promise.resolve(new Response(Buffer.alloc(8, 7)))
    }
  }
  failCtx.window = failCtx
  runInNewContext(courierSrc, failCtx)
  runInNewContext(steadySrc, failCtx)
  const failedRes = await failCtx.fetch('index.pck')
  await assert.rejects(failedRes.arrayBuffer(), /HTTP 503/)
  assert.equal(failCtx.veilSteady.retries, 5)

  // Verify Cache Storage fast path, stale-version pruning, corrupt-entry eviction, and oversized guard.
  const store = new Map([['veil-pck-v-000000000000', new Map()]])
  const mockCaches = {
    async open(name) {
      if (!store.has(name)) store.set(name, new Map())
      const bucket = store.get(name)
      return {
        async match(key) {
          const buf = bucket.get(key)
          return buf ? new Response(buf) : undefined
        },
        async put(key, response) {
          bucket.set(key, Buffer.from(await response.arrayBuffer()))
        },
        async delete(key) { return bucket.delete(key) }
      }
    },
    async keys() { return Array.from(store.keys()) },
    async delete(name) { return store.delete(name) }
  }
  let netCalls = 0
  const cacheCtx = {
    document: { baseURI }, URL, Response, ReadableStream, AbortController, Uint8Array, clearTimeout, setTimeout,
    caches: mockCaches,
    fetch(name) {
      netCalls++
      if (name === 'oversized') return Promise.resolve(new Response(Buffer.alloc(12, 3)))
      return Promise.resolve(new Response(Buffer.alloc(16, 9)))
    }
  }
  cacheCtx.window = cacheCtx
  runInNewContext(courierSrc, cacheCtx)
  const cold = await cacheCtx.veilCourier('index.pck.00', 16, false)
  assert.deepEqual(Buffer.from(cold), Buffer.alloc(16, 9))
  assert.equal(netCalls, 1)
  assert.equal(cacheCtx.veilCourierStats.misses, 1)
  // Allow async cache.put and stale-cache pruning to settle.
  await new Promise(resolve => setTimeout(resolve, 10))
  assert.equal(store.has('veil-pck-v-000000000000'), false)
  const warm = await cacheCtx.veilCourier('index.pck.00', 16, false)
  assert.deepEqual(Buffer.from(warm), Buffer.alloc(16, 9))
  assert.equal(netCalls, 1, 'Warm reload must hit Cache Storage without network fetch')
  assert.equal(cacheCtx.veilCourierStats.hits, 1)
  // Corrupt cached entry must be evicted and re-fetched cleanly from network.
  const activeBucket = store.get(`veil-pck-${version}`)
  activeBucket.set(new URL('index.pck.00', baseURI).href, Buffer.alloc(4))
  const healed = await cacheCtx.veilCourier('index.pck.00', 16, false)
  assert.deepEqual(Buffer.from(healed), Buffer.alloc(16, 9))
  assert.equal(netCalls, 2)
  await assert.rejects(cacheCtx.veilCourier('oversized', 8, false), /oversized piece/)
  const denied = { ...cacheCtx, get caches() { throw new Error('Storage blocked') } }
  denied.window = denied
  runInNewContext(courierSrc, denied)
  assert.deepEqual(Buffer.from(await denied.veilCourier('index.pck.00', 16, false)), Buffer.alloc(16, 9))

  // Shell HTML verification (preload hint, boot milestones, single-frame handoff, audio, stderr).
  const shell = readFileSync(new URL('shell.html', import.meta.url), 'utf8')
  const detectPointer = shell.split('<script>')[1].split('</script>')[0]
  for (const [coarse, points, expected] of [[true, 5, true], [true, 0, false], [false, 10, false]]) {
    const screen = { window: {}, navigator: { maxTouchPoints: points },
      matchMedia: query => ({ matches: coarse && query === '(pointer: coarse)' }),
      document: { getElementById: () => ({}) } }
    runInNewContext(detectPointer, screen)
    assert.equal(screen.window.veilMobile, expected)
  }
  // What the page tells ui/touch.gd, sound with the ringer off and Android's bars.
  {
    const heard = {}, asked = []
    const page = { window: {}, innerWidth: 874, innerHeight: 402, console,
      navigator: { maxTouchPoints: 5, audioSession: {}, vibrate() {} },
      matchMedia: query => ({ matches: query === '(pointer: coarse)' }),
      getComputedStyle: () => ({ paddingTop: '0px', paddingRight: '62px', paddingBottom: '21px', paddingLeft: '62px' }),
      addEventListener: (name, act) => { heard[name] = act },
      screen: { orientation: { lock: async way => { asked.push(way) } } },
      document: { getElementById: () => ({}), fullscreenElement: null,
        documentElement: { requestFullscreen: async () => { asked.push('full') } } } }
    runInNewContext(detectPointer, page)
    assert.equal(page.window.veilScreen(), '0,62,21,62,874,402')
    assert.equal(page.window.veilCanShake, true)
    assert.equal(page.navigator.audioSession.type, 'playback')
    heard.touchend()
    await new Promise(resolve => setTimeout(resolve, 0))
    assert.deepEqual(asked, ['full', 'landscape'])
    // Somebody left the full screen. The next tap leaves it at that.
    heard.touchend()
    assert.equal(asked.length, 2)
  }
  const project = readFileSync(new URL('../../project.godot', import.meta.url), 'utf8')
  const title = `<title>${project.match(/^config\/name="(.+)"$/m)[1]}</title>`
  for (const file of ['shell.html', 'Play Veil.command', 'check-live.mjs'])
    assert.ok(readFileSync(new URL(file, import.meta.url), 'utf8').includes(title), file)
  assert.ok(shell.includes('<link rel="preload" as="fetch" href="index.wasm" crossorigin>'))
  // The loading page shows the same name as the title page: run tools/title.py after a change.
  const drawn = file => file.match(/<path fill="#fff1d2".*?<\/svg>/)[0]
  assert.equal(drawn(shell), drawn(readFileSync(new URL('../../ui/ghost.svg', import.meta.url), 'utf8')))
  assert.ok(shell.includes('<script src="occlusion.js"></script>'))
  assert.ok(shell.indexOf('occlusion.js') < shell.indexOf('$GODOT_URL'))
  const api = { window: {} }
  runInNewContext(await (await fetch(baseURI + 'occlusion.js')).text(), api)
  assert.equal(typeof api.window.veilOcclusion.create, 'function')
  assert.ok(shell.indexOf('renderer.js') < shell.indexOf('$GODOT_URL'))
  const stages = [], warnings = [], errors = []
  // One bar and one text from the first byte to the title, and never backwards.
  const widths = [], words = new Set(), style = { set transform(value) { widths.push(100 + parseFloat(value.match(/translateX\((.+)%\)/)[1])) } }
  const fill = { style, getBoundingClientRect() {} }, bar = { clientWidth: 200, setAttribute() {}, querySelector: () => fill }
  const label = { get textContent() { return this.text }, set textContent(value) { this.text = value; words.add(value) } }
  const canvas = { requestPointerLock() { return Promise.reject(new Error('inactive document')) } }
  // The number beside it: what both wheels show, frame by frame.
  const rows = [[], []], wheels = rows.map(list => ({ style: {}, animate(frames) { list.push(...frames); return { cancel() {} } } }))
  const wait = { querySelector: name => name === '#bar' ? bar : label, querySelectorAll: () => wheels, remove: () => stages.push('ready') }
  const mounts = []
  class Engine {
    copyToFS(path, bytes) { mounts.push([path, bytes === null ? null : Buffer.from(bytes)]) }
    static getMissingFeatures() { return [] }
    constructor(options) { this.options = options }
    init(name) { stages.push(name) }
    preloadFile(bytes, name) {
      assert.deepEqual(Buffer.from(bytes), Buffer.concat(synthBuffers))
      // Like the 4.7.2 preloader, forward the original object to copyToFS.
      write(fs, heap, name, bytes)
      assert.equal(writes.at(-1)[1].buffer, bytes)
      assert.equal(writes.at(-1)[2]?.canOwn, true)
      stages.push(name)
    }
    start({ args }) {
      stages.push(...args)
      window.veilWarming = true
      window.veilProgress(0, .4)
      setTimeout(() => { window.veilProgress(.4, 1); stages.push('drawn'); window.veilCityReady() }, 1)
      for (const line of ['WARNING: navigation', 'details', '   at: bake', 'unclassified', 'SCRIPT ERROR: failed'])
        this.options.onPrintError(line)
    }
  }
  const events = {}, hint = {}
  const window = { ...context, veilVolumes: {campaign: [['campaign.pck.02', synthSize]]}, veilPieces: synthPieces, veilSteady: phone.veilSteady, veilRenderer: {}, addEventListener(name, fn) { events[name] = fn } }
  await runInNewContext(shell.split('<script>').at(-1).split('</script>')[0], {
    Engine, $GODOT_CONFIG: { executable: 'index', fileSizes: { 'index.pck': totalBytes }, args: ['--verbose'] }, $GODOT_THREADS_ENABLED: false,
    window, veilSteady: window.veilSteady, document: { body: { append: el => assert.equal(el, wait) }, querySelector: name => name === '#canvas' ? canvas : name === '#sound' ? hint : wait },
    getComputedStyle: () => ({ transform: (widths.at(-1) ?? 0) * 2 - 200 }), DOMMatrix: class { constructor(x) { this.m41 = x } },
    performance, setInterval, clearInterval, setTimeout, clearTimeout, requestAnimationFrame(frame) { stages.push('frame'); frame() },
    console: { warn: line => warnings.push(line), error: line => errors.push(line) }
  })
  assert.deepEqual(stages, ['index', 'index.pck', 'frame', '--main-pack', 'index.pck', '--verbose', 'drawn', 'frame', 'ready'])
  assert.ok(window.veilBoot.start >= 0 && window.veilBoot.loaded >= window.veilBoot.start && window.veilBoot.ready >= window.veilBoot.loaded)
  assert.deepEqual([...words], ['Loading'])
  assert.ok(widths.length > 3 && widths.every((width, i) => !i || width >= widths[i - 1]), 'The bar went back')
  assert.equal(widths.find(width => width >= 40), 40, 'The download ends at 40 %')
  assert.equal(widths.at(-1), 100)
  const row = frame => -parseFloat(frame.transform.match(/translateY\((.+)px\)/)[1]) / 30
  const numbers = rows[0].map((frame, i) => Math.round(row(frame) * 10 + row(rows[1][i])) + 0)
  assert.ok(numbers.every((n, i) => !i || n === numbers[i - 1] || n === numbers[i - 1] + 1), 'The number jumped or went back')
  assert.deepEqual([numbers[0], numbers.at(-1), wheels.map(wheel => wheel.textContent[0]).join('')], [0, 100, ' 0'])
  assert.deepEqual(warnings, ['WARNING: navigation', 'details', '   at: bake'])
  assert.deepEqual(errors, ['unclassified', 'SCRIPT ERROR: failed'])
  // Campaign requests may be polled every frame. Mount the actual volume
  // once, after startup, without refetching the much larger opening pack.
  assert.deepEqual(mounts, [])
  assert.equal(window.veilHasVolume('campaign'), true)
  assert.equal(window.veilHasVolume('unknown'), false)
  assert.equal(window.veilFetchVolume('campaign'), false)
  assert.equal(window.veilFetchVolume('campaign'), false)
  for (let i = 0; i < 100 && !mounts.length; i++) await new Promise(r => setTimeout(r, 5))
  assert.equal(window.veilFetchVolume('campaign'), true)
  assert.deepEqual(mounts, [['/tmp/veil-campaign.pck', synthBuffers[2]]])
  window.veilEvictVolume('campaign')
  assert.deepEqual(mounts.at(-1), ['/tmp/veil-campaign.pck', null])
  assert.equal(window.veilFetchVolume('campaign'), false)
  for (let i = 0; i < 100 && mounts.length < 3; i++) await new Promise(r => setTimeout(r, 5))
  assert.equal(window.veilFetchVolume('campaign'), true)
  assert.deepEqual(mounts.at(-1), ['/tmp/veil-campaign.pck', synthBuffers[2]])
  assert.equal(widths.at(-1), 100)
  await canvas.requestPointerLock()
  assert.equal(warnings.at(-1), 'Pointer lock denied:')
  let resumes = 0
  const sound = {
    state: 'suspended', addEventListener(name, fn) { events[name] = fn },
    async resume() { resumes++; this.state = 'running'; events.statechange() }
  }
  window.veilAudio(sound)
  for (const event of ['pointerdown', 'keydown', 'touchend', 'click']) {
    sound.state = 'suspended'
    events.statechange()
    assert.equal(hint.hidden, false)
    events[event]()
    assert.equal(hint.hidden, true)
    events[event]()
  }
  assert.equal(resumes, 4)

  // Verify bench.mjs helpers and sampler script syntax.
  const stats = computeFrameStats([16, 16, 17, 16, 20, 16, 16, 16, 16, 120], { jsHeapUsedMiB: 256, jsHeapTotalMiB: 512, veilRenderer: { strange: 0 } })
  assert.equal(stats.frames, 10)
  assert.equal(stats.maxStallMs, 120)
  assert.equal(stats.stallsOver100ms, 1)
  assert.equal(stats.stallsOver50ms, 1)
  assert.equal(stats.stallsOver500ms, 0)
  assert.ok(stats.meanFps > 30 && stats.p95Fps > 0)
  let stamp = 0, resets = 0
  const sample = await runInNewContext(frameSamplerScript(100), {
    performance: {}, requestAnimationFrame(cb) { cb(stamp += 20) },
    window: { veilTrace: { reset() { resets++ }, read() { return { end: stamp } } } }
  })
  assert.equal(resets, 1)
  assert.equal(sample.profile.end, 120)
  assert.equal(sample.deltas.length, 5)
  const summary = formatReport({
    url, viewport: { width: 1280, height: 720 },
    coldBoot: { totalMs: 12000, fetchMs: 4000, engineStartMs: 8000, steady: { retries: 0 }, courier: { hits: 0, misses: 34 }, renderer: { strange: 0 }, errors: [] },
    warmBoots: [{ totalMs: 6000, fetchMs: 400, engineStartMs: 5600, steady: { retries: 0 }, courier: { hits: 34, misses: 0 }, renderer: { strange: 0 }, errors: [] }],
    calm: stats
  })
  assert.ok(summary.includes('Cold boot') && summary.includes('Warm #1') && summary.includes('cache=34/34'))

  class GL {
    shaderSource(shader, text) { return text }
    vertexAttribPointer(...args) { return args }
  }
  Object.assign(GL.prototype, { BYTE: 5120, UNSIGNED_BYTE: 5121, HALF_FLOAT: 5131 })
  context.WebGL2RenderingContext = GL
  runInNewContext(await (await fetch(baseURI + 'renderer.js')).text(), context)
  const gl = new GL()
  const shader = `void main() {
frag_color.rgb *= exposure;
additive_light_color *= exposure;
frag_color.rgb += additive_light_color;
}`
  assert.match(gl.shaderSource(null, shader), /additive_light_color \+= veil_base;/)
  assert.match(gl.shaderSource(null, 'instance_color.zw = unpackHalf2x16(instance_color_custom_data_input.y);'), /instance_color = vec4\(1.0\)/)
  assert.deepEqual(gl.vertexAttribPointer(6, 1, gl.BYTE, true, 32, 12), [6, 4, gl.BYTE, true, 32, 12])
  assert.equal(gl.vertexAttribPointer(9, 2, gl.HALF_FLOAT)[1], 4)
  assert.equal(gl.vertexAttribPointer(5, 1, gl.BYTE)[1], 1)
  assert.equal(gl.shaderSource(null, shader + shader), shader + shader)
  assert.equal(context.veilRenderer.strange, 1)

  // Mobile WebGL2 state deduplicator + sync IPC cache (getParameter / checkFramebufferStatus).
  const calls = {}
  const bump = k => { calls[k] = (calls[k] || 0) + 1 }
  class MGL {
    shaderSource(s, t) { return t }
    vertexAttribPointer(...a) { bump('vap'); return a }
    vertexAttribIPointer(...a) { bump('vaip'); return a }
    enableVertexAttribArray() { bump('evaa') }
    disableVertexAttribArray() { bump('dvaa') }
    vertexAttribDivisor() { bump('vad') }
    bindVertexArray() { bump('bvao') }
    deleteVertexArray() { bump('dvao') }
    activeTexture() { bump('at') }
    bindTexture() { bump('bt') }
    deleteTexture() { bump('dt') }
    bindBuffer() { bump('bb') }
    bindBufferBase() { bump('bbb') }
    bindBufferRange() { bump('bbr') }
    deleteBuffer() { bump('db') }
    useProgram() { bump('up') }
    deleteProgram() { bump('dp') }
    linkProgram() { bump('lp') }
    getUniformLocation(p, n) { return { p, n } }
    uniform1ui() { bump('u1ui') }
    uniform1i() { bump('u1i') }
    uniform1f() { bump('u1f') }
    uniform1uiv() { bump('u1uiv') }
    bindFramebuffer() { bump('bfbo') }
    deleteFramebuffer() { bump('dfbo') }
    framebufferTexture2D() { bump('ft2d') }
    texImage2D() { bump('ti2d') }
    checkFramebufferStatus() { bump('cfs'); return 0x8CD5 }
    enable() { bump('en') }
    disable() { bump('dis') }
    getParameter() { bump('gp'); return 999 }
    getExtension(name) { return name === 'KHR_parallel_shader_compile' ? { COMPLETION_STATUS_KHR: 0x91B1 } : null }
    compileShader() { bump('cs') }
    getShaderParameter() { bump('gsp'); return true }
    getProgramParameter() { bump('gpp'); return true }
  }
  Object.assign(MGL.prototype, { BYTE: 5120, UNSIGNED_BYTE: 5121, HALF_FLOAT: 5131 })
  const mctx = { window: { veilMobile: true, WebGL2RenderingContext: MGL }, WebGL2RenderingContext: MGL }
  runInNewContext(await (await fetch(baseURI + 'renderer.js')).text(), mctx)
  const mgl = new MGL()
  const vao1 = {}, buf1 = {}, prog1 = {}, fbo1 = {}, tex1 = {}, sh1 = {}
  // Parallel shader compile avoids serial COMPILE_STATUS / LINK_STATUS stalls.
  mgl.compileShader(sh1)
  assert.equal(mgl.getShaderParameter(sh1, 0x8B81), true)
  mgl.linkProgram(prog1)
  assert.equal(mgl.getProgramParameter(prog1, 0x8B82), true)
  assert.equal(calls.gsp || 0, 0)
  assert.equal(calls.gpp || 0, 0)
  assert.equal(mctx.window.veilRenderer.parallel, true)
  assert.equal(mctx.window.veilRenderer.shaderSkips, 2)
  mgl.bindVertexArray(vao1); mgl.bindVertexArray(vao1)
  assert.equal(calls.bvao, 1)
  mgl.enableVertexAttribArray(0); mgl.enableVertexAttribArray(0)
  assert.equal(calls.evaa, 1)
  mgl.disableVertexAttribArray(1) // already disabled on fresh VAO
  assert.equal(calls.dvaa || 0, 0)
  mgl.vertexAttribDivisor(0, 0); mgl.vertexAttribDivisor(0, 1); mgl.vertexAttribDivisor(0, 1)
  assert.equal(calls.vad, 1)
  mgl.bindBuffer(0x8892, buf1); mgl.bindBuffer(0x8892, buf1)
  assert.equal(calls.bb, 1)
  mgl.useProgram(prog1); mgl.useProgram(prog1)
  assert.equal(calls.up, 1)
  const loc = mgl.getUniformLocation(prog1, 'u')
  mgl.uniform1ui(loc, 7); mgl.uniform1ui(loc, 7); mgl.uniform1ui(loc, 8)
  assert.equal(calls.u1ui, 2)
  mgl.activeTexture(0x84C0) // default TEXTURE0
  assert.equal(calls.at || 0, 0)
  mgl.bindTexture(0x0DE1, tex1); mgl.bindTexture(0x0DE1, tex1)
  assert.equal(calls.bt, 1)
  mgl.enable(0x0C11)
  assert.equal(mgl.getParameter(0x0C11), true)
  mgl.bindFramebuffer(0x8D40, fbo1)
  assert.equal(mgl.getParameter(0x8CA6), fbo1)
  assert.equal(calls.gp || 0, 0)
  assert.equal(mgl.checkFramebufferStatus(0x8D40), 0x8CD5)
  assert.equal(mgl.checkFramebufferStatus(0x8D40), 0x8CD5)
  assert.equal(calls.cfs, 1)
  // Unrelated texImage2D must NOT invalidate FBO completeness cache.
  const tex2 = {}
  mgl.bindTexture(0x0DE1, tex2)
  mgl.texImage2D(0x0DE1, 0, 0x1908, 4, 4, 0, 0x1908, 0x1401, null)
  assert.equal(mgl.checkFramebufferStatus(0x8D40), 0x8CD5)
  assert.equal(calls.cfs, 1)
  // Attachment change invalidates FBO status cache.
  mgl.framebufferTexture2D(0x8D40, 0x8CE0, 0x0DE1, tex1, 0)
  assert.equal(mgl.checkFramebufferStatus(0x8D40), 0x8CD5)
  assert.equal(calls.cfs, 2)
  assert.ok(mctx.window.veilRenderer.skipped >= 10)
  console.log('Web pack, publish, HTTP, Brotli, Cache Storage, desktop and mobile pipelines, retry, reassembly, bench, audio bridge and renderer hooks passed')
} finally {
  server.close()
  rmSync(temp, { recursive: true })
}
