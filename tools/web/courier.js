// The browser decodes Brotli before exposing the stream. Verify decoded sizes
// and keep a complete piece before handing it to Godot, so retries never overlap.
window.veilCourier = async function (url, size, retry) {
  const controller = new AbortController()
  let timer
  function arm() {
    clearTimeout(timer)
    timer = setTimeout(() => controller.abort(), 30000)
  }
  arm()
  try {
    const response = await fetch(url, { signal: controller.signal, cache: retry ? 'reload' : 'default' })
    if (response.status !== 200) {
      await response.body?.cancel()
      throw new Error(`${url}: HTTP ${response.status}`)
    }
    const reader = response.body.getReader(), bytes = new Uint8Array(size)
    let offset = 0
    for (;;) {
      const { done, value } = await reader.read()
      if (done) break
      arm()
      if (offset + value.length > size) {
        await reader.cancel()
        throw new Error(`${url}: oversized piece`)
      }
      bytes.set(value, offset)
      offset += value.length
    }
    if (offset !== size) throw new Error(`${url}: ${offset} of ${size} bytes`)
    return bytes
  } finally { clearTimeout(timer) }
}
