"""From a recording and its words to the movements of a mouth.

The words are known, so nothing has to be recognised: PocketSphinx (BSD, small,
offline) lays the sounds of the known words along the recording to about 20 ms,
and the closed lips of m, b and p are then moved to where the sound itself
drops and bursts again. Out come five tracks at 60 pictures a second:

    open    how far the jaw is down                 ah
    round   lips pushed forward to a ring           oo, w
    wide    corners drawn back                      ee
    press   lips shut on one another                m, b, p
    tuck    lower lip up under the front teeth      f, v

and the marks that game/sets/speech.gd and tests/game_lipsync.gd go by.
Used by tools/install_opening_voices.py.
"""
import math
import re

RATE = 16000
FPS = 60
HOP = 80          # 5 ms
WIN = 256
TRACKS = ("open", "round", "wide", "press", "tuck")

# Not in the dictionary that comes with the model.
SPOKEN = {
    "handcart": "HH AE N D K AA R T", "clasps": "K L AE S P S", "tang": "T AE NG",
    "clip's": "K L IH P S", "dolan's": "D OW L AH N Z", "pike's": "P AY K S", "zhou's": "JH OW Z",
    "jin's": "JH IH N Z", "lingzhou": "L IH NG JH OW", "practising": "P R AE K T IH S IH NG",
    "abbess": "AE B AH S", "bai": "B AY", "boatmen": "B OW T M AH N", "bowstring": "B OW S T R IH NG",
    "cartloads": "K AA R T L OW D Z", "compasses": "K AH M P AH S IH Z", "copyist": "K AA P IY IH S T",
    "deckhand": "D EH K HH AE N D", "flashbangs": "F L AE SH B AE NG Z", "flatbreads": "F L AE T B R EH D Z",
    "gatehouse": "G EY T HH AW S", "hoofprints": "HH UH F P R IH N T S", "instalments": "IH N S T AO L M AH N T S",
    "jinbao": "JH IH N B AW", "kou": "K OW", "kou'll": "K OW L", "paymaster": "P EY M AE S T ER",
    "roshan": "R OW SH AA N", "ruo": "R W OW", "scuffs": "S K AH F S", "sews": "S OW Z",
    "sickroom": "S IH K R UW M", "squadmate": "S K W AA D M EY T", "teahouse": "T IY HH AW S", "tians": "T Y AE N Z",
    "unbar": "AH N B AA R", "unbolts": "AH N B OW L T S", "unlatched": "AH N L AE CH T", "unlocks": "AH N L AA K S",
    "unmailed": "AH N M EY L D", "yunjing": "Y UH N JH IH NG", "zhen": "JH AH N",
}

# open, round, wide. A diphthong goes from the first to the second.
VOWELS = {
    "AA": [(1.0, .0, .05)], "AE": [(.92, .0, .38)], "AH": [(.62, .0, .08)], "AO": [(.80, .42, .0)],
    "AW": [(.98, .0, .1), (.42, .75, .0)], "AY": [(1.0, .0, .1), (.42, .0, .55)],
    "EH": [(.70, .0, .35)], "ER": [(.40, .38, .0)], "EY": [(.62, .0, .45), (.34, .0, .70)],
    "IH": [(.46, .0, .40)], "IY": [(.30, .0, .95)], "OW": [(.64, .55, .0), (.34, .92, .0)],
    "OY": [(.62, .70, .0), (.40, .0, .55)], "UH": [(.42, .52, .0)], "UW": [(.24, 1.0, .0)],
}
CONSONANTS = {
    "M": (.10, None, None), "B": (.10, None, None), "P": (.10, None, None),
    "F": (.16, .0, .12), "V": (.16, .0, .12),
    "W": (.16, .98, .0), "R": (.24, .46, .0), "Y": (.22, .0, .60), "L": (.36, None, .12),
    "S": (.12, None, .32), "Z": (.12, None, .32), "TH": (.24, None, .15), "DH": (.24, None, .15),
    "SH": (.16, .58, .0), "ZH": (.16, .58, .0), "CH": (.16, .55, .0), "JH": (.16, .55, .0),
    "T": (.18, None, None), "D": (.20, None, None), "N": (.22, None, None),
    "K": (.30, None, None), "G": (.30, None, None), "NG": (.30, None, None), "HH": (None, None, None),
}
LABIAL = ("M", "B", "P")
TEETH = ("F", "V")
SMALL = set("a an the to of in on at is it he she we you i me my your his her our and or but if that was "
            "were be been do does did can i'm i'll i've it's that's you're he's we'll you've as by for with "
            "from up this there there's".split())


