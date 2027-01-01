// A phone ends a page that holds much over a gigabyte, and the packs alone were
// two thirds of one. Here they stay in the browser's own cache on the disk: every
// piece is fetched once before the game starts, and read again from there, a
// piece at a time, when Godot asks for a part of it. Godot reads synchronously,
// so this does too when a piece is not already open. Only phones and tablets.
// A desktop keeps its packs in memory.
(() => {
  if (!window.veilMobile) return
  const ROOM = 48 * 1024 * 1024, TOGETHER = 6, TRIES = 5, PREFETCH_MAX = 2
  const shelf = window.veilShelf = { room: ROOM, reads: 0, rereads: 0, prefetched: 0, slowest: 0, spent: 0, held: 0 }
  const open = new Map() // name -> bytes, the one used last at the end
  const seen = new Set() // piece names ever read synchronously

  // What the start reads from one end to the other waits in memory, which is
  // still empty then, and every piece leaves it with its first use.
  const ready = new Map()
  const owners = new Map() // mounted FS path -> Set(piece names)
  const liveParts = new Map() // mounted FS path -> parts array
  const pinned = new Set() // PCK directory pieces kept open while mounted
  const inflight = new Set()
  const prefetchQueue = []
  let prefetchActive = 0

  shelf.clear = () => ready.clear()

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

  function release(path) {
    const names = owners.get(path)
    if (!names) return
    owners.delete(path)
    liveParts.delete(path)
    for (const name of names) {
      pinned.delete(name)
      ready.delete(name)
      const bytes = open.get(name)
      if (bytes) {
        open.delete(name)
        shelf.held -= bytes.length
      }
    }
  }
  shelf.drop = release

  function schedulePrefetch(name, size) {
    if (typeof window.fetch !== 'function') return
    if (open.has(name) || ready.has(name) || inflight.has(name)) return
    // Only prefetch while the owning pack is still mounted.
    let owned = false
    for (const set of owners.values()) { if (set.has(name)) { owned = true; break } }
    if (!owned) return
    inflight.add(name)
    prefetchQueue.push([name, size])
    pumpPrefetch()
  }

  function pumpPrefetch() {
    while (prefetchActive < PREFETCH_MAX && prefetchQueue.length) {
      const [name, size] = prefetchQueue.shift()
      if (open.has(name) || ready.has(name)) { inflight.delete(name); continue }
      prefetchActive++
      const load = async () => {
        try {
          let res = await window.fetch(name, { cache: 'force-cache' }).catch(() => null)
          if (!res || !res.ok) res = await window.fetch(name).catch(() => null)
          if (!res || !res.ok) return
          const buf = await res.arrayBuffer()
          if (buf.byteLength !== size) return
          // Verify the pack was not unlinked while fetch was in flight.
          let stillOwned = false
          for (const set of owners.values()) { if (set.has(name)) { stillOwned = true; break } }
          if (!stillOwned || open.has(name)) return
          putOpen(name, new Uint8Array(buf))
          shelf.prefetched++
        } catch {}
        finally {
          inflight.delete(name)
          prefetchActive--
          pumpPrefetch()
        }
      }
      load()
    }
  }

  // Once the boot world pack is evicted, asynchronously pull hot core pieces
  // (directory, sound bank, scripts) into the freed LRU room via fetch() so
  // mid-play sound effects and scenes need no synchronous XHR or string copy.
  function warmCore() {
    const idx = liveParts.get('index.pck')
    if (!idx || !idx.length) return
    schedulePrefetch(...idx[idx.length - 1])
    if (idx.length > 1) schedulePrefetch(...idx[idx.length - 2])
    // First 28 pieces hold the town sound bank (~27 MiB) right at offset 0.
    const cap = Math.min(28, idx.length - 2)
    for (let i = 0; i < cap; i++) schedulePrefetch(...idx[i])
  }

  function warmDeferred(parts) {
    if (!parts.length) return
    // Directory + tail (opening film voices) + head (gun bank & hands).
    schedulePrefetch(...parts[parts.length - 1])
    if (parts.length > 1) schedulePrefetch(...parts[parts.length - 2])
    if (parts.length > 2) schedulePrefetch(...parts[parts.length - 3])
    const head = Math.min(4, parts.length - 1)
    for (let i = 0; i < head; i++) schedulePrefetch(...parts[i])
  }

  // Once through the network, and dropped at once: only the cache shall keep it.
  shelf.fill = async (parts, progress, soon = []) => {
    const wanted = new Set(soon.map(([name]) => name))
    const total = parts.reduce((sum, [, size]) => sum + size, 0)
    let next = 0, done = 0, failed = null
    const worker = async () => {
      while (next < parts.length && !failed) {
        const [name, size] = parts[next++]
        for (let attempt = 0; ; attempt++) {
          try {
            const bytes = await window.veilCourier(name, size, attempt > 0)
            if (wanted.has(name)) ready.set(name, new Uint8Array(bytes))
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
    const start = performance.now()
    let text = ''
    for (let attempt = 0; attempt < 3 && text.length !== size; attempt++) {
      const ask = new XMLHttpRequest()
      ask.open('GET', name, false)
      // The one way to read bytes without waiting outside a worker.
      ask.overrideMimeType('text/plain; charset=x-user-defined')
      if (attempt) ask.setRequestHeader('Cache-Control', 'no-cache')
      try { ask.send(); text = ask.status === 200 ? ask.responseText : '' } catch { text = '' }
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
          let lastIndex = -1
          while (at < end) {
            const index = Math.floor(at / each), bytes = piece(...parts[index])
            if (!bytes) throw new FS.ErrnoError(29)
            const from = at - index * each, n = Math.min(end - at, bytes.length - from)
            buffer.set(bytes.subarray(from, from + n), offset + at - position)
            at += n
            lastIndex = index
          }
          // Speculatively warm the next piece asynchronously so sequential
          // resource/audio reads don't stall the main thread on the next step.
          if (lastIndex >= 0 && lastIndex + 1 < parts.length) {
            schedulePrefetch(...parts[lastIndex + 1])
          }
          return Math.max(0, at - position)
        },
        write() { throw new FS.ErrnoError(2) },
        mmap() { throw new FS.ErrnoError(43) }
      }
    }
  })
})()
