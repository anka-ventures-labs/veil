// node serve.mjs PAGE [--port 8766] [--host 127.0.0.1]
// Optional private sharing: tailscale serve --bg --https=8451 http://127.0.0.1:8766
import { createServer } from 'node:http'
import { closeSync, createReadStream, fstatSync, openSync, realpathSync } from 'node:fs'
import { extname, join, sep } from 'node:path'
import { pipeline } from 'node:stream'
import { pathToFileURL } from 'node:url'
import { constants, createBrotliDecompress, createBrotliCompress } from 'node:zlib'

const STREAM_HIGH_WATER_MARK = 256 * 1024
const mime = { '.zip': 'application/zip', '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.wasm': 'application/wasm', '.png': 'image/png' }
function acceptsBr(header = '') {
  const codings = new Map(header.toLowerCase().split(',').map(item => {
    const [name, q = '1'] = item.trim().split(/\s*;\s*q\s*=\s*/)
    return [name, Number(q)]
  }))
  return (codings.get('br') ?? codings.get('*') ?? 0) > 0
}

export function handler(folder) {
  const root = realpathSync(folder)
  function open(name) {
    try {
      const path = realpathSync(join(root, name))
      if (path.startsWith(root + sep)) return openSync(path, 'r')
    } catch { /* missing variant */ }
    return null
  }
  return (req, res) => {
    if (!['GET', 'HEAD'].includes(req.method)) return res.writeHead(405).end()
    const path = req.url.split('?')[0]
    const entry = path === '/' || path === '/index.html'
    const cast = /^\/cast\/[a-z0-9]+-[0-9a-f]{12}\.zip$/.test(path)
    const piece = /^\/p\/[0-9a-f]{20}$/.test(path)
    if (!entry && !cast && !piece && !/^\/v-[0-9a-f]{12}\/[a-z0-9][a-z0-9.-]*$/i.test(path)) return res.writeHead(404).end()
    const name = entry ? 'index.html' : path.slice(1)
    const br = !cast && acceptsBr(req.headers['accept-encoding'])
    let fd = br ? open(name + '.br') : open(name)
    const convert = !cast && fd === null
    if (convert) fd = open(br ? name : name + '.br')
    if (fd === null) return res.writeHead(404).end()
    const stat = fstatSync(fd)
    if (!stat.isFile()) { closeSync(fd); return res.writeHead(404).end() }
    const etag = `"${stat.ino}-${stat.mtimeMs}-${stat.size}-${br ? 'br' : 'raw'}"`
    const headers = {
      'Content-Type': mime[extname(name)] ?? 'application/octet-stream',
      'Cache-Control': entry ? 'no-cache' : (cast ? 'private' : 'public') + ', max-age=31536000, immutable',
      'X-Content-Type-Options': 'nosniff', Vary: 'Accept-Encoding', ETag: etag
    }
    if (req.headers['if-none-match'] === etag) { closeSync(fd); return res.writeHead(304, headers).end() }
    if (!convert) headers['Content-Length'] = stat.size
    if (br) headers['Content-Encoding'] = 'br'
    res.writeHead(200, headers)
    if (req.method === 'HEAD') { closeSync(fd); return res.end() }
    const transforms = convert
      ? [br ? createBrotliCompress({ params: { [constants.BROTLI_PARAM_QUALITY]: 4 } }) : createBrotliDecompress()]
      : []
    pipeline([createReadStream(null, { fd, highWaterMark: STREAM_HIGH_WATER_MARK }), ...transforms, res], () => {})
  }
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const option = (key, fallback) => process.argv.includes(key) ? process.argv[process.argv.indexOf(key) + 1] : fallback
  const port = Number(option('--port', 8766)), host = option('--host', '127.0.0.1')
  const server = createServer(handler(process.argv[2]))
  server.keepAliveTimeout = 30000
  server.listen(port, host, () => console.log(`http://${host}:${port}/`))
}
