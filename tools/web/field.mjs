// Injected into a measured game page before the first engine script. No
// credentials, input events, URLs, identifiers from the device or save data.
export function installField(session, pack, local) {
  const canvas = document.querySelector('#canvas')
  const button = document.createElement('button')
  button.style.cssText = 'position:fixed;top:max(3px,env(safe-area-inset-top));left:21%;z-index:99;font:12px system-ui;padding:7px;color:#fff;background:#102326e6;border:1px solid #dfb876;border-radius:6px;touch-action:manipulation'
  button.title = 'Stop sharing performance and save a local report'
  document.body.append(button)
  const history = [], queue = []
  let active = true, sending = 0, state = local ? 'Local' : 'Starting', seq = 0, lastFps = 0
  const show = () => {
    button.textContent = active ? (lastFps ? lastFps.toFixed(0)+' fps · ' : '') + state : 'Save report'
  }
  show()
  async function send() {
    if (sending >= 4 || !queue.length || !active) return
    // Boot can block the main thread long after an upload has reached
    // the server. A pending acknowledgement must not block the next phase.
    sending++
    const record = queue.pop()
    const abort = new AbortController()
    const timer = setTimeout(() => abort.abort(), record.phase === 'play' ? 30000 : 180000)
    try {
      const res = await fetch('/measure', {method:'POST', mode:'same-origin', keepalive:true,
        headers:{'Content-Type':'application/json','X-Veil-Measure':'1'}, signal:abort.signal,
        body:JSON.stringify(record)})
      if (!res.ok || !(await res.json()).ok) throw Error()
      state = 'Live'
    } catch {
      state = 'Offline'
      if (queue.length < 60) queue.unshift(record)
    }
    finally { sending--; clearTimeout(timer); show() }
    if (queue.length && state === 'Live') setTimeout(send, 700)
  }
  const now = () => performance.now()
  const round = x => Math.round(x * 100) / 100
  function pct(a, p) {
    if (!a.length) return 0
    a.sort((a,b) => a-b)
    return round(a[Math.ceil(a.length*p/100)-1])
  }
  let gl, timer, frame, query, lastQuery = -Infinity, lastPoll = -Infinity
  let phase, previous, begin = now(), draws, triangles, shadows, links, tasks, longest
  let intervals, cpu, before, submit, gpu, width, height, small
  let cast = 0, packs = 0, failed = 0, slowest = 0
  function reset() {
    intervals = []; cpu = []; before = []; submit = []; gpu = []
    draws = triangles = shadows = links = tasks = longest = slowest = 0
    begin = now()
  }
  reset()
  const observers = []
  function observe(type, fn) {
    if (!window.PerformanceObserver?.supportedEntryTypes?.includes(type)) return
    const observer = new PerformanceObserver(list => {
      for (const item of list.getEntries()) fn(item)
    })
    observer.observe({type, buffered:true})
    observers.push(observer)
  }
  observe('longtask', item => { tasks++; longest = Math.max(longest,item.duration) })
  observe('resource', item => {
    const path = new URL(item.name).pathname
    if (path.startsWith('/cast/')) cast++
    else if (path.includes('.pck.')) packs++
    else if (!path.endsWith('.wasm')) return
    if (item.responseStatus >= 400) failed++
    slowest = Math.max(slowest, item.duration)
  })
  function stage() {
    const b = window.veilBoot
    if (b?.ready != null) return document.getElementById('wait') ? 'travel' : 'play'
    return b?.loaded != null ? 'prepare' : 'download'
  }
  function flush(label = phase) {
    if (!active) return
    const b = window.veilBoot, n = cpu.length, stats = window.veilCourierStats
    const elapsed = intervals.reduce((x,y) => x+y,0)
    const fps = elapsed ? round(1000*intervals.length/elapsed) : 0
    if (fps) lastFps = fps
    const record = {session,pack,phase:label,seq:seq++,elapsedMs:round(now()-begin),
      width:canvas.width, height:canvas.height, touch:Number(!!window.veilMobile),
      frames:n, intervals:intervals.length, fps,
      p50:pct(intervals,50), p95:pct(intervals,95), p99:pct(intervals,99), worst:pct(intervals,100),
      over22:intervals.filter(x=>x>1000/45).length, over50:intervals.filter(x=>x>50).length,
      over100:intervals.filter(x=>x>100).length,
      cpu50:pct(cpu,50), cpu95:pct(cpu,95), before95:pct(before,95), submit95:pct(submit,95),
      draws:Math.round(draws/(n||1)),triangles:Math.round(triangles/(n||1)),
      auxTriangles:Math.round(shadows/(n||1)),links,
      timer:Number(!!timer),gpu50:pct(gpu,50),gpu95:pct(gpu,95),gpuSamples:gpu.length,
      longTasks:tasks,longestTask:round(longest),cast,packs,failed,slowestAssetMs:round(slowest),
      fetchedMiB:round((stats?.bytes || 0)/1048576),hits:stats?.hits||0,retries:window.veilSteady?.retries || 0}
    if (performance.memory) record.heapMiB = round(performance.memory.usedJSHeapSize / 1048576)
    if (b?.ready != null) record.bootMs = round(b.ready-b.start)
    if (b?.loaded != null) record.loadMs = round(b.loaded-b.start)
    history.push(record)
    if (history.length > 1440) history.shift()
    if (local) { show(); return }
    queue.push(record)
    if (queue.length > 60) queue.shift()
    reset()
    send()
  }
  function checkStage() {
    const next = stage()
    if (next === phase) return
    flush()
    previous = undefined
    phase = next
  }
  phase = stage()
  // Sample the GPU asynchronously up to twice per second. Some WebKit
  // devices have no timer queries. Never synchronously wait for a result.
  function poll(start) {
    if (!timer || !query || start-lastPoll < 100) return
    lastPoll = start
    const invalid = gl.getParameter(timer.GPU_DISJOINT_EXT)
    if (!invalid && !gl.getQueryParameter(query.handle,gl.QUERY_RESULT_AVAILABLE)) return
    if (!invalid && query.phase === phase)
      gpu.push(gl.getQueryParameter(query.handle,gl.QUERY_RESULT)/1e6)
    gl.deleteQuery(query.handle)
    query = null
  }
  const proto = WebGL2RenderingContext.prototype
  const undo = []
  function wrap(name, factory) {
    const original = proto[name]
    proto[name] = factory(original)
    undo.push(() => { proto[name] = original })
  }
  wrap('viewport', original => function(x,y,w,h) {
    if (this.canvas === canvas) {
      if (!gl) { gl = this; timer = gl.getExtension('EXT_disjoint_timer_query_webgl2') }
      width = w; height = h
      small = w === h || w === 2*h
    }
    return original.call(this,x,y,w,h)
  })
  wrap('linkProgram', original => function(program) {
    if (this.canvas === canvas) links++
    return original.call(this,program)
  })
  function draw(mode,count,instances) {
    if (!frame) return
    if (!frame.draws++) {
      frame.first = now()
      if (timer && !query && frame.first-lastQuery >= 500 &&
          !gl.getQuery(timer.TIME_ELAPSED_EXT,gl.CURRENT_QUERY)) {
        const handle = gl.createQuery()
        if (handle) {
          gl.beginQuery(timer.TIME_ELAPSED_EXT, handle)
          frame.query = handle
          lastQuery = frame.first
        }
      }
    }
    const size = mode === 4 ? Math.floor(count/3) : mode === 5 || mode === 6 ? Math.max(0,count-2) : 0
    frame.triangles += size * instances
    if (small && width !== canvas.width && height !== canvas.height) frame.shadow += size * instances
  }
  wrap('drawArrays', f => function(m,a,n) { if (this===gl) draw(m,n,1); return f.call(this,m,a,n) })
  wrap('drawElements', f => function(m,n,t,o) { if (this===gl) draw(m,n,1); return f.call(this,m,n,t,o) })
  wrap('drawArraysInstanced', f => function(m,a,n,i) { if (this===gl) draw(m,n,i); return f.call(this,m,a,n,i) })
  wrap('drawElementsInstanced', f => function(m,n,t,o,i) { if (this===gl) draw(m,n,i); return f.call(this,m,n,t,o,i) })
  const request = window.requestAnimationFrame
  window.requestAnimationFrame = callback => request.call(window, timestamp => {
    if (!active || document.hidden) return callback(timestamp)
    checkStage()
    const start = now()
    poll(start)
    frame = {draws:0,triangles:0,shadow:0}
    try { return callback(timestamp) } finally {
      const end = now()
      if (frame.query) {
        gl.endQuery(timer.TIME_ELAPSED_EXT)
        query = {phase, handle:frame.query}
      }
      if (frame.draws) {
        if (previous != null && timestamp > previous) intervals.push(timestamp-previous)
        previous = timestamp
        cpu.push(end-start)
        before.push(frame.first-start)
        submit.push(end-frame.first)
        draws += frame.draws
        triangles += frame.triangles
        shadows += frame.shadow
      }
      frame = null
    }
  })
  const tick = setInterval(() => {
    if (!document.hidden) { checkStage(); if (now()-begin >= 4800) flush() }
  },1000)
  document.addEventListener('visibilitychange', () => {
    if (!active) return
    if (document.hidden) flush()
    else reset()
    previous = undefined
  })
  canvas.addEventListener('webglcontextlost', () => flush('lost'))
  window.addEventListener('error', () => { if (active && now()-begin > 1000) flush('error') })
  window.addEventListener('pagehide', () => { if (!document.hidden) flush() })
  button.onclick = () => {
    if (active) {
      flush()
      active = false
      clearInterval(tick)
      window.requestAnimationFrame = request
      for (const restore of undo) restore()
      for (const obs of observers) obs.disconnect()
      if (query) gl.deleteQuery(query.handle)
      show()
    }
    const url = URL.createObjectURL(new Blob([JSON.stringify(history)],{type:'application/json'}))
    const a = document.createElement('a')
    a.download = 'veil-performance.json'; a.href = url; a.click()
    setTimeout(()=> URL.revokeObjectURL(url),60000)
  }
  flush()
}
