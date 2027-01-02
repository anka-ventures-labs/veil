#!/usr/bin/env python3
# /// script
# requires-python = ">=3.11,<3.14"
# dependencies = ["pocketsphinx==5.1.1", "numpy", "soundfile"]
# ///
"""Installs the recorded voices of the scenes, and cuts the opening and the radio of Act V to them.

    uv run tools/install_opening_voices.py FOLDER            every line there is in FOLDER
    uv run tools/install_opening_voices.py FOLDER ears why   these lines alone
    python3 tools/install_opening_voices.py --check [FOLDER] what is installed and what is missing
    uv run tools/install_opening_voices.py --report          how well each installed line is timed
    uv run tools/install_opening_voices.py --words           mouths for the squad where nobody is recorded

`uv` (brew install uv) fetches what it needs by itself; ffmpeg has to be there.
FOLDER holds <line id>.wav, .mp3 or .m4a. The ids, words and directions are in
docs/OPENING_VOICE_SHEET.md and docs/SCENES_VOICE_SHEET.md; the words themselves
come from the four files of scenes (SCENE_FILES). For every line it

 1. lays the sounds of the known words along the recording (tools/mouths.py),
 2. cuts away the silence round it and shortens pauses that are too long (PAUSE),
 3. sets the loudness and writes game/sets/lines/<id>.ogg, dry: the truck, the
    room and the radio are made in the game (game/sets/speech.gd),
 4. writes how the mouth moves into game/story/performances.json,
 5. sets the length of the shot, and whatever in it belongs to a word, from CUT
    below. A judgement about a cut is written there, so that it is still there
    after the next recording.

A scene with a "stage" (docs/STAGE.md) cuts itself to its voices when it is played:
for its lines step 5 is left out and no story file is written. Of CUT they take
only `pause`, `take`, `wait`, `air` and `level`. One recording may serve several
scenes, where the same person says the same.

Nothing else in the JSON files is touched; they keep their layout.
`--words` is for the scenes of the squad that have no recordings (Vega at the
gate and in the infirmary, Pike at the powder, what they confide): it writes game/story/mimed.json
from the words alone, by those words. Run it again when they change.
Rhubarb Lip Sync 1.14 was tried on all 72 lines and kept only as a second opinion:
it guesses the sounds instead of being told them, and closes the lips more than
60 ms away from where the voice stops at 41 of the 101 m, b and p.
"""
import argparse
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CUTSCENES_PATH = ROOT / "game/story/cutscenes.json"
ENDINGS_PATH = ROOT / "game/story/endings.json"
PERFORMANCES_PATH = ROOT / "game/story/performances.json"
CONFIDENCES_PATH = ROOT / "game/story/confidences.json"
MIMED_PATH = ROOT / "game/story/mimed.json"
SCENE_FILES = (CUTSCENES_PATH, ENDINGS_PATH, ROOT / "places/border/story/cutscenes.json",
               ROOT / "places/capital/story/cutscenes.json")
LINES_DIR = ROOT / "game/sets/lines"
VOICE_SCENES = (
    ("opening", CUTSCENES_PATH, ("storm", "found", "wake")),
    ("act5", CUTSCENES_PATH, ("last_carrier", "five_seconds")),
    ("act5", ENDINGS_PATH, ("end_weather_home", "end_weather_stay")),
)
AUDIO_EXTS = (".wav", ".mp3", ".m4a")
LOUD = -18.0            # LUFS
HEAD, TAIL = 0.06, 0.14  # what is left of the silence before and after
PAUSE = 0.80            # the longest silence inside a line

