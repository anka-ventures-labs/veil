// As in Wanderlust, intercept only Godot's pack. Resolve pieces against the
// published <base>. Leave streaming WASM compilation and other fetches native.
(() => {
  const plain = window.fetch.bind(window)
  const state = window.veilSteady = { waiting: false, retries: 0 }
  if (!window.veilPieces?.length) return
  window.fetch = (request, options) => {
    if (typeof request !== 'string' || new URL(request, document.baseURI).href !== new URL('index.pck', document.baseURI).href)
      return plain(request, options)
    let next = 0
    const stream = new ReadableStream({
      async pull(out) {
        const [name, size] = window.veilPieces[next]
        for (let attempt = 0; ; attempt++) {
          try {
            const bytes = await window.veilCourier(name, size, attempt > 0)
            state.waiting = false
            out.enqueue(bytes)
            if (++next === window.veilPieces.length) out.close()
            return
          } catch (error) {
            if (attempt === 5) throw error
            state.waiting = true
            state.retries++
            await new Promise(resolve => setTimeout(resolve, 500 * (attempt + 1)))
          }
        }
      }
    })
    return Promise.resolve(new Response(stream, { headers: { 'Content-Type': 'application/octet-stream' } }))
  }
})()
