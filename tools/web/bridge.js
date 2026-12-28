// Laid before Godot's own audio worklet by pack.mjs. Without threads a game mixes its sound between two pictures, and when one comes late there is nothing to play: the worklet
// leaves silence, breaking off and coming back in one sample, which one hears as clicks. Here the last moment is played on instead, backwards from where it stopped, so it goes on
// without a step, fades if nothing comes for long, and gives way within a few milliseconds to what does come. Surf, tyres and wind hide it wholly, music and voices nearly.
const plainly = globalThis.registerProcessor
globalThis.registerProcessor = (name, Player) => plainly(name, class extends Player {
  process(inputs, outputs, more) {
    const going = super.process(inputs, outputs, more), out = outputs[0]
    if (!out?.length || !out[0].length) return going
    // What left for the ear in the last 0.17 s, bridged or not. Up to 0.35 s are played on, with 5 ms to blend.
    const b = this.bridge_ ??= { past: out.map(() => new Float32Array(Math.round(sampleRate * 0.17))), at: 0, still: Infinity, from: null, back: 0, way: 1, loud: 0, over: 0 }
    const n = out[0].length, long = b.past[0].length, blend = Math.round(sampleRate * 0.005), fade = 1 / (sampleRate * 0.35)
    const silent = out.every((one) => one.every((v) => v === 0))
    if (silent && b.over < blend && b.still < long) {
      // Also when it comes back for a moment only: the last thing heard is where it goes on.
      b.from = b.past.map((one) => { const all = new Float32Array(long); all.set(one.subarray(b.at)); all.set(one.subarray(0, b.at), long - b.at); return all })
      b.back = 0; b.way = 1; b.loud = 1; b.over = blend
    }
    for (let i = 0; i < n && b.over > 0; i++) {
      const part = silent ? 1 : b.over / blend
      for (let c = 0; c < out.length; c++) out[c][i] = out[c][i] * (1 - part) + (b.from[c] ?? b.from[0])[long - 1 - b.back] * b.loud * b.loud * part
      b.back += b.way
      if (b.back >= long - 1 || b.back <= 0) b.way = -b.way
      b.loud = Math.max(0, b.loud - fade)
      if (!silent) b.over--
    }
    let heard = false
    for (let c = 0; c < b.past.length; c++) for (let i = 0; i < n; i++) if ((b.past[c][(b.at + i) % long] = (out[c] ?? out[0])[i]) !== 0) heard = true
    b.at = (b.at + n) % long
    b.still = heard ? 0 : b.still + n
    return going
  }
})
