"""Measures every clip as it will be packed, and says what looks wrong.

Usage: python3 -I sound/check.py STORE [WAVES]
STORE is the folder sound/fetch.py filled. With WAVES the clips are saved there.
Columns: seconds, onset (from the start to within 12 dB of the first peak, one
shots only), floor (the quietest tenth of a second against the loudest, dB),
squashed (share of samples rounded over at the top), DC, seam (the step where a
loop closes against its usual step), drift (loudest second against the quietest
second of a loop, dB).
"""
import json, os, sys, wave
import numpy as np

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "tools"))
import sound_bank as bank

recipe = json.load(open(HERE + "/recipe.json", encoding="utf-8"))
store, waves = sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else None
held, wrong = {}, 0


def level(x, n):
    n = max(1, min(n, len(x)))
    return 10 * np.log10((x[: len(x) // n * n].reshape(-1, n) ** 2).mean(1) + 1e-12)


for name, specs in recipe["clips"].items():
    i = 0
    for spec in specs if isinstance(specs, list) else [specs]:
        key = spec["from"]
        try:
            if key not in held:
                held = {key: bank.read("%s/%s.wav" % (store, key))}
            parts = list(bank.cut(*held[key], spec))
        except (SystemExit, OSError) as problem:
            print("WRONG  %-22s %s" % (name, problem)); wrong += 1; continue
        for x, rate, peak in parts:
            fast, tenth = level(x, rate // 200), level(x, rate // 10)
            loop, notes = bool(spec.get("loop")), []
            onset = float(np.argmax(fast > fast.max() - 12)) / 200
            squashed, dc = float((np.abs(x) > 0.9).mean()), abs(float(x.mean()))
            row = "%-14s %-8s %6.2fs" % ("%s-%d" % (name, i), key, len(x) / rate)
            if loop:
                step = np.abs(np.diff(x))
                seam = abs(x[0] - x[-1]) / (np.percentile(step, 99) + 1e-9)
                second = level(x, rate)
                row += " seam %4.2f drift %4.1f" % (seam, second.max() - second.min())
                if seam > 2: notes.append("seam")
                if second.max() - second.min() > 12: notes.append("uneven")
            else:
                row += " onset %5.3f floor %4.0f" % (onset, tenth.min() - tenth.max())
                edge = max(level(x[: rate // 500], rate // 500).max(), level(x[-rate // 500:], rate // 500).max()) - fast.max()
                if edge > -20: notes.append("cut off %.0f" % edge)
            if squashed > 0.004: notes.append("squashed %.1f%%" % (100 * squashed))
            if dc > 0.002: notes.append("DC")
            print(row, "; ".join(notes))
            wrong += bool(notes)
            if waves:
                with wave.open("%s/%s-%d.wav" % (waves, name, i), "wb") as w:
                    w.setnchannels(1); w.setsampwidth(2); w.setframerate(rate)
                    w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
            i += 1
print(wrong, "to look at")
