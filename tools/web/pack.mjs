// node pack.mjs EXPORT EMPTY_FOLDER [--lean]
import { mkdirSync, readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs'
import { open } from 'node:fs/promises'
import { join } from 'node:path'
import { pathToFileURL } from 'node:url'
import { brotliCompressSync, constants } from 'node:zlib'

const CHUNK = 16 * 1024 * 1024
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

export async function pack(source, page, lean = false) {
  mkdirSync(page, { recursive: true })
  if (readdirSync(page).length) throw new Error('Pack into an empty folder')
  function put(name, bytes) {
    const file = join(page, name)
    if (!lean || name === 'index.html') writeFileSync(file, bytes)
    if (name !== 'index.html') writeFileSync(file + '.br', brotliCompressSync(bytes, {
      params: { [constants.BROTLI_PARAM_QUALITY]: 4 }
    }))
  }
  put('index.js', Buffer.from(connectAudio(trackFailures(readFileSync(join(source, 'index.js'), 'utf8')))))
  // Wanderlust's single-thread bridge belongs only on the final mix.
  const mix = 'index.audio.worklet.js'
  put(mix, Buffer.concat([readFileSync(new URL('bridge.js', import.meta.url)), readFileSync(join(source, mix))]))
  for (const name of ['index.html', 'index.wasm', 'index.audio.position.worklet.js',
    'index.icon.png', 'index.apple-touch-icon.png', 'index.png']) {
    put(name, readFileSync(join(source, name)))
  }
  for (const name of ['renderer.js', 'courier.js', 'steady.js']) put(name, readFileSync(new URL(name, import.meta.url)))
  const path = join(source, 'index.pck'), size = statSync(path).size
  if (!size) throw new Error('Empty game pack')
  const pieces = [], file = await open(path)
  try {
    const buffer = Buffer.alloc(CHUNK)
    for (let offset = 0; offset < size;) {
      const name = `index.pck.${String(pieces.length).padStart(2, '0')}`
      const count = Math.min(CHUNK, size - offset)
      let got = 0
      while (got < count) {
        const { bytesRead } = await file.read(buffer, got, count - got)
        if (!bytesRead) throw new Error('Truncated game pack')
        got += bytesRead
      }
      put(name, buffer.subarray(0, count))
      pieces.push([name, count])
      offset += count
    }
  } finally { await file.close() }
  put('pieces.js', `window.veilPieces = ${JSON.stringify(pieces)};\n`)
  return pieces
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const pieces = await pack(process.argv[2], process.argv[3], process.argv.includes('--lean'))
  console.log(`Packed ${pieces.length} pieces`)
}
