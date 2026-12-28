// As in Wanderlust, intercept only Godot's pack. Resolve pieces against the
// published <base>. Leave streaming WASM compilation and other fetches native.
// Stream pieces through a bounded 6-way sliding window while delivering them
// strictly in order to Godot's ReadableStream.
(() => {
  const CONCURRENCY = 6
  const MAX_RETRIES = 5
  const plain = window.fetch.bind(window)
  const state = window.veilSteady = { waiting: false, retries: 0, concurrency: CONCURRENCY }
  if (!window.veilPieces?.length) return
  window.fetch = (request, options) => {
    if (typeof request !== 'string' || new URL(request, document.baseURI).href !== new URL('index.pck', document.baseURI).href)
      return plain(request, options)
    const pieces = window.veilPieces
    const total = pieces.reduce((sum, [, size]) => sum + size, 0)
    const abort = typeof AbortController === 'function' ? new AbortController() : null
    let next = 0, started = 0, retrying = 0, stopped = false
    const inflight = new Map()

    async function loadPiece(index) {
      const [name, size] = pieces[index]
      let failed = false
      try {
        for (let attempt = 0; ; attempt++) {
          if (stopped) return { ok: false, error: new Error('Aborted') }
          try {
            const bytes = await window.veilCourier(name, size, attempt > 0, abort?.signal)
            return { ok: true, bytes }
          } catch (error) {
            if (stopped || attempt === MAX_RETRIES) return { ok: false, error }
            if (!failed) {
              failed = true
              retrying++
            }
            state.waiting = true
            state.retries++
            await new Promise(resolve => setTimeout(resolve, 500 * (attempt + 1)))
          }
        }
      } finally {
        if (failed) {
          retrying--
          state.waiting = retrying > 0
        }
      }
    }

    function fill() {
      while (!stopped && started < pieces.length && inflight.size < CONCURRENCY) {
        const index = started++
        inflight.set(index, loadPiece(index))
      }
    }

    const stream = new ReadableStream({
      start() {
        fill()
      },
      async pull(out) {
        if (next >= pieces.length) {
          out.close()
          return
        }
        fill()
        const result = await inflight.get(next)
        inflight.delete(next)
        next++
        if (!result.ok) {
          stopped = true
          abort?.abort()
          inflight.clear()
          throw result.error
        }
        fill()
        out.enqueue(result.bytes)
        if (next === pieces.length) out.close()
      },
      cancel() {
        stopped = true
        abort?.abort()
        inflight.clear()
      }
    }, { highWaterMark: 0 })
    return Promise.resolve(new Response(stream, {
      headers: {
        'Content-Type': 'application/octet-stream',
        'Content-Length': String(total)
      }
    }))
  }
})()
