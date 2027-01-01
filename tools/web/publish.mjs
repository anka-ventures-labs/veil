// node publish.mjs PACKED PAGE [--lean] [--shared]. Publish the entry point last.
// --shared names the pieces of the packs by what is in them and keeps them in p/,
// beside the versions: a phone then downloads only the pieces an update changed.
import { createHash } from 'node:crypto'
import { constants, copyFileSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, renameSync, rmSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { pathToFileURL } from 'node:url'
import { brotliCompressSync, brotliDecompressSync } from 'node:zlib'

const sha = bytes => createHash('sha256').update(bytes).digest()

// Copies the pieces to p/ and returns the list of pieces with their new names.
function share(packed, page, files) {
  const shelf = join(page, 'p'), names = new Map()
  mkdirSync(shelf, { recursive: true })
  for (const file of files) {
    const [, name, br = ''] = file.match(/^([a-z]+\.pck\.\d+)(\.br)?$/) ?? []
    if (!name) continue
    const id = sha(readFileSync(join(packed, file))).toString('hex').slice(0, 20), to = join(shelf, id + br)
    const whole = () => existsSync(to) && sha(readFileSync(to)).toString('hex').startsWith(id)
    if (!whole()) {
      copyFileSync(join(packed, file), to + '.new', constants.COPYFILE_FICLONE)
      renameSync(to + '.new', to)
      if (!whole()) throw new Error(`The copy of ${file} is damaged`)
    }
    names.set(name, '../p/' + id)
  }
  const list = brotliDecompressSync(readFileSync(join(packed, 'pieces.js.br'))).toString()
  return list.replace(/"([a-z]+\.pck\.\d+)"/g, (_, name) => {
    if (!names.has(name)) throw new Error(`Missing piece ${name}`)
    return JSON.stringify(names.get(name))
  })
}

export function publish(packed, page, lean = false, shared = false) {
  const all = readdirSync(packed)
  const files = all.filter(name => !lean || !all.includes(name + '.br')).sort()
  const html = readFileSync(join(packed, 'index.html'), 'utf8')
  if (html.split('<head>').length !== 2 || html.includes('$GODOT_')) throw new Error('Expected an exported Godot shell')
  const hash = createHash('sha256')
  for (const name of files) hash.update(name + '\0').update(sha(readFileSync(join(packed, name))))
  if (shared) hash.update('shared')
  const version = 'v-' + hash.digest('hex').slice(0, 12)
  mkdirSync(page, { recursive: true })
  const staging = mkdtempSync(join(page, '.publish-'))
  try {
    if (!existsSync(join(page, version))) {
      mkdirSync(join(staging, version))
      const pieces = shared ? share(packed, page, files) : null
      const own = shared ? files.filter(name => !/\.pck\.\d+(\.br)?$|^pieces\.js/.test(name)) : files
      if (pieces) writeFileSync(join(staging, version, 'pieces.js.br'), brotliCompressSync(pieces))
      for (const name of own) copyFileSync(join(packed, name), join(staging, version, name), constants.COPYFILE_FICLONE)
      renameSync(join(staging, version), join(page, version))
    }
    writeFileSync(join(staging, 'index.html'), html.replace('<head>', `<head>\n<base href="${version}/">`))
    renameSync(join(staging, 'index.html'), join(page, 'index.html'))
  } finally { rmSync(staging, { recursive: true }) }
  return version
}

if (import.meta.url === pathToFileURL(process.argv[1]).href)
  console.log(publish(process.argv[2], process.argv[3], process.argv.includes('--lean'), process.argv.includes('--shared')))
