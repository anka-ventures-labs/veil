// A single private origin for two GPU exports and the shared optional cast.
// node tools/web/dual.mjs FOLDER [--port 8768] [--host 127.0.0.1]
import { readFileSync } from 'node:fs'
import { recorder } from './measure.mjs'
import { installField } from './field.mjs'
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

const testStyle = `
body {background:radial-gradient(ellipse at top,#223937,#0c1315 85%);min-height:100svh}
main {max-width:34em;padding:clamp(16px,4vw,40px);font:15px/1.45 system-ui;color:#c6d1c9}
h1 {margin:.2em auto;color:#ede5d3} small {letter-spacing:.24em;color:#e0b974}
button {font:600 16px system-ui;min-height:46px;border:1px solid #b99a64;border-radius:6px;
  margin:5px;padding:10px 16px;background:#e9c68a;color:#121918;cursor:pointer}
button+button {background:transparent;color:#ede5d3}
p {min-height:1.5em;margin:10px auto}
@media(max-height:440px){main{padding:8px 16px;font-size:13px}h1{font-size:26px}}`
const testOptions = `<div hidden id="options">
  <div>Share frame times, graphics workload, screen size and loading statistics with this private workspace for up to seven days. Tap the live meter to stop and save a copy.</div>
  <p><button id="test">Start performance test</button><button id="plain">Play without sharing</button></p>
  <div role="status" id="notice">Use Wi-Fi and turn your phone sideways.</div>
</div>`
const testScript = `
  const options = document.querySelector('#options'), notice = document.querySelector('#notice')
  document.querySelector('p').textContent = (folder === 'mobile' ? 'Mobile · 516 MB' : 'Desktop · 509 MB') + ' on first launch'
  options.hidden = false
  document.querySelector('#plain').onclick = () => location.assign('/'+folder+'/?fps=1')
  const test = document.querySelector('#test')
  test.onclick = async () => {
    test.disabled = true
    notice.textContent = 'Checking upload access…'
    const session = Array.from(crypto.getRandomValues(new Uint8Array(8)), n => n.toString(16).padStart(2,'0')).join('')
    const start = () => location.assign('/'+folder+'/test#'+session)
    const controller = new AbortController()
    const timeout = setTimeout(()=>controller.abort(), 10000)
    try {
      const r = await fetch('/measure', {method:'POST',mode:'same-origin',signal:controller.signal,
        headers:{'Content-Type':'application/json','X-Veil-Measure':'1'},
        body:JSON.stringify({session,pack:folder,phase:'connect'})})
      if (!r.ok || !(await r.json()).ok) throw Error()
      start()
    } catch {
      notice.textContent = 'Upload unavailable. Retry or keep a local report. Tap the meter in the game to download it.'
      const local = document.createElement('button')
      local.textContent = 'Record locally'
      local.onclick = () => location.assign('/'+folder+'/test#local-'+session)
      notice.append(document.createElement('br'),local)
      test.disabled = false
    } finally { clearTimeout(timeout) }
  }`

function launcher(test) {
  return `<!doctype html><html lang="en"><head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Ghost in the Twelfth Year of Zhao</title><link rel="icon" href="data:,"><style>
body {margin:0;background:#101718;color:#ede5d3;display:grid;place-content:center;min-height:100dvh;text-align:center}
h1 {font:normal clamp(24px,5vw,46px) Georgia,serif}p {font:16px system-ui;color:#dfb876}
${test ? testStyle : ''}</style></head><body><main>${test ? '<small>VEIL &nbsp; / &nbsp; PLAYTEST</small>' : ''}<h1>Ghost in the Twelfth Year of Zhao</h1><p>Checking graphics support…</p>
${test ? testOptions : ''}</main>
<script>
const gl = document.createElement('canvas').getContext('webgl2')
const folder = (${choosePack})(gl, matchMedia('(pointer: coarse)').matches)
if (folder) {
  gl.getExtension('WEBGL_lose_context')?.loseContext()
  ${test ? testScript : `location.replace('/' + folder + '/' + (location.search || '?fps=1') + location.hash)`}
} else document.querySelector('p').textContent = 'This game needs a browser with WebGL 2 enabled.'
</script></body></html>`
}

const testing = launcher(true), entry = launcher(false)

export function dual(folder, records) {
  const receive = records && recorder(records)
  const cast = handler(folder)
  const desktop = handler(join(folder, 'desktop'))
  const mobile = handler(join(folder, 'mobile'))
  return (req, res) => {
    const path = req.url.split('?')[0]
    if (receive && path === '/measure') return receive(req,res)
    if (!['GET', 'HEAD'].includes(req.method)) return res.writeHead(405).end()
    if (path === '/' || path === '/index.html') {
      res.writeHead(200, { 'Content-Type':'text/html; charset=utf-8', 'Cache-Control':'no-store' })
      return res.end(req.method === 'HEAD' ? undefined : receive ? testing : entry)
    }
    if (path.startsWith('/cast/')) return cast(req, res)
    const match = /^\/(desktop|mobile)\//.exec(path)
    if (!match) return res.writeHead(404).end()
    if (receive && path === match[0] + 'test') {
      // The sibling URL preserves the versioned relative <base> and origin
      // for Godot saves. Avoid changing a previously cached asset.
      const html = readFileSync(join(folder,match[1],'index.html'),'utf8')
      const source = `<script>{
        const id = location.hash.slice(1)
        if (/^(local-)?[0-9a-f]{16}$/.test(id)) (${installField})(id.slice(-16),'${match[1]}',id.startsWith('local-'))
      }</script>`
      res.writeHead(200,{'Content-Type':'text/html; charset=utf-8','Cache-Control':'no-store','Referrer-Policy':'no-referrer'})
      return res.end(req.method === 'HEAD' ? undefined : html.replace('<script src="occlusion.js">', () => source + '<script src="occlusion.js">'))
    }
    req.url = req.url.slice(match[0].length - 1)
    return (match[1] === 'desktop' ? desktop : mobile)(req, res)
  }
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const option = (name, fallback) => process.argv.includes(name) ? process.argv[process.argv.indexOf(name)+1] : fallback
  const host = option('--host','127.0.0.1'), port = Number(option('--port',8768))
  const server = createServer(dual(process.argv[2], option('--records', null)))
  server.keepAliveTimeout = 30000
  server.listen(port,host,()=>console.log(`http://${host}:${port}/`))
}
