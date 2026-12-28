import assert from 'node:assert/strict'
import { createServer } from 'node:http'
import { mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { join, posix } from 'node:path'
import { tmpdir } from 'node:os'
import { runInNewContext } from 'node:vm'
import { connectAudio, pack, trackFailures } from './pack.mjs'
import { publish } from './publish.mjs'
import { handler } from './serve.mjs'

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

const temp = mkdtempSync(join(tmpdir(), 'veil-test.web-'))
const page = join(temp, 'page'), packed = join(temp, 'packed')
const server = createServer()
try {
  const data = Buffer.alloc(16777216 + 17, 12)
  data[data.length - 1] = 45
  writeFileSync(join(temp, 'index.pck'), data)
  writeFileSync(join(temp, 'index.html'), '<html><head></head></html>')
  const wrapper = `GodotAudio.ctx=ctx;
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
  const version = publish(packed, page, true)
  assert.equal(version, publish(packed, page, true))
  server.on('request', handler(page))
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve))
  const url = `http://127.0.0.1:${server.address().port}/`, baseURI = `${url}${version}/`
  const root = await fetch(url)
  assert.equal(root.headers.get('cache-control'), 'no-cache')
  assert.ok((await root.text()).includes(`<base href="${version}/">`))
  const headers = { 'Accept-Encoding': 'br' }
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
    const again = await fetch(baseURI + name, { headers: { ...headers, 'If-None-Match': r.headers.get('etag') } })
    assert.equal(again.status, 304)
  }
  assert.equal((await fetch(url + '%2e%2e%2fsecret')).status, 404)
  const raw = await fetch(baseURI + 'index.js', { headers: { 'Accept-Encoding': '*;q=1, br;q=0' } })
  assert.equal(raw.headers.get('content-encoding'), null)
  const patched = await raw.text()
  assert.equal(patched, connectAudio(trackFailures(wrapper)))
  assert.throws(() => trackFailures(patched))
  assert.throws(() => connectAudio('unknown template'))
  const ctx = {}, GodotAudio = {}
  let linked
  const stream = runInNewContext(patched, { ctx, GodotAudio, window: { veilAudio(audio) { linked = audio } },
    ReadableStream, reader: {}, async onloadprogress() { throw new Error('interrupted') } })
  assert.equal(linked, ctx)
  assert.equal(GodotAudio.ctx, ctx)
  await assert.rejects(stream.getReader().read(), /interrupted/)
  let attempts = 0
  const context = {
    document: { baseURI }, URL, Response, ReadableStream, AbortController, Uint8Array, clearTimeout, setTimeout,
    fetch(name, options) {
      if (name === 'index.pck.01' && !attempts++) return Promise.resolve(new Response('truncated'))
      return fetch(new URL(name, baseURI), options)
    }
  }
  context.window = context
  for (const name of ['courier.js', 'pieces.js', 'steady.js'])
    runInNewContext(await (await fetch(baseURI + name)).text(), context)
  const assembled = await context.fetch('index.pck')
  assert.deepEqual(Buffer.from(await assembled.arrayBuffer()), data)
  assert.equal(context.veilSteady.retries, 1)
  assert.equal(context.veilSteady.waiting, false)
  const shell = readFileSync(new URL('shell.html', import.meta.url), 'utf8')
  const project = readFileSync(new URL('../../project.godot', import.meta.url), 'utf8')
  const title = `<title>${project.match(/^config\/name="(.+)"$/m)[1]}</title>`
  for (const file of ['shell.html', 'Play Veil.command', 'check-live.mjs'])
    assert.ok(readFileSync(new URL(file, import.meta.url), 'utf8').includes(title), file)
  assert.ok(shell.indexOf('renderer.js') < shell.indexOf('$GODOT_URL'))
  const stages = [], warnings = [], errors = []
  const bar = { removeAttribute(name) { stages.push(name) } }, label = {}
  const canvas = { requestPointerLock() { return Promise.reject(new Error('inactive document')) } }
  const wait = { querySelector: name => name === 'progress' ? bar : label, remove: () => stages.push('ready') }
  class Engine {
    static getMissingFeatures() { return [] }
    constructor(options) { this.options = options }
    init(name) { stages.push(name) }
    preloadFile(name) { stages.push(name) }
    start({ args }) {
      stages.push(...args)
      for (const line of ['WARNING: navigation', 'details', '   at: bake', 'unclassified', 'SCRIPT ERROR: failed'])
        this.options.onPrintError(line)
    }
  }
  const events = {}, hint = {}
  const window = { ...context, veilRenderer: {}, addEventListener(name, fn) { events[name] = fn } }
  await runInNewContext(shell.split('<script>')[1].split('</script>')[0], {
    Engine, $GODOT_CONFIG: { executable: 'index', args: ['--verbose'] }, $GODOT_THREADS_ENABLED: false,
    window, document: { querySelector: name => name === '#canvas' ? canvas : name === '#sound' ? hint : wait },
    setInterval, clearInterval, requestAnimationFrame(frame) { stages.push('frame'); frame() },
    console: { warn: line => warnings.push(line), error: line => errors.push(line) }
  })
  assert.deepEqual(stages, ['index', 'index.pck', 'value', 'frame', 'frame', '--main-pack', 'index.pck', '--verbose', 'ready'])
  assert.match(label.textContent, /compiling shaders/)
  assert.deepEqual(warnings, ['WARNING: navigation', 'details', '   at: bake'])
  assert.deepEqual(errors, ['unclassified', 'SCRIPT ERROR: failed'])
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
  console.log('Web pack, publish, HTTP, Brotli, cache, retry, reassembly, audio bridge and renderer hooks passed')
} finally {
  server.close()
  rmSync(temp, { recursive: true })
}