## How each shot is cut to its line, in seconds:
##   lead   from the cut to the first sound          (as it is in the JSON, if not here)
##   tail   from the last sound to the next cut; less than 0, and the last sound
##          hangs over the cut
##   at     what comes with a word: {what: [word, which one, seconds after it begins]}, where what is
##          "insert" (the other camera), "back" (from it to the speaker) or a sound;
##          "end" is the end of the line
##   views  {close view: [from, till]}, both said like `at`: when the camera is on a
##          thing (its place is in game/sets/cutaways.gd)
##   pause  the longest silence inside this one
##   take   another reading, from the folder "alternates" beside the recordings
##   wait   the shortest one: where he stops anyway, he stops for so long
##   air    [from, till, "gasp" or "cough", dB louder] in seconds of the recording: a noise
##          that is no word. The words are laid beside it, and the body does it (drop.gd)
##   level  [from, till, dB]: these words louder or softer than they were recorded
CUT = {
    # Noise before the first word, a hiss that begins too soon, and a last k that was hardly there.
    "falls_bar": {"level": [[0.0, .37, -18.0]]},
    "bord_driver": {"level": [[.32, .41, -16.0]]},
    "cap_quarter": {"level": [[6.69, 6.82, 9.0]]},
    # The banter: they know each other, and answer before the other is quite done.
    "ears": {"lead": 1.45, "tail": .30, "at": {"insert": ["with", 0, -.03]}},
    "chopper": {"lead": .16, "tail": -.05},
    "call": {"lead": .75, "tail": .30},
    "fridge": {"lead": .16, "tail": .38, "pause": .70},
    "why": {"lead": .16, "tail": .45},
    "cake": {"lead": .32, "tail": .55, "at": {"insert": ["my", 0, -.02]}},
    "four": {"lead": .30, "tail": .50},
    "candles": {"lead": .30, "tail": .75},
    "pliers": {"lead": .20, "tail": .06},
    "house_key": {"lead": .16, "tail": -.05},
    "jammed": {"lead": .12, "tail": .45, "at": {"insert": ["guess", 0, -.06]}},
    # It turns serious.
    "clock": {"lead": .60, "tail": .30, "pause": .95, "take": "clock_b"},
    "wall": {"lead": .60, "tail": .75, "pause": 1.0, "at": {"insert": ["there", 0, -.10]}},
    "castle": {"lead": .45, "tail": .35, "pause": 1.0},
    "nowhere": {"lead": .25, "tail": .55, "take": "nowhere_b"},
    "desert": {"lead": .25, "tail": .55, "at": {"insert": ["there", 0, -.08]}},
    "third": {"lead": .12, "tail": .75, "at": {"insert": ["behind", 0, -.04]}},
    "two": {"lead": .30, "tail": .42, "at": {"radio": ["end", 0, .10]}},
    "gps": {"lead": .28, "tail": .30, "at": {"insert": ["signal", 0, -.04]}},
    "line": {"lead": .12, "tail": .12},
    "ends": {"lead": .10, "tail": .06, "at": {"insert": ["the", 0, -.05]}},
    # He shouts, and the man at the wheel stands on it.
    "brake": {"lead": .06, "tail": .95, "at": {"halt": ["brake", 0, .30]}},
    "net": {"lead": .34, "tail": .30},
    "signal": {"lead": .20, "tail": .35},
    "eli": {"lead": .16, "tail": .42, "at": {"crossing": ["hand", 0, -.12]}},
    # After each name he listens. Nobody answers the last one either.
    "danny": {"lead": 1.12, "tail": .75, "pause": 3.0, "air": [[0.0, .66, "gasp", 15.0], [4.36, 4.82, "cough", 0.0]],
              # Every name weaker than the one before; he was recorded loudest but one on the last.
              "level": [[4.82, 5.9, -1.0], [6.5, 7.71, -7.5]]},
    # In the field.
    "father": {"lead": .14, "tail": .22},
    "feel": {"lead": .95, "tail": .40, "at": {"insert": ["what", 0, -.05]}},
    # Slow old people: while they talk we see what they talk about, or who hears it.
    # He kneels over it for a moment first, and we learn who he is.
    "cloth": {"lead": 1.60, "tail": .35, "at": {"insert": ["look", 0, -.06], "back": ["no", 0, -.10]},
              "views": {"cloth": [["hemp", 0, -.10], ["look", 0, -.06]], "clasps": [["look", 0, -.06], ["end", 0, .35]]}},
    "wrist_light": {"lead": .25, "tail": .55, "at": {"insert": ["and", 0, -.12]},
                    "views": {"light": [["wrist", 0, -.12], ["and", 0, -.12]], "shell": [["and", 0, -.12], ["end", 0, .55]]}},
    "watch_fear": {"lead": .22, "tail": .40, "at": {"insert": ["if", 0, -.25], "back": ["we're", 0, -.20]},
                   "views": {"cover": [["if", 0, -.25], ["dressed", 0, .05]]}},
    "brother": {"lead": .16, "tail": .70, "pause": 1.05},
    "lift": {"lead": .45, "tail": .25},
    "no": {"lead": .28, "tail": .25},
    "cart": {"lead": .28, "tail": 1.0},
    # In the house.
    "easy": {"lead": .14, "tail": .35, "at": {"insert": ["you'll", 0, -.06]}},
    "home": {"lead": .30, "tail": .35},
    "understand": {"lead": .25, "tail": .35},
    "mother": {"lead": .45, "tail": .35},
    "five": {"lead": .22, "tail": .40},
    "found": {"lead": .55, "tail": .70},
    "other": {"lead": .30, "tail": .60},
    "walk": {"lead": .50, "tail": .60},
    "clothes": {"lead": .25, "tail": .35, "at": {"insert": ["your", 0, -.20], "back": ["bit", 0, -.06]},
                "views": {"shears": [["broke", 0, -.12], ["and", 0, -.02]], "zip": [["and", 0, -.02], ["bit", 0, -.06]]}},
    "watch": {"lead": .30, "tail": .50, "at": {"insert": ["you're", 0, -.06], "back": ["let", 0, -.22]},
              "views": {"sleeve": [["sleeve", 0, -.12], ["if", 0, -.10]]}},
    "name": {"lead": .25, "tail": .40},
    "name2": {"lead": .45, "tail": .45},
    "breakfast": {"lead": .30, "tail": 1.30, "at": {"insert": ["try", 0, -.05]},
                  "views": {"bowl": [["eat", 0, -.06], ["try", 0, -.05]]}},
    # On the radio there is always a moment before the answer.
    "ford_grace": {"lead": .45, "tail": 1.0},
    "ford_cake": {"lead": .15, "tail": .60},
    "ford_captain": {"lead": .45, "tail": .95},
    "ford_heard": {"lead": .25, "tail": .55, "pause": .60},
    "ford_mountain": {"lead": .72, "tail": .45},
    "ford_city": {"lead": .30, "tail": .75},
    "ford_five": {"lead": .25, "tail": .55},
    "ford_sight": {"lead": .45, "tail": .60},
    "ford_farm": {"lead": .45, "tail": .60},
    "ford_figure": {"lead": .25, "tail": .75},
    "ford_here": {"lead": .50, "tail": 1.0},
    "ford_see": {"lead": .40, "tail": .95},
    "ford_follow": {"lead": .30, "tail": 1.10},
    "home_check_in": {"lead": .14, "tail": .35, "at": {"insert": ["are", 0, -.05]}},
    "home_elapsed": {"lead": .40, "tail": .55},
    "home_minutes": {"lead": .30, "tail": .45, "at": {"insert": ["i", 0, -.04]}},
    "home_missing": {"lead": .30, "tail": .60},
    "home_buried": {"lead": .70, "tail": .90},
    "home_ford": {"lead": .40, "tail": .75},
    "home_promise": {"lead": .60, "tail": .95},
    "home_visit": {"lead": .45, "tail": .85},
    "ford_found": {"lead": .64, "tail": .75, "pause": .70},
    "ford_girl": {"lead": .25, "tail": .75},
    "ford_stay": {"lead": .40, "tail": .85},
    "ford_out": {"lead": .40, "tail": .95},
}

