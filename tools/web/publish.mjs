// node publish.mjs PACKED PAGE [--lean]. Publish the entry point last.
import { createHash } from 'node:crypto'
import { constants, copyFileSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, renameSync, rmSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { pathToFileURL } from 'node:url'

export function publish(packed, page, lean = false) {
  const all = readdirSync(packed)
  const files = all.filter(name => !lean || !all.includes(name + '.br')).sort()
  const html = readFileSync(join(packed, 'index.html'), 'utf8')
  if (html.split('<head>').length !== 2 || html.includes('$GODOT_')) throw new Error('Expected an exported Godot shell')
  const hash = createHash('sha256')
  for (const name of files) {
    hash.update(name + '\0').update(createHash('sha256').update(readFileSync(join(packed, name))).digest())
  }
  const version = 'v-' + hash.digest('hex').slice(0, 12)
  mkdirSync(page, { recursive: true })
  const staging = mkdtempSync(join(page, '.publish-'))
  try {
    if (!existsSync(join(page, version))) {
      mkdirSync(join(staging, version))
      for (const name of files) copyFileSync(join(packed, name), join(staging, version, name), constants.COPYFILE_FICLONE)
      renameSync(join(staging, version), join(page, version))
    }
    writeFileSync(join(staging, 'index.html'), html.replace('<head>', `<head>\n<base href="${version}/">`))
    renameSync(join(staging, 'index.html'), join(page, 'index.html'))
  } finally { rmSync(staging, { recursive: true }) }
  return version
}

if (import.meta.url === pathToFileURL(process.argv[1]).href)
  console.log(publish(process.argv[2], process.argv[3], process.argv.includes('--lean')))
