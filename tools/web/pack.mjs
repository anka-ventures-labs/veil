// node pack.mjs EXPORT EMPTY_FOLDER [--lean]
import { blocks, volumes } from './regions.mjs'
import { mkdirSync, readFileSync, readdirSync, statSync } from 'node:fs'
import { open, writeFile } from 'node:fs/promises'
import { join } from 'node:path'
import { pathToFileURL } from 'node:url'
import { promisify } from 'node:util'
import { brotliCompress, constants } from 'node:zlib'

const CHUNK = (process.env.VEIL_WEB_MOBILE === '1' ? 1 : 16) * 1024 * 1024
const CHUNK_WORKERS = 4
// shelf.js reads a piece as text, the one way to read without waiting. Browsers
// take these first bytes for the mark of another encoding, whatever they are told,
// and the piece comes out wrong. No piece may begin with them.
const marked = b => b[0] === 0xff && b[1] === 0xfe || b[0] === 0xfe && b[1] === 0xff || b[0] === 0xef && b[1] === 0xbb && b[2] === 0xbf
const compressBrotli = promisify(brotliCompress)

function brotliOptions(name, byteLength) {
  const isText = name.endsWith('.js')
  const highRatio = isText || name.endsWith('.wasm')
  return {
    params: {
      [constants.BROTLI_PARAM_QUALITY]: highRatio ? 9 : 5,
      [constants.BROTLI_PARAM_SIZE_HINT]: byteLength,
      [constants.BROTLI_PARAM_MODE]: isText ? constants.BROTLI_MODE_TEXT : constants.BROTLI_MODE_GENERIC
    }
  }
}

// Godot 4.7.2's progress wrapper discards the read promise. A broken stream
// then leaves startGame pending forever, even when the courier gives up.
// Returning it lets ReadableStream propagate failures to the engine and shell.
export function trackFailures(js) {
  const call = '\n\t\t\t\tonloadprogress(reader, controller).then('
  if (js.split(call).length !== 2) throw new Error('Check the Godot Web progress wrapper for this template')
  return js.replace(call, '\n\t\t\t\treturn onloadprogress(reader, controller).then(')
}

// Hand the shell Godot's actual context so it can unlock the mix in the
// gesture itself, including clicks outside the canvas. Never open a second one.
export function connectAudio(js) {
  const init = 'GodotAudio.ctx=ctx;'
  if (js.split(init).length !== 2) throw new Error('Check the Godot Web AudioContext setup for this template')
  return js.replace(init, init + 'window.veilAudio(ctx);')
}

// 4.7.2 forwards the original ArrayBuffer from preloadFile, while deferred
// volumes arrive as Uint8Array. Wrap the former here: passing a typed array
// to preloadFile itself stringifies the whole pack in config.fileSizes[file].
// Passing null for a temporary volume unlinks it from MEMFS once read.
// Save files, partial views and writes from the WASM heap retain copy semantics.
export function ownPack(js) {
  const call = 'FS.writeFile(path,new Uint8Array(buffer))'
  if (js.split(call).length !== 2) throw new Error('Check the Godot Web filesystem bridge for this template')
  const volPath = '/^\\/tmp\\/veil-(lingzhou|campaign|regions|capital|border)\\.pck$/.test(path)'
  const evict = 'buffer===null&&' + volPath
  const whole = '(path==="index.pck"||' + volPath + ')&&buffer instanceof Uint8Array&&buffer.byteLength===buffer.buffer.byteLength&&buffer.buffer!==HEAPU8.buffer'
  const initial = 'path==="index.pck"&&buffer instanceof ArrayBuffer&&buffer!==HEAPU8.buffer'
  const drop = '(()=>{try{const n=FS.lookupPath(path).node,b=n&&n.contents&&n.contents.buffer;FS.unlink(path);if(b&&b!==HEAPU8.buffer&&b.transfer)b.transfer(0)}catch(_){}})()'
  // A phone hands over a shelf that reads from the disk (shelf.js).
  return js.replace(call, '(buffer?.veilMount?buffer.veilMount(FS,path):' + evict + '?' + drop + ':' +
    initial + '?FS.writeFile(path,new Uint8Array(buffer),{canOwn:true}):' +
    whole + '?FS.writeFile(path,buffer,{canOwn:true}):' + call + ')')
}

export async function pack(source, page, lean = false) {
  mkdirSync(page, { recursive: true })
  if (readdirSync(page).length) throw new Error('Pack into an empty folder')
  async function put(name, data) {
    const bytes = typeof data === 'string' ? Buffer.from(data) : data
    const file = join(page, name)
    if (!lean || name === 'index.html') await writeFile(file, bytes)
    if (name !== 'index.html') {
      const compressed = await compressBrotli(bytes, brotliOptions(name, bytes.byteLength))
      await writeFile(file + '.br', compressed)
    }
  }
  const smallFiles = [
    ['index.js', Buffer.from(ownPack(connectAudio(trackFailures(readFileSync(join(source, 'index.js'), 'utf8')))))],
    // Wanderlust's single-thread bridge belongs only on the final mix.
    ['index.audio.worklet.js', Buffer.concat([
      readFileSync(new URL('bridge.js', import.meta.url)),
      readFileSync(join(source, 'index.audio.worklet.js'))
    ])],
    ...['index.html', 'index.wasm', 'index.audio.position.worklet.js',
      'index.icon.png', 'index.apple-touch-icon.png', 'index.png'].map(name => [name, readFileSync(join(source, name))]),
    ...['renderer.js', 'occlusion.js', 'courier.js', 'steady.js', 'shelf.js'].map(name => [name, readFileSync(new URL(name, import.meta.url))])
  ]
  await Promise.all(smallFiles.map(([name, bytes]) => put(name, bytes)))

  const path = join(source, 'index.pck'), size = statSync(path).size
  if (!size) throw new Error('Empty game pack')
  const manifest = {}, pending = new Set(), file = await open(path)
  let failure
  try {
    for (const volume of await volumes(file, size)) {
      for (let chunk = CHUNK; ; chunk -= 4096) {
        const pieces = manifest[volume.id] = []
        let again = false
        for await (const buffer of blocks(file, volume, chunk)) {
          if (again = marked(buffer)) break
          const name = `${volume.id}.pck.${String(pieces.length).padStart(2, '0')}`
          pieces.push([name, buffer.length])
          // A write can fail while the next read is pending, before race() sees it.
          const job = put(name, buffer).catch(error => { failure ??= error }).finally(() => pending.delete(job))
          pending.add(job)
          if (pending.size >= CHUNK_WORKERS) await Promise.race(pending)
          if (failure) throw failure
        }
        // Cut the whole volume a little shorter. The same names are written again.
        await Promise.all(pending)
        if (!again) break
      }
    }
    await Promise.all(pending)
    if (failure) throw failure
  } finally { await file.close() }
  const pieces = manifest.index
  delete manifest.index
  await put('pieces.js', `window.veilPieces = ${JSON.stringify(pieces)};\nwindow.veilVolumes = ${JSON.stringify(manifest)};\n`)
  return pieces
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const pieces = await pack(process.argv[2], process.argv[3], process.argv.includes('--lean'))
  console.log(`Packed ${pieces.length} pieces`)
}
