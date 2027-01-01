// A conservative substitute for Godot's unavailable Web occlusion culler.
// The four horizontal cube faces cover every camera rotation. Each bin holds
// slopes guaranteed blocked across its ENTIRE width by solid building boxes.
// No previous-frame depth, readback, raster resolution or camera lag.
window.veilOcclusion = {
  create(source) {
    const [walls, bounds] = JSON.parse(source)
    const width = window.veilMobile ? 256 : 512
    const ranges = [5, 9, 12, 16, 20, 24, 32, 40, 48, 64, 96, 144, 192]
    const stride = 4 * width
    const top = new Float32Array(stride * ranges.length)
    const bottom = new Float32Array(top.length)
    const count = bounds.length / 6
    const hidden = new Uint8Array(count)
    // Per-box occlusion cache for the current (x, y, z): 0=unknown, 1=open, 2=occluded.
    // The 4-face cube horizon depends only on camera position, not rotation.
    const occState = new Uint8Array(count)
    let hasGrid = false, lastX = NaN, lastY = NaN, lastZ = NaN

    // Use the centre cross-section of an oriented box, never its enclosing
    // AABB. Each wall straddles eye height, so their vertical spans overlap.
    function wall(face, offset, depth, radius, low, high) {
      if (depth < 1 || depth > ranges[ranges.length - 1] || Math.abs(offset) >= depth + radius) return
      const scale = width * .5 / depth
      const start = Math.max(0, Math.ceil((offset - radius) * scale + width / 2))
      const end = Math.min(width, Math.floor((offset + radius) * scale + width / 2))
      const hi = high / depth, lo = low / depth
      for (let tier = 0; tier < ranges.length; tier++) {
        if (depth > ranges[tier]) continue
        const base = tier * stride + face * width
        for (let j = base + start; j < base + end; j++) {
          if (top[j] < hi) top[j] = hi
          if (bottom[j] > lo) bottom[j] = lo
        }
        break
      }
    }

    // Project an enclosing rectangle, rounding OUT to cover every touched
    // bin. The entire tier must be closer than the nearest point on the box.
    function covered(face, left, right, near, far, low, high) {
      if (far <= 0 || left > far || right < -far) return true
      let tier = ranges.length - 1
      while (tier >= 0 && near <= ranges[tier]) tier--
      if (tier < 0) return false
      const start = Math.max(0, Math.floor((1 + left / (left < 0 ? near : far)) * width / 2))
      const end = Math.min(width, Math.ceil((1 + right / (right > 0 ? near : far)) * width / 2))
      if (start >= end) return false
      const base = tier * stride + face * width
      const hi = Math.max(0, high) / near, lo = Math.min(0, low) / near
      for (let j = base + start; j < base + end; j++) {
        if (top[j] <= hi || bottom[j] >= lo) return false
      }
      return true
    }

    return {
      update(x, y, z, active, planes = '') {
        // Godot supplies outward planes in world space. Only reject when
        // the *closest* corner is outside a plane. Keep intersecting boxes.
        const clip = active && planes ? JSON.parse(planes) : null
        const changes = []
        if (active) {
          const dx0 = x - lastX, dy0 = y - lastY, dz0 = z - lastZ
          const moved = !hasGrid || (window.veilMobile ? (dx0 * dx0 + dy0 * dy0 + dz0 * dz0 > 0.12) : (dx0 !== 0 || dy0 !== 0 || dz0 !== 0))
          if (moved) {
            hasGrid = true
            lastX = x; lastY = y; lastZ = z
            occState.fill(0)
            top.fill(0)
            bottom.fill(0)
            for (let i = 0; i < walls.length; i += 6) {
              const low = walls[i + 1] - y, high = walls[i + 4] - y
              if (low >= 0 || high <= 0) continue
              const dx = walls[i] - x, dz = walls[i + 2] - z
              wall(dz > 0 ? 0 : 1, dx, Math.abs(dz), walls[i + 3], low, high)
              wall(dx > 0 ? 2 : 3, dz, Math.abs(dx), walls[i + 5], low, high)
            }
            // Each more distant tier includes every wall in front of it.
            for (let j = stride; j < top.length; j++) {
              if (top[j] < top[j - stride]) top[j] = top[j - stride]
              if (bottom[j] > bottom[j - stride]) bottom[j] = bottom[j - stride]
            }
          }
        }
        const pad = window.veilMobile ? 0.45 : 0.05
        for (let i = 0, j = 0; i < bounds.length; i += 6, j++) {
          let outside = false
          if (clip) {
            for (let p = 0; p < clip.length; p += 4) {
              const a = clip[p], b = clip[p+1], c = clip[p+2]
              if (a * bounds[i + (a < 0 ? 3 : 0)] +
                  b * bounds[i + (b < 0 ? 4 : 1)] +
                  c * bounds[i + (c < 0 ? 5 : 2)] > clip[p+3] + pad) {
                outside = true
                break
              }
            }
          }
          let hide = outside
          if (!hide && active) {
            let occ = occState[j]
            if (occ === 0) {
              const x0 = bounds[i] - x, x1 = bounds[i + 3] - x
              const z0 = bounds[i + 2] - z, z1 = bounds[i + 5] - z
              const low = bounds[i + 1] - y, high = bounds[i + 4] - y
              occ = (covered(0, x0, x1, z0, z1, low, high)
                && covered(1, x0, x1, -z1, -z0, low, high)
                && covered(2, z0, z1, x0, x1, low, high)
                && covered(3, z0, z1, -x1, -x0, low, high)) ? 2 : 1
              occState[j] = occ
            }
            hide = occ === 2
          }
          if (hidden[j] !== Number(hide)) {
            hidden[j] = Number(hide)
            changes.push(hide ? -(j + 1) : j + 1)
          }
        }
        return changes.join(',')
      }
    }
  }
}