## How hard the mouth works: a shout opens wide, a tired man hardly moves it.
EFFORT = {
    "brake": 1.55, "danny": 1.20, "father": 1.40, "ends": 1.35, "line": 1.20, "third": 1.15, "desert": 1.10,
    "two": 1.10, "eli": .90, "candles": .92, "feel": .95, "wrist_light": .90, "mother": .88, "other": .92,
    "name2": .88, "home_elapsed": .85, "home_buried": .85, "home_ford": .90, "home_promise": .88, "home_visit": .82,
    "ford_mountain": .90, "ford_city": .88, "ford_captain": .88, "ford_here": .85, "ford_stay": .88, "ford_out": .90,
}
## dB over or under the rest.
LEVEL = {"brake": 2.0, "danny": .5, "ends": 1.5, "father": 1.0, "line": 1.0,
         "home_visit": -1.0, "home_buried": -1.0, "ford_captain": -1.0}


def load_voice_lines() -> tuple[list[dict], list[str]]:
    books = {p: json.loads(p.read_text(encoding="utf-8")) for p in SCENE_FILES}
    rows, scenes_in_order = [], []
    for group, path, scenes in VOICE_SCENES:
        for scene in scenes:
            scenes_in_order.append(scene)
            for shot in books[path][scene]["shots"]:
                if shot.get("voice"):
                    speaker, text = shot["says"][0]
                    rows.append({"group": group, "path": path, "scene": scene, "id": shot["voice"],
                                 "beat": shot.get("beat", shot["voice"]), "speaker": speaker, "text": text, "shot": shot})
    seen = {r["id"]: r for r in rows}
    for path in SCENE_FILES:
        for scene, row in books[path].items():
            if not isinstance(row, dict) or not row.get("stage"):
                continue
            scenes_in_order.append(scene)
            for shot in [v for s in row["shots"] for v in ([s] + ([s | s["or"][1]] if "or" in s else []))]:
                if not shot.get("voice"):
                    continue
                speaker, text = shot["says"][0]
                same = seen.get(shot["voice"])
                if same is None:
                    seen[shot["voice"]] = {"group": "staged", "path": path, "scene": scene, "id": shot["voice"],
                                           "beat": shot.get("beat", shot["voice"]), "speaker": speaker, "text": text, "shot": shot}
                    rows.append(seen[shot["voice"]])
                elif same["text"] != text:
                    raise SystemExit(f"{shot['voice']}: {same['scene']} and {scene} say different words by it")
    return rows, scenes_in_order


