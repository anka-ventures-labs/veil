// The browser decodes Brotli before exposing the stream. Verify decoded sizes
// and keep a complete piece before handing it to Godot, so retries never overlap.
// On immutable /v-<hash>/ builds, cache decoded pieces in Cache Storage so warm
// reloads skip both HTTP and Brotli decompression.
(() => {
  const STALL_MS = 30000
  const CACHE_PREFIX = 'veil-pck-'
  const stats = window.veilCourierStats = { hits: 0, misses: 0, bytes: 0 }
  let cachePromise = null
  let cacheWritable = true

  function versionedCacheName() {
    const base = typeof document !== 'undefined' ? document.baseURI : ''
    const match = base.match(/\/(v-[0-9a-f]{12})\/$/i)
    return match ? CACHE_PREFIX + match[1].toLowerCase() : null
  }

  function openPieceCache() {
    const name = versionedCacheName()
    if (!name) return null
    // A phone reads from the browser's own cache (shelf.js). A second copy of
    // every piece would only take its memory and storage.
    if (window.veilShelf) {
      cachePromise ??= Promise.resolve().then(() => caches.keys()).then(keys => Promise.all(
        keys.filter(key => key.startsWith(CACHE_PREFIX)).map(key => caches.delete(key)))).then(() => null).catch(() => null)
      return cachePromise
    }
    if (!cachePromise) {
      // Sandboxed or storage-blocked pages can throw even on reading caches.
      cachePromise = Promise.resolve().then(() => caches.open(name)).then(cache => {
        // Prune older Veil piece caches asynchronously so only the live version persists.
        if (typeof caches.keys === 'function') {
          caches.keys().then(keys => Promise.all(
            keys.filter(key => key.startsWith(CACHE_PREFIX) && key !== name)
              .map(key => caches.delete(key).catch(() => {}))
          )).catch(() => {})
        }
        return cache
      }).catch(() => null)
    }
    return cachePromise
  }

  function cacheKeyFor(url) {
    try {
      return new URL(url, document.baseURI).href
    } catch {
      return url
    }
  }

  window.veilCourier = async function (url, size, retry, externalSignal) {
    const cache = await openPieceCache()
    const cacheKey = cache ? cacheKeyFor(url) : null

    if (cache && cacheKey) {
      if (retry) {
        cache.delete(cacheKey).catch(() => {})
      } else {
        try {
          const cached = await cache.match(cacheKey)
          if (cached) {
            const bytes = new Uint8Array(await cached.arrayBuffer())
            if (bytes.byteLength === size) {
              stats.hits++
              stats.bytes += size
              return bytes
            }
            cache.delete(cacheKey).catch(() => {})
          }
        } catch { /* fall back to network */ }
      }
    }

    const controller = new AbortController()
    const onExternalAbort = () => controller.abort()
    if (externalSignal) {
      if (externalSignal.aborted) controller.abort()
      else externalSignal.addEventListener('abort', onExternalAbort, { once: true })
    }

    let lastActivity = Date.now()
    let timer
    function checkStall() {
      const remaining = STALL_MS - (Date.now() - lastActivity)
      if (remaining <= 0) controller.abort()
      else timer = setTimeout(checkStall, remaining)
    }
    timer = setTimeout(checkStall, STALL_MS)

    try {
      const response = await fetch(url, { signal: controller.signal, cache: retry ? 'reload' : 'default' })
      lastActivity = Date.now()
      if (response.status !== 200) {
        await response.body?.cancel()
        throw new Error(`${url}: HTTP ${response.status}`)
      }
      let bytes
      if (!response.body) {
        bytes = new Uint8Array(await response.arrayBuffer())
        if (bytes.byteLength > size) throw new Error(`${url}: oversized piece`)
        if (bytes.byteLength !== size) throw new Error(`${url}: ${bytes.byteLength} of ${size} bytes`)
      } else {
        const reader = response.body.getReader()
        let first = null
        let offset = 0
        for (;;) {
          const { done, value } = await reader.read()
          if (done) break
          lastActivity = Date.now()
          const len = value.byteLength
          if (!len) continue
          if (offset + len > size) {
            await reader.cancel()
            throw new Error(`${url}: oversized piece`)
          }
          // Avoid allocating and copying when a piece arrives in one full chunk.
          if (offset === 0 && len === size) {
            first = value
            offset = len
            continue
          }
          if (!bytes) {
            bytes = new Uint8Array(size)
            if (first) {
              bytes.set(first, 0)
              first = null
            }
          }
          bytes.set(value, offset)
          offset += len
        }
        if (offset !== size) throw new Error(`${url}: ${offset} of ${size} bytes`)
        bytes = bytes ?? first ?? new Uint8Array(0)
      }

      stats.misses++
      stats.bytes += size
      if (cache && cacheKey && cacheWritable) {
        cache.put(cacheKey, new Response(bytes, {
          headers: { 'Content-Type': 'application/octet-stream' }
        })).catch(error => {
          if (error?.name === 'QuotaExceededError') cacheWritable = false
        })
      }
      return bytes
    } finally {
      clearTimeout(timer)
      externalSignal?.removeEventListener('abort', onExternalAbort)
    }
  }
})()
