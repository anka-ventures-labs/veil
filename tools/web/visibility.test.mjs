import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { runInNewContext } from 'node:vm'
import { installProfiler } from './profile.mjs'

const window = {}
runInNewContext(readFileSync(new URL('./occlusion.js', import.meta.url), 'utf8'), { window })
const create = (walls, boxes) => window.veilOcclusion.create(JSON.stringify([walls.flat(), boxes.flat()]))
const wall = [0, 0, 10, 5, 6, .5]
const house = [-2, -.1, 26, 2, 6.5, 29]
const town = create([wall], [
  house,
  [-1, 0, 4, 1, 3, 6],       // on this side
  [-1, 0, 9, 1, 4, 15],      // spans the wall
  [-1, 0, 26, 1, 15, 29],    // roof above it
  [10, 0, 26, 20, 4, 29],    // around the corner
  [-1, -8, 26, 1, 3, 29]     // ground below it
])
assert.equal(town.update(0, 2, 0, true), '-1')
assert.equal(town.update(0, 2, 0, true), '')
assert.equal(town.update(0, 7, 0, true), '1')
assert.equal(town.update(0, 2, 0, true), '-1')
assert.equal(town.update(0, 2, 0, false), '1')
assert.equal(town.update(0, 2, 0, true), '-1')
// Pure rotation at the same camera position must reuse the horizon cache and
// still match a fresh query across different frustum planes.
const planeRight = JSON.stringify([-1, 0, 0, -5]) // hides x < 5
const planeLeft = JSON.stringify([1, 0, 0, -5])   // hides x > -5
const rotA = create([wall], [house, [-1, 0, 4, 1, 3, 6], [10, 0, 26, 20, 4, 29]])
assert.equal(rotA.update(0, 2, 0, true, planeRight), '-1,-2')
assert.equal(rotA.update(0, 2, 0, true, planeLeft), '-3')
assert.equal(rotA.update(0, 2, 0, true, ''), '2,3')
assert.equal(town.update(0, 2, 20, true), '1,-2')
assert.equal(create([[-3, 0, 10, 2.999, 6, .1], [3, 0, 10, 2.999, 6, .1]],
  [house]).update(0, 2, 0, true), '', 'a slit narrower than a bin must stay open')
for (const sign of [-1, 1]) {
  const edge = [sign * 10, 0, sign * 10, 3, 6, 3]
  const a = sign * 27, b = sign * 28
  const corner = [Math.min(a, b), 0, Math.min(a, b), Math.max(a, b), 5, Math.max(a, b)]
  assert.equal(create([edge], [corner]).update(0, 2, 0, true), '-1')
  assert.equal(create([[...edge.slice(0, 5), .01]], [corner]).update(0, 2, 0, true), '')
}

// Check every hidden box against an independent segment / plane intersection
// oracle for a reproducible set of camera positions on all four faces.
let state = 123
const next = () => (state = Math.imul(state, 1664525) + 1013904223 >>> 0) / 4294967296
const walls = Array.from({ length: 60 }, () =>
  [next() * 110 - 55, -1, next() * 110 - 55, next() * 8, next() * 8 + 1, next() * 8])
const boxes = Array.from({ length: 300 }, () => {
  const x = next() * 260 - 130, z = next() * 260 - 130
  return [x, 0, z, x + next() * 12, 1 + next() * 12, z + next() * 12]
})
const grid = create(walls, boxes), hidden = new Set()
let tested = 0
for (let turn = 0; turn < 32; turn++) {
  const x = next() * 70 - 35, y = 1 + next() * 5, z = next() * 70 - 35
  for (const id of grid.update(x, y, z, true).split(',').filter(Boolean).map(Number)) {
    if (id < 0) hidden.add(-id - 1)
    else hidden.delete(id - 1)
  }
  for (const index of hidden) {
    const b = boxes[index]
    for (let point = 0; point < 9; point++) {
      const dx = point === 8 ? (b[0] + b[3]) / 2 - x : b[point & 1 ? 3 : 0] - x
      const dy = point === 8 ? (b[1] + b[4]) / 2 - y : b[point & 2 ? 4 : 1] - y
      const dz = point === 8 ? (b[2] + b[5]) / 2 - z : b[point & 4 ? 5 : 2] - z
      assert.ok(walls.some(([cx, low, cz, w, high, d]) => {
        const t = (cx - x) / dx, u = (cz - z) / dz
        return (t > 0 && t < 1 && Math.abs(z + dz * t - cz) < d && y + dy * t > low && y + dy * t < high) ||
          (u > 0 && u < 1 && Math.abs(x + dx * u - cx) < w && y + dy * u > low && y + dy * u < high)
      }), 'an unobstructed ray was culled')
      tested++
    }
  }
}
assert.ok(tested > 1000)

