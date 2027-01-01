// Adapted from Wanderlust's renderer.js for the official Godot 4.7 GLES3 shaders.
// Leave unfamiliar shaders untouched. Check veilRenderer.strange after engine updates.
(() => {
  if (!window.WebGL2RenderingContext) return
  const gl = WebGL2RenderingContext.prototype
  const stats = window.veilRenderer = { light: 0, colour: 0, shade: 0, corners: 0, bright: 0, strange: 0 }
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
  // Keep RGB10_A2 on phones to halve color renderbuffer VRAM and bandwidth.
  function format(ctx, kind, width) {
    if (window.veilMobile || kind !== gl.RGB10_A2 || !width || width > ctx.canvas.width * .75 || devicePixelRatio <= 1) return kind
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
})()