def find_recordings(folder: Path) -> dict[str, Path]:
    found = {}
    for p in sorted(folder.iterdir()):
        # An exFAT disk keeps a ._twin of every file.
        if p.is_file() and p.suffix.lower() in AUDIO_EXTS and not p.name.startswith("._"):
            found.setdefault(p.stem, p)
    for key, cut in CUT.items():
        other = folder / "alternates" / (cut.get("take", "") + ".wav")
        if key in found and "take" in cut:
            if other.is_file(): found[key] = other
            else: print(f"  {key}: no alternates/{other.name}, the first reading is used")
    return found


# --------------------------------------------------------------- one recording

def decode(path: Path, rate: int, filters: str = "") -> bytes:
    return subprocess.check_output(["ffmpeg", "-v", "error", "-i", str(path), *(["-af", filters] if filters else []),
                                    "-ac", "1", "-ar", str(rate), "-f", "s16le", "-"])


def loudness(samples, rate: int) -> float:
    """Integrated loudness by EBU R 128, as ffmpeg measures it."""
    out = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-f", "s16le", "-ar", str(rate), "-ac", "1", "-i", "-",
                          # Short shouts are shorter than one block of the measure.
                          "-af", "apad=pad_dur=0.4,ebur128", "-f", "null", "-"], input=samples, capture_output=True).stderr.decode()
    return float(re.findall(r"I:\s+(-?[0-9.]+) LUFS", out)[-1])


