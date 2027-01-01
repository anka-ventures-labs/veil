# Directing a scene

How the big scenes are made since January 2027: the opening's means, for any scene, in the place
itself. `game/sets/stage.gd` is the director; its header lists everything a shot can say. The worked
example is `reunion` (`game/sets/staged/reunion.gd` and its row in `game/story/cutscenes.json`).

## What a scene is made of

| | where |
|---|---|
| who stands where, who says what, the cameras, looks, faces, lights, sounds | the scene's row in `cutscenes.json`, `endings.json` or `places/*/story/cutscenes.json`, with `"stage":"<script>"` |
| hands, things, lamps, whatever moves | `game/sets/staged/<script>.gd`, which extends `stage.gd` |
| the colour and the air | `mood`: a row of `game/sets/film.gd`, changed in the scene with `{"of": name, ...}` |
| voices and mouths | `voice` ids; recordings in `game/sets/lines/`, tracks in `game/story/performances.json` |

Times tied to words (`"=got-.15"`, `"=end+.5"`) are worked out when the scene begins, from the
recording, or from the words while there is none. So never write a `time` in a shot with a line: give
`lead` and `tail`. A word has to be in the line exactly (`"=dolan's"`; no comma or full stop).

`"or":[[facts], {...}]` in a shot says what it is instead when those facts hold (`["vega.dead"]`), with a
`voice` and `says` of its own; the voice suites play both ways. A scene one of whose `who` is down or dead is
not shown at all, and its `then` happens all the same.

One scene is one line of its file. `python3 tools/scene.py out SCENE > s.json`, edit, `... in SCENE s.json`.

## Looking at it

    python3 tools/look.py OUT scene[#shot+shot] ... [at=.1,.5,.9] [hands] [list]

draws every picture of the scene as it stands in your checkout in about 25 s, on a game that stays open on
the Acer (`tests/stage_bench.gd`). `at=` gives moments of each shot, to see something move; `hands` every
hand close up. `veil-views --film OUT scene` makes the whole film with its sound (minutes: once, at the
end). `veil-views --test endings story` runs test suites over there. (The `veil-*` scripts are on the mini in `~/.local/bin`.)

The bench knows your row, `game/sets/staged/*.gd` and nothing else of your checkout. `cinema.gd`, `stage.gd`,
`film.gd`, `speech.gd`, `lips.gd`, `hands.gd`, `cutaways.gd` are shared: what a scene needs goes into its own script.

## What makes it the opening's equal

1. **Find the light first.** Draw one wide shot and one face at five or six values of `hour`. The
   infirmary was dull at ten in the morning and wonderful at 17.3, with lanterns lit behind her and blue dusk
   behind him. Two people who face each other should stand before two different colours.
2. **Something happens.** Not two people standing and talking: she wrings out a cloth and stops, he opens his hand.
   Each scene has one object or gesture of its own, and a close picture of it when the words get there.
3. **People arrive, turn, go.** First picture: where we are and a move, often from one thing in focus to another
   (`focus`, `focus_to`). Last picture: what the scene leaves behind.
4. **Every line has its own picture.** Mix sizes: wide, two together, over a shoulder, close, a thing. No camera
   twice in the same place for a different feeling. Who listens is often better to see than who speaks: cut to
   him inside the line (`cuts`). Move slowly, for a reason; hold still for the worst line.
5. **Light on the face** from the side away from the lens (`light.side`), the colour of what he looks at;
   the `edge` is the colour behind him. Dark is good, mud is not: eyes are always to be seen.
6. **Eyes and brow carry it.** Say where they look (`eyes_on`) and when that changes, by the words. `face` in small
   amounts: .2 to .5. Nobody grins.
7. **Hands** hold, lay, close or rest (`hands.gd`), or stay out of the picture. Look at each with `hands`.
8. **Nobody in the picture's way, nothing through anything**, heads not cut at the brow, faces above the words
   (`aside` moves them up, its second number above zero, or off the middle), the eyes of two speakers on one line: keep the cameras on one side.
9. **Sound**: what is seen is heard (`sound`), and the place under it. Silence counts.
10. It has to run on a phone: no crowd larger than the place has, at most three extra lamps, one of them with shadow.

Rules of the story: plain words; the recorded lines and the script are fixed (docs/SCENES_VOICE_SHEET.md). A shot may be split, a
silent one added or dropped, a scene with its recorded voices stays under 60 s
(`arrive_...`, the openings of acts, under 95 s): `endings` holds them to it, and a recording is often longer than the guess.
