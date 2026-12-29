// node verify-volumes.mjs EXPORT/index.pck PACKED
// Compare every resource against the unmodified export, including private
// manifests, imported textures, scene dependencies and the UID table.
import { openSync, readFileSync, readSync, fstatSync, closeSync } from 'node:fs'
import { join } from 'node:path'
import { brotliDecompressSync } from 'node:zlib'
import assert from 'node:assert/strict'

const [, , original, packed] = process.argv
function entries(header, directory) {
  assert.equal(header.toString('ascii', 0, 4), 'GDPC')
  const base = Number(header.readBigUInt64LE(24)), items = new Map()
  let at = 4
  for (let i=0; i<directory.readUInt32LE(0); i++) {
    const n = directory.readUInt32LE(at)
    const name = directory.toString('utf8', at+4, at+4+n).replace(/\0+$/, '')
    at += n+4
    assert.ok(!items.has(name), name)
    items.set(name, {
      offset: base + Number(directory.readBigUInt64LE(at)),
      size: Number(directory.readBigUInt64LE(at+8)),
      metadata: directory.toString('hex',at+16,at+36)
    })
    at += 36
  }
  assert.equal(at,directory.length)
  return items
}
const file = openSync(original, 'r')
function read(at, size) {
  const buf = Buffer.alloc(size)
  assert.equal(readSync(file,buf,0,size,at),size)
  return buf
}
const header = read(0,112), start = Number(header.readBigUInt64LE(32))
const resources = entries(header,read(start,fstatSync(file).size-start))
const br = name => readFileSync(join(packed,name+'.br'))
const [core, extra] = brotliDecompressSync(br('pieces.js')).toString().trim().split('\n')
const parse = line => JSON.parse(line.slice(line.indexOf('=')+1,-1))
for (const [id, parts] of Object.entries({index:parse(core),...parse(extra)})) {
  const b = Buffer.alloc(parts.reduce((sum,[,n]) => sum+n,0))
  let pos = 0, transfer = 0
  for (const [name, length] of parts) {
    const data = br(name)
    transfer += data.length
    const decoded = brotliDecompressSync(data)
    assert.equal(decoded.length,length)
    pos += decoded.copy(b,pos)
  }
  const local = entries(b,b.subarray(Number(b.readBigUInt64LE(32))))
  for (const [name, entry] of local) {
    const src = resources.get(name)
    assert.ok(src, name)
    assert.equal(entry.size,src.size,name)
    assert.equal(entry.metadata,src.metadata,name)
    assert.ok(read(src.offset,src.size).equals(b.subarray(entry.offset,entry.offset+entry.size)),name)
    resources.delete(name)
  }
  console.log(id, local.size, 'resources match,', transfer, 'bytes transferred,',pos,'decoded')
}
assert.equal(resources.size,0)
closeSync(file)