class Context {
  canvas = { id: 'canvas' }
  TRIANGLES = 4
  QUERY_RESULT_AVAILABLE = 1
  disjoint = false
  ready = false
  deleted = 0
  getExtension(name) { return name.startsWith('EXT_disjoint') ? { GPU_DISJOINT_EXT: 2 } : null }
  getParameter(param) { return param === 2 ? this.disjoint : 'test' }
  getQuery() { return null }
  createQuery() { return {} }
  beginQuery() {}
  endQuery() {}
  getQueryParameter(q, param) { return param === this.QUERY_RESULT_AVAILABLE ? this.ready : 2500000 }
  deleteQuery() { this.deleted++ }
  viewport() {}
  drawElementsInstanced() { return 17 }
  drawArrays() {}
}
const page = { requestAnimationFrame: cb => cb(1) }
const memory = new WebAssembly.Memory({ initial: 1 })
const moduleInstance = { exports: { x: 123, of: memory } }
const wasm = { Memory: WebAssembly.Memory, instantiate: async () => moduleInstance,
  instantiateStreaming: async () => ({ instance: moduleInstance }) }
runInNewContext('(' + installProfiler + ')()', {
  window: page, WebGL2RenderingContext: Context, performance, WebAssembly: wasm
})
assert.equal(page.veilTrace.wasmBytes(), null)
assert.equal((await wasm.instantiateStreaming()).instance, moduleInstance)
assert.equal(page.veilTrace.wasmBytes(), 65536)
memory.grow(1)
assert.equal(page.veilTrace.wasmBytes(), 131072)
assert.equal(await wasm.instantiate(), moduleInstance)
const gl = new Context()
gl.viewport(0, 0, 1280, 720)
page.requestAnimationFrame(() => {})
page.requestAnimationFrame(() => {
  assert.equal(gl.drawElementsInstanced(4, 12, 0, 0, 7), 17)
  gl.viewport(0, 0, 512, 512)
  gl.drawArrays(4, 0, 6)
})
const { frames } = page.veilTrace.read()
assert.equal(frames.length, 1)
assert.equal(frames[0].triangles, 30)
assert.equal(frames[0].passes['1280x720'].triangles, 28)
assert.equal(frames[0].gpuMs, undefined)
gl.ready = true
assert.equal(page.veilTrace.read().frames[0].gpuMs, 2.5)
page.requestAnimationFrame(() => gl.drawArrays(4, 0, 3))
gl.disjoint = true
assert.equal(page.veilTrace.read().frames[1].gpuMs, undefined)
assert.equal(gl.deleted, 2)
page.veilTrace.reset()
assert.equal(page.veilTrace.read().frames.length, 0)
console.log('Verified', tested, 'occluded rays, camera cuts, gaps, cube seams and WebGL counters')

// A visible instance in a batch cannot conceal another when the camera turns.
const row = create([], [[-3,0,10,-2,2,11],[2,0,10,3,2,11],[-1,0,10,1,2,11]])
assert.equal(row.update(0, 2, 0, true, '[1,0,0,0]'), '-2')
assert.equal(row.update(0, 2, 0, true, '[-1,0,0,0]'), '-1,2')
assert.equal(row.update(0, 2, 0, false), '1')
