// Godot 4.7.2 pack v4, unencrypted, standalone, relative file offsets.
// Rebuild the small directory of each volume. Resource payloads, paths,
// flags, UIDs and per-file checksums are copied byte for byte.
import { readFileSync } from 'node:fs'
import { lighten, md5 } from './lighten.mjs'

const plan = name => JSON.parse(readFileSync(new URL('../../' + name, import.meta.url))).buildings
const BORDER_RE = /^(?:art\/border\/|places\/border\/(?:plan\.json|navigation.*\.res)$|art\/props\/brazier_kettle(?:\.res|_(?:albedo|relief)\.webp)$)/.source
const CAPITAL_RE = /^(?:art\/capital\/|art\/far\/plain\.(?:bin|json)$|places\/capital\/(?:plan\.json|navigation.*\.res)$)/.source
// Title time advances and practice has no boundary. All local schedules,
// stables and indoor furniture must work before the campaign is requested.
// Travellers' close-ups can first load long after the destination PCK is gone.
const CAMPAIGN_RE = /^(?:art\/(?:rifle|pistol|hands)\/|sound\/guns\/|game\/sets\/lines\/|art\/props\/(?:case_300|ginger)(?:\.res|_(?:albedo|relief)\.webp)$|art\/people\/heads\/f(?:18|19|2[0-3])_|art\/people\/meshes\/(?:head|hair_own)_f(?:18|19|2[0-3])(?:_|\.))/.source
const LINGZHOU_RE = /^(?:art\/(?:nature|materials|hills|sky|country|ground|stones|props|people\/cloth|people\/hair)\/|art\/people\/motion\.res$)/.source
const isBorder = new RegExp(BORDER_RE)
const isCapital = new RegExp(CAPITAL_RE)
const isCampaign = new RegExp(CAMPAIGN_RE)
const isLingzhou = new RegExp(LINGZHOU_RE)

function destinations(impMap) {
  const byMesh = new Map()
  for (const [id, file] of [['lingzhou','city/plan.json'], ['border','places/border/plan.json'], ['capital','places/capital/plan.json']]) {
    for (const {type} of plan(file)) {
      const previous = byMesh.get(type)
      if (!previous) byMesh.set(type, id)
      else if (previous !== 'lingzhou' && previous !== id) byMesh.set(type, 'regions')
    }
  }
  return name => {
    if (name.endsWith('.import') || name.endsWith('.remap')) return 'index'
    const src = impMap.get(name) || name
    if (/^art\/(?:border|capital)\/(?:ways|horizon)\.json$/.test(src)) return 'index'
    if (/^\.godot\/imported\/(?:chassis_rifle|pistol)(?:_|\.gltf-)/.test(name)) return 'campaign'
    if (/^art\/animals\//.test(src)) return 'index'
    if (isBorder.test(src)) return 'border'
    if (isCapital.test(src)) return 'capital'
    if (isCampaign.test(src)) return 'campaign'
    const mesh = /^\.godot\/imported\/([^/]+)\.glb-[a-f0-9]+\.scn$/.exec(name)
    if (mesh) return byMesh.get(mesh[1]) || 'lingzhou'
    if (!src.endsWith('.json') && isLingzhou.test(src)) return 'lingzhou'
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
  const items = [], impMap = new Map()
  let at = 4
  for (let i = 0; i < dir.readUInt32LE(0); i++) {
    const nameSize = dir.readUInt32LE(at)
    const field = at + 4 + nameSize
    const name = dir.toString('utf8', at+4, field).replace(/\0+$/, '')
    const start = Number(dir.readBigUInt64LE(field)) + 112
    const length = Number(dir.readBigUInt64LE(field+8))
    if (start < 112 || start+length > offset || dir.readUInt32LE(field+32) !== 0)
      throw Error('Unexpected PCK entry: ' + name)
    items.push({name, start, length, entry:dir.subarray(at,field+36), field:field-at})
    at = field+36
  }
  if (at !== dir.length) throw Error('Unexpected PCK directory length')
  for (const item of items) {
    if (!item.name.endsWith('.import') || item.length === 0 || item.length > 65536) continue
    const buf = Buffer.allocUnsafe(item.length)
    await read(file, buf, 0, item.length, item.start)
    const src = item.name.slice(0, -7)
    for (const m of buf.toString('utf8').matchAll(/"res:\/\/(\.godot\/imported\/[^"]+)"/g))
      impMap.set(m[1], src)
  }
  if (process.env.VEIL_WEB_MOBILE === '1') {
    for (const item of items) {
      const part = async (at, length) => {
        const buf = Buffer.allocUnsafe(length)
        await read(file, buf, 0, length, item.start + at)
        return buf
      }
      const less = await lighten(item.name, item.length, part)
      if (!less) continue
      item.length = less.size
      item.parts = less.parts.map(p => p.bytes ? { bytes: p.bytes, size: p.bytes.length } : { start: item.start + p.start, size: p.size })
      item.entry.writeBigUInt64LE(BigInt(less.size), item.field + 8)
      ;(await md5(less.parts, part)).copy(item.entry, item.field + 16)
    }
  }
  const group = destinations(impMap), groups = new Map()
  for (const item of items) {
    const id = group(item.name)
    if (!groups.has(id)) groups.set(id, [])
    groups.get(id).push(item)
  }
  if (!groups.has('index')) throw Error('Unexpected PCK directory length')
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
      if (item.parts) ranges.push(...item.parts, { bytes: Buffer.alloc(padded - item.length), size: padded - item.length })
      else if (prev.start + prev.size === item.start) prev.size += padded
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