def install(row: dict, src: Path) -> list:
    """Writes the .ogg and gives back its track."""
    import numpy as np
    import soundfile
    import mouths
    rate = 32000
    pcm16 = decode(src, mouths.RATE)
    loud, high = mouths.bands(pcm16)
    cut = CUT.get(row["id"], {})
    air = [list(a) for a in cut.get("air", [])]
    words = bytearray(pcm16)
    for a, b, _, _ in air:
        words[int(a * mouths.RATE) * 2:int(b * mouths.RATE) * 2] = bytes((int(b * mouths.RATE) - int(a * mouths.RATE)) * 2)
    said = mouths.sounds(bytes(words), row["text"])
    mouths.shut(said, high)
    said = mouths.noises(said, loud, high)
    voice = [s for s in said if s["p"]]
    on, off = mouths.limits(said, loud)
    # The pieces that stay: from a little before the voice to a little after, less what is too long of a pause.
    longest = cut.get("pause", PAUSE)
    seconds = len(pcm16) / 2 / mouths.RATE
    keep, a = [], max(0.0, min([on] + [x[0] for x in air]) - HEAD)
    held = {}   # after which piece how much more silence
    for s in said:
        if not s["p"] and s["a"] > on and s["b"] < off and s["b"] - s["a"] > longest + .05:
            keep.append((a, s["a"] + longest * .6))
            a = s["b"] - longest * .4
        elif not s["p"] and s["a"] > on and s["b"] < off and .22 < s["b"] - s["a"] < cut.get("wait", 0.0):
            held[len(keep)] = cut["wait"] - (s["b"] - s["a"])
            a, middle = (s["a"] + s["b"]) / 2, a
            keep.append((middle, a))
    keep.append((a, min(seconds, off + TAIL)))
    sound = np.frombuffer(decode(src, rate), dtype="<i2").astype(np.float32) / 32768.0
    for a, b, db in [(x[0], x[1], x[3]) for x in air] + [tuple(x) for x in cut.get("level", [])]:
        n = min(int(b * rate), len(sound)) - int(a * rate)
        ends = np.clip(np.minimum(np.arange(n), n - np.arange(n)) / (.05 * rate), 0, 1)
        sound[int(a * rate):int(a * rate) + n] *= (1 + (10 ** (db / 20) - 1) * ends).astype(np.float32)
    out = np.zeros(0, np.float32)
    soft = int(.012 * rate)
    for i, (a, b) in enumerate(keep):
        piece = sound[int(a * rate):int(b * rate)].copy()
        ramp = np.linspace(0, 1, soft, dtype=np.float32)
        piece[:soft] *= ramp
        piece[-soft:] *= ramp[::-1]
        if len(out):
            out[-soft:] += piece[:soft]
            piece = piece[soft:]
        out = np.concatenate([out, piece, np.zeros(int(held.get(i, 0.0) * rate), np.float32)])
    fade = min(len(out), int(.08 * rate))
    out[-fade:] *= np.linspace(1, 0, fade, dtype=np.float32) ** 2
    whole = (np.clip(out, -1, 1) * 32767).astype("<i2").tobytes()
    out *= 10 ** ((LOUD + LEVEL.get(row["id"], 0.0) - loudness(whole, rate)) / 20)
    # Rounded at the top instead of clipped.
    top = .80
    over = np.abs(out) > top
    out[over] = np.sign(out[over]) * (top + (.94 - top) * np.tanh((np.abs(out[over]) - top) / (.94 - top)))
    LINES_DIR.mkdir(parents=True, exist_ok=True)
    with soundfile.SoundFile(str(LINES_DIR / f"{row['id']}.ogg"), "w", rate, 1, format="OGG", subtype="VORBIS",
                             compression_level=.55) as f:
        # In pieces: libsndfile's Vorbis writer overflows its stack on a long one.
        for i in range(0, len(out), 4096):
            f.write(out[i:i + 4096])

    def moved(t: float) -> float:
        gone = 0.0
        for i, (a, b) in enumerate(keep):
            if t <= b or i == len(keep) - 1:
                return max(0.0, max(t, a) - a + gone)
            gone += b - a - soft / rate + held.get(i, 0.0)
        return gone
    for s in said:
        s["a"], s["b"] = moved(s["a"]), moved(s["b"])
    said = [s for s in said if s["b"] > s["a"]]
    pcm16 = decode(LINES_DIR / f"{row['id']}.ogg", mouths.RATE)
    track = mouths.perform(said, len(out) / rate, mouths.bands(pcm16)[0], EFFORT.get(row["id"], 1.0))
    if air:
        track[-1]["air"] = [[round(moved(a), 3), round(moved(b), 3), kind] for a, b, kind, _ in air]
    return track


# --------------------------------------------------------------- the story files

def _edit_shot(path: Path, voice: str, change) -> None:
    """Changes the text of one shot in place. Every scene is one line of the file."""
    raw = path.read_text(encoding="utf-8")
    pos = raw.index(f'"voice":"{voice}"')
    start, depth = pos, 0
    while raw[start] != "{" or depth:
        depth += {"}": 1, "{": -1}.get(raw[start], 0)
        start -= 1
    end, depth = pos, 0
    while raw[end] != "}" or depth:
        depth += {"{": 1, "}": -1}.get(raw[end], 0)
        end += 1
    new = raw[:start] + change(raw[start:end + 1]) + raw[end + 1:]
    json.loads(new)
    path.write_text(new, encoding="utf-8")


def _number(v: float) -> str:
    return json.dumps(round(v, 3))


