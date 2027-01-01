// A phone has neither the screen nor the memory for the largest step of each
// texture. Cut it away while the pack is split, without a second import: the
// smaller steps are in the file already, one after the other.
// Godot 4.7.2 files, 36 bytes of their own, then per image 16 bytes and its steps.
import { createHash } from 'node:crypto'

const OWN = 36, IMAGE = 16
// Block formats with 16 bytes for 4 x 4 pixels: ETC2 RG11, ASTC 4x4.
const BLOCKS = new Set([28, 35])

/// How many pixels the longer side may have. Atlases and the rifle, which is
/// held before the eye, keep more.
export function cap(name, longest) {
  if (longest >= 4096 || /\/(?:chassis_rifle|pistol|hands?|weave|land|cover)[_.]/.test(name)) return 1024
  return 512
}

const step = (w, h) => Math.ceil(w / 4) * Math.ceil(h / 4) * 16

/// The parts of the file to keep: [{bytes} or {start, size}], or null to leave
/// it as it is. `read(at, length)` gives bytes of the file.
export async function lighten(name, size, read) {
  if (!/\.(?:ctex|ctexarray)$/.test(name) || size < OWN + IMAGE) return null
  const own = await read(0, OWN), magic = own.toString('ascii', 0, 4)
  if (magic !== 'GST2' && magic !== 'GSTL') return null
  const parts = [{ bytes: own }]
  let at = OWN, cut = 0
  while (at < size) {
    if (size - at < IMAGE) return null
    const head = Buffer.from(await read(at, IMAGE))
    let w = head.readUInt16LE(4), h = head.readUInt16LE(6), steps = head.readUInt32LE(8)
    if (head.readUInt32LE(0) !== 0 || !BLOCKS.has(head.readUInt32LE(12))) return null
    at += IMAGE
    let all = 0
    for (let i = 0, a = w, b = h; i <= steps; i++, a = Math.max(1, a >> 1), b = Math.max(1, b >> 1)) all += step(a, b)
    const limit = cap(name, Math.max(w, h))
    let off = 0
    // Only where the halves come out even: each step is half of the one before.
    while (steps > 0 && Math.max(w, h) > limit && w % 8 === 0 && h % 8 === 0) {
      off += step(w, h)
      w >>= 1; h >>= 1; steps--
    }
    if (at + all > size) return null
    head.writeUInt16LE(w, 4); head.writeUInt16LE(h, 6); head.writeUInt32LE(steps, 8)
    parts.push({ bytes: head }, { start: at + off, size: all - off })
    cut += off
    at += all
  }
  return cut ? { parts, size: size - cut } : null
}

export async function md5(parts, read) {
  const sum = createHash('md5')
  for (const p of parts) sum.update(p.bytes ?? await read(p.start, p.size))
  return sum.digest()
}
