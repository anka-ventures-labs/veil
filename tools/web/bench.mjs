// Zero-dependency Chrome CDP browser benchmark harness for Veil Web builds.
// Usage:
//   node tools/web/bench.mjs [URL] [--runs 1] [--calm-sec 10] [--combat-sec 0]
//     [--width 1280] [--height 720] [--boot-timeout 180] [--headless] [--json]
//     [--chrome PATH] [--cdp URL] [--snippet]
import { spawn } from 'node:child_process'
import { existsSync, mkdtempSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { pathToFileURL } from 'node:url'

const CHROME_CANDIDATES = [
  process.env.CHROME,
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  '/Applications/Chromium.app/Contents/MacOS/Chromium',
  'google-chrome',
  'chromium',
  'chromium-browser'
].filter(Boolean)

function percentile(sorted, p) {
  if (!sorted.length) return 0
  const idx = Math.min(sorted.length - 1, Math.max(0, Math.ceil((p / 100) * sorted.length) - 1))
  return sorted[idx]
}

export function computeFrameStats(deltasMs, extras = {}) {
  const valid = deltasMs.filter(v => Number.isFinite(v) && v > 0)
  const sorted = [...valid].sort((a, b) => a - b)
  const elapsedMs = valid.reduce((sum, v) => sum + v, 0)
  const frames = valid.length
  const p50Ms = percentile(sorted, 50)
  const p95Ms = percentile(sorted, 95)
  const p99Ms = percentile(sorted, 99)
  const maxStallMs = sorted.length ? sorted[sorted.length - 1] : 0
  return {
    frames,
    elapsedMs: Number(elapsedMs.toFixed(1)),
    meanFps: elapsedMs > 0 ? Number((frames / (elapsedMs / 1000)).toFixed(2)) : 0,
    p50Ms: Number(p50Ms.toFixed(2)),
    p95Ms: Number(p95Ms.toFixed(2)),
    p99Ms: Number(p99Ms.toFixed(2)),
    p95Fps: p95Ms > 0 ? Number((1000 / p95Ms).toFixed(2)) : 0,
    maxStallMs: Number(maxStallMs.toFixed(2)),
    stallsOver50ms: valid.filter(v => v >= 50).length,
    stallsOver100ms: valid.filter(v => v >= 100).length,
    stallsOver500ms: valid.filter(v => v >= 500).length,
    ...extras
  }
}

export function frameSamplerScript(durationMs = 10000) {
  return `(async () => {
    const duration = ${Math.max(100, Math.round(durationMs))};
    const deltas = [];
    await new Promise(resolve => {
      let start = null, last = null;
      function step(now) {
        if (start === null) { start = now; last = now; }
        else {
          deltas.push(now - last);
          last = now;
        }
        if (now - start >= duration) resolve();
        else requestAnimationFrame(step);
      }
      requestAnimationFrame(step);
    });
    const mem = performance.memory ? {
      jsHeapUsedMiB: Number((performance.memory.usedJSHeapSize / 1048576).toFixed(1)),
      jsHeapTotalMiB: Number((performance.memory.totalJSHeapSize / 1048576).toFixed(1)),
      jsHeapLimitMiB: Number((performance.memory.jsHeapSizeLimit / 1048576).toFixed(1))
    } : null;
    return {
      deltas,
      mem,
      veilRenderer: window.veilRenderer ? { ...window.veilRenderer } : null,
      veilSteady: window.veilSteady ? { ...window.veilSteady } : null,
      veilCourierStats: window.veilCourierStats ? { ...window.veilCourierStats } : null,
      veilBoot: window.veilBoot ? { ...window.veilBoot } : null
    };
  })()`
}

export function formatReport(report) {
  const lines = [`Veil Web Benchmark: ${report.url} (${report.viewport.width}x${report.viewport.height})`]
  const fmtBoot = (label, b) => {
    const fetchS = b.fetchMs != null ? `${(b.fetchMs / 1000).toFixed(2)}s` : 'n/a'
    const startS = b.engineStartMs != null ? `${(b.engineStartMs / 1000).toFixed(2)}s` : 'n/a'
    const hits = b.courier?.hits ?? 0
    const misses = b.courier?.misses ?? 0
    const strange = b.renderer?.strange ?? 'n/a'
    lines.push(
      `  ${label.padEnd(10)} total=${(b.totalMs / 1000).toFixed(2)}s  fetch=${fetchS}  start=${startS}  ` +
      `cache=${hits}/${hits + misses}  retries=${b.steady?.retries ?? 0}  strange=${strange}  errors=${b.errors.length}`
    )
  }
  if (report.coldBoot) fmtBoot('Cold boot', report.coldBoot)
  for (const [i, warm] of (report.warmBoots ?? []).entries()) fmtBoot(`Warm #${i + 1}`, warm)
  const fmtFrames = (label, f) => {
    const heap = f.jsHeapUsedMiB != null ? `  heap=${f.jsHeapUsedMiB}/${f.jsHeapTotalMiB}MiB` : ''
    lines.push(
      `  ${label.padEnd(10)} mean=${f.meanFps} FPS  p95=${f.p95Fps} FPS (${f.p95Ms}ms)  ` +
      `maxStall=${f.maxStallMs}ms  >=100ms:${f.stallsOver100ms}${heap}  strange=${f.veilRenderer?.strange ?? 'n/a'}`
    )
  }
  if (report.calm) fmtFrames('Calm', report.calm)
  if (report.combat) fmtFrames('Combat', report.combat)
  return lines.join('\n')
}

function findChrome(override) {
  if (override) return override
  for (const candidate of CHROME_CANDIDATES) {
    if (!candidate.includes('/') || existsSync(candidate)) return candidate
  }
  throw new Error('Chrome not found. Pass --chrome /path/to/chrome or --cdp http://127.0.0.1:9222')
}

async function connectCdp(wsUrl) {
  const ws = new WebSocket(wsUrl)
  await new Promise((resolve, reject) => {
    ws.addEventListener('open', resolve, { once: true })
    ws.addEventListener('error', reject, { once: true })
  })
  let seq = 0
  const pending = new Map()
  const listeners = new Map()
  ws.addEventListener('message', event => {
    const msg = JSON.parse(String(event.data))
    if (msg.id) {
      const slot = pending.get(msg.id)
      if (!slot) return
      pending.delete(msg.id)
      if (msg.error) slot.reject(new Error(`${slot.method}: ${msg.error.message}`))
      else slot.resolve(msg.result)
    } else if (msg.method) {
      for (const fn of listeners.get(msg.method) ?? []) fn(msg.params)
    }
  })
  return {
    send(method, params = {}) {
      const id = ++seq
      return new Promise((resolve, reject) => {
        pending.set(id, { resolve, reject, method })
        ws.send(JSON.stringify({ id, method, params }))
      })
    },
    on(method, fn) {
      if (!listeners.has(method)) listeners.set(method, new Set())
      listeners.get(method).add(fn)
    },
    close() { ws.close() }
  }
}

async function launchChrome(chromePath, profileDir, { width, height, headless }) {
  const args = [
    `--user-data-dir=${profileDir}`,
    '--remote-debugging-port=0',
    '--no-first-run',
    '--no-default-browser-check',
    `--window-size=${width},${height}`,
    '--autoplay-policy=no-user-gesture-required',
    '--enable-unsafe-webgpu',
    '--ignore-gpu-blocklist'
  ]
  if (headless) args.push('--headless=new')
  const proc = spawn(chromePath, args, { stdio: ['ignore', 'ignore', 'pipe'] })
  const wsUrl = await new Promise((resolve, reject) => {
    let stderr = ''
    const timer = setTimeout(() => reject(new Error(`Timed out starting Chrome:\n${stderr}`)), 15000)
    proc.stderr.on('data', chunk => {
      stderr += chunk.toString()
      const match = stderr.match(/DevTools listening on (ws:\/\/[^\s]+)/)
      if (match) {
        clearTimeout(timer)
        resolve(match[1])
      }
    })
    proc.once('exit', code => {
      clearTimeout(timer)
      reject(new Error(`Chrome exited early (${code}):\n${stderr}`))
    })
  })
  const origin = wsUrl.replace(/^ws:/, 'http:').replace(/\/devtools\/.*$/, '')
  return { proc, origin }
}

async function openTarget(originOrWs) {
  if (originOrWs.startsWith('ws://') || originOrWs.startsWith('wss://')) return connectCdp(originOrWs)
  const origin = originOrWs.replace(/\/$/, '')
  const list = await (await fetch(`${origin}/json/list`)).json()
  let target = list.find(item => item.type === 'page' && item.webSocketDebuggerUrl)
  if (!target) {
    target = await (await fetch(`${origin}/json/new?about:blank`, { method: 'PUT' })).json()
  }
  return connectCdp(target.webSocketDebuggerUrl)
}

async function evaluate(cdp, expression) {
  const res = await cdp.send('Runtime.evaluate', {
    expression,
    awaitPromise: true,
    returnByValue: true
  })
  if (res.exceptionDetails) {
    throw new Error(res.exceptionDetails.exception?.description || res.exceptionDetails.text || 'Evaluation failed')
  }
  return res.result?.value
}

async function measureBoot(cdp, url, timeoutMs, errors) {
  errors.length = 0
  const t0 = performance.now()
  await cdp.send('Page.navigate', { url })
  const deadline = t0 + timeoutMs
  let state = null
  while (performance.now() < deadline) {
    state = await evaluate(cdp, `(() => {
      const wait = document.querySelector('#wait');
      const status = document.querySelector('#status')?.textContent || '';
      const retryVisible = !!document.querySelector('#wait button:not([hidden])');
      const canvas = document.querySelector('#canvas');
      return {
        ready: !wait && !!canvas && canvas.width > 0 && canvas.height > 0,
        retryVisible,
        status,
        boot: window.veilBoot ? { ...window.veilBoot } : null,
        steady: window.veilSteady ? { ...window.veilSteady } : null,
        courier: window.veilCourierStats ? { ...window.veilCourierStats } : null,
        renderer: window.veilRenderer ? { ...window.veilRenderer } : null
      };
    })()`)
    if (state.retryVisible) throw new Error(`Boot failed in shell: ${state.status}`)
    if (state.ready) break
    await new Promise(resolve => setTimeout(resolve, 250))
  }
  if (!state?.ready) throw new Error(`Boot timed out after ${timeoutMs / 1000}s (last status: ${state?.status})`)
  // Wait one rendered frame after #wait removal so first-frame work is included.
  await evaluate(cdp, 'new Promise(r => requestAnimationFrame(() => r(true)))')
  const totalMs = Number((performance.now() - t0).toFixed(1))
  const boot = state.boot
  return {
    totalMs,
    fetchMs: boot?.loaded != null && boot?.start != null ? Number((boot.loaded - boot.start).toFixed(1)) : null,
    engineStartMs: boot?.ready != null && boot?.loaded != null ? Number((boot.ready - boot.loaded).toFixed(1)) : null,
    steady: state.steady,
    courier: state.courier,
    renderer: state.renderer,
    errors: [...errors]
  }
}

function parseArgs(argv) {
  const flag = name => argv.includes(name)
  const opt = (name, fallback) => argv.includes(name) ? argv[argv.indexOf(name) + 1] : fallback
  const positional = argv.find(a => !a.startsWith('--') && !['--runs', '--calm-sec', '--combat-sec', '--combat-delay', '--width', '--height', '--boot-timeout', '--chrome', '--cdp'].includes(argv[argv.indexOf(a) - 1]))
  return {
    url: positional || 'http://127.0.0.1:8766/',
    runs: Number(opt('--runs', 1)),
    calmSec: Number(opt('--calm-sec', 10)),
    combatSec: Number(opt('--combat-sec', 0)),
    combatDelay: Number(opt('--combat-delay', 0)),
    width: Number(opt('--width', 1280)),
    height: Number(opt('--height', 720)),
    bootTimeout: Number(opt('--boot-timeout', 180)),
    chrome: opt('--chrome', null),
    cdp: opt('--cdp', null),
    headless: flag('--headless'),
    json: flag('--json'),
    snippet: flag('--snippet')
  }
}

async function main() {
  const opts = parseArgs(process.argv.slice(2))
  if (opts.snippet) {
    console.log(`// Paste into Chrome DevTools Console on Veil (${opts.calmSec}s sample):`)
    console.log(`${frameSamplerScript(opts.calmSec * 1000)}.then(r => {
  const s = [...r.deltas].sort((a,b)=>a-b);
  const sum = s.reduce((a,b)=>a+b,0);
  const p = q => s[Math.min(s.length-1, Math.ceil(q/100*s.length)-1)] || 0;
  console.table({
    frames: s.length,
    meanFps: +(s.length/(sum/1000)).toFixed(2),
    p50Ms: +p(50).toFixed(2),
    p95Ms: +p(95).toFixed(2),
    p95Fps: +(1000/p(95)).toFixed(2),
    maxStallMs: +(s.at(-1)||0).toFixed(2),
    heapMiB: r.mem?.jsHeapUsedMiB ?? null,
    strange: r.veilRenderer?.strange ?? null
  });
});`)
    return
  }

  let profileDir = null, chromeProc = null, cdp = null
  const errors = []
  try {
    let endpoint = opts.cdp
    if (!endpoint) {
      profileDir = mkdtempSync(join(tmpdir(), 'veil-bench-'))
      const launched = await launchChrome(findChrome(opts.chrome), profileDir, opts)
      chromeProc = launched.proc
      endpoint = launched.origin
    }
    cdp = await openTarget(endpoint)
    await cdp.send('Page.enable')
    await cdp.send('Runtime.enable')
    await cdp.send('Emulation.setDeviceMetricsOverride', {
      width: opts.width,
      height: opts.height,
      deviceScaleFactor: 1,
      mobile: false
    })
    cdp.on('Runtime.consoleAPICalled', params => {
      if (params.type === 'error') {
        errors.push(params.args.map(a => a.value ?? a.description ?? '').join(' '))
      }
    })
    cdp.on('Runtime.exceptionThrown', params => {
      errors.push(params.exceptionDetails?.exception?.description || params.exceptionDetails?.text || 'Exception')
    })

    const report = {
      url: opts.url,
      viewport: { width: opts.width, height: opts.height },
      coldBoot: null,
      warmBoots: [],
      calm: null,
      combat: null
    }

    report.coldBoot = await measureBoot(cdp, opts.url, opts.bootTimeout * 1000, errors)
    for (let i = 0; i < opts.runs; i++) {
      await cdp.send('Page.navigate', { url: 'about:blank' })
      await new Promise(resolve => setTimeout(resolve, 250))
      report.warmBoots.push(await measureBoot(cdp, opts.url, opts.bootTimeout * 1000, errors))
    }

    if (opts.calmSec > 0) {
      const sample = await evaluate(cdp, frameSamplerScript(opts.calmSec * 1000))
      report.calm = computeFrameStats(sample.deltas, {
        ...(sample.mem ?? {}),
        veilRenderer: sample.veilRenderer
      })
    }
    if (opts.combatSec > 0) {
      if (opts.combatDelay > 0) {
        await new Promise(resolve => setTimeout(resolve, opts.combatDelay * 1000))
      }
      const sample = await evaluate(cdp, frameSamplerScript(opts.combatSec * 1000))
      report.combat = computeFrameStats(sample.deltas, {
        ...(sample.mem ?? {}),
        veilRenderer: sample.veilRenderer
      })
    }

    if (opts.json) console.log(JSON.stringify(report, null, 2))
    else console.log(formatReport(report))
  } finally {
    cdp?.close()
    if (chromeProc && !chromeProc.killed) chromeProc.kill('SIGTERM')
    if (profileDir) rmSync(profileDir, { recursive: true, force: true })
  }
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  main().catch(error => {
    console.error(error.message || error)
    process.exitCode = 1
  })
}