def cut_shot(row: dict, track: list) -> tuple[float, float]:
    """Sets the shot to its line. Gives back its length before and after."""
    marks, rule = track[-1], CUT.get(row["id"], {})
    shot = row["shot"]
    # `lead` in the file is when the sound file starts; there is HEAD of silence in it.
    lead = rule["lead"] - marks["on"] if "lead" in rule else float(shot.get("lead", .14))
    lead = max(0.0, lead)
    long = lead + marks["off"] + rule.get("tail", .30)
    def when(word: str, nth: int, after: float) -> float:
        return lead + after + (marks["said"] if word == "end" else [w[1] for w in marks["words"] if w[0] == word][nth])
    at = {what: when(*rule_) for what, rule_ in rule.get("at", {}).items()}
    views = {name: [round(when(*a), 3), round(min(when(*b), long), 3)] for name, (a, b) in rule.get("views", {}).items()}

    def change(text: str) -> str:
        text, n = re.subn(r'"time":[0-9.]+', f'"time":{_number(long)}', text, count=1)
        assert n == 1, row["id"]
        text, n = re.subn(r'"lead":[0-9.]+', f'"lead":{_number(lead)}', text, count=1)
        assert n == 1, row["id"]
        for what, t in at.items():
            if what == "back":
                text, n = re.subn(r'("insert":\{"at":[0-9.]+,"to":)[0-9.]+', lambda m: m.group(1) + _number(t), text, count=1)
            elif what == "insert":
                text, n = re.subn(r'("insert":\{"at":)[0-9.]+', lambda m: m.group(1) + _number(t), text, count=1)
            else:
                # The last one of that name: a radio clicks before and after.
                found = [m for m in re.finditer(r'\[([0-9.]+)(,"%s")' % what, text)]
                n = len(found)
                if n:
                    m = found[-1]
                    text = text[:m.start(1)] + _number(t) + text[m.end(1):]
            assert n, (row["id"], what)
        if views:
            text = re.sub(r',"views":\{[^}]*\}', "", text)
            text = text[:-1] + ',"views":' + json.dumps(views, separators=(",", ":")) + "}"
        return text
    _edit_shot(row["path"], row["id"], change)
    return float(shot["time"]), long


def write_tracks(tracks: dict) -> None:
    """One line of the file per spoken line."""
    book = json.loads(PERFORMANCES_PATH.read_text(encoding="utf-8")) | tracks
    text = ",\n".join(json.dumps(k) + ":" + json.dumps(v, separators=(",", ":"), ensure_ascii=False) for k, v in book.items())
    PERFORMANCES_PATH.write_text("{" + text + "}\n", encoding="utf-8")


# --------------------------------------------------------------- what is asked

def check(rows, scenes, folder) -> int:
    sources = find_recordings(folder) if folder else {}
    here = lambda r: (LINES_DIR / f"{r['id']}.ogg").is_file()
    print(f"Voice lines: {len(rows)} total (opening: {sum(r['group'] == 'opening' for r in rows)}, "
          f"Act V's radio: {sum(r['group'] == 'act5' for r in rows)}, staged scenes: {sum(r['group'] == 'staged' for r in rows)})")
    print(f"  Installed in game/sets/lines/: {sum(map(here, rows))}/{len(rows)}")
    if folder:
        print(f"  Ready in {folder}: {sum(r['id'] in sources for r in rows)}/{len(rows)}")
    missing = [r for r in rows if not here(r) and r["id"] not in sources]
    print(f"  Missing: {len(missing)}")
    for scene in scenes:
        ids = [r["id"] for r in missing if r["scene"] == scene]
        if ids:
            print(f"    {scene} ({len(ids)}): {', '.join(ids)}")
    strange = sorted(set(sources) - {r["id"] for r in rows})
    if strange:
        print(f"  Belong to no line: {', '.join(strange)}")
    return 0


def report(rows) -> int:
    import mouths
    for r in rows:
        ogg = LINES_DIR / f"{r['id']}.ogg"
        if not ogg.is_file():
            continue
        track = json.loads(PERFORMANCES_PATH.read_text(encoding="utf-8"))[r["id"]]
        loud, high = mouths.bands(decode(ogg, mouths.RATE))
        first, last = mouths.edges(loud)
        m = track[-1]
        falls = [mouths.fall(high, a, b) for a, b in m["shut"]]
        print(f"{r['id']:14s} sound {first:.2f}-{last:.2f}  mouth {m['on']:.2f}-{m['off']:.2f}  "
              f"shut {len(falls)}  sound falls by {' '.join(f'{f:.0f}' for f in falls)} dB")
    return 0