def words_of(text: str) -> list[str]:
    return re.findall(r"[a-z]+(?:'[a-z]+)?", text.lower().replace("’", "'"))


def _decoder(wide: float):
    try:
        from pocketsphinx import Decoder
    except ImportError:
        raise SystemExit("PocketSphinx is missing. Run this as: uv run tools/install_opening_voices.py FOLDER")
    # Actors draw their words out or swallow them, so it may look far aside. Its
    # search for the best path trips over a line that is long, and is not needed.
    d = Decoder(lm=None, loglevel="FATAL", beam=wide, pbeam=wide, wbeam=wide, bestpath=False, backtrace=False)
    for word, said in SPOKEN.items():
        if d.lookup_word(word) is None:
            d.add_word(word, said, True)
    return d


def _owned(base: str) -> str:
    """Somebody's: the sounds of the name and the s after it."""
    last = re.sub(r"\d", "", base.split()[-1])
    return base + (" IH Z" if last in ("S", "Z", "SH", "ZH", "CH", "JH") else " S" if last in ("P", "T", "K", "F", "TH") else " Z")


_book = None


def _lookup(word: str) -> str:
    global _book
    _book = _book or _decoder(1e-80)
    said = _book.lookup_word(word)
    if said is None and word.endswith("'s") and (of := _book.lookup_word(word[:-2])) is not None:
        said = _owned(of)
    if said is None:
        raise ValueError(f"no pronunciation for '{word}': add it to SPOKEN in tools/mouths.py")
    return said


def sounds(pcm: bytes, text: str) -> list[dict]:
    """The sounds of the text with the second each begins and ends."""
    words = words_of(text)
    for w in words:
        _lookup(w)
    for wide in (1e-80, 1e-64, 1e-100, 1e-48, 1e-130, 1e-160):
        d = _decoder(wide)
        for w in words:
            if d.lookup_word(w) is None:
                d.add_word(w, _lookup(w), True)
        d.set_align_text(" ".join(words))
        try:
            # Once for the words, once more for the sounds in them.
            for again in (False, True):
                if again:
                    d.set_alignment()
                d.start_utt()
                d.process_raw(pcm, full_utt=True)
                d.end_utt()
        except RuntimeError:
            continue
        out, n = [], -1
        for w in d.get_alignment():
            name = re.sub(r"\(\d+\)$", "", w.name)
            silent = name.startswith("<") or name.startswith("[")
            n += not silent
            for p in w:
                out.append({"p": "" if silent else p.name, "a": p.start / 100.0,
                            "b": (p.start + p.duration) / 100.0, "w": -1 if silent else n,
                            "word": "" if silent else name})
        if n + 1 == len(words):
            return out
    raise ValueError("the words do not fit the recording")


def guess(text: str, seconds: float) -> list[dict]:
    """The same for a line nobody has recorded yet: each sound its usual share."""
    row = []
    for n, piece in enumerate(re.findall(r"[A-Za-z]+(?:['’][a-z]+)?[^A-Za-z]*", text)):
        word = words_of(piece)[0]
        for p in _lookup(word).split():
            row.append([p, .11 if p in VOWELS else .07, n, word])
        if re.search(r"[.,?!—:]", piece):
            row.append(["", .22, -1, ""])
    while row and row[-1][0] == "":
        row.pop()
    k = max(.1, seconds - .20) / sum(r[1] for r in row)
    t, out = .06, []
    for p, long, n, word in row:
        out.append({"p": p, "a": t, "b": t + long * k, "w": n, "word": word})
        t += long * k
    return out


