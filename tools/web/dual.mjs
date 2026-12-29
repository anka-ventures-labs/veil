// A single private origin for two GPU exports and the shared optional cast.
// node tools/web/dual.mjs FOLDER [--port 8768] [--host 127.0.0.1]
import { createServer } from 'node:http'
import { join } from 'node:path'
import { pathToFileURL } from 'node:url'
import { handler } from './serve.mjs'

export function choosePack(gl, coarse) {
  if (!gl) return ''
  const mobile = gl.getExtension('WEBGL_compressed_texture_astc') &&
    gl.getExtension('WEBGL_compressed_texture_etc')
  const desktop = gl.getExtension('EXT_texture_compression_bptc') &&
    gl.getExtension('WEBGL_compressed_texture_s3tc')
  if (mobile && (coarse || !desktop)) return 'mobile'
  if (desktop) return 'desktop'
  // Some WebKit versions only advertise a subset of the ETC formats.
  // Godot can fall back to software decompression for those few textures.
  return gl.getExtension('WEBGL_compressed_texture_astc') || coarse ? 'mobile' : 'desktop'
}

const entry = `<!doctype html><html lang="en"><head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Veil of the Mandate</title><style>
body {margin:0;background:#101718;color:#ede5d3;display:grid;place-content:center;min-height:100dvh;text-align:center}
h1 {font:normal clamp(24px,5vw,46px) Georgia,serif}p {font:16px system-ui;color:#dfb876}
</style></head><body><h1>Veil of the Mandate</h1><p>Checking graphics support…</p>
<script>
const gl = document.createElement('canvas').getContext('webgl2')
const folder = (${choosePack})(gl, matchMedia('(pointer: coarse)').matches)
if (folder) {
  gl.getExtension('WEBGL_lose_context')?.loseContext()
  location.replace('/' + folder + '/' + (location.search || '?fps=1') + location.hash)
} else document.querySelector('p').textContent = 'This game needs a browser with WebGL 2 enabled.'
</script></body></html>`

export function dual(folder) {
  const cast = handler(folder)
  const desktop = handler(join(folder, 'desktop'))
  const mobile = handler(join(folder, 'mobile'))
  return (req, res) => {
    if (!['GET', 'HEAD'].includes(req.method)) return res.writeHead(405).end()
    const path = req.url.split('?')[0]
    if (path === '/' || path === '/index.html') {
      res.writeHead(200, { 'Content-Type':'text/html; charset=utf-8', 'Cache-Control':'no-store' })
      return res.end(req.method === 'HEAD' ? undefined : entry)
    }
    if (path.startsWith('/cast/')) return cast(req, res)
    const match = /^\/(desktop|mobile)\//.exec(path)
    if (!match) return res.writeHead(404).end()
    req.url = req.url.slice(match[0].length - 1)
    return (match[1] === 'desktop' ? desktop : mobile)(req, res)
  }
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const option = (name, fallback) => process.argv.includes(name) ? process.argv[process.argv.indexOf(name)+1] : fallback
  const host = option('--host','127.0.0.1'), port = Number(option('--port',8768))
  const server = createServer(dual(process.argv[2]))
  server.keepAliveTimeout = 30000
  server.listen(port,host,()=>console.log(`http://${host}:${port}/`))
}
