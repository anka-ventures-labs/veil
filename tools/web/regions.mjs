// Godot 4.7.2 pack v4, unencrypted, standalone, relative file offsets.
// Rebuild the small directory of each volume. Resource payloads, paths,
// flags, UIDs and per-file checksums are copied byte for byte.
import { readFileSync } from 'node:fs'

const plan = name => JSON.parse(readFileSync(new URL('../../' + name, import.meta.url))).buildings
function destinations() {
  const byMesh = new Map()
  for (const [id, file] of [['index','city/plan.json'], ['border','places/border/plan.json'], ['capital','places/capital/plan.json']]) {
    for (const {type} of plan(file)) {
      const previous = byMesh.get(type)
      if (!previous) byMesh.set(type, id)
      else if (previous !== 'index' && previous !== id) byMesh.set(type, 'regions')
    }
  }
  return name => {
    const mesh = /^\.godot\/imported\/([^/]+)\.glb-[a-f0-9]+\.scn$/.exec(name)
    if (mesh) return byMesh.get(mesh[1]) || 'index'
    if (/^\.godot\/imported\/(?:chassis_rifle|pistol)(?:_|\.gltf-)/.test(name)) return 'campaign'
    return 'index'
  }
}

async function read(file, buf, dest, length, start) {
  while (length) {
    const {bytesRead} = await file.read(buf, dest, length, start)
    if (!bytesRead) throw Error('Truncated game pack')
    length -= bytesRead
    dest += bytesRead
    start += bytesRead
  }
}

export async function volumes(file, size) {
  const header = Buffer.alloc(112)
  await read(file, header, 0, Math.min(size, header.length), 0)
  if (header.toString('ascii',0,4) !== 'GDPC' || process.env.VEIL_WEB_SINGLE === '1')
    return [{id:'index', size, ranges:[{start:0, size}]}]
  if (header.readUInt32LE(4) !== 4 || header.readUInt32LE(20) !== 2 || header.readBigUInt64LE(24) !== 112n)
    throw Error('Check the Godot Web PCK version and flags before splitting')
  const offset = Number(header.readBigUInt64LE(32))
  if (offset < 112 || offset > size - 4 || size-offset > 16777216) throw Error('Invalid PCK directory')
  const dir = Buffer.alloc(size - offset)
  await read(file, dir, 0, dir.length, offset)
  const group = destinations(), groups = new Map()
  let at = 4
  for (let i = 0; i < dir.readUInt32LE(0); i++) {
    const nameSize = dir.readUInt32LE(at)
    const field = at + 4 + nameSize
    const name = dir.toString('utf8', at+4, field).replace(/\0+$/, '')
    const start = Number(dir.readBigUInt64LE(field)) + 112
    const length = Number(dir.readBigUInt64LE(field+8))
    const id = group(name)
    if (start < 112 || start+length > offset || dir.readUInt32LE(field+32) !== 0)
      throw Error('Unexpected PCK entry: ' + name)
    if (!groups.has(id)) groups.set(id, [])
    groups.get(id).push({start, length, entry:dir.subarray(at,field+36), field:field-at})
    at = field+36
  }
  if (at !== dir.length || !groups.has('index')) throw Error('Unexpected PCK directory length')
  return [...groups].map(([id, files]) => {
    const h = Buffer.from(header), count = Buffer.alloc(4)
    count.writeUInt32LE(files.length)
    const ranges = [{bytes:h, size:h.length}]
    let position = h.length
    // Preserve export order within each volume and coalesce adjacent reads.
    for (const item of [...files].sort((a,b) => a.start-b.start)) {
      item.entry.writeBigUInt64LE(BigInt(position-h.length), item.field)
      const padded = Math.ceil(item.length / 16) * 16
      const prev = ranges.at(-1)
      if (prev.start + prev.size === item.start) prev.size += padded
      else if (padded) ranges.push({start:item.start, size:padded})
      position += padded
    }
    h.writeBigUInt64LE(BigInt(position),32)
    const bytes = Buffer.concat([count, ...files.map(f => f.entry)])
    ranges.push({bytes, size:bytes.length})
    return {id, size:position + bytes.length, ranges}
  })
}

export async function* blocks(file, volume, chunk) {
  let i = 0, used = 0
  for (let offset = 0; offset < volume.size; offset += chunk) {
    const data = Buffer.allocUnsafe(Math.min(chunk, volume.size-offset))
    for (let dest = 0; dest < data.length;) {
      const r = volume.ranges[i]
      const n = Math.min(data.length-dest, r.size-used)
      if (r.bytes) r.bytes.copy(data,dest,used,used+n)
      else await read(file, data, dest, n, r.start+used)
      used += n
      dest += n
      if (used === r.size) { i++; used = 0 }
    }
    yield data
  }
}
