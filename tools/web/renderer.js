// Adapted from Wanderlust's renderer.js for the official Godot 4.7 GLES3 shaders.
// Leave unfamiliar shaders untouched. Check veilRenderer.strange after engine updates.
(() => {
  if (!window.WebGL2RenderingContext) return
  const gl = WebGL2RenderingContext.prototype
  const stats = window.veilRenderer = { light: 0, colour: 0, shade: 0, corners: 0, bright: 0, strange: 0, skipped: 0, parallel: false, shaderSkips: 0 }
  const base = 'frag_color.rgb *= exposure;'
  const sun = 'additive_light_color *= exposure;'
  const last = 'frag_color.rgb += additive_light_color;'
  const main = 'void main() {'
  const colour = 'instance_color.zw = unpackHalf2x16(instance_color_custom_data_input.y);'
  const bias = 'vec3 base_normal_bias = normalize(normal_interp) * (1.0 - max(0.0, dot(directional_shadows[directional_shadow_index].direction, -normalize(normal_interp))));'
  const source = gl.shaderSource
  gl.shaderSource = function (shader, text) {
    const once = (...parts) => parts.every(part => text.split(part).length === 2) || (stats.strange++, false)
    // Custom data without instance colours arrives with zeroed colour channels.
    if (text.includes(colour) && once(colour)) {
      stats.colour++
      text = text.replace(colour, `${colour}
if (instance_color_custom_data_input.x == 0u && instance_color_custom_data_input.y == 0u) instance_color = vec4(1.0);`)
    }
    // Sum linear light before mapping the sun and base pass to screen colours.
    if (text.includes(last) && once(base, sun, last, main)) {
      stats.light++
      text = text.replace(main, `vec3 veil_base = vec3(0.0);\n${main}`)
        .replace(base, `veil_base = frag_color.rgb;\n${base}`)
        .replace(sun, `#ifdef BASE_PASS\nadditive_light_color += veil_base;\n#endif\n${sun}`)
        .replace(last, `#ifdef BASE_PASS\nfrag_color.rgb = additive_light_color;\n#else\n${last}\n#endif`)
    }
    if (text.includes(bias) && once(bias)) {
      stats.shade++
      text = text.replace(bias, `vec3 veil_normal = dot(normal_interp, vertex_interp) > 0.0 ? -normal_interp : normal_interp;\n${bias.replaceAll('normal_interp', 'veil_normal')}`)
    }
    return source.call(this, shader, text)
  }
  // CUSTOM0..3: the engine counted 32-bit words. Keep the actual byte stride.
  const pointer = gl.vertexAttribPointer
  gl.vertexAttribPointer = function (index, size, type, normalized, stride, offset) {
    const slot = index % 16
    if (slot >= 6 && slot <= 9 && size < 3 && [gl.BYTE, gl.UNSIGNED_BYTE, gl.HALF_FLOAT].includes(type)) {
      stats.corners++
      size = type === gl.HALF_FLOAT ? size * 2 : 4
    }
    return pointer.call(this, index, size, type, normalized, stride, offset)
  }
  // Preserve highlights in the smaller, pre-tonemap target on dense displays.
  function format(ctx, kind, width) {
    if (kind !== gl.RGB10_A2 || !width || width > ctx.canvas.width * .75 || devicePixelRatio <= 1) return kind
    const samples = type => Math.max(0, ...ctx.getInternalformatParameter(gl.RENDERBUFFER, type, gl.SAMPLES))
    if (!ctx.getExtension('EXT_color_buffer_float') || samples(gl.RGBA16F) < samples(kind)) return kind
    stats.bright++
    return gl.RGBA16F
  }
  const image = gl.texImage2D, storage = gl.renderbufferStorageMultisample
  gl.texImage2D = function (...args) {
    if (args.length === 9 && args[0] === gl.TEXTURE_2D && !args[8] && format(this, args[2], args[3]) !== args[2]) {
      args[2] = gl.RGBA16F
      args[6] = gl.RGBA
      args[7] = gl.HALF_FLOAT
    }
    return image.apply(this, args)
  }
  gl.renderbufferStorageMultisample = function (target, samples, kind, width, height) {
    return storage.call(this, target, samples, format(this, kind, width), width, height)
  }

  // Mobile-only WebGL2 command deduplication and synchronous IPC query cache.
  // Safari/WebKit sends every WebGL call across IPC to the GPU process; skipping
  // redundant VAO, bind, state, scalar-uniform, getParameter and checkFramebufferStatus
  // calls slashes command volume and stalls without altering rendered output.
  if (!window.veilMobile) return

  const TEX_SLOTS = { 0x0DE1: 0, 0x8513: 1, 0x806F: 2, 0x8C1A: 3 }
  const TRACKED_CAPS = new Set([0x0BE2, 0x0B44, 0x0B71, 0x0C11, 0x0B90, 0x8C89, 0x8037, 0x0BD0])
  const newVao = () => ({ enabled: 0, div: new Int32Array(16), ptrs: new Array(16), ebo: null })
  const stateOf = ctx => {
    let st = ctx._vc
    if (st) return st
    const def = newVao()
    let parallel = false
    try { parallel = !!(ctx.getExtension && ctx.getExtension('KHR_parallel_shader_compile')) } catch {}
    if (parallel) stats.parallel = true
    st = ctx._vc = {
      parallel,
      vao: null, vaoObj: def, defVao: def, vaos: new WeakMap(),
      prog: null, unit: 0x84C0,
      tex: new Array(128).fill(null),
      bufs: Object.create(null),
      uboBase: new Array(32).fill(null), uboFull: new Uint8Array(32),
      fboDraw: null, fboRead: null, fboStatus: new WeakMap(),
      rb: null,
      caps: { 0x0BD0: true, 0x0C11: false },
      depthMask: undefined, cullFace: undefined, frontFace: undefined,
      vp: [0, 0, -1, -1], sc: [0, 0, -1, -1],
      blendEq: [-1, -1], blendFn: [-1, -1, -1, -1],
    }
    return st
  }
  const dropFboCache = ctx => { if (ctx._vc) ctx._vc.fboStatus = new WeakMap() }
  const wrap = (name, fn) => {
    const orig = gl[name]
    if (typeof orig === 'function') gl[name] = fn(orig)
  }

  wrap('bindVertexArray', orig => function (vao) {
    const st = stateOf(this)
    const v = vao || null
    if (v === st.vao) { stats.skipped++; return }
    st.vao = v
    if (!v) st.vaoObj = st.defVao
    else {
      let o = st.vaos.get(v)
      if (!o) st.vaos.set(v, o = newVao())
      st.vaoObj = o
    }
    return orig.call(this, vao)
  })
  wrap('deleteVertexArray', orig => function (vao) {
    const st = stateOf(this)
    if (vao) {
      st.vaos.delete(vao)
      if (st.vao === vao) { st.vao = null; st.vaoObj = st.defVao }
    }
    return orig.call(this, vao)
  })
  wrap('enableVertexAttribArray', orig => function (i) {
    const st = stateOf(this)
    if (i >= 0 && i < 31) {
      const bit = 1 << i
      if (st.vaoObj.enabled & bit) { stats.skipped++; return }
      st.vaoObj.enabled |= bit
    }
    return orig.call(this, i)
  })
  wrap('disableVertexAttribArray', orig => function (i) {
    const st = stateOf(this)
    if (i >= 0 && i < 31) {
      const bit = 1 << i
      if (!(st.vaoObj.enabled & bit)) { stats.skipped++; return }
      st.vaoObj.enabled &= ~bit
    }
    return orig.call(this, i)
  })
  wrap('vertexAttribDivisor', orig => function (i, d) {
    const st = stateOf(this)
    if (i >= 0 && i < 16) {
      if (st.vaoObj.div[i] === d) { stats.skipped++; return }
      st.vaoObj.div[i] = d
    }
    return orig.call(this, i, d)
  })
  // Wrap the already-patched vertexAttribPointer so CUSTOM0..3 fixup runs first.
  const fixedPointer = gl.vertexAttribPointer
  gl.vertexAttribPointer = function (index, size, type, normalized, stride, offset) {
    const slot = index % 16
    let adjSize = size
    if (slot >= 6 && slot <= 9 && adjSize < 3 && [gl.BYTE, gl.UNSIGNED_BYTE, gl.HALF_FLOAT].includes(type)) {
      adjSize = type === gl.HALF_FLOAT ? adjSize * 2 : 4
    }
    const st = stateOf(this)
    if (index >= 0 && index < 16) {
      const buf = st.bufs[0x8892] || null
      const nb = !!normalized
      const p = st.vaoObj.ptrs[index]
      if (p && p[0] === buf && p[1] === adjSize && p[2] === type && p[3] === nb && p[4] === stride && p[5] === offset && p[6] === 0) {
        stats.skipped++
        return
      }
      st.vaoObj.ptrs[index] = [buf, adjSize, type, nb, stride, offset, 0]
    }
    return fixedPointer.call(this, index, size, type, normalized, stride, offset)
  }
  wrap('vertexAttribIPointer', orig => function (index, size, type, stride, offset) {
    const st = stateOf(this)
    if (index >= 0 && index < 16) {
      const buf = st.bufs[0x8892] || null
      const p = st.vaoObj.ptrs[index]
      if (p && p[0] === buf && p[1] === size && p[2] === type && p[3] === false && p[4] === stride && p[5] === offset && p[6] === 1) {
        stats.skipped++
        return
      }
      st.vaoObj.ptrs[index] = [buf, size, type, false, stride, offset, 1]
    }
    return orig.call(this, index, size, type, stride, offset)
  })

  wrap('activeTexture', orig => function (unit) {
    const st = stateOf(this)
    if (unit === st.unit) { stats.skipped++; return }
    st.unit = unit
    return orig.call(this, unit)
  })
  wrap('bindTexture', orig => function (target, tex) {
    const st = stateOf(this)
    const slot = TEX_SLOTS[target]
    const u = st.unit - 0x84C0
    if (slot !== undefined && u >= 0 && u < 32) {
      const k = u * 4 + slot
      const t = tex || null
      if (st.tex[k] === t) { stats.skipped++; return }
      st.tex[k] = t
    }
    return orig.call(this, target, tex)
  })
  wrap('deleteTexture', orig => function (tex) {
    const st = stateOf(this)
    if (tex) {
      for (let i = 0; i < st.tex.length; i++) if (st.tex[i] === tex) st.tex[i] = null
      dropFboCache(this)
    }
    return orig.call(this, tex)
  })

  wrap('bindBuffer', orig => function (target, buf) {
    const st = stateOf(this)
    const b = buf || null
    if (target === 0x8893) {
      if (st.vaoObj.ebo === b) { stats.skipped++; return }
      st.vaoObj.ebo = b
    } else if (target === 0x8892 || target === 0x8A11) {
      if (st.bufs[target] === b) { stats.skipped++; return }
      st.bufs[target] = b
    }
    return orig.call(this, target, buf)
  })
  wrap('bindBufferBase', orig => function (target, index, buf) {
    const st = stateOf(this)
    const b = buf || null
    if (target === 0x8A11 && index >= 0 && index < 32) {
      if (st.uboBase[index] === b && st.uboFull[index] === 1 && st.bufs[0x8A11] === b) {
        stats.skipped++
        return
      }
      st.uboBase[index] = b
      st.uboFull[index] = 1
      st.bufs[0x8A11] = b
    } else if (target === 0x8892 || target === 0x8A11) {
      st.bufs[target] = b
    }
    return orig.call(this, target, index, buf)
  })
  wrap('bindBufferRange', orig => function (target, index, buf, off, sz) {
    const st = stateOf(this)
    const b = buf || null
    if (target === 0x8A11 && index >= 0 && index < 32) {
      st.uboBase[index] = b
      st.uboFull[index] = 0
      st.bufs[0x8A11] = b
    }
    return orig.call(this, target, index, buf, off, sz)
  })
  wrap('deleteBuffer', orig => function (buf) {
    const st = stateOf(this)
    if (buf) {
      if (st.bufs[0x8892] === buf) st.bufs[0x8892] = null
      if (st.bufs[0x8A11] === buf) st.bufs[0x8A11] = null
      if (st.vaoObj.ebo === buf) st.vaoObj.ebo = null
      for (let i = 0; i < 32; i++) if (st.uboBase[i] === buf) { st.uboBase[i] = null; st.uboFull[i] = 0 }
      for (let i = 0; i < 16; i++) if (st.vaoObj.ptrs[i]?.[0] === buf) st.vaoObj.ptrs[i] = null
    }
    return orig.call(this, buf)
  })

  wrap('useProgram', orig => function (prog) {
    const st = stateOf(this)
    const p = prog || null
    if (p === st.prog) { stats.skipped++; return }
    st.prog = p
    return orig.call(this, prog)
  })
  wrap('deleteProgram', orig => function (prog) {
    const st = stateOf(this)
    if (prog && st.prog === prog) st.prog = null
    return orig.call(this, prog)
  })
  wrap('compileShader', orig => function (shader) {
    const st = stateOf(this)
    if (st.parallel && shader) shader._ok = true
    return orig.call(this, shader)
  })
  wrap('getShaderParameter', orig => function (shader, pname) {
    const st = stateOf(this)
    if (st.parallel && pname === 0x8B81 && shader && shader._ok) {
      stats.shaderSkips++
      return true
    }
    return orig.call(this, shader, pname)
  })
  wrap('linkProgram', orig => function (prog) {
    const st = stateOf(this)
    if (prog) {
      prog._g = (prog._g || 0) + 1
      if (st.parallel) prog._ok = true
    }
    return orig.call(this, prog)
  })
  wrap('getProgramParameter', orig => function (prog, pname) {
    const st = stateOf(this)
    if (st.parallel && pname === 0x8B82 && prog && prog._ok) {
      stats.shaderSkips++
      return true
    }
    return orig.call(this, prog, pname)
  })
  wrap('getUniformLocation', orig => function (prog, name) {
    const loc = orig.call(this, prog, name)
    if (loc && prog) { loc._p = prog; loc._ug = prog._g || 0; loc._k = 0 }
    return loc
  })
  wrap('uniform1ui', orig => function (loc, v) {
    const st = stateOf(this)
    if (loc && loc._p === st.prog && st.prog && loc._ug === (st.prog._g || 0)) {
      if (loc._k === 1 && loc._v === v) { stats.skipped++; return }
      loc._k = 1; loc._v = v
    }
    return orig.call(this, loc, v)
  })
  wrap('uniform1i', orig => function (loc, v) {
    const st = stateOf(this)
    if (loc && loc._p === st.prog && st.prog && loc._ug === (st.prog._g || 0)) {
      if (loc._k === 2 && loc._v === v) { stats.skipped++; return }
      loc._k = 2; loc._v = v
    }
    return orig.call(this, loc, v)
  })
  wrap('uniform1f', orig => function (loc, v) {
    const st = stateOf(this)
    if (loc && loc._p === st.prog && st.prog && loc._ug === (st.prog._g || 0)) {
      if (loc._k === 3 && Object.is(loc._v, v)) { stats.skipped++; return }
      loc._k = 3; loc._v = v
    }
    return orig.call(this, loc, v)
  })
  for (const uvec of ['uniform1uiv', 'uniform1iv', 'uniform1fv']) {
    wrap(uvec, orig => function (loc, ...rest) {
      if (loc) loc._k = 0
      return orig.call(this, loc, ...rest)
    })
  }

  wrap('bindFramebuffer', orig => function (target, fbo) {
    const st = stateOf(this)
    const f = fbo || null
    if (target === 0x8D40) {
      if (st.fboDraw === f && st.fboRead === f) { stats.skipped++; return }
      st.fboDraw = f; st.fboRead = f
    } else if (target === 0x8CA9) {
      if (st.fboDraw === f) { stats.skipped++; return }
      st.fboDraw = f
    } else if (target === 0x8CA8) {
      if (st.fboRead === f) { stats.skipped++; return }
      st.fboRead = f
    }
    return orig.call(this, target, fbo)
  })
  wrap('deleteFramebuffer', orig => function (fbo) {
    const st = stateOf(this)
    if (fbo) {
      if (st.fboDraw === fbo) st.fboDraw = null
      if (st.fboRead === fbo) st.fboRead = null
      st.fboStatus.delete(fbo)
    }
    return orig.call(this, fbo)
  })
  wrap('bindRenderbuffer', orig => function (target, rb) {
    if (target === 0x8D41) stateOf(this).rb = rb || null
    return orig.call(this, target, rb)
  })
  wrap('deleteRenderbuffer', orig => function (rb) {
    const st = stateOf(this)
    if (rb) {
      if (st.rb === rb) st.rb = null
      dropFboCache(this)
    }
    return orig.call(this, rb)
  })
  for (const fboMut of ['framebufferTexture2D', 'framebufferRenderbuffer', 'framebufferTextureLayer', 'drawBuffers', 'texImage2D', 'texStorage2D', 'renderbufferStorage', 'renderbufferStorageMultisample']) {
    wrap(fboMut, orig => function (...a) {
      dropFboCache(this)
      return orig.apply(this, a)
    })
  }
  wrap('checkFramebufferStatus', orig => function (target) {
    const st = stateOf(this)
    const fbo = target === 0x8CA8 ? st.fboRead : st.fboDraw
    if (!fbo) { stats.skipped++; return 0x8CD5 }
    if (st.fboStatus.get(fbo) === 0x8CD5) { stats.skipped++; return 0x8CD5 }
    const res = orig.call(this, target)
    if (res === 0x8CD5) st.fboStatus.set(fbo, 0x8CD5)
    return res
  })

  wrap('enable', orig => function (cap) {
    if (TRACKED_CAPS.has(cap)) {
      const st = stateOf(this)
      if (st.caps[cap] === true) { stats.skipped++; return }
      st.caps[cap] = true
    }
    return orig.call(this, cap)
  })
  wrap('disable', orig => function (cap) {
    if (TRACKED_CAPS.has(cap)) {
      const st = stateOf(this)
      if (st.caps[cap] === false) { stats.skipped++; return }
      st.caps[cap] = false
    }
    return orig.call(this, cap)
  })
  wrap('depthMask', orig => function (flag) {
    const st = stateOf(this), b = !!flag
    if (st.depthMask === b) { stats.skipped++; return }
    st.depthMask = b
    return orig.call(this, flag)
  })
  wrap('cullFace', orig => function (mode) {
    const st = stateOf(this)
    if (st.cullFace === mode) { stats.skipped++; return }
    st.cullFace = mode
    return orig.call(this, mode)
  })
  wrap('frontFace', orig => function (mode) {
    const st = stateOf(this)
    if (st.frontFace === mode) { stats.skipped++; return }
    st.frontFace = mode
    return orig.call(this, mode)
  })
  wrap('viewport', orig => function (x, y, w, h) {
    const st = stateOf(this), v = st.vp
    if (v[0] === x && v[1] === y && v[2] === w && v[3] === h) { stats.skipped++; return }
    v[0] = x; v[1] = y; v[2] = w; v[3] = h
    return orig.call(this, x, y, w, h)
  })
  wrap('scissor', orig => function (x, y, w, h) {
    const st = stateOf(this), v = st.sc
    if (v[0] === x && v[1] === y && v[2] === w && v[3] === h) { stats.skipped++; return }
    v[0] = x; v[1] = y; v[2] = w; v[3] = h
    return orig.call(this, x, y, w, h)
  })
  wrap('blendEquation', orig => function (m) {
    const st = stateOf(this), e = st.blendEq
    if (e[0] === m && e[1] === m) { stats.skipped++; return }
    e[0] = m; e[1] = m
    return orig.call(this, m)
  })
  wrap('blendEquationSeparate', orig => function (rgb, a) {
    const st = stateOf(this), e = st.blendEq
    if (e[0] === rgb && e[1] === a) { stats.skipped++; return }
    e[0] = rgb; e[1] = a
    return orig.call(this, rgb, a)
  })
  wrap('blendFunc', orig => function (s, d) {
    const st = stateOf(this), f = st.blendFn
    if (f[0] === s && f[1] === d && f[2] === s && f[3] === d) { stats.skipped++; return }
    f[0] = s; f[1] = d; f[2] = s; f[3] = d
    return orig.call(this, s, d)
  })
  wrap('blendFuncSeparate', orig => function (sr, dr, sa, da) {
    const st = stateOf(this), f = st.blendFn
    if (f[0] === sr && f[1] === dr && f[2] === sa && f[3] === da) { stats.skipped++; return }
    f[0] = sr; f[1] = dr; f[2] = sa; f[3] = da
    return orig.call(this, sr, dr, sa, da)
  })
  wrap('getParameter', orig => function (pname) {
    const st = stateOf(this)
    if (pname === 0x0C11) { stats.skipped++; return !!st.caps[0x0C11] }
    if (pname === 0x8CA6) { stats.skipped++; return st.fboDraw }
    if (pname === 0x8CAA) { stats.skipped++; return st.fboRead }
    if (pname === 0x8B8D) { stats.skipped++; return st.prog }
    if (pname === 0x8894) { stats.skipped++; return st.bufs[0x8892] || null }
    if (pname === 0x84E0) { stats.skipped++; return st.unit }
    if (pname === 0x8CA7) { stats.skipped++; return st.rb }
    if (pname === 0x8069) {
      const u = st.unit - 0x84C0
      if (u >= 0 && u < 32) { stats.skipped++; return st.tex[u * 4] || null }
    }
    return orig.call(this, pname)
  })
})()
