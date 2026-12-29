// Summarize the latest device's records, or inspect one saved local report.
// node tools/web/report.mjs LOG_DIR_OR_FILE [--watch]
import { readFileSync, readdirSync, statSync } from 'node:fs'
import { join } from 'node:path'
import { valid } from './measure.mjs'
const target = process.argv[2]
let last = ''
function read(path) {
  if (path.endsWith('.json')) return JSON.parse(readFileSync(path,'utf8'))
  return readFileSync(path,'utf8').trim().split('\n').flatMap(line => {
    try { return [JSON.parse(line)] } catch { return [] }
  })
}
function summarize() {
  const rows = (statSync(target).isDirectory()
    ? readdirSync(target).filter(n => /^\d{4}-\d\d-\d\d\.jsonl$/.test(n)).sort().slice(-2)
        .flatMap(n => read(join(target,n)))
    : read(target)).filter(({at,...row}) => valid(row))
  if (!rows.length) {
    if (!last) console.log('Waiting for the first performance test.')
    last = 'waiting'
    return
  }
  const latest = rows.at(-1)
  const key = latest.session + '/' + latest.seq
  if (key === last) return
  last = key
  const seen = new Set()
  const session = rows.filter(r => {
    if (r.session !== latest.session || seen.has(r.seq)) return false
    seen.add(r.seq)
    return true
  })
  const play = session.filter(r=>r.phase === 'play' && r.intervals > 0)
  const sum = prop => play.reduce((a,r)=>a+r[prop],0)
  console.log(latest.at || 'Local', latest.pack, latest.session.slice(-6), latest.phase,
    latest.bootMs ? 'boot '+Math.round(latest.bootMs)+' ms' : (latest.fetchedMiB||0)+' MiB decoded')
  if (play.length) {
    const intervals = sum('intervals')
    const elapsed = play.reduce((s,r)=>s+r.intervals/r.fps,0)
    console.log((intervals/elapsed).toFixed(1),'FPS across',intervals,'intervals,',
      (100*sum('over22')/intervals).toFixed(1)+'% over 22.2 ms,',sum('over50'),'over 50 ms')
  }
  console.table(session.slice(-8).map(r=>({
    seq:r.seq,phase:r.phase,fps:r.fps,p95:r.p95,worst:r.worst,cpu95:r.cpu95,
    pre95:r.before95,submit95:r.submit95,gpu95:r.gpuSamples?r.gpu95:'n/a',
    draws:r.draws,tri:r.triangles,links:r.links,cast:r.cast,retries:r.retries,heap:r.heapMiB
  })))
}
summarize()
if (process.argv.includes('--watch')) setInterval(summarize,3000)
