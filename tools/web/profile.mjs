// Injected by bench.mjs in a throwaway profile only. Count the commands in
// Godot's animation callback rather than counting unrelated page callbacks.
export function installProfiler() {
  const proto = WebGL2RenderingContext.prototype
  // Godot exports its linear memory under a minified name. Read the
  // current buffer on demand because memory.grow replaces the old one.
  let memory
  for (const method of ['instantiate', 'instantiateStreaming']) {
    const original = WebAssembly[method]
    if (!original) continue
    WebAssembly[method] = async function (...args) {
      const result = await original.apply(this, args)
      for (const value of Object.values((result.instance ?? result).exports)) {
        if (value instanceof WebAssembly.Memory) memory = value
      }
      return result
    }
  }
  const frames = []
  let current, viewport = 'default', renderer, timer, context
  const pending = []
  function poll() {
    if (!timer || !pending.length) return
    const gl = context
    const disjoint = gl.getParameter(timer.GPU_DISJOINT_EXT)
    while (pending.length) {
      const [q, frame] = pending[0]
      if (!disjoint && !gl.getQueryParameter(q, gl.QUERY_RESULT_AVAILABLE)) break
      if (!disjoint) frame.gpuMs = gl.getQueryParameter(q, gl.QUERY_RESULT) / 1e6
      gl.deleteQuery(q)
      pending.shift()
    }
  }
  function wrap(name, observe) {
    const original = proto[name]
    proto[name] = function (...args) {
      observe(this, args)
      return original.apply(this, args)
    }
  }
  wrap('viewport', (gl, args) => {
    viewport = args[2] + 'x' + args[3]
    if (context || gl.canvas.id !== 'canvas') return
    context = gl
    const info = gl.getExtension('WEBGL_debug_renderer_info')
    renderer = gl.getParameter(info ? info.UNMASKED_RENDERER_WEBGL : gl.RENDERER)
    timer = gl.getExtension('EXT_disjoint_timer_query_webgl2')
  })
  for (const name of ['drawElements', 'drawArrays', 'drawElementsInstanced', 'drawArraysInstanced']) {
    const index = name.startsWith('drawElements') ? 1 : 2
    const instanced = name.endsWith('Instanced')
    wrap(name, (gl, args) => {
      if (!current || gl !== context) return
      const pass = current.passes[viewport] ??= { draws: 0, triangles: 0, largest: 0 }
      const count = args[index]
      const size = args[0] === gl.TRIANGLES ? Math.floor(count / 3)
        : args[0] === gl.TRIANGLE_STRIP || args[0] === gl.TRIANGLE_FAN ? Math.max(0, count - 2) : 0
      const n = size * (instanced ? args.at(-1) : 1)
      pass.draws++
      pass.triangles += n
      pass.largest = Math.max(pass.largest, n)
      current.draws++
      current.triangles += n
      if (current.draws === 1) {
        current.beforeDrawMs = performance.now() - current.start
        if (timer && pending.length < 8 && !gl.getQuery(timer.TIME_ELAPSED_EXT, gl.CURRENT_QUERY)) {
          const q = gl.createQuery()
          if (q) {
            gl.beginQuery(timer.TIME_ELAPSED_EXT, q)
            current.query = q
          }
        }
      }
    })
  }
  for (const name of ['linkProgram', 'useProgram', 'blitFramebuffer', 'readPixels', 'bufferSubData']) {
    wrap(name, gl => { if (current && gl === context) current[name]++ })
  }
  const request = window.requestAnimationFrame.bind(window)
  window.requestAnimationFrame = callback => request(now => {
    poll()
    current = { start: performance.now(), draws: 0, triangles: 0, passes: {},
      linkProgram: 0, useProgram: 0, blitFramebuffer: 0, readPixels: 0, bufferSubData: 0 }
    try { return callback(now) } finally {
      if (current.query) {
        context.endQuery(timer.TIME_ELAPSED_EXT)
        pending.push([current.query, current])
        delete current.query
      }
      if (current.draws) {
        current.callbackMs = performance.now() - current.start
        if (frames.length < 3600) frames.push(current)
      }
      current = null
    }
  })
  window.veilTrace = {
    reset() { frames.length = 0 },
    wasmBytes() { return memory?.buffer.byteLength ?? null },
    read() { poll(); return { renderer, timer: !!timer, frames } }
  }
}