# --------------------------------------------------------------- the sound

def bands(pcm: bytes):
    """Loudness in dB every 5 ms: all of it, and what is over 400 Hz, which
    shut lips take away from any voice."""
    import numpy as np
    a = np.frombuffer(pcm, dtype="<i2").astype(float) / 32768.0
    a = np.concatenate([np.zeros(WIN // 2), a, np.zeros(WIN)])
    n = (len(a) - WIN) // HOP
    frames = np.stack([a[k * HOP:k * HOP + WIN] for k in range(n)]) * np.hanning(WIN)
    s = np.abs(np.fft.rfft(frames, axis=1)) ** 2
    f = np.fft.rfftfreq(WIN, 1.0 / RATE)
    db = lambda m: 10.0 * np.log10(s[:, m].sum(axis=1) + 1e-7)
    return db(f > 70), db((f > 400) & (f < 5000))


def _at(track, t: float) -> float:
    return float(track[min(len(track) - 1, max(0, round(t * RATE / HOP)))])


def edges(loud) -> tuple[float, float]:
    """The first and the last moment of voice."""
    gate = max(loud) - 34.0
    on = [i for i, v in enumerate(loud) if v > gate]
    # A click by itself is not speech: 30 ms of it have to follow.
    first = next(i for i in on if all(v > gate - 6 for v in loud[i:i + 6]))
    last = next(i for i in reversed(on) if all(v > gate - 6 for v in loud[max(0, i - 5):i + 1]))
    return first * HOP / RATE, (last + 1) * HOP / RATE


def noises(row: list[dict], loud, high) -> list[dict]:
    """A chuckle or a sigh is not among the words, but the mouth makes it too:
    what sounds in a silence becomes a sound of its own, called *."""
    out, gate, bright = [], max(loud) - 27.0, max(high) - 30.0
    for i, s in enumerate(row):
        if s["p"] or s["b"] - s["a"] < .12 and 0 < i < len(row) - 1:
            out.append(s)
            continue
        a, b = s["a"] + (.06 if i else 0), s["b"] - (.06 if i < len(row) - 1 else 0)
        if i == len(row) - 1:
            b = max(b, len(loud) * HOP / RATE)
        runs, k, last = [], int(a * RATE / HOP), min(len(loud), int(b * RATE / HOP))
        while k < last:
            j = k
            while j < last and loud[j] > gate and high[j] > bright:
                j += 1
            if (j - k) * HOP / RATE > .05:
                runs.append((k * HOP / RATE, j * HOP / RATE))
            k = max(j, k + 1)
        at = s["a"]
        for x, y in runs:
            if x > at:
                out.append({"p": "", "a": at, "b": x, "w": -1, "word": ""})
            out.append({"p": "*", "a": x, "b": y, "w": -1, "word": ""})
            at = y
        if s["b"] > at or not runs:
            out.append({"p": "", "a": at, "b": max(s["b"], b), "w": -1, "word": ""})
    return out


def limits(row: list[dict], loud) -> tuple[float, float]:
    """When the voice begins and ends: the first and last sound, moved to where
    the recording really rises and falls."""
    talk = [s for s in row if s["p"]]
    on, off = talk[0]["a"], talk[-1]["b"]
    if loud is None:
        return on, off
    gate = max(loud) - 32.0
    step = HOP / RATE
    k = int(on / step)
    while k > 0 and loud[k - 1] > gate and on - k * step < .10:
        k -= 1
    while k < len(loud) - 1 and loud[k] <= gate and k * step < talk[0]["b"] - .02:
        k += 1
    j = int(off / step)
    while j < len(loud) - 1 and loud[j] > gate and j * step - off < .16:
        j += 1
    while j > 1 and loud[j - 1] <= gate and j * step > talk[-1]["a"] + .03:
        j -= 1
    return k * step, j * step


def fall(high, a: float, b: float) -> float:
    """By how many dB the sound over 400 Hz drops while the lips are shut."""
    inside = min(_at(high, a + k * (b - a) / 6) for k in range(1, 6))
    return max(_at(high, t) for t in (a - .05, a - .08, b + .03, b + .05, b + .08)) - inside


def shut(row: list[dict], high) -> None:
    """Puts every m, b and p where the sound over 400 Hz falls and comes back."""
    for i, s in enumerate(row):
        if s["p"] not in LABIAL:
            continue
        lo = s["a"] - .06
        hi = s["b"] + .06
        if i:
            lo = max(lo, row[i - 1]["a"] + .01)
        if i + 1 < len(row):
            hi = min(hi, row[i + 1]["b"] - .01)
        span = range(max(0, int(lo * RATE / HOP)), min(len(high), int(hi * RATE / HOP) + 1))
        core = [k for k in span if s["a"] - .03 <= k * HOP / RATE <= s["b"] + .03]
        if len(core) < 3:
            continue
        low = min(core, key=lambda k: high[k])
        left = max((high[k] for k in span if k < low), default=high[low])
        right = max((high[k] for k in span if k > low), default=high[low])
        a, b = low, low
        if left - high[low] > 8:
            while a > span[0] and high[a - 1] < (left + high[low]) / 2:
                a -= 1
        else:
            a = max(span[0], round(s["a"] * RATE / HOP))
        if right - high[low] > 8:
            while b < span[-1] and high[b + 1] < (right + high[low]) / 2:
                b += 1
        else:
            b = min(span[-1], round(s["b"] * RATE / HOP))
        a, b = a * HOP / RATE, (b + 1) * HOP / RATE
        if b - a < .02:
            continue
        s["a"], s["b"] = max(a, s["a"] - .05), min(b, s["b"] + .05)
        if i and row[i - 1]["b"] > s["a"] or i and row[i - 1]["p"]:
            row[i - 1]["b"] = s["a"]
        if i + 1 < len(row) and row[i + 1]["p"]:
            row[i + 1]["a"] = s["b"]


# --------------------------------------------------------------- the mouth

def _ease(x: float) -> float:
    x = min(1.0, max(0.0, x))
    return x * x * (3.0 - 2.0 * x)


def _keys(row: list[dict], loud, effort: float) -> dict[str, list[tuple[float, float]]]:
    """What the mouth is asked for, and when."""
    keys = {"open": [], "round": [], "wide": []}
    peak = max(loud) if loud is not None else 0.0

    def force(t: float) -> float:
        if loud is None:
            return .8
        return min(1.0, max(0.0, 1.0 + (max(_at(loud, t - .015), _at(loud, t), _at(loud, t + .015)) - peak + 3) / 24.0))

    def put(name, t, v):
        if v is not None:
            keys[name].append((t, v))

    for i, s in enumerate(row):
        p, a, b = s["p"], s["a"], s["b"]
        long = b - a
        if not p:
            # At rest in a pause. A short one is only a slackening.
            if long > .16:
                settle = min(.10, long * .4)
                for name in keys:
                    put(name, a + settle, 0.0)
                    put(name, b - min(.07, long * .3), 0.0)
            continue
        if p == "*":
            # Laughed or breathed out: lips apart, corners back.
            for t in (a + long * .3, a + long * .7):
                put("open", t, .34 * (.4 + .6 * force(t)))
                put("round", t, 0.0)
                put("wide", t, .45)
            continue
        if p in VOWELS:
            goals = VOWELS[p]
            for k, (o, r, w) in enumerate(goals):
                t = a + long * (.5 if len(goals) == 1 else (.32, .86)[k])
                f = force(t)
                # Quiet ones are hardly opened, very short ones do not get there.
                quick = min(1.0, .55 + long / .20)
                put("open", t, o * effort * (.40 + .60 * f) * quick)
                put("round", t, r * (.75 + .25 * f))
                put("wide", t, w * (.70 + .30 * f) * min(1.0, effort))
                if len(goals) == 1 and long > .14:
                    # Held while the vowel is.
                    for h in (a + long * .3, a + long * .72):
                        put("open", h, o * effort * (.40 + .60 * force(h)) * quick)
        else:
            o, r, w = CONSONANTS[p]
            t = (a + b) / 2
            if long > .12 and not any(s["p"] for s in row[:i]):
                # A long s that begins the line is there from its beginning.
                t = a + .06
            put("open", t, None if o is None else o * (.6 + .4 * effort))
            # Lips get ready for a w or a sh before it is there.
            put("round", t - (.02 if r else 0.0), r)
            put("wide", t, w)
    for name in keys:
        keys[name].sort()
    return keys


def _curve(keys, t: float) -> float:
    if not keys or t <= keys[0][0]:
        return keys[0][1] if keys else 0.0
    for (a, x), (b, y) in zip(keys, keys[1:]):
        if t <= b:
            return x + (y - x) * _ease((t - a) / max(1e-4, b - a))
    return keys[-1][1]


def _silences(loud, on: float, off: float, talk=()) -> list[tuple[float, float]]:
    """Where nothing is heard inside the line for a sixth of a second and more."""
    if loud is None:
        return []
    step, gate, found, a = HOP / RATE, max(loud) - 33.0, [], None
    for i in range(int(on / step), int(off / step) + 1):
        if i < len(loud) and loud[i] < gate:
            a = i if a is None else a
        elif a is not None:
            found.append((a * step, i * step))
            a = None
    # A click of a hundredth of a second does not end a silence.
    for k in range(len(found) - 1, 0, -1):
        if found[k][0] - found[k - 1][1] < .018:
            found[k - 1:k + 1] = [(found[k - 1][0], found[k][1])]
    # An m after a pause, or a b before one, is hardly heard, but it is seen.
    for s in talk:
        if s["p"] in LABIAL:
            found = [(x, min(y, s["a"])) if x < s["a"] < y and s["b"] > y - .04 else
                     (max(x, s["b"]), y) if x < s["b"] < y and s["a"] < x + .04 else
                     (x, y) for x, y in found]
            found = [q for x, y in found for q in
                     ([(x, s["a"]), (s["b"], y)] if x < s["a"] and s["b"] < y else [(x, y)])]
    return [(x, y) for x, y in found if y - x > .16]


def _voiced(t: float, on: float, off: float, still) -> float:
    """1 where a sound can be seen. The mouth leaves its rest a moment before
    the first sound and comes back to it a moment after the last."""
    v = min(_ease((t - on + .048) / .052), _ease((off + .036 - t) / .046))
    for a, b in still:
        v = min(v, 1.0 - min(_ease((t - a - .015) / .065), _ease((b - .025 - t) / .055)))
    return v


def _held(row, kinds, t: float, before: float, after: float) -> float:
    best = 0.0
    for s in row:
        if s["p"] in kinds:
            if s["a"] <= t <= s["b"]:
                return 1.0
            best = max(best, _ease(1 - (s["a"] - t) / before) if t < s["a"] else _ease(1 - (t - s["b"]) / after))
    return best


def perform(row: list[dict], seconds: float, loud=None, effort: float = 1.0) -> list:
    """[seconds, open, round, wide, press, tuck, marks], the tracks 0 to 100."""
    talk = [s for s in row if s["p"]]
    on, off = limits(row, loud)
    if loud is not None:
        # What is heard decides, where the two are nearly at one.
        first, last = edges(loud)
        on = first if abs(first - on) < .12 else on
        off = last if abs(last - off) < .14 else off
        if talk[-1]["p"] in ("T", "K", "D", "G", "P"):
            # The t of "desert" comes after a gap, short and on its own.
            top, step = max(loud), HOP / RATE
            late = [k * step for k in range(int(off / step) + 1, min(len(loud), int((off + .13) / step))) if loud[k] > top - 34. and loud[k - 3] > top - 40. or talk[-1]["p"] == "P" and loud[k] > top - 38.]
            off = max([off] + late)
    if talk[-1]["p"] in LABIAL and (talk[-1]["a"] > off - .05 or talk[-1]["p"] == "P" and talk[-1]["b"] < off - .03):
        # The m of "home" dies away with the voice, and is shut before it is gone.
        # The lips of a p stay together until it bursts.
        talk[-1]["a"], talk[-1]["b"] = min(talk[-1]["a"], off - .06) if talk[-1]["p"] == "P" else off - .06, off - .01
        talk[-2]["b"] = min(talk[-2]["b"], talk[-1]["a"])
    keys = _keys(row, loud, effort)
    # Shut before the first sound and after the last.
    lead_in = .07
    tail = .09
    for name in keys:
        inside = [k for k in keys[name] if on < k[0] < off]
        keys[name] = [(on - lead_in, 0.0)] + inside + [(off + tail * .6, 0.0)]
    still = _silences(loud, on, off, talk)
    last = talk[-1]
    n = max(6, round(seconds * FPS))
    out = {name: [] for name in TRACKS}
    for i in range(n):
        t = i / FPS
        press = _held(talk, LABIAL, t, .045, .040)
        tuck = _held(talk, TEETH, t, .055, .050)
        o = _curve(keys["open"], t) * (1.0 - .94 * press) * (1.0 - .55 * tuck)
        r = _curve(keys["round"], t) * (1.0 - .35 * press) * (1.0 - .8 * tuck)
        w = _curve(keys["wide"], t) * (1.0 - .35 * press) * (1.0 - .6 * tuck)
        if last["p"] not in LABIAL and last["a"] - .03 < t < off:
            # The teeth stay apart until the last t or d is out.
            o = max(o, .24)
        g = _voiced(t, on, off, still)
        # Lips that burst open with the first sound have met before it; so have teeth and lip for an f.
        met = max(g, min(1.0, max(0.0, (t - on + .042) / .030))) if talk[0]["p"] in LABIAL + TEETH and t <= talk[0]["b"] else g
        for name, v in zip(TRACKS, (o * g, r * g, w * g, press * met, tuck * met)):
            out[name].append(int(round(100 * min(1.6 if name == "open" else 1.0, max(0.0, v)))))
    spoken = [s for s in talk if s["p"] != "*"]
    words, seen = [], None
    for s in spoken:
        if s["w"] != seen:
            words.append([s["word"], round(s["a"], 3)])
            seen = s["w"]
    pair = lambda s: [round(s["a"], 3), round(s["b"], 3)]
    marks = {"on": round(on, 3), "off": round(off, 3),
             # The last word is over, though a laugh may follow.
             "said": round(min(off, spoken[-1]["b"]), 3), "words": words,
             "shut": [pair(s) for s in spoken if s["p"] in LABIAL],
             "wide": [pair(s) for s in loudest(spoken, out["open"], on)],
             "beats": beats(spoken, loud),
             "rest": [pair(s) for s in row if not s["p"] and s["b"] - s["a"] > .16 and on < s["a"] and s["b"] < off]}
    return [round(seconds, 3)] + [out[name] for name in TRACKS] + [marks]


def loudest(talk, opened, on: float) -> list:
    """The vowels that the jaw is lowest on, three at the most: a test for the ear.
    One that sounds for less than a twentieth of a second opens nothing."""
    size = lambda s: max(opened[int(s["a"] * FPS):int(s["b"] * FPS) + 1], default=0)
    found = sorted((s for s in talk if s["b"] - max(s["a"], on) >= .05 and s["p"] in ("AA", "AE", "AY", "AW", "AO", "EH", "AH")), key=size, reverse=True)
    return sorted(found[:3], key=lambda s: s["a"])


def beats(talk, loud) -> list:
    """The words that are leaned on: [second, how much]. A nod or a brow goes with them."""
    if loud is None:
        return []
    found = []
    for s in talk:
        if s["p"] in VOWELS and (s["word"] not in SMALL or all(q["word"] in SMALL for q in talk)):
            t = (s["a"] + s["b"]) / 2
            found.append((_at(loud, t) + 40.0 * min(.2, s["b"] - s["a"]), t))
    found.sort(reverse=True)
    top, out = found[0][0] if found else 0.0, []
    for v, t in found:
        if v > top - 9.0 and all(abs(t - u) > .55 for u, _ in out):
            out.append([round(t, 3), round(1.0 - (top - v) / 14.0, 2)])
    return sorted(out)[:6]
