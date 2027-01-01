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

  // Mobile-only zero-allocation WebGL2 command deduplicator, sync IPC query cache,
  // and KHR_parallel_shader_compile non-blocking compilation.
  // Desktop is untouched.
  if (!window.veilMobile) return

  const newVao = () => ({ enabled: 0, div: new Int32Array(16), ebo: null })
  const initState = ctx => {
    const def = newVao()
    let parallel = false
    try { parallel = !!(ctx.getExtension && ctx.getExtension('KHR_parallel_shader_compile')) } catch {}
    if (parallel) stats.parallel = true
    return ctx._vc = {
      parallel,
      vao: null, vaoObj: def, defVao: def, vaos: new WeakMap(),
      prog: null, unit: 0x84C0,
      tex: new Array(128).fill(null),
      arrayBuf: null, uboBuf: null,
      uboBase: new Array(32).fill(null), uboFull: new Uint8Array(32),
      fboDraw: null, fboRead: null,
      fboStatus: new Map(), fboTex: new Set(), fboRb: new Set(),
      rb: null,
      // Tracked GL enable caps: [BLEND, CULL_FACE, DEPTH_TEST, SCISSOR_TEST, STENCIL_TEST, RASTERIZER_DISCARD, POLYGON_OFFSET_FILL, DITHER]
      // -1 = unknown, 0 = false, 1 = true. SCISSOR_TEST defaults false, DITHER defaults true.
      caps: new Int8Array([-1, -1, -1, 0, -1, -1, -1, 1]),
      depthMask: -1, cullFace: -1, frontFace: -1,
      vp0: 0, vp1: 0, vp2: -1, vp3: -1,
      sc0: 0, sc1: 0, sc2: -1, sc3: -1,
      beq0: -1, beq1: -1,
      bf0: -1, bf1: -1, bf2: -1, bf3: -1,
    }
  }
  const capSlot = cap => {
    switch (cap) {
      case 0x0BE2: return 0
      case 0x0B44: return 1
      case 0x0B71: return 2
      case 0x0C11: return 3
      case 0x0B90: return 4
      case 0x8C89: return 5
      case 0x8037: return 6
      case 0x0BD0: return 7
      default: return -1
    }
  }
  const texSlot = target => {
    switch (target) {
      case 0x0DE1: return 0
      case 0x8513: return 1
      case 0x806F: return 2
      case 0x8C1A: return 3
      default: return -1
    }
  }
  const wrap = (name, fn) => {
    const orig = gl[name]
    if (typeof orig === 'function') gl[name] = fn(orig)
  }

  wrap('bindVertexArray', orig => function (vao) {
    const st = this._vc || initState(this)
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
    const st = this._vc || initState(this)
    if (vao) {
      st.vaos.delete(vao)
      if (st.vao === vao) { st.vao = null; st.vaoObj = st.defVao }
    }
    return orig.call(this, vao)
  })
  wrap('enableVertexAttribArray', orig => function (i) {
    const st = this._vc || initState(this)
    if (i >= 0 && i < 31) {
      const bit = 1 << i
      if (st.vaoObj.enabled & bit) { stats.skipped++; return }
      st.vaoObj.enabled |= bit
    }
    return orig.call(this, i)
  })
  wrap('disableVertexAttribArray', orig => function (i) {
    const st = this._vc || initState(this)
    if (i >= 0 && i < 31) {
      const bit = 1 << i
      if (!(st.vaoObj.enabled & bit)) { stats.skipped++; return }
      st.vaoObj.enabled &= ~bit
    }
    return orig.call(this, i)
  })
  wrap('vertexAttribDivisor', orig => function (i, d) {
    const st = this._vc || initState(this)
    if (i >= 0 && i < 16) {
      if (st.vaoObj.div[i] === d) { stats.skipped++; return }
      st.vaoObj.div[i] = d
    }
    return orig.call(this, i, d)
  })

  wrap('activeTexture', orig => function (unit) {
    const st = this._vc || initState(this)
    if (unit === st.unit) { stats.skipped++; return }
    st.unit = unit
    return orig.call(this, unit)
  })
  wrap('bindTexture', orig => function (target, tex) {
    const st = this._vc || initState(this)
    const slot = texSlot(target)
    const u = st.unit - 0x84C0
    if (slot >= 0 && u >= 0 && u < 32) {
      const k = (u << 2) + slot
      const t = tex || null
      if (st.tex[k] === t) { stats.skipped++; return }
      st.tex[k] = t
    }
    return orig.call(this, target, tex)
  })
  wrap('deleteTexture', orig => function (tex) {
    const st = this._vc || initState(this)
    if (tex) {
      const arr = st.tex
      for (let i = 0; i < 128; i++) if (arr[i] === tex) arr[i] = null
      if (st.fboTex.delete(tex)) st.fboStatus.clear()
    }
    return orig.call(this, tex)
  })

  wrap('bindBuffer', orig => function (target, buf) {
    const st = this._vc || initState(this)
    const b = buf || null
    if (target === 0x8893) {
      if (st.vaoObj.ebo === b) { stats.skipped++; return }
      st.vaoObj.ebo = b
    } else if (target === 0x8892) {
      if (st.arrayBuf === b) { stats.skipped++; return }
      st.arrayBuf = b
    } else if (target === 0x8A11) {
      if (st.uboBuf === b) { stats.skipped++; return }
      st.uboBuf = b
    }
    return orig.call(this, target, buf)
  })
  wrap('bindBufferBase', orig => function (target, index, buf) {
    const st = this._vc || initState(this)
    const b = buf || null
    if (target === 0x8A11 && index >= 0 && index < 32) {
      if (st.uboBase[index] === b && st.uboFull[index] === 1 && st.uboBuf === b) {
        stats.skipped++
        return
      }
      st.uboBase[index] = b
      st.uboFull[index] = 1
      st.uboBuf = b
    } else if (target === 0x8892) {
      st.arrayBuf = b
    } else if (target === 0x8A11) {
      st.uboBuf = b
    }
    return orig.call(this, target, index, buf)
  })
  wrap('bindBufferRange', orig => function (target, index, buf, off, sz) {
    const st = this._vc || initState(this)
    const b = buf || null
    if (target === 0x8A11 && index >= 0 && index < 32) {
      st.uboBase[index] = b
      st.uboFull[index] = 0
      st.uboBuf = b
    }
    return orig.call(this, target, index, buf, off, sz)
  })
  wrap('deleteBuffer', orig => function (buf) {
    const st = this._vc || initState(this)
    if (buf) {
      if (st.arrayBuf === buf) st.arrayBuf = null
      if (st.uboBuf === buf) st.uboBuf = null
      if (st.vaoObj.ebo === buf) st.vaoObj.ebo = null
      for (let i = 0; i < 32; i++) if (st.uboBase[i] === buf) { st.uboBase[i] = null; st.uboFull[i] = 0 }
    }
    return orig.call(this, buf)
  })

  wrap('useProgram', orig => function (prog) {
    const st = this._vc || initState(this)
    const p = prog || null
    if (p === st.prog) { stats.skipped++; return }
    st.prog = p
    return orig.call(this, prog)
  })
  wrap('deleteProgram', orig => function (prog) {
    const st = this._vc || initState(this)
    if (prog && st.prog === prog) st.prog = null
    return orig.call(this, prog)
  })
  wrap('compileShader', orig => function (shader) {
    const st = this._vc || initState(this)
    if (st.parallel && shader) shader._ok = true
    return orig.call(this, shader)
  })
  wrap('getShaderParameter', orig => function (shader, pname) {
    const st = this._vc || initState(this)
    if (st.parallel && pname === 0x8B81 && shader && shader._ok) {
      stats.shaderSkips++
      return true
    }
    return orig.call(this, shader, pname)
  })
  wrap('linkProgram', orig => function (prog) {
    const st = this._vc || initState(this)
    if (prog) {
      prog._g = (prog._g || 0) + 1
      if (st.parallel) prog._ok = true
    }
    return orig.call(this, prog)
  })
  wrap('getProgramParameter', orig => function (prog, pname) {
    const st = this._vc || initState(this)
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
    const st = this._vc || initState(this)
    if (loc && loc._p === st.prog && st.prog && loc._ug === (st.prog._g || 0)) {
      if (loc._k === 1 && loc._v === v) { stats.skipped++; return }
      loc._k = 1; loc._v = v
    }
    return orig.call(this, loc, v)
  })
  wrap('uniform1i', orig => function (loc, v) {
    const st = this._vc || initState(this)
    if (loc && loc._p === st.prog && st.prog && loc._ug === (st.prog._g || 0)) {
      if (loc._k === 2 && loc._v === v) { stats.skipped++; return }
      loc._k = 2; loc._v = v
    }
    return orig.call(this, loc, v)
  })
  wrap('uniform1f', orig => function (loc, v) {
    const st = this._vc || initState(this)
    if (loc && loc._p === st.prog && st.prog && loc._ug === (st.prog._g || 0)) {
      if (loc._k === 3 && Object.is(loc._v, v)) { stats.skipped++; return }
      loc._k = 3; loc._v = v
    }
    return orig.call(this, loc, v)
  })
  wrap('uniform1uiv', orig => function (loc, data, srcOff, srcLen) {
    if (loc) loc._k = 0
    return arguments.length === 2 ? orig.call(this, loc, data) : orig.call(this, loc, data, srcOff, srcLen)
  })
  wrap('uniform1iv', orig => function (loc, data, srcOff, srcLen) {
    if (loc) loc._k = 0
    return arguments.length === 2 ? orig.call(this, loc, data) : orig.call(this, loc, data, srcOff, srcLen)
  })
  wrap('uniform1fv', orig => function (loc, data, srcOff, srcLen) {
    if (loc) loc._k = 0
    return arguments.length === 2 ? orig.call(this, loc, data) : orig.call(this, loc, data, srcOff, srcLen)
  })

  wrap('bindFramebuffer', orig => function (target, fbo) {
    const st = this._vc || initState(this)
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
    const st = this._vc || initState(this)
    if (fbo) {
      if (st.fboDraw === fbo) st.fboDraw = null
      if (st.fboRead === fbo) st.fboRead = null
      st.fboStatus.delete(fbo)
    }
    return orig.call(this, fbo)
  })
  wrap('bindRenderbuffer', orig => function (target, rb) {
    if (target === 0x8D41) (this._vc || initState(this)).rb = rb || null
    return orig.call(this, target, rb)
  })
  wrap('deleteRenderbuffer', orig => function (rb) {
    const st = this._vc || initState(this)
    if (rb) {
      if (st.rb === rb) st.rb = null
      if (st.fboRb.delete(rb)) st.fboStatus.clear()
    }
    return orig.call(this, rb)
  })
  wrap('framebufferTexture2D', orig => function (target, att, texTarget, tex, level) {
    const st = this._vc || initState(this)
    if (tex) st.fboTex.add(tex)
    st.fboStatus.clear()
    return orig.call(this, target, att, texTarget, tex, level)
  })
  wrap('framebufferTextureLayer', orig => function (target, att, tex, level, layer) {
    const st = this._vc || initState(this)
    if (tex) st.fboTex.add(tex)
    st.fboStatus.clear()
    return orig.call(this, target, att, tex, level, layer)
  })
  wrap('framebufferRenderbuffer', orig => function (target, att, rbTarget, rb) {
    const st = this._vc || initState(this)
    if (rb) st.fboRb.add(rb)
    st.fboStatus.clear()
    return orig.call(this, target, att, rbTarget, rb)
  })
  wrap('drawBuffers', orig => function (bufs) {
    const st = this._vc
    if (st) st.fboStatus.clear()
    return orig.call(this, bufs)
  })
  // Only invalidate FBO status when resizing a texture/RB actually attached to an FBO.
  const prevTexImage2D = gl.texImage2D
  gl.texImage2D = function (target, level, internalformat, a3, a4, a5, a6, a7, a8) {
    const st = this._vc
    if (st && st.fboTex.size > 0) {
      const slot = texSlot(target === 0x0DE1 ? 0x0DE1 : (target >= 0x8515 && target <= 0x851A ? 0x8513 : target))
      const u = st.unit - 0x84C0
      if (slot >= 0 && u >= 0 && u < 32) {
        const cur = st.tex[(u << 2) + slot]
        if (cur && st.fboTex.has(cur)) st.fboStatus.clear()
      }
    }
    return arguments.length === 9
      ? prevTexImage2D.call(this, target, level, internalformat, a3, a4, a5, a6, a7, a8)
      : prevTexImage2D.apply(this, arguments)
  }
  wrap('texStorage2D', orig => function (target, levels, fmt, w, h) {
    const st = this._vc
    if (st && st.fboTex.size > 0) {
      const slot = texSlot(target)
      const u = st.unit - 0x84C0
      if (slot >= 0 && u >= 0 && u < 32) {
        const cur = st.tex[(u << 2) + slot]
        if (cur && st.fboTex.has(cur)) st.fboStatus.clear()
      }
    }
    return orig.call(this, target, levels, fmt, w, h)
  })
  wrap('renderbufferStorage', orig => function (target, fmt, w, h) {
    const st = this._vc
    if (st && st.rb && st.fboRb.has(st.rb)) st.fboStatus.clear()
    return orig.call(this, target, fmt, w, h)
  })
  wrap('renderbufferStorageMultisample', orig => function (target, samples, fmt, w, h) {
    const st = this._vc
    if (st && st.rb && st.fboRb.has(st.rb)) st.fboStatus.clear()
    return orig.call(this, target, samples, fmt, w, h)
  })
  wrap('checkFramebufferStatus', orig => function (target) {
    const st = this._vc || initState(this)
    const fbo = target === 0x8CA8 ? st.fboRead : st.fboDraw
    if (!fbo) { stats.skipped++; return 0x8CD5 }
    if (st.fboStatus.get(fbo) === 0x8CD5) { stats.skipped++; return 0x8CD5 }
    const res = orig.call(this, target)
    if (res === 0x8CD5) st.fboStatus.set(fbo, 0x8CD5)
    return res
  })

  wrap('enable', orig => function (cap) {
    const s = capSlot(cap)
    if (s >= 0) {
      const st = this._vc || initState(this)
      if (st.caps[s] === 1) { stats.skipped++; return }
      st.caps[s] = 1
    }
    return orig.call(this, cap)
  })
  wrap('disable', orig => function (cap) {
    const s = capSlot(cap)
    if (s >= 0) {
      const st = this._vc || initState(this)
      if (st.caps[s] === 0) { stats.skipped++; return }
      st.caps[s] = 0
    }
    return orig.call(this, cap)
  })
  wrap('depthMask', orig => function (flag) {
    const st = this._vc || initState(this), b = flag ? 1 : 0
    if (st.depthMask === b) { stats.skipped++; return }
    st.depthMask = b
    return orig.call(this, flag)
  })
  wrap('cullFace', orig => function (mode) {
    const st = this._vc || initState(this)
    if (st.cullFace === mode) { stats.skipped++; return }
    st.cullFace = mode
    return orig.call(this, mode)
  })
  wrap('frontFace', orig => function (mode) {
    const st = this._vc || initState(this)
    if (st.frontFace === mode) { stats.skipped++; return }
    st.frontFace = mode
    return orig.call(this, mode)
  })
  wrap('viewport', orig => function (x, y, w, h) {
    const st = this._vc || initState(this)
    if (st.vp0 === x && st.vp1 === y && st.vp2 === w && st.vp3 === h) { stats.skipped++; return }
    st.vp0 = x; st.vp1 = y; st.vp2 = w; st.vp3 = h
    return orig.call(this, x, y, w, h)
  })
  wrap('scissor', orig => function (x, y, w, h) {
    const st = this._vc || initState(this)
    if (st.sc0 === x && st.sc1 === y && st.sc2 === w && st.sc3 === h) { stats.skipped++; return }
    st.sc0 = x; st.sc1 = y; st.sc2 = w; st.sc3 = h
    return orig.call(this, x, y, w, h)
  })
  wrap('blendEquation', orig => function (m) {
    const st = this._vc || initState(this)
    if (st.beq0 === m && st.beq1 === m) { stats.skipped++; return }
    st.beq0 = m; st.beq1 = m
    return orig.call(this, m)
  })
  wrap('blendEquationSeparate', orig => function (rgb, a) {
    const st = this._vc || initState(this)
    if (st.beq0 === rgb && st.beq1 === a) { stats.skipped++; return }
    st.beq0 = rgb; st.beq1 = a
    return orig.call(this, rgb, a)
  })
  wrap('blendFunc', orig => function (s, d) {
    const st = this._vc || initState(this)
    if (st.bf0 === s && st.bf1 === d && st.bf2 === s && st.bf3 === d) { stats.skipped++; return }
    st.bf0 = s; st.bf1 = d; st.bf2 = s; st.bf3 = d
    return orig.call(this, s, d)
  })
  wrap('blendFuncSeparate', orig => function (sr, dr, sa, da) {
    const st = this._vc || initState(this)
    if (st.bf0 === sr && st.bf1 === dr && st.bf2 === sa && st.bf3 === da) { stats.skipped++; return }
    st.bf0 = sr; st.bf1 = dr; st.bf2 = sa; st.bf3 = da
    return orig.call(this, sr, dr, sa, da)
  })
  wrap('getParameter', orig => function (pname) {
    const st = this._vc || initState(this)
    if (pname === 0x0C11) { stats.skipped++; return st.caps[3] === 1 }
    if (pname === 0x8CA6) { stats.skipped++; return st.fboDraw }
    if (pname === 0x8CAA) { stats.skipped++; return st.fboRead }
    if (pname === 0x8B8D) { stats.skipped++; return st.prog }
    if (pname === 0x8894) { stats.skipped++; return st.arrayBuf }
    if (pname === 0x84E0) { stats.skipped++; return st.unit }
    if (pname === 0x8CA7) { stats.skipped++; return st.rb }
    if (pname === 0x8069) {
      const u = st.unit - 0x84C0
      if (u >= 0 && u < 32) { stats.skipped++; return st.tex[u << 2] }
    }
    return orig.call(this, pname)
  })
})()
