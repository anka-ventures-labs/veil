// A phone ends a page that holds much over a gigabyte, and the packs alone were
// two thirds of one. Here they stay on the phone's disk, in a database: every piece
// is fetched once before the game starts, and read again from there, a piece at a
// time, when Godot asks for a part of it. Godot reads synchronously, so this does
// too when a piece is not already open: a blob of the database has an address that
// can be read without waiting, in about 2 ms. The browser's own cache is no place
// for them. An iPhone kept a part of 300 MB there, and every other piece came
// through the network again in the middle of play, half a second each.
// Only phones and tablets. A desktop keeps its packs in memory.
(() => {
  if (!window.veilMobile) return
  const ROOM = 80 * 1024 * 1024, TOGETHER = 6, TRIES = 5, PREFETCH_MAX = 1
  const PREFETCH_GAP = 60, PREFETCH_PAUSE = 2000
  const shelf = window.veilShelf = { room: ROOM, reads: 0, rereads: 0, prefetched: 0, slowest: 0, spent: 0, held: 0 }
  const open = new Map() // name -> bytes, the one used last at the end
  const seen = new Set() // piece names ever read synchronously

  // What the start reads from one end to the other waits in memory, which is
  // still empty then, and every piece leaves it with its first use.
  const ready = new Map()
  const owners = new Map() // mounted FS path -> Set(piece names)
  const liveParts = new Map() // mounted FS path -> parts array
  const pinned = new Set() // PCK directory pieces kept open while mounted
  const inflight = new Map() // name -> AbortController | null
  const prefetchQueue = []
  let prefetchActive = 0
  let prefetchTimer = 0
  let prefetchPausedUntil = 0

  shelf.clear = () => ready.clear()

  // The database, and the address of every piece in it. Without one (a private
  // window, a full disk) everything goes on through the browser's cache.
  const kept = new Map() // name -> blob address
  shelf.kept = kept
  shelf.fetched = 0 // pieces that came through the network before the start
  shelf.far = 0 // and those the game had to wait for
  const asked = request => new Promise((resolve, reject) => {
    request.onsuccess = () => resolve(request.result)
    request.onerror = () => reject(request.error)
  })
  const keyOf = name => new URL(name, document.baseURI).pathname
  let opening = null, database = null
  const store = mode => database.transaction('pieces', mode).objectStore('pieces')
  function openStore() {
    return opening ??= (async () => {
      try {
        const request = indexedDB.open('veil-shelf', 1)
        request.onupgradeneeded = () => request.result.createObjectStore('pieces')
        // Another tab can block the opening for good: the game starts without it then.
        database = await Promise.race([asked(request), new Promise((_, no) => setTimeout(no, 4000, new Error('blocked')))])
        // Pieces of older versions make room first.
        const now = new Set([window.veilPieces, ...Object.values(window.veilVolumes ?? {})].flat().map(([name]) => keyOf(name)))
        const old = (await asked(store('readonly').getAllKeys())).filter(key => !now.has(key))
        if (old.length) { const pieces = store('readwrite'); await Promise.all(old.map(key => asked(pieces.delete(key)))) }
        navigator.storage?.persist?.().catch(() => {})
      } catch (error) { database = null; console.warn('No room to keep the game on this device:', error?.message ?? error) }
    })()
  }
  async function keptPiece(name, size) {
    if (!database) return null
    const blob = await asked(store('readonly').get(keyOf(name))).catch(() => null)
    if (blob?.size !== size) return null
    if (!kept.has(name)) kept.set(name, URL.createObjectURL(blob))
    return blob
  }
  async function keep(name, bytes) {
    if (!database) return
    for (let again = false; ; again = true) {
      try {
        await asked(store('readwrite').put(new Blob([bytes]), keyOf(name)))
        await keptPiece(name, bytes.length) // the one on the disk, not the one in memory
        return
      } catch (error) {
        // An iPhone cuts the connection while another app is in front.
        if (!again && error?.name !== 'QuotaExceededError') { opening = null; await openStore(); if (database) continue }
        database = null
        console.warn('No room to keep the game on this device:', error?.message ?? error)
        return
      }
    }
  }
  // Addresses can die while another app is in front. One that fails is read
  // through the network, and all of them are made again behind it.
  let renewing = null
  function renew() {
    return renewing ??= (async () => {
      opening = null
      await openStore()
      for (const [name, size] of [...liveParts.values()].flat()) {
        const old = kept.get(name)
        kept.delete(name)
        if (await keptPiece(name, size)) { if (old) URL.revokeObjectURL(old) }
      }
      renewing = null
    })()
  }

  function evictOne(wantSize) {
    // Prefer evicting unpinned oldest entries first.
    let victim = null
    for (const [k, v] of open) {
      if (!pinned.has(k)) { victim = [k, v]; break }
    }
    if (!victim) victim = open.entries().next().value
    if (!victim) return null
    const [oldest, old] = victim
    open.delete(oldest)
    shelf.held -= old.length
    return old.length === wantSize ? old : null
  }

  function makeRoom(size) {
    let spare = null
    while (open.size && shelf.held + size > ROOM) {
      const reused = evictOne(size)
      if (reused) spare = reused
    }
    return spare
  }

  function putOpen(name, bytes) {
    if (open.has(name)) {
      open.delete(name)
      open.set(name, bytes)
      return
    }
    makeRoom(bytes.length)
    open.set(name, bytes)
    shelf.held += bytes.length
  }

  function cancelPrefetch(name) {
    for (let i = prefetchQueue.length - 1; i >= 0; i--) {
      if (prefetchQueue[i][0] === name) prefetchQueue.splice(i, 1)
    }
    if (!inflight.has(name)) return false
    const ctrl = inflight.get(name)
    inflight.delete(name)
    if (ctrl) { try { ctrl.abort() } catch {} }
    return true
  }

  function release(path) {
    const names = owners.get(path)
    if (!names) return
    owners.delete(path)
    liveParts.delete(path)
    for (const name of names) {
      pinned.delete(name)
      ready.delete(name)
      cancelPrefetch(name)
      const bytes = open.get(name)
      if (bytes) {
        open.delete(name)
        shelf.held -= bytes.length
      }
    }
  }
  shelf.drop = release

  function schedulePump(delay) {
    if (prefetchTimer || !prefetchQueue.length) return
    prefetchTimer = setTimeout(() => {
      prefetchTimer = 0
      pumpPrefetch()
    }, delay)
  }

  function schedulePrefetch(name, size) {
    if (typeof window.fetch !== 'function') return
    if (open.has(name) || ready.has(name) || inflight.has(name)) return
    for (let i = 0; i < prefetchQueue.length; i++) if (prefetchQueue[i][0] === name) return
    let owned = false
    for (const set of owners.values()) { if (set.has(name)) { owned = true; break } }
    if (!owned) return
    prefetchQueue.push([name, size])
    schedulePump(PREFETCH_GAP)
  }

  function pumpPrefetch() {
    if (prefetchActive >= PREFETCH_MAX || !prefetchQueue.length) return
    const now = performance.now()
    if (now < prefetchPausedUntil) {
      schedulePump(Math.max(PREFETCH_GAP, Math.ceil(prefetchPausedUntil - now)))
      return
    }
    while (prefetchActive < PREFETCH_MAX && prefetchQueue.length) {
      const [name, size] = prefetchQueue.shift()
      if (open.has(name) || ready.has(name) || inflight.has(name)) continue
      const ctrl = typeof AbortController === 'function' ? new AbortController() : null
      inflight.set(name, ctrl)
      prefetchActive++
      const load = async () => {
        try {
          const opts = ctrl ? { cache: 'force-cache', signal: ctrl.signal } : { cache: 'force-cache' }
          const from = kept.get(name) ?? name
          let res = await window.fetch(from, opts).catch(() => null)
          if ((!res || !res.ok) && !ctrl?.signal.aborted) {
            res = await window.fetch(name, ctrl ? { signal: ctrl.signal } : undefined).catch(() => null)
          }
          if (!res || !res.ok || ctrl?.signal.aborted) return
          const buf = await res.arrayBuffer()
          if (ctrl?.signal.aborted || buf.byteLength !== size) return
          let stillOwned = false
          for (const set of owners.values()) { if (set.has(name)) { stillOwned = true; break } }
          if (!stillOwned || open.has(name)) return
          putOpen(name, new Uint8Array(buf))
          shelf.prefetched++
        } catch {}
        finally {
          if (inflight.get(name) === ctrl) inflight.delete(name)
          prefetchActive--
          if (prefetchQueue.length) schedulePump(PREFETCH_GAP)
        }
      }
      load()
    }
  }

  // Once the boot world pack is evicted, gently warm hot core pieces (directory
  // and town sound bank) one at a time while idle on the title screen.
  function warmCore() {
    const idx = liveParts.get('index.pck')
    if (!idx || !idx.length) return
    schedulePrefetch(...idx[idx.length - 1])
    if (idx.length > 1) schedulePrefetch(...idx[idx.length - 2])
    const cap = Math.min(28, idx.length - 2)
    for (let i = 0; i < cap; i++) schedulePrefetch(...idx[i])
  }

  function warmDeferred(parts) {
    if (!parts.length) return
    schedulePrefetch(...parts[parts.length - 1])
    if (parts.length > 1) schedulePrefetch(...parts[parts.length - 2])
    if (parts.length > 2) schedulePrefetch(...parts[parts.length - 3])
    const head = Math.min(4, parts.length - 1)
    for (let i = 0; i < head; i++) schedulePrefetch(...parts[i])
  }

  // Called by game/read_ahead.gd to trickle upcoming pieces into LRU room.
  shelf.hint = (path, indices) => {
    const parts = liveParts.get(path)
    if (!parts || !parts.length || !indices) return
    const len = Number(indices.length) || 0
    for (let i = 0; i < len; i++) {
      const idx = Number(indices[i])
      if (idx >= 0 && idx < parts.length) schedulePrefetch(...parts[idx])
    }
  }

  // Once through the network, and dropped at once: only the disk shall keep it.
  shelf.fill = async (parts, progress, soon = []) => {
    const wanted = new Set(soon.map(([name]) => name))
    const total = parts.reduce((sum, [, size]) => sum + size, 0)
    await openStore()
    let next = 0, done = 0, failed = null
    const worker = async () => {
      while (next < parts.length && !failed) {
        const [name, size] = parts[next++]
        for (let attempt = 0; ; attempt++) {
          try {
            const blob = await keptPiece(name, size)
            if (blob && !wanted.has(name)) break
            const bytes = new Uint8Array(blob ? await blob.arrayBuffer() : await window.veilCourier(name, size, attempt > 0))
            if (!blob) { shelf.fetched++; await keep(name, bytes) }
            if (wanted.has(name)) ready.set(name, bytes)
            break
          } catch (error) {
            if (failed || attempt === TRIES) { failed ??= error; return }
            window.veilSteady.waiting = true
            await new Promise(resolve => setTimeout(resolve, 500 * (attempt + 1)))
          }
        }
        window.veilSteady.waiting = false
        done += size
        progress(done / total)
      }
    }
    await Promise.all(Array.from({ length: TOGETHER }, worker))
    window.veilSteady.waiting = false
    if (failed) throw failed
  }

  function piece(name, size) {
    let bytes = open.get(name)
    if (bytes) {
      open.delete(name)
      open.set(name, bytes)
      return bytes
    }
    bytes = ready.get(name)
    if (bytes) {
      ready.delete(name)
      putOpen(name, bytes)
      return bytes
    }
    // Pause background prefetch during active sync reads, and abort any
    // in-flight prefetch for this exact URL before opening a sync XHR so
    // Chrome and WebKit cannot deadlock on a shared HTTP cache entry lock.
    const start = performance.now()
    prefetchPausedUntil = start + PREFETCH_PAUSE
    const wasInflight = cancelPrefetch(name)
    let text = ''
    for (let attempt = 0; attempt < 3 && text.length !== size; attempt++) {
      const ask = new XMLHttpRequest()
      const near = attempt === 0 && kept.get(name)
      if (!near) shelf.far++
      const url = near || (wasInflight && attempt === 0 ? name + (name.includes('?') ? '&s=1' : '?s=1') : name)
      ask.open('GET', url, false)
      // The one way to read bytes without waiting outside a worker.
      ask.overrideMimeType('text/plain; charset=x-user-defined')
      if (attempt > 1) ask.setRequestHeader('Cache-Control', 'no-cache')
      try { ask.send(); text = ask.status === 200 ? ask.responseText : '' } catch { text = '' }
      if (near && text.length !== size) setTimeout(renew)
    }
    if (text.length !== size) {
      console.error(`Game data unavailable: ${name}`)
      return null
    }
    // Use the memory of the piece that goes: garbage of this size piles up.
    bytes = makeRoom(size) ?? new Uint8Array(size)
    for (let i = 0; i < size; i++) bytes[i] = text.charCodeAt(i)
    text = ''
    open.set(name, bytes)
    if (seen.has(name)) shelf.rereads++
    else seen.add(name)
    shelf.reads++
    shelf.held += size
    const elapsed = performance.now() - start
    shelf.spent += elapsed
    shelf.slowest = Math.max(shelf.slowest, elapsed)
    return bytes
  }

  // What is handed to copyToFS instead of bytes. All pieces but the last are equal.
  shelf.book = parts => ({
    veilMount(FS, path) {
      const total = parts.reduce((sum, [, size]) => sum + size, 0), each = parts[0][1]
      owners.set(path, new Set(parts.map(([name]) => name)))
      liveParts.set(path, parts)
      if (parts.length) pinned.add(parts[parts.length - 1][0])
      if (typeof FS.unlink === 'function' && !FS._veilShelfUnlink) {
        const origUnlink = FS.unlink.bind(FS)
        FS._veilShelfUnlink = true
        FS.unlink = p => {
          release(p)
          const res = origUnlink(p)
          if (p === '/tmp/veil-lingzhou.pck') warmCore()
          return res
        }
      }
      if (path === '/tmp/veil-campaign.pck') warmDeferred(parts)
      FS.writeFile(path, new Uint8Array(0))
      const { node } = FS.lookupPath(path)
      node.usedBytes = total
      node.stream_ops = {
        ...node.stream_ops,
        read(stream, buffer, offset, length, position) {
          const end = Math.min(position + length, total)
          let at = position
          while (at < end) {
            const index = Math.floor(at / each), bytes = piece(...parts[index])
            if (!bytes) throw new FS.ErrnoError(29)
            const from = at - index * each, n = Math.min(end - at, bytes.length - from)
            buffer.set(bytes.subarray(from, from + n), offset + at - position)
            at += n
          }
          return Math.max(0, at - position)
        },
        write() { throw new FS.ErrnoError(2) },
        mmap() { throw new FS.ErrnoError(43) }
      }
    }
  })
})()
