# Sound

Everything the game hears: 246 recordings cut into 203 clips, 150 cues and 86
spoken lines, 26.4 MB in one file. Who made what, and under which licence, is
in [SOURCES_sound.md](SOURCES_sound.md).

| File | What |
| --- | --- |
| `sound/sound.gd` | The one node the game uses. Cues, speech, walls, echo, buses |
| `sound/town.gd` | What goes on by itself: wind, rain, birds, trades, crowd, feet, music |
| `sound/cues.json` | The table. Every cue, its clip, level, reach and bus, every line of speech with its meaning, and where and when the town sounds |
| `sound/town.bin`, `town.json` | The packed recordings, played by `addons/anka_world/audio` |
| `sound/recipe.json` | Where each recording came from, its digest, and how it was cut |
| `sound/build.sh`, `fetch.py`, `check.py`, `sources.py` | Making the bank again, measuring it, writing the sources page |

## Calls

`game/cues.gd` already makes the first four. The rest are there to be used.

```gdscript
sound.play(cue, at, level)      # at: Vector3 or null. level: dB(A) at one metre, or null for the table's
sound.ambience(hour, night, rain, ward)
sound.mood("calm")              # watched, hunted, done
sound.strain(0.0)               # 0 rested, 1 out of breath

sound.setup(world)              # optional: it finds `world` in a parent by itself
sound.update(eye, delta)        # optional: without it the current camera is the ear
var line = sound.say("challenge", mouth, guard_number, false)
subtitle(line.english)          # also line.chinese, line.seconds
sound.hold("drag", 1.0, body)   # every frame while it lasts, 0.0 to let go. Also "heart"
sound.volume("Voices", 0.8)     # Master, World, Voices, Interface, Music
sound.stop()                    # on loading a save
sound.town.walkers = false      # if the game plays other people's steps itself
```

`play` returns `{}` when nothing can be heard, else `seconds`, and for speech
`chinese` and `english`. `shout`, `call`, `mutter` and `murmur` say a random
line of `hunt`, `challenge`, `curious` and `idle`. Better: play `say_<kind>`
with the kind the guard means, and show the `english` that comes back, so that
the subtitle is what was said. Kinds: curious, challenge, dismiss, search,
hunt, lost, missing, woke, unreachable, body, gate, lamp, runner, report, fear,
greeting, haggle, idle, rain.

Cues the game does not call yet: `boot_stone` and the other `boot_*`, `step`
and `boot` (surface looked up from the world), `step_brick`, `step_leaves`,
`mantle`, `bolt_lift`, `bolt_shut`, `shot`, `reload`, `crack`,
`dress`, `eat`, `punch`, `latch`, `brush`, `stamp`, `gong`, `pain`, `roar`.

**The guns** are heard through `anka_world/weapons/report.gd` with its own bank in
`sound/guns`, set up in `game/cues.gd`: the shot with the edge a suppressor takes
off, its answer from the land, and the crack that comes back from where a fast
bullet ended. It has buses of its own that follow the World's volume, 6 dB up.
Working the gun (`bolt_open`, `bolt`, `mag_out`, `mag_in`, `slide`, `casing`) and
what a bullet meets (`impact_*`) are cues of this folder.

## How loud

Levels are what a meter would read, dB(A) at one metre for a thing with a
place, at the ear for what is all around. The studio's engine turns that into
playback with a ratio of 0.6 around 72 dB. A cloth step on stone is 50, talk
60, a shout 88, a temple bell 108, the rifle 118, a powder bomb 125. Nothing is
turned up more than 9 dB: a louder thing pushes the beds down by up to 14 dB
for two seconds instead, as a shot does to ears. A limiter holds the sum at -1.

- **Walls.** One ray from the ear per sound. Behind something it loses 8 dB
  (`wall` in the table) and up to 18 dB of treble.
- **Indoors.** `world.indoors(ear)` closes a low-pass over all that is outside
  and brings up the rain on the roof.
- **Echo.** One native reverb, three settings: open, street, hall, chosen by
  eight rays, one every 0.07 s.
- **Distance.** Sound takes its time beyond 25 m. The shot and the bomb have a
  recording of their own from afar.

## The town

Hours and places are rows in `cues.json` and come from `city/plan.json`. By day
a far crowd, sparrows, magpies, crows, hammer, saw, smith, looms, donkeys,
hens, brooms at dawn, tea house talk. The crowd is the sum of the people who
are near, one in three talking. Monks chant at half past four and at dusk. At
night wind, an owl, dogs far off, chimes on the pagoda. No insects: it is
December. Rain is light, heavy, on the roof, and drips for a hundred seconds.

`watch_beat` is two knocks and then a gong stroke for each watch of the night.
`dawn_drum` is 24 strokes that quicken, short for the 408 the town would hear.

Music is nearly always silence. A xiao phrase every five to nine minutes in
calm hours, another when somebody starts to look, drums when hunted, a guqin
when it is done.

## Making the bank again

```bash
sound/build.sh STORE        # ffmpeg, numpy. Fetches only the clips named, 330 MB in STORE
python3 -I sound/check.py STORE [WAVES]
python3 sound/sources.py    # after changing the recipe
tools/godot.sh --headless --script res://tests/sound.gd [-- FOLDER]
tools/godot.sh --headless --script res://tests/sound_town.gd [-- FOLDER]
tools/godot.sh --headless --script res://tests/sound_storm.gd [-- SECONDS]
```

To change a cue, edit `cues.json`. To change a clip, edit `recipe.json`; the
keys are explained at the top of `tools/sound_bank.py`. That file and
`tools/sound_pack.gd` are copies from atum-world at a98bc781.

An exported game needs `sound/*.json, sound/*.bin` in `include_filter` of
`export_presets.cfg`. Without it there is no sound.

## Known limits

- Judged by spectrograms and measurements, not yet by ears. A person should
  listen, above all to the speech and to the mix.
- The speech is read aloud by volunteers, not shouted by guards. Some speakers
  are from Taiwan. No line says "corpse" or "assassin"; the nearest were taken.
- Neither gun's shot is a suppressed one. The rifle is two .308s in a field and
  the pistol a 9 mm on a range, both made quieter and duller.
- The chant is Tibetan, from Yunnan. No Chinese one had a clear licence. The
  big drum is a taiko and two of the bells are Japanese, of the same family.
- A case on earth is one on concrete, muffled.
- Once in some thirty headless runs Godot 4.7.2 crashed in its own audio
  thread, in `AudioServer`'s mixing step, copying a playing sound's bus record
  while the main thread replaced it. It was seen on a loaded machine with the
  dummy driver. Nothing here can lock against it. Watch for it in play tests.

## Log

**2026-12-23.** First full version. Checked: every clip measured with
`check.py`, the recordings and most clips looked at as spectrograms, 869 checks in `tests/sound.gd`, 33 in the
real town, five minutes of `sound_storm.gd` at 0.12 to 0.4 ms a frame. Turned
down: recordings with engines, aircraft or music behind them, two with
swearing, and all under share-alike, non-commercial or Sampling+ terms. Next:
listen to it, and let guards use `say_<kind>`.
