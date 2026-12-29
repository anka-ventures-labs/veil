// As in Wanderlust, intercept only Godot's pack. Resolve pieces against the
// published <base>. Leave streaming WASM compilation and other fetches native.
// Stream pieces through a bounded sliding window while delivering them
// strictly in order to Godot's ReadableStream.
(() => {
  const CONCURRENCY = window.veilMobile ? 2 : 6
  const MAX_RETRIES = 5
  const plain = window.fetch.bind(window)
  const state = window.veilSteady = { waiting: false, retries: 0, concurrency: CONCURRENCY }
  if (!window.veilPieces?.length) return
  // Fill one pre-sized allocation. Response.arrayBuffer() can keep every
  // chunk live until a second, contiguous buffer is available.
  state.readPack = async (path, size, progress, parts = null) => {
    if (!Number.isSafeInteger(size) || size <= 0) throw new Error('Missing game pack size')
    const pack = new Uint8Array(size)
    const reader = (parts ? response(parts) : await window.fetch(path)).body.getReader()
    let offset = 0
    try {
      for (;;) {
        const { value, done } = await reader.read()
        if (done) break
        if (value.length > size - offset) throw new Error('Oversized game pack')
        pack.set(value, offset)
        offset += value.length
        progress(offset / size)
      }
      if (offset !== size) throw new Error('Truncated game pack')
      return pack.buffer
    } catch (error) {
      await reader.cancel().catch(() => {})
      throw error
    }
  }
  window.fetch = (request, options) => {
    if (typeof request !== 'string' || new URL(request, document.baseURI).href !== new URL('index.pck', document.baseURI).href)
      return plain(request, options)
    return Promise.resolve(response(window.veilPieces))
  }
  function response(pieces) {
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
    return new Response(stream, {
      headers: {
        'Content-Type': 'application/octet-stream',
        'Content-Length': String(total)
      }
    })
  }
})()