def mime() -> int:
    """The squad's lines that nobody has recorded. They stand below the picture for
    1.3 s and 56 ms a letter (cinema.gd, reading): said within that time."""
    import mouths
    recorded = json.loads(PERFORMANCES_PATH.read_text(encoding="utf-8"))
    squad = {"vega", "pike", "owens", "dolan"}
    said = [words for who in ("vega", "pike", "owens", "dolan")
            for talk in json.loads(CONFIDENCES_PATH.read_text(encoding="utf-8")).get(who, []) for words in talk]
    for path in SCENE_FILES:
        for scene in json.loads(path.read_text(encoding="utf-8")).values():
            if not isinstance(scene, dict) or "shots" not in scene:
                continue
            # In a staged scene everybody has a mouth; elsewhere only where one of the squad is.
            if not scene.get("stage") and not squad & {c.get("who") for c in scene.get("cast", {}).values()}:
                continue
            for shot in scene["shots"]:
                said += [words for _, words in shot.get("says", []) if shot.get("voice") not in recorded]
    out = {}
    for words in said:
        seconds = min(.25 + .062 * len(words), 1.0 + .056 * len(words))
        out[words] = mouths.perform(mouths.guess(words, seconds), seconds)
    text = ",\n".join(json.dumps(k, ensure_ascii=False) + ":" + json.dumps(v, separators=(",", ":"), ensure_ascii=False) for k, v in out.items())
    MIMED_PATH.write_text("{" + text + "}\n", encoding="utf-8")
    print(f"{len(out)} lines, {MIMED_PATH.stat().st_size // 1024} kB")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folder", nargs="?", type=Path)
    parser.add_argument("only", nargs="*")
    parser.add_argument("--check", action="store_true", help="say what is installed and change nothing")
    parser.add_argument("--report", action="store_true", help="compare the installed sound with its tracks")
    parser.add_argument("--words", action="store_true", help="make the mouths of the squad's lines without recordings")
    args = parser.parse_args()
    if args.words:
        return mime()
    rows, scenes = load_voice_lines()
    if args.report:
        return report(rows)
    if args.folder is None and not args.check:
        parser.error("name the folder of the recordings, or use --check")
    if args.folder is not None and not args.folder.is_dir():
        print(f"There is no folder {args.folder}", file=sys.stderr)
        return 2
    if args.check:
        return check(rows, scenes, args.folder)
    if shutil.which("ffmpeg") is None:
        print("ffmpeg is missing: brew install ffmpeg", file=sys.stderr)
        return 2
    import mouths
    sources = find_recordings(args.folder)
    wrong = set(args.only) - {r["id"] for r in rows}
    if wrong:
        print("No such line: " + ", ".join(sorted(wrong)), file=sys.stderr)
        return 2
    tracks, bad = {}, []
    for r in rows:
        if r["id"] not in sources or args.only and r["id"] not in args.only:
            continue
        try:
            tracks[r["id"]] = install(r, sources[r["id"]])
        except ValueError as e:
            bad.append(f"{r['id']}: {e}")
            continue
        m = tracks[r["id"]][-1]
        if r["group"] == "staged":
            print(f"  {r['id']:18s} speech {m['off'] - m['on']:5.2f} s")
            continue
        before, after = cut_shot(r, tracks[r["id"]])
        print(f"  {r['id']:14s} speech {m['off'] - m['on']:5.2f} s   shot {before:5.2f} -> {after:5.2f} s")
    # A line nobody has recorded yet moves its lips to its words all the same.
    old = json.loads(PERFORMANCES_PATH.read_text(encoding="utf-8"))
    for r in rows:
        # (the staged ones do it from mimed.json: --words)
        if r["group"] != "staged" and r["id"] not in tracks and len(old.get(r["id"], [])) < 7:
            long = float(old[r["id"]][0]) if r["id"] in old else max(1.6, len(r["text"]) / 15.0)
            tracks[r["id"]] = mouths.perform(mouths.guess(r["text"], long), long, None, EFFORT.get(r["id"], 1.0))
    write_tracks(tracks)
    missing = [r["id"] for r in rows if not (LINES_DIR / f"{r['id']}.ogg").is_file()]
    print(f"Without a recording: {len(missing)} of {len(rows)} {' '.join(missing)}")
    for b in bad:
        print("NOT INSTALLED  " + b, file=sys.stderr)
    return 1 if bad else 0


if __name__ == "__main__":
    raise SystemExit(main())
