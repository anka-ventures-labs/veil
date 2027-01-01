// A phone ends a page that holds much over a gigabyte, and the packs alone were
// two thirds of one. Here they stay in the browser's own cache on the disk: every
// piece is fetched once before the game starts, and read again from there, a
// piece at a time, when Godot asks for a part of it. Godot reads synchronously,
// so this does too. Only phones and tablets. A desktop keeps its packs in memory.
(() => {
  if (!window.veilMobile) return
  const ROOM = 40 * 1024 * 1024, TOGETHER = 6, TRIES = 5
  const shelf = window.veilShelf = { room: ROOM, reads: 0, slowest: 0, spent: 0, held: 0 }
  const open = new Map() // name -> bytes, the one used last at the end

  // What the start reads from one end to the other waits in memory, which is
  // still empty then, and every piece leaves it with its first use.
  const ready = new Map()
  shelf.clear = () => ready.clear()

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

  function makeRoom(size) {
    let spare
    while (open.size && shelf.held + size > ROOM) {
      const [oldest, old] = open.entries().next().value
      open.delete(oldest)
      shelf.held -= old.length
      if (old.length === size) spare = old
    }
    return spare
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
      makeRoom(size)
      open.set(name, bytes)
      shelf.held += size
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
    open.set(name, bytes)
    shelf.reads++
    shelf.held += size
    shelf.spent += performance.now() - start
    shelf.slowest = Math.max(shelf.slowest, performance.now() - start)
    return bytes
  }

  // What is handed to copyToFS instead of bytes. All pieces but the last are equal.
  shelf.book = parts => ({
    veilMount(FS, path) {
      const total = parts.reduce((sum, [, size]) => sum + size, 0), each = parts[0][1]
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
