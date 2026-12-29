// Performance-only records for the private dual server. Nothing is exposed
// through GET. The fixed schema also bounds the cost of malformed requests.
import { appendFileSync, mkdirSync, readdirSync, statSync, unlinkSync } from 'node:fs'
import { join } from 'node:path'

const phases = ['connect', 'download', 'prepare', 'play', 'travel', 'lost', 'error']
const fields = new Set(('seq elapsedMs frames intervals fps p50 p95 p99 worst over22 over50 over100 ' +
  'cpu50 cpu95 before95 submit95 draws triangles auxTriangles links gpu50 gpu95 gpuSamples ' +
  'timer longTasks longestTask width height touch heapMiB fetchedMiB hits retries packs cast ' +
  'failed slowestAssetMs bootMs loadMs').split(' '))
export function valid(data) {
  if (!data || !/^[a-f0-9]{16}$/.test(data.session) || typeof data.session !== 'string' ||
      !['desktop','mobile'].includes(data.pack) || !phases.includes(data.phase)) return false
  if (data.phase !== 'connect' && (!Number.isSafeInteger(data.seq) || !Number.isFinite(data.frames))) return false
  return Object.keys(data).every(k => ['session','phase','pack'].includes(k) ||
    (fields.has(k) && Number.isFinite(data[k]) && data[k] >= 0 && data[k] <= 1e10))
}

export function recorder(dir) {
  mkdirSync(dir, {recursive:true, mode:0o700})
  let day, used, until = 0, requests = 0
  function rotate() {
    const today = new Date().toISOString().slice(0,10)
    if (day === today) return
    const cutoff = new Date(Date.now() - 6 * 86400000).toISOString().slice(0,10)
    used = 0
    for (const name of readdirSync(dir)) {
      if (!/^\d{4}-\d\d-\d\d\.jsonl$/.test(name)) continue
      if (name.slice(0,10) < cutoff) unlinkSync(join(dir,name))
      if (name === today + '.jsonl') used = statSync(join(dir,name)).size
    }
    day = today
  }
  rotate()
  const sweep = setInterval(rotate, 3600000)
  sweep.unref()
  return async (req,res) => {
    res.setHeader('Cache-Control','no-store')
    const end = code => res.writeHead(code).end()
    if (req.method !== 'POST') return end(405)
    const site = req.headers['sec-fetch-site']
    if ((site && site !== 'same-origin') || req.headers['x-veil-measure'] !== '1' ||
        req.headers['content-type'] !== 'application/json') return end(403)
    if (Date.now() >= until) { until = Date.now()+60000; requests = 0 }
    if (++requests > 120) return end(429)
    let body = ''
    try {
      for await (const chunk of req) {
        if (body.length + chunk.length > 2048) { req.resume(); return end(413) }
        body += chunk
      }
      const data = JSON.parse(body)
      if (!valid(data)) return end(400)
      rotate()
      const line = JSON.stringify({at:new Date().toISOString(), ...data}) + '\n'
      if (used + line.length > 8 * 1024 * 1024) return end(507)
      appendFileSync(join(dir,day+'.jsonl'),line,{mode:0o600})
      used += line.length
      res.writeHead(200,{'Content-Type':'application/json'}).end('{"ok":true}')
    } catch (e) {
      end(e instanceof SyntaxError ? 400 : 503)
    }
  }
}
