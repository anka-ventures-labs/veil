# Session log

## 2027-01-02: Cut phone 3D triangles and draw calls (`perf/phone-triangles`)

Merged `origin/perf/phone-interface` (`31b502d`). Measured on `gl_compatibility` at 874 × 402 (`--touch`, Low quality, 3D main + sun shadow passes) against `38dc44e`; desktop builds are unchanged (every runtime path is gated on `Mobile.on()`, export pre-bake in `tools/web/thin.gd` is phone-only):

- **Practice duel**: 275 draws / 1,659k tris → **134 draws / 729k tris** at L0 (L6: 105 d / 710k t).
- **Farmhouse room**: 236 draws / 1,232k tris → **100 draws / 336k tris** at L0 (L6: 90 d / 311k t).
- **Opening film (`storm#0`)**: 292 draws / 2,150k tris → **179 draws / 540k tris** at L0 (`storm#1` cab: 232 d / 1,990k → 131 d / 732k; `storm_gate`: 173 d / 548k).
- **Market street (37 people)**: 459 draws / 1,484k tris → **236 draws / 804k tris** at L0 (L6: 189 d / 703k t).
- **People**: added `people/phone_mesh.gd` (keeps close-up `Head0` and `Body0` hands/arms 100% original at LOD 0, decimates irises/ears/teeth/tongue and adds gameplay LODs calibrated at `edge_length` 0.015/0.042 for the 402-line phone target; thins `lead_groom.res` 138k → 47.7k close-up / 31.8k fight / 15.9k far in 1 surface; keeps an opaque 3.5k-tri scalp cap pushed clear of simplified head chords so skin never shines through Eli's hair; scales character `lod_bias` via `Person.phone_lod_bias` without degrading close-ups or fight-distance hair); preserved LODs across `BlendBake`, `Lips`, `Tailor` and `Headwear`; dropped hair/prop/cab shadows, enforced `shadow_d2` and `shadows_enabled` on `_level > 0`, and hid secondary props at `_level == 2`.
- **World & opening film**: kept viewport `mesh_lod_threshold` at building-calibrated `5.5` across all adaptive rungs (`world/world.gd`), stripped coarse importer LODs from tiny window-paper surfaces (`world/kit.gd`, `PhoneMesh.fix_paper_lods`), clamped building (`>= 0.28`) and prop (`>= 0.26`, lantern posts `>= 0.85`) `lod_bias` floors so near walls, lattice, shop signs, shelves, pots, barrels and lantern posts stay intact at every rung L0–L6 (`world/city.gd`, `world/dressing.gd`); replaced per-building shadow copies with per-cell merged inset solid shadow meshes; simplified `hills.res` to ~25.7k tris in two 180° halves (`nature/hills.gd`), unified mid trees with 36–48 m range / `mid_lod` 0.30→0.18 and 96 m plant cells (`nature/trees.gd`, `world/planting.gd`), greedily merged outer country terrain chunks (`world/country.gd`: 215 → ~35 chunks), disabled chest shadows (`game/chests.gd`), restored full 140-bush desert thorn distribution with lighter 3-sided 23-branch geometry (`game/sets/storm.gd`) and added a 1-draw `SHADOWS_ONLY` hull + 4-wheel cylinder shadow mesh per trailing convoy truck (`game/sets/convoy.gd`) so all three trucks cast grounded tyre shadows.
- **Pre-bake & tests**: `tools/web/thin.gd` pre-bakes phone performer, groom, hills, mid-tree and fixed-paper building meshes; `tests/game_budget.gd` checks phone mesh budgets unconditionally and live scene triangle/draw budgets plus near building/prop LOD integrity at L0 and L6 under `--touch`; `docs/WEB.md` updated. Verified via plain suites (`budget`, `country`, `body`, `touch` including `_pace`, `flow`, `practice`, `street`, `eli`, `squad32`, `lipsync`, `first_light`, `visibility`), `cast32`, `tests/ui_draws.gd` (13/13 states `<= 25` draws), standalone `tests/people.gd` (desktop & `--touch`), `tests/nature.gd` (desktop), `tools/web/thin.gd` smoke test, `node tools/web/test.mjs`, and live `gl_compatibility` `tests/game_budget.gd -- [world] phone --touch` (12/0 and 6/0).
- **Grass outside the city**: merging the low plants of a square into one mesh made the shader measure their distance, and the wind their height, from the middle of the world, so they vanished everywhere but there. Each vertex now carries where its plant stands (`CUSTOM0`, `nature/leaf_merged.gdshader`, `Trees._merge_plants`), and plants out of sight are folded up before any pixel is worked on. Seen at four spots round the city beside `38dc44e`: same grass, 685 -> 354, 655 -> 375, 99 -> 33 and 499 -> 266 draws. The new scripts and shaders have their id files.
- **Eli's face in the phone build**: `tools/web/thin.gd` writes faces again without a graphics card, and a `PortableCompressedTexture2D` inside them came out empty, so the lead had no skin picture in the exported page. It now keeps the compressed pictures (`set_keep_all_compressed_buffers`), reads every written shape back and stops with an error if a picture is missing or changed (tried with the fault put back: it stops). The phone builder starts from the source shapes each time.
- **Detail for the size that is drawn**: the engine picks levels of detail for the whole screen, 1748 points on an iPhone, while the phone draws the world 874 wide, so the real page still drew twice the triangles of the tests (duel 1,589k against 729k). `game/settings.gd` now divides the phone threshold by that scale.
- **The skyline stays**: the web build has no plain far forms, and there every building under 13.5 m ended 75-160 m from the camera on a phone. On the title screen the city wall behind the roofs was gone, only its towers stood. Now only low things (yard walls, stalls, haystacks) end at a distance, at 70 m or more (`world/city.gd`). `tools/web/thin.gd` also drops building LODs through which one sees on more than 45% of a side (catching coarse holes on buildings, arches and the pagoda), caps coarse LODs on `stall_a/b/c` where thin awning poles collapsed, and repaints the upward-facing `PLANKS` sheet buried 3 cm under roof tiles with the covering tile's material slice and sunlit colour so coarse roof LODs keep their grey/yellow/green tile appearance at zero extra triangles.
- **Lower phone rungs keep the scaled LOD threshold**: `world/world.gd`'s `set_adaptive` was overwriting `viewport.mesh_lod_threshold` back to unscaled `5.5` (half of `settings.gd`'s `5.5 / _full` = `11.0` on an iPhone), so dropping to level 6 made a duel draw *more* triangles than level 0 (1,565k vs 1,077k). `set_adaptive` now leaves `mesh_lod_threshold` to `settings.gd`, and `tests/game_budget.gd` verifies that adaptive rungs preserve it.

## 2027-01-02: Phone interface draw cuts, non-blurring pace ladder and telemetry (`perf/phone-interface`)

Measured on an iPhone 16 Pro (Chrome/WebKit, 1748 × 804 canvas, 874 × 402 3D target): the
interface submitted 102–123 draw calls per frame (only ~5.6 k triangles), and `game/pace.gd`
jumped to level 6 (`scale=0.28`, shadows off) within 3 s and stayed blurry at 13–23 FPS for
two minutes because pixels were not the bottleneck.

- **Interface draws (105–202 → 5–14 per frame on Compatibility, same look):**
  - `ui/layer_cache.gd` caches rarely-changing 2D layers into `UPDATE_ONCE` transparent
    `SubViewport`s sized to native physical pixels (capped to 2048 px max dimension for iOS
    memory) and blits each as one premultiplied-alpha quad.
  - `ui/touch.gd` moves static buttons, top pills, stick rings, Run button and Tools/Arrange
    overlays into `LayerCache`, and draws moving stick knobs plus the look-stick eye icon
    from one 256 × 128 procedural atlas (`Touch` drops from 74–135 draws to 1–2).
  - `ui/canvas_batch.gd`, `ui/minimap.gd`, `ui/hud.gd`, `ui/trouble.gd`, `ui/stealth.gd`,
    `ui/act_card.gd`, `ui/ink.gd` batch untextured shapes, arcs, polylines, status icons and
    bars into triangle arrays and group text outlines/fills by font; the minimap also caches
    into a `LayerCache` (1 draw steady, 5 on update).
  - `tests/ui_draws.gd` enforces `<= 25` interface draws on Compatibility across 13 phone and
    tablet states (all pass at 5–14 draws). Before/after `touch_views.gd` stills (`calm`,
    `fight`, `gun`, `scope`, `adjust`, phone and tablet) matched with MAE 0.17–0.78 / 255.
- **Adaptive quality ladder (`game/pace.gd`, `tests/game_touch.gd`):**
  - Learns and persists `pixels_help` (`-1 / 0 / 1`) in `user://pace.cfg`. When cutting
    resolution on lower rungs brings `< 7 %`, restores render scale near level 0–1 and cuts
    only shadows, crowd, LOD, draw distance and far animation rate.
  - Emergency path (`< 20 FPS`) cuts geometry immediately (two-stage so a single 1 s loading
    hitch never slams to rung 6) and cuts resolution only when `pixels_help == 1`. Prefers an
    even 30 FPS over uneven 20s.
  - Replays both recorded phone sessions (`uvlt` and `hivy`) plus single-spike, sharpness
    restoration and `pace.cfg` persistence checks.
- **Telemetry and census (`game/pace.gd`, `tools/web/census.js`):**
  - Extended `window.veilPace` (still `< 160` chars, computed only on the 2 s tick): adds
    `tris`, `draws` (RenderingServer), `people` (visible actor count), `at` (page, cutscene
    or practice room), `where` (`place/mission`), and `play` (active play seconds).
  - Added readable standalone `tools/web/census.js` (`await veilCensus(n)` returning draws,
    triangles and render-target switches by pass), not loaded by the normal page.

Checked: `veil-views --plain touch guide flow practice cards budget glyphs` (touch 208/0,
guide 67/0, flow 374/0, practice 17/0, cards 47/0, budget 3/0, glyphs 5/0), `tests/ui_draws.gd`
(13/13 states `<= 25` draws, 0 failed), `node tools/web/test.mjs` and `tools/web/census.js`
Node harness.

## 2027-01-02: Short sets of phone buttons, one for each activity

The owner: the buttons should suit what he does, in a fight, with a gun, in the scope. There were sets before,
but the fight, the gun and the scope had ten to fourteen buttons each. Now:

- A fight has 6 (plus Cut, Use and Crouch when they do something), a gun 5 to 7, the scope 5 or 6.
- Scope: two fingers zoom, Zoom goes round through the three steps, Adjust opens lean, distance and crouch.
  Aim reads Lower while the sights are up. The second Fire button at the left went: a tap on Aim keeps the
  sights up, so the right thumb is free to shoot.
- Heavy stays. Holding Strike for it was considered: the combos open with a heavy blow or mix it in on the
  beat, which a held button cannot do.
- Behind a guard, Grab appears with a gun in the hands too. Before, it did only with empty hands.
- The lessons name the buttons that are there (`Controls.instructions`): Aim and two fingers, no scope key.
- `docs/WEB.md` has the sets. Tests: `game_touch.gd`, `_sets()` and the sizes with Adjust open.
- `tests/check.sh` always prints the count now: a suite with more than 200 lines said only "ok".

## 2027-01-02: The name of the game while it loads

Without Godot's picture the window stayed empty and dark for 14 seconds on a Mac mini, as if it hung. Now it
shows the name as the loading page does (`ui/start.png`, 1920 x 1080, on the ground of that page; drawn from the
title in `tools/web/shell.html` with Chrome). Draw it again when the name or its letters change.

## 2027-01-02: Plain words, in the cutscenes and in the rest of the written game

The owner: too many lines try to sound cryptic and clever. What was done:

- **Cutscenes**: 42 lines and their 10 variants are said plainly now (`docs/PLAIN_LINES.md`, approved by the
  owner) and recorded again. Cuts, looks and hands that went by a word go by one of the new words.
- **Voices**, chosen by the owner (B of every pair): General Wu Orus, Roshan Despina, Wen Achernar, Yan Leda,
  the palace clerk Sadaltager, Captain Lu Achird. Three small parts had those voices and got others: the camp
  captain Alnilam, the cart driver Umbriel, the harbour clerk Rasalgethi. 73 recordings are new; each was heard
  again by a speech recogniser and compared with its words.
- **Everything else that is read**: 340 lines in talks, missions, papers, calls, endings, tales and the scenes
  without voices. Neon read all of it (about 5,000 texts) and rewrote these; the coordinator checked them.
  Same facts, same clues, names as they were. The storm is "the storm" and no longer a copper wind, a hand is
  handwriting, a powder-maker is a foreigner who makes gunpowder, nobody is "shipped".
- Left alone: the opening, and the scene with Captain Kou and the second bill, on the owner's word.
- Every shot whose timing hangs on a changed word was drawn again and looked at. `end_act_4_alone`: nearer to the
  book, because Eli's arm came through his sleeve while he turned the page. Zhou now says Lingzhou is ten miles
  away, as the recorded lines do; she said an hour's walk.
- `project.godot`: the game no longer starts with Godot's picture but with the ground of the loading page
  (owner's wish, by way of the Atum World thread). Godot's licence stays in the credits.
- Three of the new recordings had noise before the first word or a last k that was hardly there, and mouth and
  voice were 41 to 121 ms apart (`falls_bar`, `bord_driver`, `cap_quarter`): `level` in `CUT` sees to it.
- `tools/install_opening_voices.py --words` was run for the squad's lines without recordings.

## 2027-01-02: Hands and sleeves that did not bear a close look, seen from elsewhere

Found while watching the finished films picture by picture:

- `end_thunder_road`: no close-up of the tying any more; the first shot looks over Zhou's head.
- `end_ford_alive`, `end_ford_dead`: the close-up of the pat on the arm is gone.
- `end_act_2`, `end_act_2_shot`: the last shot stands further off and goes from the rider to the doors.
- `end_supper`, `four_places`: Lan leaves her bowl on the table (her sleeve tore open when she lifted it),
  Zhou too in the last shot, and Eli drinks further from the camera.
- `tests/game_campaign.gd`: a camera's `when` that begins with "=" is a time in a line, not a fact; the
  conditions inside an `or` are counted too.

- `end_thunder_*`: Lan's stretched arm came out of its sleeve; the order now fills the picture while the
  lantern comes up behind it, and no hand is seen.
- `arrive_winter`: Vega no longer reaches past Pike's arm; the three faces are enough.
- `end_act_2`, `end_act_2_shot`: the rider no longer bows out of his own close-up.
- `four_places`: after "Just the two of us" the camera stays on Zhou's face, not on her hands.
- `end_act_3`: "Ride with my carts" seen from the side; the low sun behind him turned his black cloth blond.
- `arrive_capital`: close to the clerk's book his thumb lay on the page without a hand; now only the brush is there.
- The nineteen scenes for other choices were looked at in stills. `end_ford_dead`: the lantern no longer hides
  Lan's face as she comes in. `end_thunder` (Eli alone): his right cuff gaped over the order, so that hand is down.
- `people/v25/headwear.gd`: Vega's own hair goes on over the top of her head; bare skin showed at the back
  of the crown when she turned away.
- `pike_solo_last`: the last sound of "started" is a little louder, so that the mouth closes with the voice.
- `game/cinema.gd`: a directed scene that lacks one of its people is over as soon as it is played, and what it
  leads to happens all the same (the test that plays one on purpose found errors there).
- `game/sets/lips.gd`: where an m runs into an f ("some foreign") the jaw gives for the f only once the lips
  have closed. On the faces that are in this repository it gave too soon and the m stayed open; the squad's
  private faces hide that, so GitHub's checks found it and the Acer's did not. Play the voice suites without
  `people/v32/installed.json` to see what GitHub sees.

Checked by drawing each changed shot again with `tools/look.py` and looking at it.

## 2027-01-02: What the independent review of the cutscenes found, and what was done

Reviewed by Neon at 4d5f6d9. All nine points were checked in the code and hold.

- **A scene without one of its people** crashed (`city`, `reunion`, `no_tracks`, `four_places`, if the player had killed Lan, Tian, Zhou or Vega). It is not shown any more, and what it leads to happens all the same (`cinema.fits`). `tests/game_endings.gd` plays each of them with each person gone.
- **Pike joined and died later**: neither boat scene nor the card of Act V came. His death now takes `pike.with` back.
- **Lines about the dead**: five shots have another way (`or`, docs/STAGE.md) when Vega or Su Yin is dead. Four of those lines are cut from the recordings there are, between words at -66 dB and less; the fifth is Eli's line from the version alone.
- **iPhone**: the beam in the hall throws a shadow only where the others do; the river at the pier keeps its own shader on a phone; rice, sand, salt and snow are a fifth to a half there.
- A smile or an o stays on nobody's face after a scene; who is hurried on in the middle of a line stops talking with his hands; the last lamp of `arrive_border` stands at the bowl and no longer 400 m away.
- `tests/scene_film.gd` takes `fps=30` with `--fixed-fps 30`: films in half the time. A film with "timeout waiting for fence" in its log has empty pictures in it: film it again.
- CI plays the voice suites in two parts of their own.

## 2027-01-02: Act IV joined: every act now has its opening and its close, all of them voiced

- Act IV's staged scenes (`arrive_capital`, the three versions of the stroke, the open gate, Pike on the pier, sailing alone) are on `feat/stage` with their 48 recorded lines.
- The compass in `end_act_4_pike` is shown from nearer: the fingers under it were stubby. Its needle has a straight edge now.
- `end_act_4` was 2 s over the 60 s limit: three shots without words are shorter. `cap_quarter` had a second of room noise before its first word, cut from the recording.
- The last p of a line may burst after a gap; the lip test goes by that burst.
- Checked: voices 451, voices_2 444, voices_3 254, voices_border 319, voices_capital 219, lipsync 609, first_light 649, story 49, endings 9, glyphs 5; none failed.

## 2027-01-02: Act III joined to the other acts, with its 53 recorded lines

- The staged scenes of Act III (`arrive_border`, the raid, the duel, the nine letters in four endings, the toll gate) are on `feat/stage`, and every line of them is recorded.
- `tests/game_voices.gd` is dealt out to three suites that run side by side: `voices voices_2 voices_3`, and `voices_border voices_capital` as before.
- A long s that begins a line is on the lips from its beginning (`tools/mouths.py`); a vowel of less than a twentieth of a second is no longer one the jaw has to open on.
- The lip test took the jaw and nose a soldier was made with for a moving mouth. Faces without lips of their own are now read from the jaw only.
- The first shot of `end_nine_letters_persuaded` is .9 s shorter: the scene was .8 s over the limit of 60 s.
- Checked: voices 451, voices_2 444, voices_3 254, voices_border and voices_capital, endings 9, none failed.

## 2027-01-02 — Act V and the two suppers on the stage, with their voices (`feat/stage`)

Merged `feat/stage-act5` and installed its 42 lines. `falls.gd` stopped where a door of the city has no place of its
own. A last p stays shut until it bursts (`tools/mouths.py`). `lipsync` no longer expects a guessed mouth where a line
is recorded. A plain name in `look` or `focus` works with a camera that hangs `on` a thing; docs/STAGE.md names the
lengths that `endings` holds the scenes to.

## 2027-01-02 — Act I on the stage, with its voices (`feat/stage`)

Merged `feat/stage-act1` (ten scenes, no_tracks to the road) and installed 57 of its lines. In `tools/mouths.py` a click of
a hundredth of a second no longer ends a silence, and a late last k counts as voice; the check allows lips that
meet just before a p. Checked: `voices`, `voices_border`, `voices_capital`, `endings` 9, `glyphs` 5.

## 2027-01-02 — Sounds and lines with one name, clean brows (`feat/stage`)

In `city` two lines of the opening were heard: the scene asked for the sounds "cart" and "cloth", and there
are spoken lines called that. `stage.gd` now tells them apart by loudness: above zero decibels is a sound of
the game, below is a file. Breath in the cold is half as dense. Films (`tests/scene_film.gd`) no longer
introduce again whom the opening has introduced. `end_only_door_beds` has its three lines for Eli alone, and
0.4 s less of silence, so that it stays under a minute.

Eli and Vega had locks of hair painted on the brow with the skin. `people/make/face_maps.gd` takes the
painted maps out of a face and puts them back, `people/make/mend_brow.py` paints the hair away. Eli's face is
in the repository; Vega's is private: `tools/workshop/cast32/swap_face.py` makes a new pack of hers, then
`sh tools/play_cast.sh --squad --from PACKS` on every machine that shows her (packs on the external disk,
`veil-cast-work/packs`; the old one is kept). Checked: `voices` 232 held, `endings` 9, `story` 49, `first_light` 649,
`glyphs` 5; the pictures of `reunion`.

## 2027-01-02 — Act II speaks (`feat/stage`)

Merged `feat/stage-act2` and installed 19 of its lines; the palace clerk waits for the owner's choice of
voice, the three lines Eli says alone in `end_only_door_receipt` are still to be recorded. Mouths end a little sooner on a
last m and do not wait for a last t that cannot be heard. Checked: `voices` 210 held.

## 2027-01-02 — The reunion speaks (`feat/stage`)

`reunion` has its ten recorded lines. The usual-route lines of Eli, Vega, Pike, Lan, Old Tian and
Zhou and most small parts are recorded and wait for their scenes; the masters are on the external disk
(`veil-voices/final`), checked by `whisper.cpp` with its small English model. Lips now meet *before* a
line that begins with p, b or m, and teeth and lip before an f (`tools/mouths.py`). Checked: `voices` 73 held.
In `ridge` the camera stands closer, past her head. The bench finishes one place before it goes to the next (a change costs half a minute).

## 2027-01-02 — Act IV on the stage (`feat/stage-act4`)

- **The Emperor's stroke** (`end_act_4`, `_wen`, `_alone`; script `staged/ink.gd`, sheets
  `staged/ink_papers.gd`). One lamp, and papers that come onto the table at the words that name them.
  Eli holds the first one against the flame and the signature shows from both sides. At "dawn" the
  windows turn blue and the lamp goes out over five equal red strokes. Alone it is one book whose
  leaves turn at the same words. Words, voices, `when`, `then` and `next` as they were.
- **The open gate** (`end_act_4_gate`; `staged/palace_gate.gd`). Begins behind the leaves, in the
  dark, as they are drawn open from inside; ends in the same passage, looking the other way: nobody
  dares to cross the line, and one old man walks alone toward the throne hall. The papers sink in
  Eli's hands while the guard speaks. The leaves are the place's own (`game.doors`) and are put back.
- **Two soldiers on a pier** (`end_act_4_pike`, `end_act_4_alone_sail`; `staged/pier.gd`). Pike's key
  clip against the evening sun; he works at its jammed collar, and at the word "door" it gives and
  the sand of the first night runs out of it. Then the boat, from behind their shoulders up and
  back. Alone, Eli stands on one side of the same boat and the other side is empty. Pike's singles
  begin clear of Eli's head and drift behind his shoulder (the `endings` suite looks at the start).
- **Yunjing** (`arrive_capital`; `staged/yunjing.gd`, `staged/clerk_book.gd`). The eye goes from the
  bow up over the wall to the whole city; then a clerk's book in which names are written and struck
  out. Eli is a back under a sack of rice until the book is shut. Last picture: a drop of ink on the
  line that is still empty. Three ranges of hills behind the city hide the end of the map. Late
  afternoon (15.9): the sun is on the south wall then, and the guard says "by sundown".
- A name card comes up over anybody who is in the picture, also if he is hidden behind somebody: Yan
  stands behind the camera in `end_act_4` until her own shot.
- The papers sound as paper and the clothes as cloth, each with its level: "cloth" without one was a
  spoken line of the opening.
- **No hands in the close pictures of the clip.** Pike's fist and the open palms had faults that no
  pose cured, so in both pier scenes the clip hangs alone from above the edge of the picture; the
  collar turns and the sand falls out of the frame. The close picture of the papers at the gate
  shows the signature only, without Eli's sleeve.
- **The sun on the river** was a hard upright bar with a square halo. For these two scenes the river
  has its own water (`staged/pier_water.gd`): the mirror of the sun is a soft path broken by ripples.
  `end()` gives the river its own shader back. The grey world of the tests has
  no river, and the script leaves it alone there. Checked on sheets from the picture bench; lengths as before.
- For whoever directs next: `aside` is where the *subject* goes, so a head over the subtitle needs a
  plus; with a camera that has `on`, a name in `focus` or `look` must be "@name", and the script's
  `thing()` must answer for it; over water use a point with an absolute height (`"on": "zero"`).

## 2027-01-02 — The picture bench no longer stops (`feat/stage`)

With five people asking, the bench stopped for everybody: one had given up waiting, his folder was
gone, and the bench failed on it. Now who asks gives a sign every second and waits up to 15 minutes;
the bench passes over a request whose asker has gone, and a failing scene script ends that request
and not the bench. It runs three times as fast up to the moment that is asked for. In `reunion` Vega's camera crossed the line (both looked to the right): it is on
Eli's side of it now. New suites `voices`, `voices_border`, `voices_capital` hold the recorded lines of
the staged scenes against their own sound, as `lipsync` does for the opening.

## 2027-01-02 — The voice installer knows the staged scenes (`feat/stage`)

`tools/install_opening_voices.py` now takes recordings for every scene with a `"stage"`, in all four
files of scenes: it makes the sound and the mouth, and leaves the story files alone, since the stage
cuts itself to the voices. One recording can serve several scenes; two different lines by one id stop
it. `--words` makes mouths for everybody in a staged scene until they are recorded. `tools/mouths.py`
learned 29 names and words of the new script, and makes "somebody's" out of the name by itself.
Checked: the words of all scenes have a pronunciation; the 52 old mouths came out the same.

## 2027-01-02 — Act II on the stage (`feat/stage-act2`)

Directed, words and voice ids untouched: `city`, `end_only_door_beds`, `end_only_door_receipt`,
`end_act_2`, `end_act_2_shot`. Scripts in `game/sets/staged/`.

- `city.gd`, `city_cart.gd`: from a turned-over cart in the dust up over the wall until the whole
  city lies there; at the gate the heap of sacks taken since dawn; the spear goes into the woman's
  sack and the rice runs out (every grain has its own place on one way down, no particles).
  Kou's order is shown once, going into the coat. The scene ends on the woman with her rice in her
  hands while Eli and Old Tian walk in behind the guard. About 81 s (limit 95).
- `shrine.gd`, `shrine_paper.gd`: two small lights on a dark mountain, then the stone Buddha and one
  oil lamp; the packet with nine red stitches, the receipt with the border seal, and its back. Eli
  walks out into the evening past Vega, or past the lamp when he is alone. A small oval covers the
  bare crown of Vega's hair in the one picture from behind (a fault of her model).
  Fixed after the last look: a glance tied to "powder", which is no word of the line
  ("powder-maker" is), and a torn right hand beside the receipt when he is alone.
- `hall.gd`, `hall_writing.gd`: one blade of daylight down a dark hall; the clerk lays the realm's
  offices down as name tablets; the stamp is heard on his face and seen as the mark it left; his
  finger is on the army's pay while the doors close under the card of Act III.
- Every picture through `tools/look.py`. Haze above about .002 out of doors turns far trees into
  bright cut-outs: keep it under that, and give one shot more with its own `haze`.

## 2027-01-02 — Act I directed on the new stage (`feat/stage-act1`)

Staging, cameras, light, looks and hands for the big scenes of Act I; words, voice ids, cast and
conditions are as they were. Every time in a shot with a line is tied to its words.

- `no_tracks` (`game/sets/staged/no_tracks.gd`): early sun at the end of the field. The earth there is a
  mesh of its own over the terrain, with Lan's prints, the hollow he made and the cart's rut. He kneels,
  takes up earth, lets it run out while he says what it means, and shuts the empty hand for Grace.
  Later: the fall is shown from the empty sky down to the hollow.
- `end_ford_alive`, `end_ford_dead` (`end_ford.gd`; the order itself is `end_order.gd`, shared with the next
  ones): Tian lays Kou's order against a seed sack, the drawn stitches over the sewn ones; at the end
  he puts it away in the coat that was his son's. With Kou alive the broken jar lies there; with Kou
  dead Lan comes home with her lantern.
- `end_thunder_road` (`end_thunder_road.gd`): dawn at the gate. Zhou ties the food into a cloth, her hand
  stays on the sleeve, Danny's board is seen when Lan names it, Eli bows, and the women stay in the
  lantern's light as the two men go.
- `end_thunder_spared/_dead/_fought/_paid/_left` and `end_thunder` (`end_thunder.gd`): one evening for all.
  Fen's lantern comes across the yard, Lan holds the order up before the lantern of the house and it
  glows through, and the lantern goes away again. In `_left` Tian rubs his twisted arm. Alone, Eli reads it himself.
- The full `endings` suite first failed on all nine endings. Nine shots that open on
  a hand or a paper had the face as their camera and the close view as a cut, which
  the suite reads as a camera in a face: the close view is now the shot's own camera
  and the face a cut after it. Two cameras stood too near to Eli (ford "ghost",
  evening "dawn") and were moved aside.
- From the hand close-ups: the order no longer jumps to the sack before the cut, and
  Eli takes the bundle from the side, without a wrung wrist.
- `tests/game_act1_ends.gd` is the same check on these nine scenes alone
  (`veil-views --test act1_ends`).
- Checked: every shot looked at on the bench; `hands` close-ups on no_tracks, the
  ford (alive), the road and the evening (left). `act1_ends` 1 held, 0 did not.
  Full suites on c839e07: `endings` 9 held, 0 did not; `glyphs` 5 held, 0 did not.

## 2027-01-02 — Act V and the two suppers, staged (`feat/stage-act5`)

Staging only: no word, voice id, `next`, `when`, `ends` or card changed.

- **The radio scenes** (`last_carrier`, `five_seconds`, `end_weather_stay`): new light (`mood`), angles that
  do not repeat, room on the side he looks to. `game/sets/last_call.gd` can show a truck's headlamps out in the
  field (`lights` on a shot, 1 or larger) and keep him from blinking through a line (`open`).
  `end_weather_home` was looked at and left as it is.
- **The two suppers** (`four_places`, `end_supper`; `staged/supper.gd`, `staged/bowl.gd`): one script, the same four
  stools and the same first picture. The first time he pushes the bowl away and it is brought back; the last time
  he holds it out for more, and the one egg goes into it. Cold room, then warm room.
- **The opening of the act** (`arrive_winter` and its three variants; `staged/winter.gd`): ice on the moat, the wall,
  the copper storm in the east; an empty bowl that stays on the mooring post to the end.
- **`court_falls`** (`staged/falls.gd`): the gate's own leaves are shut and barred; torches of the clans on the avenue.
  Looked at in every shot; the last one got more light, so that the bar is seen falling.
- Learned on the way: a height in `look` counts from the ground at that spot, and the camera comes forward to
  whatever lies between; a `look` tens of metres off can land inside a hill and put the lens under the ground. Aim
  at a point close by in the same direction. An arm reaches about half a metre from the stool; what is to be handed
  over has to stand nearer, or the giver has to move up.
- Wide sleeves hang into whatever is held; `Bowl.turn_back` in `staged/bowl.gd` turns them back from the wrist.
- `endings` found six shots with Tang before Vega, `end_supper` over its 60 s and a close-up with the lens .56 m from
  the egg (it measures at the start of a shot, so a cut at 0 counts, not `cam`); all were put right in the rows.
  Final results: `endings` 9 held, 0 did not; `glyphs` 5 held (before the last camera changes, no words since). Pictures of every shot were looked at.
- The headlamps of `five_seconds` are stood on the ground at each cut, not once at the start, and "I can see you."
  looks at a near point: a far one inside a hill drew the lens in until they were out of the picture.

## 2027-01-02 — Act III directed (`feat/stage-act3`)

The nine big scenes of act III have the opening's stage. Words, voice ids, cast and order are as they
were; every moment hangs on a word. Scripts in `game/sets/staged/`: `arrive_border`, `duel_begins`,
`nine_letters` (all four `end_nine_letters_*`), `toll_gate` (all three `end_act_3*`), and two shared
by them: `act3_ranks` (an army from a few posed meshes, standing or marching) and `act3_cart`.

- `arrive_border`: one bowl. It is held out for grain, gets salt, falls, and stands empty behind Eli.
  The salt runs out on the ground between the two men; fingers pierced the bowl when it was tipped in hand.
  Eli picks it up with both hands.
- `duel_begins`: at sunrise, as the quest says (7:00 to 10:00). Wu gives up his sword before the fight.
  Hands checked at full size; his sword is 8 % longer than the others so that his hands reach it.
- `end_nine_letters_*`: the army has its spears up at first; at the end only the spears stand there.
  Roshan's chest holds bars of silver, some still in their paper band (heaped ovals read as eggs).
- `end_act_3*`: the act's bowls again, emptied and paid for; the copper storm stands over the fort.
  The storm has its own paint here (paler, no lightning); its bearing is 0 in this place, not 180.
- Sound: no bed of their own. `lines/desert.ogg` is a spoken line of the opening, not a wind; the game's
  own wind goes on under staged scenes. Game sounds have levels above 0, files of `lines/` below.
- `veil-views --test endings glyphs`: glyphs held; endings found five cameras (a close-up under 80 cm,
  Roshan too near the line to Eli). Those cameras moved; then endings held too (9 of 9).

## 2027-01-02 — A stage for every big scene (`feat/stage`)

The opening's means for any scene, in the place itself: `game/sets/stage.gd` (recorded voices or
mouths by the words, moments tied to words, eyes, faces, hands, lights, close pictures, lens, breath
in the cold, the place giving way to a voice). A scene asks for it with `stage`; its own script is in
`game/sets/staged/`. `reunion` is the first one. How to direct one: `docs/STAGE.md`.
`tests/stage_bench.gd` with `tools/look.py` keeps a game open that draws a scene in about 25 s
instead of two minutes; `tools/scene.py` takes one scene out of its file and puts it back.
Checked: every picture of `reunion` looked at; suites `endings` (9), `story` (49), `first_light` (649), `glyphs` (5): all held.

## 2027-01-02 — Speakable scripts, Act Openings & Closes, and voice sheet (`feat/scene-script`)

Brought the campaign's 12 big dramatic scenes, all four Act II–V openings, and all Act I–IV
closes (plus their choice-dependent alternates) up to the opening's acting and voice standard.

- **12 core dramatic scenes** (`no_tracks`, `four_places`, `reunion`, `court_falls`,
  `end_thunder_road`, `end_act_2`, `end_supper`, `duel_begins`, `end_nine_letters_persuaded`,
  `end_act_3`, `end_act_4_gate`, `end_act_4_pike`): tightened exposition into short, speakable
  actor lines with zero em-dash pile-ups, split every multi-line shot to one speaker and one
  line per shot, added brief silent reaction beats where earned, and assigned unique `beat`
  and `voice` IDs (`tracks_`, `table_`, `reun_`, `falls_`, `road_`, `clerk_`, `sup_`, `duel_`,
  `nine_`, `pass_`, `gate_`, `pike_`) plus explicit `time` fields so `cinema._length` works
  without recordings. Kept `four_places` and `end_supper` nearly verbatim and left `storm`,
  `found`, `wake`, `last_carrier`, `five_seconds`, `end_weather_home`, `end_weather_stay`
  untouched.
- **Act Openings (60–90 s, 8–14 shots, live conflict in front of Eli):** expanded `city`
  (Act II, `city_`), `arrive_border` (Act III, `bord_`), and `arrive_capital` (Act IV, `cap_`),
  and added `arrive_winter` (`wint_`, Act V at Lingzhou's ferry landing) with three fallback
  variants (`arrive_winter_vega`, `arrive_winter_pike`, `arrive_winter_alone`) wired in
  `places/travel.gd` to play once on returning to Lingzhou during `cold_tea` (never on saves
  already past it). Added `arrive_winter` to `game/story/episodes.json` Episode 6. Raised the
  duration cap in `tests/game_endings.gd` from 60 s to 95 s for `arrive_*` openings only.
- **Act Closes & alternates:** updated `end_ford_alive` (usual Act I close) and all 7 Act I
  alternates (`yard_`), `end_only_door_beds` / `end_only_door_receipt` (`beds_`) and
  `end_act_2_shot`, Act III alternates (`end_nine_letters_beaten/arrested/dead`,
  `end_act_3_broken/alone`), and `end_act_4` (`ink_`) plus `end_act_4_wen/alone` and
  `end_act_4_alone_sail`, reusing exact `voice` IDs wherever lines match verbatim.
- **Voice sheet:** wrote `docs/SCENES_VOICE_SHEET.md` in the format of `OPENING_VOICE_SHEET.md`
  with full Cast Guide (returning + new cast) and 209 unique new lines (140 usual route,
  69 alternate versions) with acting directions.
- **Verified:** `python3 tools/check_episodes.py` OK (6/6); Godot suites
  (`GODOT=~/.local/bin/veil-godot`): `story` 49/0, `endings` 9/0 (207 scenes), `glyphs` 5/0,
  `cards` 47/0.

## 2027-01-01 — The o of "Ghost" is a rifle scope (`feat/scope-title`)

Asked for by the owner: the sniper should show in the name itself.

- `tools/title.py` draws the word from Noto Serif Display with a scope for its o (ring, four
  posts, red dot) into `ui/ghost.svg` and into the loading page, so both show the same
  drawing. `tools/web/test.mjs` fails when they differ.
- Title page and the name card after the storm use it (`logo` in `ui/ink.gd`). Looked at on
  both, and on the loading page, at phone and desktop size.

## 2027-01-01 — Eli asks what year it is, in the talk with Old Tian (`feat/zhao-setting`)

The owner wants the opening left as it was. The exchange about the year is now written
dialogue in the task "Ask Old Tian about the year on the receipt" (`roll_call/year`,
`talks.json` `tian.date` → `year` → `great_zhao` → `reign` or `foreign`).

- "Nineteenth of his line. You really don't know where you are?" is Old Tian's now: a talk
  has one speaker.
- Zhou's first talk, the thought on the receipt and the field note no longer give the answer
  away before he asks.
- Five voiced lines were recorded and staged in `wake` first and taken out again
  (up to commit `7037c91` of this branch). The recordings are on the external disk in
  `veil-voices/final`. To use "AD" in a recorded line, `tools/mouths.py` needs it spelled
  out: the dictionary only has "ad" as in advertising.

## 2027-01-01 — Great Zhao setting, wake-up year exchange, and title update (`feat/zhao-setting`)

Branch `feat/zhao-setting` from `origin/main` (`c64acfc`). Grounded the early story,
docs, and calendar in **Great Zhao** and **the twelfth year of Zhao** for the new title
*Ghost in the Twelfth Year of Zhao* (*Ghost*).

- **Year exchange** (first written for `wake`, now in the talk with Old Tian, see above): Added five new spoken lines
  (`year`, `twelfth`, `song_guess`, `great_zhao`, `nineteen`) between existing shots 45
  (`watch`) and 46 (`name`) in `wake`, leaving all 48 existing opening recordings and
  `cutscenes.json` voiced shots untouched for the coordinator to record and stage. Eli
  asks the year, gets *"The twelfth year of Zhao,"* reaches for *"the Song Dynasty?
  Around nine-seventy AD?"*, and learns this is **Great Zhao** under **Emperor Zhao**,
  nineteenth of his line.
- **One consistent fact and naming convention across the first hour and beyond:**
  Speech uses *"the twelfth year of Zhao"* / *"year twelve"*, documents use *"Twelfth
  Year of Zhao"*, and the country is *Great Zhao* (the *Zhao Dynasty*). Because ordinary
  subjects never speak a living emperor's given name, every ruler of Great Zhao is called
  Emperor Zhao, with years counted from his accession (`talks.json` `tian.date`/`reign`
  replaces the old *"Is Zhao still on the throne?"* contradiction; `zhou.where` drops
  *"under the Mandate of Emperor Zhao"*; `ma.six`, `papers.json` `ford_date`/`crossing_one`,
  `cutscenes.json` `no_tracks`, `missions.json` Act I summary and `roll_call/year`, and
  `court.json` `zhao` align). Removed the *"Song dockhands"* contradiction in `pike.wave`.
- **Growing legend of the Ghost & Twelfth-Year calendar:** Added subtle Act I–II echoes
  of Great Zhao and the Ghost (`gossip.json` `s_year12`, `remarks.json` `legend 1`/`3`,
  `tales.json` `ghost`). Replaced stray Gregorian months (`December`, `January`, `March`,
  `May`) in `remarks.json`, `cutscenes.json` (`cao_walks`), `endings.json`
  (`end_empty_granary*`), `court.json`, and `epilogue.json` so Acts I–V stay cleanly
  inside the twelfth year and only the epilogue crosses into the spring of the thirteenth
  year.
- **Title and docs:** Updated `game/story/episodes.json` (`series`), `README.md`
  (replacing *Jade Dynasty* and *Lightning Ghost*), `docs/STORY.md`, `docs/DESIGN.md`,
  `docs/OPENING_VOICE_SHEET.md`, `docs/WEB.md`, `docs/STORY_AND_COMBAT_REVIEW.md`, and
  `docs/COMBAT_FEEL.md`. Left `ui/page.gd`, `tools/web/*`, `project.godot`, `game/main.gd`,
  `credits.json` (licences/attributions only), and historical logs untouched.
- **Verified:** All 43 story JSON files valid; `python3 tools/check_episodes.py` OK (6/6);
  Godot suites (`GODOT=~/.local/bin/veil-godot`): `story` 49/0, `guide` 67/0, `glyphs`
  5/0, `cards` 47/0, `traveller` 86/0, `endings` 9/0 (203 scenes), `campaign` pass (0
  failures), `regard` 186/0.

## 2027-01-01 — Zero-allocation WebGL2 state cache, FBO-attachment tracking and tree/rock web occlusion (perf/phone-ladder, step 3b)

First A/B benchmark of `perf/phone-ladder` against `de100d9` confirmed boot shader stall
time fell from 5,666 ms to 88 ms (`getParamMs`: 5,559 -> 2 ms) and WebGL2 commands/frame
dropped 42–60%, but caught two regressions in the initial WebGL2 wrapper: per-call array
allocations in `vertexAttribPointer` caching and per-`texImage2D` `new WeakMap()` resets
caused GC pauses under 4x CPU throttle and kept `checkFramebufferStatus` at 1.0/frame.
Also found that `planting` (trees/plants) and `rocks` were never registered with
`veilOcclusion` because `city.prepare_web()` ran before `_growth()`.

- `tools/web/renderer.js`, `tools/web/test.mjs`: removed low-hit-rate `vertexAttribPointer`
  caching, eliminated all per-call JS allocations (`Int8Array` cap table, fixed-arg wrappers,
  reused `Map`/`Set`), and tracked FBO-attached textures/renderbuffers so unrelated
  `texImage2D` calls no longer clear `fboStatus` (`checkFramebufferStatus` cached across
  frames).
- `world/world.gd`, `world/city.gd`, `world/planting.gd`, `world/rocks.gd`: move
  `city.prepare_web()` after `_growth()` and register mobile visual tree/plant and stone
  cell batches as whole-node (`web_whole`) occludees (+1.5 m wind margin), leaving
  shadow-only tree batches unoccluded.
- `game/pace.gd`: reset `goal` consistently (`60` at pin 0, `30` at pin >= 1) under
  `window.veilPacePin`.
- `game/people/court.gd`, `game/web_warm.gd`: keep scheduled `court` folk (`mei`, `hua`)
  present during practice as required by `tests/game_visibility.gd`, and orient the warm-up
  `SpotLight3D` via `rotation.x = -PI * 0.5` to avoid the colinear `look_at` warning.

Checked: `node tools/web/test.mjs`.

## 2027-01-01 — Shorten first-start shader compile on phones (perf/phone-ladder, step 3)

Boot profiling showed 362 shader programs (724 shaders) and 1,444 serial
`getShaderParameter`/`getProgramParameter` stalls taking ~99% of shader compile time
(6.0 s on Mac, ~30 s on iPhone), with 18.7 s on iPhone spent in `_warm_web()` compiling
unused shadowed-omni variants and `SpotLight3D` city variants. Desktop is unchanged and
no compilation is moved into play.

- `game/main.gd`: disable `window.shadow_enabled` in `_warm_web()` on phones (where
  positional omni shadows are off) while keeping the unshadowed omni pass warmed.
- `game/web_warm.gd`: isolate the temporary cutscene `SpotLight3D` to `WARM_LAYER` on
  the warm-up quads so city overlook buildings do not compile unused `SPOT_LIGHT`
  variants.
- `tools/web/renderer.js`, `tools/web/test.mjs`: activate `KHR_parallel_shader_compile`
  on mobile WebGL2 contexts and skip synchronous `COMPILE_STATUS` / `LINK_STATUS`
  queries when supported so vertex/fragment compilation and linking run concurrently
  without serial stalls; added unit test coverage.
- `game/pace.gd`: added optional web benchmark `window.veilPacePin` override in
  `_publish_web()` for deterministic per-rung measurements and screenshots.

Checked: `node tools/web/test.mjs`.

## 2027-01-01 — Cut phone main-thread CPU and WebGL2 commands per frame (perf/phone-ladder, step 2)

4x CPU-throttled Chrome profiling of `de100d9` at iPhone size revealed a 50/50 split
between Physics/GDScript (~46–48%) and Rendering/WebGL2 (~44–48%), with 11,986–17,582
WebGL2 commands/frame (~50% VAO/vertexAttrib setup, ~23% binds, ~19% uniforms), 43–55
transform-feedback skeleton passes/frame, 3 synchronous GPU IPC stalls/frame
(`getParameter(SCISSOR_TEST)`, `getParameter(FRAMEBUFFER_BINDING)`, `checkFramebufferStatus`,
eating 4–7% CPU), and 60 Hz physics running 2–4 steps per slow frame. All cuts are gated
to phones/tablets (`Mobile.on()` / `window.veilMobile`); desktop is unchanged.

- Physics & GDScript (`game/main.gd`, `game/pace.gd`, `game/people/court.gd`,
  `people/v25/ground.gd`, `ui/hud.gd`): cap `Engine.max_physics_steps_per_frame` to 2 on
  phones (1 at emergency rung 6) and lock `Engine.physics_ticks_per_second = 30` when
  targeting 30 FPS (scaling `_second` and periodic ticks by real time/TPS); skip spawning
  unused `court` figures and escorts during combat practice; throttle non-combat door,
  chest, beacon, and reach ticks; stagger V25 contact-shadow raycasts to every 2nd frame
  (off on emergency rung); cap animated HUD redraws to 25 Hz.
- Skeletons, culling & clutter (`people/person.gd`, `world/world.gd`, `world/city.gd`,
  `world/dressing.gd`, `tools/web/occlusion.js`): tighten background NPC LOD 0 cutoff
  from 11 m to 6 m (principals/fighters/story faces stay LOD 0), hide `_far` shadow-only
  and distant hair-strand skinned meshes outside range/when shadows are off, tighten
  off-screen rig culling and shadow-only building distance, throttle web occlusion updates
  to every 3rd frame with 0.35 m horizon reuse and 0.45 m frustum margin, and tighten
  distant prop clutter range while keeping everything within 20 m intact.
- Mobile WebGL2 command deduplicator (`tools/web/renderer.js`, `tools/web/test.mjs`):
  per-context VAO/attrib/divisor/pointer, texture/buffer/UBO/program/state, and
  scalar-uniform (`uniform1ui`/`1i`/`1f`) deduplication plus `getParameter` and
  `checkFramebufferStatus` caching with attachment/delete invalidation.

Checked: `node tools/web/test.mjs`, `sh tests/check.sh touch practice fight watch brawls craft` (exit 0).

## 2027-01-01 — Fix phone adaptive ladder stall, 30 Hz hold-break and emergency rung (perf/phone-ladder, step 1)

Real iPhone 16 Pro play (`phone.log`, session `uvlt`) showed frame rate dropping from 30
to 14 FPS over 75 s while `window.veilPace` stayed at `level=0 scale=0.50 goal=60`.
Scale changes were deferred during a fight (`_pending_scale`), yet `_slow()` judged the
unapplied `"pixels"` probe, then a mild geometry probe, concluded `locked30`, reverted to
level 0, and entered `_hold = 60 s` which ignored the subsequent drop to 14 FPS.

- `game/pace.gd`: never judge a probe whose change was not applied; probe geometry first
  during active fights; record `bound` when a probe immediately cures slowness into
  `_well()`; lock 30 Hz caps to `goal = 30` at the highest level that holds 30 (`SLOW_30 = 1/26`),
  still stepping down when 30 cannot hold and climbing back when load eases; break `_hold`
  immediately when frames slow >= 15% from `_hold_mean` or drop below 20 FPS; add a
  fast emergency path (< 20 FPS, 0.45 s / 6 frames) reaching the lowest rung within ~1-3 s;
  add rung 6 emergency tier (`shadow = 0.0`, `crowd = 6`, `anim = 4`, `lamps = 4`).
- `world/world.gd`, `world/city.gd`, `world/dressing.gd`, `world/planting.gd`: support
  `shadow_mult <= 0.01` on the emergency rung by hiding shadow-only casters and collapsing
  shadow distance without recompiling shaders, keeping nearby buildings and landmarks intact.
- `tests/game_touch.gd`: added 7 regression checks replaying the real `uvlt` curve
  (30 -> 14 FPS over 75 s in a fight), sudden 14 FPS hold-break (< 3 s), fight
  geometry-first probing, and 30 Hz cap hold/step-down/recovery (confirmed all 7 failed
  on `de100d9`, now all 182 checks hold).

Checked: `sh tests/check.sh touch craft` (exit 0).

## 2027-01-01 — The freezes on the iPhone were the network

With the owner away from home, `phone.log` showed what the home network had hidden: on
the iPhone the pieces of the packs were mostly not in the browser's cache any more when
the game asked for them. Building the city read 83 pieces through the network (41 s),
entering a fight 35 (11.6 s), and walking about one every few seconds (0.5 to 1 s each,
with the game standing still).

- `shelf.js` now keeps the pieces in a database on the phone (IndexedDB) and reads them
  through the address of their blob, which works without waiting. Measured in WebKit on
  the mini: 1.6 ms for a piece of 1 MB, and still there after a restart. Pieces that the
  new version does not use are removed first. Without a database it goes on as before.
- An address that died while another app was in front is read through the network once,
  and all addresses are made again.
- `veilShelf.fetched` counts downloads before the start, `veilShelf.far` the pieces the
  game had to wait for. `far` should stay 0.
- Checked: `node tools/web/test.mjs` with new cases for all of this.

## 2027-01-01 — A phone downloads only what an update changed

The owner opened the link away from home: 370 MB at 0.5 MB/s, thirteen minutes of a bar
that hardly moved, and the same again for every new version. 202 MB of it (the city, the
campaign and both far regions) had not changed at all.

- `publish.mjs --shared` names the pieces of the packs by their content and keeps them in
  `p/` beside the versions, checking every copy. `serve.mjs` serves `/p/<name>`. The
  desktop page is published as before.
- The loading text shows `120 of 320 MB` once the download has taken six seconds.
- Checked: `node tools/web/test.mjs` (an update that changes one piece gives one new name,
  and both versions read back whole).

## 2027-01-01 — Adaptive phone quality ladder and frame-spread read-ahead (perf/phone-freezes, slice 2)

Replaced the scale-only scaler with a 6-level adaptive quality ladder and idle read-ahead
on phones and tablets (`Mobile.on()`; desktop unchanged).

- `game/pace.gd` & world/people knobs (`world/world.gd`, `world/city.gd`,
  `world/dressing.gd`, `world/lamps.gd`, `world/planting.gd`, `world/country.gd`,
  `world/rocks.gd`, `game/people/crowd.gd`, `people/person.gd`, `game/settings.gd`):
  targets 60 FPS, steps down cheapest-for-the-eye first (resolution -> shadow range &
  casters -> crowd & far animation rate -> distant LOD & draw distance) while keeping
  nearby buildings and landmarks (`> TALL`) intact, probes whether pixels or geometry is
  the bottleneck instead of giving up when fewer pixels do not help, drops to an even
  30 FPS (`Engine.max_fps = 30`) when 60 cannot hold and retries 60 after a cooldown,
  watches for gradual thermal slowdown over a minute, defers viewport scale changes until
  combat ends so no renderbuffers reallocate mid-fight, persists steady device state in
  `user://pace.cfg`, and writes `"level=X scale=Y goal=Z"` to `window.veilPace`.
- `game/read_ahead.gd`, `tools/web/shelf.js`, `people/stock.gd`, `game/main.gd`,
  `ui/pages.gd`: trickles practice fighters, early story heads, dresses, and pack piece
  hints (`veilShelf.hint`) one small step per idle frame outside combat; exposes
  "Automatic quality" (default On on touch screens) while keeping manual Quality
  available.

Checked: `node tools/web/test.mjs`, `tests/check.sh touch craft` (175 + 49 held, including
geometry-bound, 60->30 fallback/retry, heat watch, persistence and `veilPace` checks).

## 2027-01-01 — Phone frame rate, shadow/triangle cuts and pack read-ahead (perf/phone-freezes, slice 1)

Real iPhone 16 Pro play showed steady FPS sliding from 25–35 down to 10–15 after two
minutes under 5–8.5M triangles/frame and 700–1,200 draws/frame, plus 1–4 s hitches from
synchronous pack reads and mid-play shader links. All changes are gated to phones/tablets
(`game/mobile.gd`, `window.veilMobile`); desktop is unchanged.

- Render & shadow passes (`game/settings.gd`, `world/world.gd`, `world/daylight.gd`,
  `world/city.gd`, `world/dressing.gd`, `world/planting.gd`, `world/country.gd`,
  `world/rocks.gd`, `world/weather.gd`, `nature/trees.gd`): phones default to Low
  (migrating existing installs unless Quality was manually chosen), disable 6-face
  cube-map omni shadows and MSAA below Ultra, use orthogonal sun/moon shadows at 1024
  atlas and shorter ranges, trim distant non-landmark LOD/shadow casters while keeping
  landmarks (`> TALL`) at `lod_bias = 0.85` and near buildings/props crisp, keep 12
  unshadowed street lanterns for warm overlook/market lighting, and halve web occlusion
  buffer width (`tools/web/occlusion.js`, Float32Array).
- Cutscenes, combat & packs (`game/sets/storm.gd`, `game/sets/convoy.gd`,
  `game/sets/film.gd`, `people/v25/light.gd`, `game/player/rifle.gd`,
  `game/player/held.gd`, `game/main.gd`, `game/web_warm.gd`): skip combat focus blur
  pass on phones, defer firearm model/texture/audio loading until owned or drawn, cut
  film shadow/particle cost while preserving HDR sky/glow, convoy shadows, thicker wires
  and foreground desert scrub, warm street faces and cutscene shaders under boot, and
  start the opening cutscene directly from `new_campaign()` without flashing the room.
- Crowds & pack cache (`game/people/crowd.gd`, `game/people/walker.gd`,
  `game/people/court.gd`, `game/people/ways.gd`, `game/watch/watch.gd`,
  `people/person.gd`, `people/stock.gd`, `people/v32/cast.gd`, `tools/web/shelf.js`):
  compact generic street face pool, cap phone crowds at 24 with coarser far AI/anim
  cadence, evict unlinked packs immediately in `shelf.js`, pin PCK directories, raise
  LRU room to 80 MiB, and make idle prefetch deadlock-safe with `AbortController` and
  a distinct cache-key fallback on sync read collision.

Checked: `node tools/web/test.mjs`, `tests/check.sh touch practice arms fight watch
campaign flow budget place country body saves guide`, and two back-to-back Chrome mobile
A/B benchmark pairs against `2d96d17`.

## 2027-01-01 — A build that could never load on a phone (fix/phone-memory)

A test build hung for good at the start. `shelf.js` reads the 1 MB pieces as text, and
browsers take the first bytes FF FE, FE FF or EF BB BF for the mark of another encoding,
whatever charset is asked for. Piece 171 of that build began with FF FE, came out half as
long, and the engine stopped behind an alert. Whether a build is hit is chance, about one
in a few hundred. `pack.mjs` now cuts such a pack a little shorter, so no piece begins
that way. The builds that were on the owner's link do not have such a piece.

Checked: `tools/web/test.mjs` with a pack made to be hit.

## 2027-01-01 — The game is called Ghost in the Twelfth Year of Zhao (fix/phone-memory)

The owner found "Veil of the Mandate" odd and chose this name. "Ghost" stands large, the
rest below it: title screen, name card of the opening, loading page, window and tab. The
seal reads 鬼 (ghost) instead of 命 (mandate). The line above the title only names Stone
Ford, since the year is in the name now.
Below it: "Elite Delta Force sniper. Eleven centuries through time." (the owner's words).

Saves stay where they were: Godot names their folder after the game, so `project.godot`
pins the old folder (`custom_user_dir_name`, with overrides, because macOS and Windows
write Godot with a capital). Never remove these lines. Checked on macOS: same folder,
same saves. File names, save keys, bundle id and the repository keep "veil".

The words in the story and the docs follow with `feat/zhao-setting`.

## 2027-01-01 — A number on the loading screen, and the phone's own figures (fix/phone-memory)

The owner asked for a percentage. `shell.html` shows whole percents below the bar. The
page cannot run while the game builds the city, so the digits are two wheels moved by
prepared keyframes (`count`). Each step's share now comes from the owner's iPhone 16 Pro.

That phone with the build of 0a1abb2: title after 57 s (182 s before), no closed page
in five minutes, 34 hitches over 120 ms. The frame rate starts at 25 to 35 and stays at
10 to 15 after two minutes. Heat is the likely reason, not yet proven. Next:
`perf/phone-freezes` cuts triangles and draws.

Checked: `tools/web/test.mjs`, which now reads the digits frame by frame.
Recorded in Chrome with the page blocked for 9 to 14 s at a time: bar and number went on
together. Not yet seen on an iPhone; the simulator was too slow to open the page.

## 2027-01-01 — One thumb runs, prompts are buttons, a phone that turns (fix/phone-memory)

The owner on the iPhone: running needs two thumbs on one side, prompts do nothing in
practice, and after "Rotate to landscape" the game seemed not to start.

- `ui/touch.gd`: over the rim of the stick he runs. A tap on Run above it, or a push
  up to it, keeps him running while the other thumb steers, until the stick is touched.
- With nobody to fight there are five buttons and the large one is Use (`CALM`). A
  fight, a hunt or practice brings the fight's own (`FIGHT`), which stay 2.5 s longer.
- Everything the HUD writes with the name of a button can be pressed like it
  (`hud._press`), in practice and in fights too. The button of the moment lights up.
- A quick swipe on the right in a fight dodges that way (`_swipe`, Settings > Touch).
- `shell.html`: the game always gets a page that lies down, so what it prepares while
  loading fits and turning costs nothing. An upright phone sees a phone that turns,
  from the first second, over the loading bar. The pause behind it comes from
  `window.veilUpright`.
- Lessons can hold other words for a touch screen (`thumbs`).

Checked: `tests/check.sh touch hub practice saves guide places`, `tools/web/test.mjs`.
`docs/WEB.md` now describes the one loading screen and the 2,048 MB limit.

## 2027-01-01 — One loading screen, and room under the iPhone's limit (fix/phone-memory)

The owner's phone reached the title (182 s, 37 frames a second), then closed the page
after two minutes of play. Its memory reports say why: iOS ends a page at 2,048 MB,
**graphics included**, since it books the graphics process's memory to the page. Add
both processes of the simulator to compare: about 1,670 MB at the title before this.

- `tools/web/thin.gd` (after the import, before the export, on the copy): packs the
  building shapes like every other shape already was, and drops their second copy for
  shadows. Stone Ford: 305 to 154 MB of graphics memory, same points and triangles.
- `tools/lighter.py` with `VEIL_WEB_MOBILE=1` halves the boulders' loose pictures,
  which are unpacked at the start: 53 to 13 MB.
- `shelf.js`: the city's pack waits in memory during the start and leaves it piece by
  piece with its use. 200 fewer synchronous reads.
- One bar and one text from the first byte to the title. The web start now builds the
  city in the steps a journey used already, draws the first picture one kind of thing
  at a time, and calls `veilProgress(done, next)` before each. `shell.html` hands the
  way to the next point to a CSS transition, which moves while the page is busy.
  `World.WEIGHTS` holds measured times. Deferred packs use the same screen.

Checked: `tools/web/test.mjs`, `tests/check.sh hub` 61/0. Full build and phone pending.

## 2027-01-01 — The page an iPhone closed (fix/phone-memory)

The owner's iPhone 16 Pro closed the page ("Can't open this page") right after
loading. Measured in an iPhone simulator with a bare WKWebView: the page took
1,239 MB and the graphics process 945 MB before the title appeared. 671 MB of that
were the packs, kept whole in memory.

- `tools/web/shelf.js`: on phones and tablets the packs stay in the browser's disk
  cache. Each piece of 1 MB is fetched once, then read again synchronously when
  Godot asks for it, with 40 MB kept open. Desktops keep their packs in memory.
- `tools/web/lighten.mjs`: with `VEIL_WEB_MOBILE=1` the largest steps of block
  compressed textures are cut off while packing (512, or 1024 for atlases and
  guns), with no second import. Packs at the start: 671 to 372 MB. Page on disk:
  698 to 452 MB.
- `shell.html`: phones draw two pixels to a point, not three.
- Result in the simulator: the page peaks at 733 MB over the private link, and reaches
  the title. See docs/WEB.md.

`tools/web/phone.test.mjs` covers both. Played in a phone-sized Chrome through a
fight, the film and the farmhouse without errors, and 82 to 87 frames a second on
the M2. **Not yet confirmed on the phone itself.** The simulator does not enforce
an iPhone's limits. Next, if it still closes: 480 MB of meshes stay in graphics
memory, and the engine's own heap is 322 MB.

## 2027-01-01 — Touch controls for phones and tablets

Branch `feat/phone-controls`. The owner asked whether the game plays well on a
phone, and that it should on iPhone and Android alike. Four ideas come from the
Mirasa tours: a stick for looking, tapping a thing to use it, sharpness that
follows the speed of the phone, and sound with the ringer off on an iPhone.

- `ui/touch.gd`: round buttons with pictures (`ui/touch_icons.gd`) about the right
  thumb, one large one for Strike or Fire. A finger that holds a button and moves
  turns the view, so one thumb aims and fires. Second Fire button at the left with
  a gun, look stick, and a move stick that comes to the thumb. Aim help slows the
  view across an enemy and moves the sights to one close by. Buttons can be moved,
  sized and made transparent in Settings. Sizes follow the points of the screen,
  so a tablet does not get larger reaches than a phone.
- `game/player/reach.gd`'s `under`: a short tap on a thing in reach does what Use would.
- `game/pace.gd`: lowers only the 3D picture, in steps, where it is slow, gives a
  step back when fewer pixels do not help, and rises where there is room.
- `tools/web/shell.html`: tells the game about the notch, plays with the iPhone's
  ringer off, hides Android's bars and holds the picture sideways.
- Menus, tracker and scope text stand clear of the notch and the buttons.

Reviewed by Gemini Neon on `eba10bd` ("fix first", 13 findings of weight).
Confirmed and fixed with a test each: Breath failed with Running on Run button
only, and pushing the stick spent breath in the scope; a finger whose end the
browser lost left actions stuck; a tap in a fight or a lesson set off the
finisher; stale prompts; help through smoke and against the player's own thumb;
sharpness that went up and down for ever on 60 and 120 Hz; full screen forced on
whoever had left it; Done slid onto Reset. The buttons are now drawn only when
they change, apart from the sticks. Its wording was taken over.
Not done: the offers themselves still reach some ladders and horses through a
wall, as they always did for the Use button. A tap now asks for a clear way.

Played in a phone-sized Chrome with two simulated fingers. That showed rows of
half a fingertip on the title, in practice and in the shops, and the side buttons
over some of them. Now every list has rows of at least 40 points, the title and
the practice rooms stand in columns, and only Back remains beside a list
(`tests/game_touch.gd`, `_fingertips`). `cast32/build.py --stage` takes a cast
of only the squad.

Played again through the opening into the farmhouse: the line on the card of an
Act ran off both sides and only OK answered. Cards, papers and the last pages now
wrap and turn with a tap anywhere, and a long prompt moves clear of the buttons.

Layout checked for seven screens from iPhone SE to iPad Pro. Pictures:
`tests/touch_views.gd`. **Not yet played on a phone.** An iPhone's
browser cannot vibrate, so that setting is hidden there.

## 2027-01-01 — What of the speed work went back to Atum World (docs/give-back-speed)

- Atum World pull request 142 holds it. An independent review there (Neon) found
  faults in the general copy of `blend_bake.gd`. Each was looked for here: no mesh
  of Veil joins materials that differ (19 meshes, 307 pairs, the private cast too),
  none has compressed corners, and every path that frees a part thaws it first.
  So nothing in the game changes.
- Next: pin a commit of Atum World that has `people/passes.gd` and drop
  `people/blend_bake.gd`, with pictures before and after.

## 2027-01-01 — The aim can be set again; the same picture on Metal (perf/ship)

- GitHub's `sights` suite failed at 0bc99ff: `view.aim` had become a value that is
  worked out on demand and could no longer be given, so the test's target was
  ignored. Setting it holds for that physics frame again. Nothing in the game sets
  it. `sights` passes in the greybox (6) and in the real place (42, three jars shot
  through the scope).
- GitHub now also runs `glyphs` and `visibility`, which it did not know of.
- Checked on Metal, the Mac's normal driver, which was missing so far: title,
  farmhouse, face, town, map, night market and fight against main at 58294fc.
  Five pairs show no difference, the town and the map only where passers-by stand.
  Second run, median ms a frame, main then this: town 14.5 and 14.2, night 15.9 and
  15.5, fight 11.4 and 11.2, map 2.6 and 1.5. No fence timeouts.
- The first start took about ten minutes: the system's folder of shaders compiled
  for Godot was gone, and the Mac's disk is 97 % full. It spent 33 minutes of
  processor time making them again. The next start took seconds.

## 2027-01-01 — Restore the market, keep fallen performers intact and preserve native rendering (perf/ship)

Reviewed the speed changes through 4e10601 against 66f1163, with browser
comparisons to 0ab3fa4 and a Forward+ baseline from 58294fc. Bundled cast only.

- The added dawn call during farmhouse shader warm-up dealt the market lights
  twice. In a Medium scene probe the shadow slots went from 611 and 263 to
  553 and 612. Leave the existing daylight and lamp pool untouched while
  exercising the farmhouse. This restored the dark striped awnings and warm
  paving in Chrome. Turning small shadow-only copies OFF could draw their
  entire colour batch twice. Hide the sibling at lower quality instead.
- Return the normal patrols to the moving title camera. Title and practice
  keep the scheduled cast, horses, chests and papers. Practice can leave the
  square. Local faces and animals load before the first campaign download.
  Keep regional heads available for late close-ups. The pack test verifies
  that every place warms the scene props reused after eviction.
- Godot's pose bake omitted the source materials on ten performer surfaces.
  Restore those as well as instance overrides. Preserve the resting expression,
  including the exact weights on thaw. A reskinned part can have a valid RID
  before bones are uploaded. Wait for that update. Searching removes a separate
  prop and can leave the pose alone. Release unused CPU preparation data.
  Forward+ keeps the original GPU meshes and weights and skips practice pre-baking.
- Keep offscreen casters inside shadow range. Recheck hidden actors when the
  camera moves and restore their rig on a fall. Cull terrain by its displaced
  bounds, keep shadow LOD independent of visibility and refresh frusta on
  projection changes. Restore the original gate and mission gossip cadence.
- Hide only the isolated storm set's underlying world, after camera setup.
  Restore that same world before cleanup, on loss of camera or on tree exit.
- Regression evidence on the M2 mini in the external ship directory includes
  red2.log (eight failures), red-gpu.log (ten missing materials), gpu2.log
  (immediate rebind), red-film.log (camera loss) and red-web.log (local face
  in the campaign pack). The greybox GPU run passed 32/32 and the Web tests
  passed. The local desktop Web build v-1ff82dc061c9 matched all 2,318 exported
  resources. Full measurement notes follow in docs/WEB.md.
- The no-argument Godot run passed all 31 suites. Seven additional suites
  passed, including 649 opening and 611 lip-sync checks. The full opening
  kept the earlier headless particle shader exit diagnostic.
- Three browser pairs per route yielded 45.21 to 62.55 FPS in combat,
  33.12 to 38.79 at the night market and 50.16 to 71.12 in the opening.
  Backing storage after practice measured 281.87 MiB. Matched captures
  include the gate, speaking actors, both night regions, carried and
  searched guards and touch controls. Travel passed with Cache Storage
  blocked and an extra round trip to the border.
- Forward+ comparisons used Vulkan because baseline Metal compilation
  overwhelmed this shared host. Both revisions had the particle shader
  shutdown leak and intermittent long frames. Recheck frame pacing on
  the default Metal driver. No private performers, story, dialogue,
  voice or timing edits. No push or deployment.

## 2027-01-01 — Final 3-way vsync-off verification, Web lifecycle proof, 10 picture pairs and docs (`perf/neon-cuts`)

Completed final verification and documentation for the `perf/neon-cuts` streamlining pass
(published Web bundle `v-9c23cecda642` from `d665851`, verified byte-for-byte across all
2,318 resources with `verify-volumes.mjs` and `check-live.mjs`):

- **3-way interleaved vsync-off benchmarks (`n = 3` per build per route, 27 runs total, 0 fence timeouts, Chrome 159 on shared 8 GB M2 mini, 1280 × 720):**
  - Finishing moves combat: `43.75` (`main`) / `44.78` (`0ab3fa4`) → **`65.64 FPS`** (65.35–65.76, p50 `14.30 ms`, worst `84.0 ms`, **0** frames ≥ 100 ms); steady combat `42.43` / `42.98` → **`62.84 FPS`** (62.40–63.02).
  - Opening film: `50.08` / `49.88` → **`71.46 FPS`** (70.96–71.65, p50 `14.20 ms`, p95 `15.80 ms`).
  - Farmhouse (with full cube lamp shadows, 0 GL errors): `92.97` (`main`, 7,832–9,472 GL errors) / `83.63` (`0ab3fa4`) → **`100.29 FPS`** (64.48–102.54, p50 `8.80 ms`).
  - Map: `117.17` / `124.10` → **`461.40 FPS`** (391.53–468.70, p50 `2.10 ms`).
  - Night market (`dusk.save`): `38.70` / `38.65` → **`42.85 FPS`** (40.41–47.03, p50 `21.30 ms`, p95 `30.70 ms`).
  - Warm reload to title: `24.17 s` / `24.26 s` → **`18.46 s`** (18.00–18.57).
  - `--profile` memory & download: initial HTTP transfer `596.54 / 596.52 MB` → **`491.28 MB`** (−17.6%), backing storage at title / after practice `1,488.75 / 723.17` (`main`) & `736.79 / 723.17` (`0ab3fa4`) → **`236.87 / 238.65 MiB`** (−67.0%), WASM capacity after practice `387.25` → **`322.44 MiB`**, JS heap after full 3-region travel `892` → **`459 MiB`** (−48.5%).
- **Web lifecycle & resilience (`verify_lifecycle.mjs`):** Passed all 3 phases with 0 unexpected errors (slow Title → Campaign, Save → reload → Continue, Campaign → Practice → Title → Continue, cut HTTP 503 during deferred `campaign` pack showing plain message + Retry in 7.84 s and recovering cleanly on Retry, Lingzhou ↔ Border ↔ Capital travel).
- **Visual parity:** Captured and inspected all 10 same-camera before/after picture pairs (`title`, `truck`, `wall`, `farmhouse`, `face_speech`, `night_market`, `combat_bodies`, `map`, `border`, `capital`) under `/Volumes/My Book/veil-web-work/neon/pairs/`.
- **Docs & foundation lessons:** Updated `docs/WEB.md` and `/Volumes/My Book/veil-web-work/lessons/neon.md`.
- **Final suites on HEAD (`d665851`):** `node tools/web/test.mjs`, `glyphs` (5/5), `lipsync` (611/611), `first_light` (646/646), `fight`, `flow` all passed.

## 2027-01-01 — Keep Capital `art/far/plain.*` and region `ways.json`/`horizon.json` accessible after pack eviction (`perf/neon-cuts`)

Caught by end-to-end Web travel verification (Lingzhou → Border → Lingzhou → Capital → Lingzhou):

- **Restored `art/far/plain.{bin,json}` for Capital (`tools/lighter.py`, `tools/web/regions.mjs`):**
  Capital uses `plain_from = 150` (`places/capital/place.json`), so `world/city.gd:_plainly()`
  reads `res://art/far/plain.{json,bin}`. Stopped pruning `art/far/plain.*` in
  `tools/lighter.py` and routed both files into the deferred `capital` volume.
- **Kept `art/{border,capital}/{ways,horizon}.json` in `index` (`tools/web/regions.mjs`):**
  `ui/minimap.gd:_build()` reads `country.ways()` on the first HUD frame after travel
  completes (after `evict_world_packs()` unlinks `/tmp/veil-{border,capital}.pck`).
  Keeping those small JSON files (~25 KiB) in `index` eliminates the post-eviction
  `FileAccessPack` read errors on Border and Capital arrival.

## 2027-01-01 — Night market CPU, country Web occlusion and behind-camera rig culling (`perf/neon-cuts`)

- **Country terrain Web occlusion (`world/country.gd`, `world/city.gd`, `world/world.gd`):**
  Registered `country`'s 231 terrain chunks (`add_static_batches()`) into `city.prepare_web()`
  so `veilOcclusion` hides terrain chunks completely occluded behind Lingzhou's city walls
  in street/night-market views (previously 68 chunks drew behind walls). `country.update()`
  never alters `visible` and `custom_aabb` pads heights by +6 m.
- **Behind-camera & night shadow-range rig culling (`people/person.gd`, `world/world.gd`):**
  Hide off-screen `_rig` when `fwd_d < -18.0` (more than 18 m behind the camera, outside
  any possible shadow projection into the view) and switch `Person.cull_rig_d2` to
  `(moon_shadow_dist + 12)^2` at night (`night > 0.99`). Cuts visible off-screen skinned
  rigs in Night Market from 44 → 29 (-34%) and active watch/crowd shadow surfaces 42 → 20.
- **Main-thread script cuts (`game/player/view.gd`, `game/people/gossip.gd`, `game/doors.gd`):**
  Made `view.aim` a lazy per-physics-frame getter so the 700 m Jolt physics raycast only
  runs when actually read (scope, binoculars, rifle, bow), moved `gossip.tick()` mission
  lookup to its 1 Hz `_clock` cadence (`0.065 → 0.026 ms` native), and throttled
  `doors.tick()` `_sealed_rows`/`_sync_story(false)` polling to 4 Hz.
- **Verified:** `sh tests/check.sh country place`.

## 2027-01-01 — Stop skeletal skinning on settled bodies and drop non-casting Web prop shadow copies (`perf/neon-cuts`)

- **Stop skeletal skinning on settled bodies (`people/blend_bake.gd`, `people/person.gd`, `game/main.gd`):**
  Added general `BlendBake.freeze_mesh()` and `BlendBake.thaw_mesh()` helpers (zero Veil
  names, ready for `atum-world`). When a fallen/dead body comes to rest (`_still = true`)
  on `gl_compatibility` (WebGL 2), `person.gd` immediately bakes resting face blend shapes
  and then amortizes `bake_mesh_from_current_skeleton_pose()` across 1 skinned part per
  frame (~1–4 ms/part, zero hitch), detaching `skin` and `skeleton` so settled bodies run
  **0 skeletal skinning passes and 0 blend-shape passes** (eliminating the late-round
  skinning growth reported in `review/graphics-cost.md` up to 12.6 ms). Instantly thaws
  original skinned meshes when carried (`limp`), searched (`loot`/`bereft`), struck
  (`tumble`/`fall`/`act`/`reel`), LOD-changed (`_show_level`), or when the cast changes
  (`apply_cast`/`remove_cast`/`fit_market_actor`). Skipped on Forward+ where
  `bake_mesh_from_current_skeleton_pose()` stalls Metal GPU readback.
- **Stop creating Web shadow copies for non-casting rigid prop batches (`world/dressing.gd`):**
  Fixed `add_static_batches()` and `set_quality()` (open finding from `66f1163`) so rigid
  prop batches with `cast_shadow == OFF` no longer get `SHADOWS_ONLY` duplicates (107 in
  Lingzhou, 33 at Border, 268 in Capital), and Low/Medium small-caster limits now apply
  to the shadow-only sibling just like desktop Forward+.
- **Verified:** `test_freeze_thaw.gd` on `gl_compatibility` (`skinned_vis=0`, `0.000000 m`
  lying error, full carry/re-settle/bereft/LOD cycle); `sh tests/check.sh body practice fight`.

## 2027-01-01 — Merge `origin/review/browser-speed` (`66f1163`) into `perf/neon-cuts`

- Merged `66f1163` (missing-glyph fixes in `ui/book.gd`, `hud.gd`, `practice.gd`,
  `artifact.gd`, `controls.gd`, `brawls.gd`, new `glyphs` suite, and review numbers
  in `docs/WEB.md`), keeping both sides.

## 2027-01-01 — Route animal `.glb` imports to `campaign` before building mesh fallback (`perf/neon-cuts`)

- Fixed volume routing precedence in `tools/web/regions.mjs` so `isBorder`/`isCapital`/`isCampaign`
  run before the generic `*.glb-*.scn` building fallback, ensuring `art/animals/{pony,mule,ox,war,courier}.glb`
  route to `campaign` instead of evictable `lingzhou` (caught by `diag2/campaign` Chrome diagnostic).

## 2027-01-01 — Performer surface merging, dead-face blend baking and synchronous MEMFS ArrayBuffer detach (`perf/neon-cuts`)

Step 5 of streamlining on `perf/neon-cuts` (driven by the first WebGL 2 diagnostic on `diag/practice`).
Zero visible quality change; helps both WebGL 2 and Mac Forward+.

- **Synchronous MEMFS ArrayBuffer release (`tools/web/pack.mjs`, `tools/web/shell.html`, `game/main.gd`, `tools/web/test.mjs`):**
  First Chrome diagnostic showed `backingStorageSize = 602.4 MiB` after boot because
  `FS.unlink()` alone left the 367 MiB `lingzhou` `ArrayBuffer` waiting for V8 GC (and
  `game/main.gd` guarded `window.veilEvictVolume` as a property check). Now `ownPack()`
  looks up `FS.lookupPath(path).node.contents.buffer`, unlinks the file, and calls
  `b.transfer(0)` to synchronously detach and release the OS backing store immediately;
  `shell.html` also calls `window.veilEvictVolume('lingzhou')` right after `veilCityReady`.
  Verified `world.buffer.byteLength === 0` in `node tools/web/test.mjs`.
- **Merge identical-material surfaces on V25/V32 performers (`people/blend_bake.gd`, `people/person.gd`, `game/main.gd`):**
  Auditing `combat-3` XFB draws and V25 `.res` resources revealed that each performer face
  has 11 surfaces (10 eye/brow/lash/lid/tear surfaces sharing 3 identical materials) and each
  body has 16 surfaces (including 6 separate incisor surfaces, paired ears/sclera/iris/mouth
  sharing 6 materials). Added general `BlendBake.merge_surfaces(source, keep_first)` (preserving
  surface 0 on faces, all blend shapes, and metadata, WeakRef-cached without mutating source `.res`),
  collapsing every performer from **27 surfaces → 10 surfaces** (`face 11 → 4`, `body 16 → 6`,
  **-63% XFB, main, and shadow draw calls per character**). Pre-warmed in `_warm_practice()`.
- **Freeze blend shapes on settled dead/knocked-out performers (`people/person.gd`, `people/v25/motion.gd`):**
  When a V25/V32 actor settles (`dead` + `_still`), `_freeze_dead_face()` bakes its resting
  blend-shape weights once via `BlendBake.bake()` so fallen bodies run 0 blend-shape XFB passes
  (eliminating ~110k–160k XFB vertices per fallen body on the ground).

## 2027-01-01 — Web occlusion caching, minimap batching and dead shader removal (`perf/neon-cuts`)

Step 4 of streamlining on `perf/neon-cuts`. Zero visual change.

- **Web occlusion CPU cuts (`world/city.gd`, `tools/web/occlusion.js`, `tools/web/visibility.test.mjs`):**
  - `_cull_web()` now checks camera `Transform3D`, `fov`, `size`, and `active` before calling `camera.get_frustum()` and `JSON.stringify(planes)` (zero per-frame allocations when stationary).
  - `occlusion.js` caches the 4-face cube horizon grid (`top`/`bottom`, 26,624 floats) and per-box occlusion state across identical `(x, y, z)` positions so pure camera rotation skips rebuilding the horizon and runs only frustum plane dot products (**5.3× faster** in Node benchmark: `1.535 ms → 0.288 ms` across 400 walls / 1,200 boxes). Added pure-rotation parity test to `visibility.test.mjs`.
- **Minimap 2D draw-call batching (`ui/minimap.gd`):**
  - Batched `_areas` rects in `_draw_streets()`, all guard cones + ink/fill circles, and all `_near_hides` hideaway icons into single `canvas_item_add_triangle_array` calls with reused static buffers, cutting ~150+ 2D draw calls per frame in Night Market.
- **Dead shader removal (`props/cord.gdshader`):**
  - Removed unreferenced `props/cord.gdshader` and `.uid` (replaced by `props/made.gdshader` in `0ab3fa4`; verified 0 references across repo, tests, and tools).
- **Verified:** `node tools/web/test.mjs`, `node tools/web/visibility.test.mjs`, `sh tests/check.sh ui_pace`.

## 2027-01-01 — Constant blend-shape baking and zero-loss GPU cuts (`perf/neon-cuts`)

Step 3 of streamlining on `perf/neon-cuts`. Addresses `review/graphics-cost.md` Finding 1
(skinning/blend-shape passes taking ~5 ms of combat frames) and zero-visible-loss GPU waste.
Helps both WebGL 2 and Mac Forward+ with zero visual change.

- **Constant blend-shape baking (`people/blend_bake.gd`, `people/person.gd`, `game/sets/lips.gd`):**
  Added reusable `BlendBake` helper (zero Veil-specific names, ready for `atum-world`)
  that caches sparse non-zero blend-shape deltas per source `ArrayMesh`, bakes constant
  figure/face shape weights once into a 0-blend-shape `ArrayMesh`, shares results via a
  `WeakRef` cache (auto-freed when unreferenced), and tracks extra memory via `BlendBake.stats()`.
  Wired into `person._shape()` and `_put()` (stripping 0-weight blend shapes on stock coats/gear
  worn by V25/V32 performers as well), preserving live performer expressions (`blink`, `jaw`,
  `effort`, `lips.gd` speech) and restoring `apply_cast()` crown matching via `base_mesh` metadata.
  Parity verified against Godot's blend-shape formula: max vertex error `0.000007 m`, max normal
  error `0.000148`, 30 mixed near NPCs add ~24.9 MiB live and evict cleanly to 0 bytes on free.
- **Off-screen rig culling and clean GPU cuts (`people/person.gd`, `world/world.gd`, `game/cinema.gd`, `game/sets/storm.gd`, `game/sets/convoy.gd`, `game/sets/squad.gd`, `props/prop.gdshader`, `ui/book.gd`, `game/player/reach.gd`):**
  - Hide `_rig` on distant off-screen NPCs beyond `sun_dist + 12 m` when not zoomed to skip GPU skinning.
  - Hide and pause `game.world` during isolated high-altitude cinema sets (`storm`).
  - Disable shadow casting on 0-pixel/microscopic/distant cinema geometry (`_groom`, `_wristwatch`, `_linen`, distant desert `land`/`_wall`), hide 0-energy `_beams`/`_glint`, and exclude distant desert layers from 6 m cabin spotlights.
  - Guard `inverse(MODEL_MATRIX)` in `props/prop.gdshader` behind `if (paper > 0.0)`.
  - Batch map ground polygons and outlines in `ui/book.gd`.
  - Guard `reach.gd:setup()` deferred indoor props (`cabinet`/`steamers`) on Title/Practice and share one `BoxMesh` for paper sheets.
- **Verified:** `test_blend_bake.gd` (parity + leak-free eviction), `sh tests/check.sh body` (101/101), `lipsync` (611/611), `practice` (17/17), `first_light` (646/646).

## 2027-01-01 — Startup physics, title stage deferral and practice/farmhouse pre-warming (`perf/neon-cuts`)

Step 2 of streamlining on `perf/neon-cuts`. Helps both Mac and Web with zero visible change.

- **Shared boulder collision hulls (`world/rocks.gd`):**
  Replaced 1,167 per-instance `ConvexPolygonShape3D` builds (running 3D Quickhull
  1,167 times at world creation) with 5 shared `ConvexPolygonShape3D` shapes (one
  per scan kind) positioned with `shape_owner_set_transform(holder, at)`.
  Measured headless (`diag_storm_growth.gd`, `diag_scene.gd`): `rocks.build`
  dropped from **1,043.6 ms to 53.2 ms** (**19.6× faster**); total `raise_world()`
  dropped from **1,526 ms to 574 ms** (2.66× faster). Verified with `sh tests/check.sh country`
  (zero Jolt warnings, all collision/nav checks passed).
- **Lightweight title stage (`game/main.gd`, `watch.gd`, `court.gd`, `riding.gd`, `chests.gd`, `gossip.gd`, `scenes.gd`, `rifle.gd`):**
  Added `title_stage` for `_ready()` and `to_title()` (cleared on `new_campaign`,
  `load_save`, `practice`), skipping off-screen guard/court/horse/chest/gossip/scene
  spawning and first-person firearm `hands.learn()` before the title appears while
  keeping street `crowd` identical for the market overlook.
- **Practice & Farmhouse hitch removal (`game/main.gd`, `people/person.gd`):**
  Statically cached `person._scalp()` per V25 head mesh; pinned all 4 `SPAR_PARTS`
  bodies/faces and pre-warmed `tailor.cloth`, `headwear.mesh_for`, and `headwear.nape`
  on Practice entry (released on `to_title()` / `new_campaign()`); added a dawn
  farmhouse + stock NPC + `sample.dust` warm-up frame in `_warm_web()`.
  Verified `sh tests/check.sh practice` (17 held, 0 did not).

## 2027-01-01 — Browser download, MEMFS pack eviction and deferred volumes (`perf/neon-cuts`)

Step 1 of browser and mobile streamlining on `perf/neon-cuts` (from `0ab3fa4`).
No visible quality reduction, no texture downscaling, no private performers.

- **Pruned unused/duplicate Web export assets (`tools/lighter.py`, `people/stock.gd`):**
  Replaced the naive `.gd` literal grep in `prune_unused_props()` with an exact
  scan of `city/plan.json`, `places/*/plan.json`, `places/*/place.json`, story
  JSONs, and runtime prop callers. Drops 6 proven dead props (`boulder`, `hearth`,
  `lantern_hand`, `rock_a`, `rock_c`, `papers`, 13.82 MiB), deduplicates
  `f19_relief.webp` (byte-identical to `f25_relief.webp`, 1.33 MiB), and drops
  desktop-only `art/far/plain.*` on Web (0.26 MiB).
- **Split deferred packs by `.import` source map (`tools/web/regions.mjs`):**
  Moved region-only assets (`art/border/*`, `art/capital/*`, region plans and
  navmeshes, `brazier_kettle`, border/capital story women `f18`–`f23`) into
  `border` and `capital` volumes, and moved campaign-only assets not used on
  Title or Practice (`art/rifle/*` textures, `art/hands/*`, `sound/guns/*`,
  `game/sets/lines/*`, `art/animals/*`, `chest_iron`, indoor-only furniture
  `cabinet`/`armchair`/`daybed`/`stool`, Lingzhou story women `f9`–`f17`, and
  court/palace dresses/gear) into `campaign`. Added lazy initialization for
  guns (`game/cues.gd`, `game/player/rifle.gd`, `game/player/held.gd`),
  deferred indoor props (`props/props.gd`, `world/dressing.gd`), and campaign
  skip guards on Title/Practice (`court.gd`, `riding.gd`, `chests.gd`, `watch.gd`).
- **MEMFS eviction for boot-cached Lingzhou assets (`tools/web/pack.mjs`, `tools/web/shell.html`, `game/main.gd`, `places/travel.gd`, `world/materials.gd`, `world/daylight.gd`):**
  Grouped static Lingzhou world assets (buildings, nature, pinned materials/sky,
  hills, country, ground, stones, street props, cloth/hair/motion) into an
  evictable `lingzhou` volume mounted before `raise_world()` and unlinked from
  MEMFS (`FS.unlink`) once cached in Godot; re-hydrated from Cache Storage on
  travel. Permanent MEMFS `index.pck` shrinks from 722.03 MiB to ~220 MiB.

## 2027-01-01 — Review of the browser speed work, and characters the fonts lack

Branch `review/browser-speed`, on `0ab3fa4` (`perf/browser-phone-memory`).
One pass by a second reviewer with the right to fix. Numbers, method and
tables: [the review](docs/WEB.md#review-of-the-study-1-january-2027).

- **The diff holds.** No wrong picture, crash, leak or broken rule found.
  Checked: every prop built on `gl_compatibility` headless (154 materials, 76
  loose copies, each surface with the same shader and values and the street
  fade off, `keep` and `burn` reach the copies; 0 mismatches), the pack
  ownership against the exported engine's `copy_to_fs`, the occlusion tiers and
  the nape map by reading. The browser log went from 3,256 to 9,152 errors a
  run to none.
- **Combat does not hitch more.** Four alternating pairs: p95 38.9 ms before
  (31.4 to 51.9), 30.65 ms after (30.0 to 31.4). The 30.3 → 39.6 was noise.
- **Farmhouse.** Four pairs gave 90.9 FPS before and 69.3 after, a fifth the
  opposite; the worst frame is the same. A 9 ms frame on a 100 Hz screen
  shows as 10 or 20 ms as the machine's load goes. Steady, the new build runs
  at 99 FPS, and the lamp shadow pass costs 0.15 ms. Nothing to fix.
- **Where a frame goes** was measured by switching one kind of draw off at a
  time in the page. Blend shapes and skinning take 5.1 ms of an 18.3 ms combat
  frame, 4.3 of it for figure and face shapes that never change. Not built here.
- **Pictures.** 697 pictures of the untouched build, none white, black or
  flat, hair and hats on every head. The white screen and floating hair seen in
  a Chrome window were the probe switching passes off.
- **Fixed: empty boxes in the browser.** The fonts have no "−" and no arrow,
  and a browser has no system font to borrow from. Minus is now "–" (map zoom
  button and help, key names, the brawl result), the three key hints say
  "then" like their neighbours, and the arrow in three ledger cells is drawn
  (`ui/artifact.gd`, `_arrowed`). No words of the story changed.
  New suite `glyphs` (in the default list) fails on any shown character that a
  font lacks; it was seen to fail with one put back.

Open, none of it from this diff: on the web every rigid prop batch gets a
shadow copy, also 107 batches in Lingzhou (33 at the border, 268 in the
capital) that cast nothing on a desktop, and the Low and Medium limits for
small casters do not reach those copies. Baking the constant shapes is the
next gain (the parallel branch `perf/neon-cuts` builds it). The night market
was sampled weakly: the save ends in an arrest. Thrown and carried bodies
were not in the pictures. No phone was measured.

Verified: `node tools/web/test.mjs`; `sh tests/check.sh place practice budget
touch fight brawls fieldbook glyphs`, no script error; the web build rebuilt
and all resources matched by verify-volumes; one browser picture of the map
and native pictures of the three ledgers looked at. Not pushed; no pull
request. Private reports are under `/Volumes/My Book/veil-web-work/review`.

## 2027-01-01 — Browser pack ownership, street shadows and measured frame costs

Compared the bundled cast on `58294fc` and the revised release with Chrome 159,
WebGL 2 and the same 8 GB M2 Mac. See [the study](docs/WEB.md#bundled-cast-study-1-january-2027)
for timings, memory, transfer, hardware limits and repeat commands. No private
performers, texture changes, distance changes, AA changes, story edits or
retiming. All servers used disposable loopback origins and Chrome profiles.

- The 4.7.2 preloader handed MEMFS an ArrayBuffer and missed our Uint8Array
  ownership check. Pass a view at write time. Chrome backing storage at the
  first title fell from 1,489 to 737 MiB. After GC the old build also released
  its extra copy. Neither sustained pack size nor WASM capacity shrank.
- Shared street materials on GLES replace thousands of failed instance uniform
  allocations. Loose props keep their own fade setting and light field.
  A rigid batch's full shadow copy survives a quality change without also
  enabling shadows on its camera subset. Lamp shadows use the supported cube
  map. The profile recorded 7,376 error entries on the old night route and
  zero on the new one. The restored lamp pass adds GPU work indoors.
- Build the web occlusion mask in the first eligible tier for each wall,
  then carry the coverage forward. Replaying 617 actual camera updates
  through both masks produced identical changes. Four Node passes measured
  0.125–0.131 ms per update before and 0.102–0.106 ms after.
- A dense index map replaces per-triangle dictionary lookups while fitting
  the short hair under a hat. The native median over 28 uncached builds
  fell from 17.155 to 12.254 ms. All four practice heads gave the same
  hashes for the finished mesh arrays and the same index counts.
- The disposable profiler separates V8, backing store and WASM sizes and
  measures renderer thread CPU time. The campaign route samples the opening,
  skips to Stone Ford and opens the map. Inspected title, practice menu,
  fight, truck, faces, night street, farmhouse, maps and touch captures.
  Matching views show the restored lantern shading. The captures run in
  real time, so actors and fades can differ. No fence timeout in the samples.

Open work includes controlling first-use program links after the film, the
size of the download, sustained GPU time and physical phone measurements.
The native Metal run was stopped during compilation under extreme load.
No full-city native OpenGL run was attempted.

Verified all 2,340 resources against the original export in each build
using verify-volumes. The web suite and the serial place, country, practice,
eli, touch, body, traveller, budget, lipsync, first_light, fight and flow
suites passed. first_light and both native simulation runs printed a single
dummy shader RID leak at process exit. No script errors. The private local
captures and reports are under `/Volumes/My Book/veil-web-work` in
`before` and `after`. The baseline campaign repeat is `before/baseline`.

## 2026-12-31 — The hand, the drop, and Old Tian in one breath

The owner's last three notes on the opening.

- **The hand.** Every body was modelled with its hands at rest, and `hands.gd` had bent them further, most at the last fingers. An open hand is now the modelled one with all fingers raised, 18 to 23 degrees at the knuckle (`OPEN`); one with nothing to do is the modelled one (`LOOSE`). The four go nearly alike: the skin between two fingers hangs on both, and tears into notches when they part. The ends of the two middle fingers of the fitted bodies sit 6 mm too low, which `_ends` makes good while the hand is open. A palm laid on something starts open and bends at all joints alike, and `lay` with a weight no longer jumps half way. It holds for every open hand of the scenes. In `vanish` he holds the hand up before him, seen from beside his own eyes, then from the front.
  Skipped: working out each finger's bend from bones and skin. It looked right from the front and bent the finger ends backwards seen from the side. Judge a hand from three sides (`hand_views.gd ... side`).
- **The watch** says 17:12 in the truck, like the clock there, and 05:04 from the field on.
- **The drop** (`game/sets/drop.gd`, new shot `drop`): the flash, and he sits in the same place in the picture with nothing under him; 0.6 s without a sound, the sand, the end of his scarf and two straps hanging in the air (`trail`); he falls 1.4 m by gravity, lands on his seat and back, the storm slams in. Half up on one elbow he gasps, calls, coughs, calls, one hand up; then the arm sinks, his eyes shut and the storm closes over him (`thick` in the set of a shot). He lies as in the first picture of `found`. Three shots, one timeline, so no cut moves him. Hand-made keys, not `tumble.gd`: that lets a body go limp, and he is awake.
- **The flash** is white for 0.4 s instead of 0.7 and covers the windows too (`_blind`): the panes were drawn after the lens and showed through.
- **Subtitles.** `sentences: true` shows a recorded line one sentence at a time. Used for the four names and for Old Tian's long line.
- **Old Tian.** `gear_hidden` is gone; `watch` says it all in one shot: he, the sleeve going over the light, he, the room, he. 48 lines in the opening, 73 with Act V.
- **Installer.** `air` in `CUT`: a gasp or a cough is kept out of the alignment, can be made louder, and is done by mouth, chest and head (`speech.gd`, `air`).
- **The names fade.** "Captain Dolan?" was recorded louder than "Doc?" and "Pike?"; `level` in `CUT` takes words up or down, and every name is now weaker than the one before.
- Pike comes forward at the wall, with his mouth further open and his brows higher.
- In the open storm the camera no longer looks for walls: those it found were the city's.
- In the close view of the sleeve his elbow is higher: his right wrist ended bare in the air for the first half second.

Checked, one suite at a time through `tests/check.sh`: first_light 646, lipsync 611, cards 47, story 49, traveller 86, body 101 held, none failed. `storm`, `found` and `wake` (the last two with `world`) filmed without a fence timeout; `wake` needed a second run for that. The drop looked at in ten pictures a second, the hand from three sides at the start, middle and end of `vanish`. Cost: 0.23 ms a frame on the M2 mini while Eli is in `vanish`, `drop`, `danny` and `empty` (pose .05, hands .14, scarf and straps .04), nothing in any other shot.

Known: at the base of the ring and little finger a pale crease shows when light falls on it from the front; it is the skin of the model between two fingers. Stills of shots with a recording lag behind the voice in `hand_views.gd`; judge those on a film.

## 2026-12-31 — The opening filmed in the real world

The coordinator filmed `found` and `wake` again with `world` (`tests/scene_film.gd -- world found wake`): without it the farmhouse is a bare room, since the walls belong to the town. Film scenes that stand in the town with `world`. The four `.uid` notes that Godot made for the new menu files are in the repository now. No fence timeouts; every shot looked at.

## 2026-12-31 — The wall is a moment, Eli calls every name, and cards say who is who

After the owner had watched the films. The opening has 49 lines now (74 with Act V); 16 are new or new read (`game/sets/lines`), all from the final recordings; `clock` and `nowhere` are the second readings (`take` in `CUT`).

- The wall in `storm`: Dolan sees it, all five turn one after another with raised brows and parted lips, the truck slows and its engine sinks to a hum, three and a half seconds without a word; Eli answers, the wall through the glass past Owens' head, then the truck small under the fortress; Vega and Pike; the man on top who looks back; Owens. Shots `stare`, `gate`, `castle`, `nowhere`, `watcher` are new. `set.hush` takes wind up and music down, `Lips.stare` (a shape of its own on the five fitted heads) lifts the brows.
- The drop: "Owens? Doc? Pike? Captain Dolan!", each to another side and at least a second of silence after each (`wait` in `CUT`), a hand against the sand.
- Rice, not millet, in the field, on Pike's clip and in the bowl (`shelter.gd`, `traces.gd`, `ui/artifact.gd`).
- Cards (`ui/intro.gd`, `game/story/cards.json`): name, age, what they do, under the person the first time they can be recognised, in every scene and at the first talk. Saved as `introduced`; an older save takes everybody as known.
- Close pictures inside long shots stand on their words now (`views` in `cutscenes.json`, written by the installer) and not on shares of the shot. Four leftovers of 0.1 to 0.3 s between them are closed; `first_light` looks for such flashes.
- `feat/plain-words` (61e6021) is merged: `cards.json` with 64 people and all story text but the opening and Act V's radio scenes are from there. `cards` also checks that each of the 64 belongs to a name the game shows, and lists who is named and has none.
- The storm front looked like a heap of stones: its heads run into each other softly now (`wall.gdshaderinc`). Behind Owens' last words it stands over the whole fortress; it had been cut off by the far plane of the camera (980 m now, 760 before), and the wall's open ends were in the picture.
- Where Eli calls, pale sand flies between him and the lens (`_in_the_open` in `storm.gd`); before it had the colour of the air and nobody saw it.
- `tests/scene_film.gd` draws for itself: with its window covered it had filmed one still picture.
- Two shots of the truck went for it: `wheel` is `driver` (Owens' face, so that he can be introduced), and Dolan has one before Pike's joke.

Verified on the Mac mini with the private performers installed: `lipsync` 506/0, `first_light` 641/0, `cards` 47/0, `story` 49/0, `traveller` 86/0, `body` 101/0, `palace` 129/0. All three scenes were filmed with sound and looked at from end to end; the cards at 1280x720, ultrawide and phone. The scenes last 123, 49 and 63 s (97, 49 and 63 before): the wall takes 29 s, the drop 8.

Cost: one more blend shape on the five fitted heads, only in films; a few projections of heads a frame while a card is up or somebody new can still appear, nothing otherwise.

Known: the stable keepers have cards that are never shown, because their page covers the picture. The stock heads (Lan, Tian, Zhou) have no brows to raise.

## 2026-12-31 — Hands, close views and mouths on one branch

`fix/fallen-guard-and-hands` (c1f3a0b) is merged into `feat/opening-lip-sync`. `cinema.gd` takes its cameras from `cutaways.gd`, which now also knows the way back to the speaker (`insert.to`); in `first_light.gd` the mouth comes from `speech.gd` and the hands from `hands.gd`. Pike looks up for his joke again: the look had been tied to the name of the recording, not of the shot. `first_light` 512/0, `lipsync` without a failure, `body` 101/0.

## 2026-12-31 — Lips that touch, and mouths that are dark inside

The owner's four new performers speak as well as Tang does, and nobody's mouth shows pale scraps any more. No head or character file was changed; everything is worked out in `game/sets/lips.gd` when a scene is set up.

- Shut lips: they had stood 0.3 mm (fitted heads) to 1 mm (stock heads) apart on m, b and p, with a thread of teeth between them, because the jaw never quite closed and an ee lifts the upper lip. Now they pass each other by 0.8 mm and more. The line between the lips is found on each head, so it also holds for faces to come. An oo is parted in the middle.
- Pale flaps in the fitted mouths (Tang, Owens, Dolan, Pike, Vega and the stand-ins): the inside of the lips is part of the face and wore the plain colour of the skin. It is a surface of its own now, red and darker farther in. On Pike it also hung over two teeth. The two stray lower teeth are taken out of `lead` and the stand-ins as they were for the new performers (`_clear_mouth`).
- White bits in the stock mouths (Lan, Tian, Zhou): a hole to the sky at the corner, torn by the wide shape of the last change, which moved the lips and left their lining behind; and the lamps of a film, which throw no shadows and shone through the head from behind. What is in a mouth now looks to the front, and `people/skin.gdshader` takes the colour of whatever is in it down by the openness already baked into the heads. That line is for every head in the street, too.
- `game/sets/mime.gd` and `game/story/mimed.json` (new, `tools/install_opening_voices.py --words`): Vega in `reunion` and the infirmary, Pike at the powder and what both confide have no recordings. Their lips and Tang's follow the words; it was a random jaw before.
- `tests/game_lipsync.gd` also measures the millimetres between the lips on all eight faces and goes through the unrecorded scenes. `tests/mouth_views.gd` takes `scene=reunion`.

Verified on the Mac mini with the private performers installed: `lipsync` 492/0, `squad32` 259/0, `first_light` 494/0, `palace` 129/0, `traveller` 86/0, `story` 49/0, `cast32` 4 packs. Without them: `lipsync` 492/0, `first_light` 494/0. All five shapes of all eight speakers were drawn from the scenes themselves and looked at, and Vega's and Tang's in `reunion`. Cost: a fitted head is worked out in 55 ms when a scene is set up (65 before), a stock head in 5 (9); one more small surface for each fitted face in a film; nothing more per frame.

Known: Lan, Tian and Zhou have teeth and tongue in one small picture; they are plain from very near. The fitted heads have four upper teeth and no lower ones. The films were not made again: another branch still changes hands and poses.

## 2026-12-31 — The timed mouths and the squad's new faces on one branch

`feat/squad-faces` (1a4abc1, with main and the new menus) is merged into `feat/opening-lip-sync`. The only conflicts were in `.github/workflows/checks.yml` and here; both sides are kept. With the four private performers installed `lipsync` holds 470/0 and `palace`, not run before for the changes in `game_palace.gd`, 129/0.

## 2026-12-31 — Mouths that form the words, and shots cut to the speech

All 72 lines of `storm`, `found`, `wake`, `last_carrier`, `five_seconds`, `end_weather_home` and `end_weather_stay` have their recordings (`game/sets/lines/*.ogg`), and the pictures are timed to them.

- `tools/mouths.py`, `tools/install_opening_voices.py`: the known words are laid along each recording (PocketSphinx forced alignment, at install time only) and each m, b and p is moved to where the voice stops. Rhubarb Lip Sync was tried on every line first: it was more than 60 ms off at 41 of 101 closures. Lines are trimmed, shot lengths, leads and cutaways follow the words, and the judgements about cuts are kept in the `CUT` table there.
- `game/story/performances.json`: five tracks at 60 a second (open, round, wide, press, tuck) and marks, in place of two at 30.
- `game/sets/speech.gd` (new), shared by `first_light.gd` and `last_call.gd`: one clock. The mouth follows the sound that has left the loudspeaker, and picture and words catch up with it after a hitch. Breath before a line, blinks at the end of phrases, small nods on leaned words, listeners who look over and react late and little. Buses for cabin, room, field and radio; the engine and the wind give way under a voice.
- `game/sets/lips.gd` (new): wide, pressed and tucked lips are worked out from any head when a scene is set up. No head was changed, and `people/v32/cast.gd` still wants its five shapes.
- `game/cinema.gd`: an `insert` can go back to the speaker (`to`). Used in the slow lines of the old people.
- Tests: `tests/game_lipsync.gd` (new, also on GitHub) holds each face against its sound; `tests/mouth_views.gd` draws the mouths; `tests/scene_film.gd` films a scene with its sound.

Verified headless on the Mac mini: `lipsync` 470/0 over all 72 lines (closed on every m, b and p; mouth begins at most 34 ms and ends at most 30 ms from the sound; nobody else's mouth moves; together again after the picture has hung for 0.5 s), `first_light` 494/0, `traveller` 86/0, `story` 49/0, the opening runs 213 s with the act card, 12.6 s less than before (`storm` 106.8 to 96.5 s, `found` 49.0 as before, `wake` 64.8 to 62.5 s).

Seen and heard: `storm`, `found` (real place) and `wake` were filmed with their sound at 1280x720; in the films picture and voice are within 16 ms in every line, and every voice stands 7 to 17 dB over the rest between 600 and 2800 Hz. The four scenes of Act V were filmed too: Dolan's radio was raised by 5 dB and the wind gives way by 8 dB, after which he stands 11 to 14 dB over it. With the real CoreAudio driver and a real hang of 0.5 s the picture was 50 ms from the voice on the first frame and at most 33 ms from the seventh on. Cost: 0.27 s once when `storm` is set up (65 ms for each fitted head, 9 ms for each of the others), about 5 to 9 microseconds a frame for each face.

Known: in the greybox a bank of earth hides Lan in four shots of `found`; the real place has none, so film that scene with `world`. When Lan shouts "Father!" a pale sliver of the inside of her mouth can be seen from very near, not from where the camera stands. Merging `fix/fallen-guard-and-hands`: in `first_light.gd` keep all three preloads, and in `_face` keep the three `speech` lines followed by its `_hands(p,tag)`.

## 2026-12-31 — The opening shows what its new words say; a dead horse no longer ends a test run

On `t3/fix-the-fallen-guard-floating-sword`, after merging the new words of the opening, `origin/main` (PR #5) and `origin/feat/squad-faces` (PR #6), both sides kept.

- **Pike's carabiner (`game/sets/token.gd`, new).** One screw-gate carabiner with a collar full of sand, a brass truck key and a house key. It hangs on Pike's rig in `storm` 12, lies in the field with a live millet stalk grown through the closed ring (`game/sets/traces.gd`, exhibit `token`), and is drawn in the notebook with its stamp (`ui/artifact.gd`, `_belt`). The belt with orange stitches is gone from squad, field and paper; the vests close with side-release buckles, which are what Tian works at.
- **Close views inside a shot (`game/sets/cutaways.gd`, new).** `game/story/cutscenes.json` keeps words, times and cameras. This table says where else the camera goes meanwhile, as shares (0 to 1) of the shot, so a longer line keeps its pictures in step. Whoever times the shots moves those shares and nothing else. `found`: cloth and clasps, the lit watch and the helmet, Lan's hand over the light. `wake`: the shears in the cut cloth, the sleeve drawn over the watch, the bowl.
- **The shock at the clothes.** Tian kneels and feels the cloth between two fingers, tries a clasp, lets go, gets up and looks for the road. Lan's hand stops over the watch and then shuts on it.
- **`wake`.** A plank bed with straw and a quilt instead of the door on trestles and its strap hinges. Eli wears the son's coat, and the sleeve really comes down over a lit dial.
- **Hands.** Sleeves are gathered on the mesh, once for each dress (`people/v25/tailor.gd`), so no forearm ends in a jagged edge and no cuff has a ragged tip. Eli's hands rest on the quilt and the cuff. Lan's palm is whole in the picture and on the cloth of the vest (`first_light` found it 6 cm short of the old point under it).
- **Let down.** Whoever is choked or knocked out near the player sinks and goes slack: head to one side, an arm loose. The recorded falls end stiff and are kept for people far away.
- **The crash of `act3` (signal 11, `tests/game_act3.gd:125`).** The test held on to Sand, the horse, by a variable. In the raid four robbers can kill a horse that stands at a cart; a dead one is cleared away once the player is 70 m off (`riding._stand_again`), and the next `sand.alive()` was a call on freed memory. Without a debugger Godot does not check that: a script error on the Mac, signal 11 on Linux. Whether she dies depends on single frames. The code before this branch does the same when the raid begins one frame later, so nothing in the fallen, the tumble or the riding caused it; this branch only shifted the frames. The game itself asks first everywhere it was looked for. The test now asks first too, keeps the horse alive as it keeps the player alive, and rides every pass from a clear start instead of straight on until a wall stops him.
- **Tests.** `tests/game_body.gd`, "Taken away in the middle of a fall": riders and men on foot, killed and knocked out, freed at eight stages of the fall with their horses before, between or after them; the player's own horse dead under him and cleared away; the world begun again while they fall. `tests/game_first_light.gd`: every close view has its shot, lasts over a second and has its thing in the picture.
- **Left.** The web of cloth under the raised arm of the master of the Inner Court is the model: in `dress_master` the hanging sleeve and the side of the trunk are one piece of cloth between 0.86 and 1.06 m. An edge there of 6 to 9 cm is pulled to 26 to 58 cm with the arm at 120 degrees, whatever the weights. It needs the sleeve cut free (`people/make/refit.gd` is the place).

## 2026-12-31 — The fallen, their weapons, and hands in the opening

On `t3/fix-the-fallen-guard-floating-sword`, from `38d3f37`. The owner reported a sword hanging in the air when the guard of the Inner Court goes down, that he could not be searched, that he lay awkwardly, and hands "messed up" in the opening.

- **The hanging sword (`people/person.gd`).** What hangs on a body was placed by `_place()`, and nobody called it while a body tumbled, nor after its last pose. The scabbard stayed where he had stood, 1.0 m from the hip on the level and 4.2 m over an edge, with the sheathed sword drawn in it although the sword had already fallen from his hand. It is placed every frame of the fall and once at the end, and lies along the leg (`_lay_sheath`). `_shed` remembers that the blade is out: one weapon, never two.
- **What is dropped** came to rest at the height of his feet. `_comes_to_lie` lays each kind of thing (table `LIES`) on the ground that is there: level, steps, by a wall, under an edge. `bereft()` takes it away when it is looted.
- **Search (`game/people/bodies.gd`, `game/player/reach.gd`).** Distance and reach were measured to the origin of the walker, which a recorded fall leaves up to 0.85 m from the trunk. They are now measured to the nearest point between head and feet, worked out once for whoever lies still, and the origin goes to the body. He kneels at the nearer side.
- **How they lie (`people/tumble.gd`, `game/people/walker.gd`).** Everybody uses the fitted radii, so no head or hand sinks. Recorded falls know only level ground: with steps, an edge or a wall in the way (`rough`) a let-down body tumbles instead. Step edges hold up trunk and limbs between the joints, arms stay off the face and out of the trunk, a cloak falls along the back, and nobody falls through the feet of whoever let go of him. Whoever is let down sinks the nearest way that has level ground (`way_down`) and goes slack at full length (`Tumble.slack`) instead of folding into a heap with the robe standing up. Hips and knees of anybody open again once he is down, thighs do not go far back past the hip, legs do not do the splits, and a robe's hem does not stand up with a shin. Nobody stays sitting propped on his own knees (`_topple`), and the skull as drawn is kept over the step under it. No work is done for people who lie still.
- **Hands in the opening (`game/sets/hands.gd`, new; `first_light.gd`).** Three causes: a uniform's tight sleeve hung from the arm like a silk one, which bared a stump of wrist; all of a hand's roll went into the wrist, which wrung the skin; and hands were set at points near a thing with every finger bent alike. The arm, wrist and each finger are now worked out from the thing held, for any length of arm and of shot. Auntie Zhou's sleeves are pushed up like Lan's, clear of the bowl. `Squad.hold` shares the roll with the forearm too (`last_call.gd` uses it).
- **Tests.** `tests/game_body.gd`, "The fallen": the master of the Inner Court, a guard, a captain and a crossbowman, on the level and on steps, killed, knocked out, finished and choked. Tools for looking: `tests/fallen_views.gd`, `tests/hand_views.gd` (both draw off screen).
- **Verified.** `body` 96 held, 0 did not (four kinds of guard, eight falls). Looked at in Metal: the master of the Inner Court in his court, finished, knocked out and choked, before and after; guards, captains, crossbowmen, a noble and a monk among level ground, steps, a wall and an edge; every shot of `storm`, `found` and `wake` with a hand in it at .12, .5 and .9 of its length. Not run here, for GitHub: `first_light`, `eli`, `fight`, `flow`, `social`, `watch`, `palace`, `ghost`, `street`, `brawls`.
- **Left.** The robe of the master of the Inner Court pulls into a web of cloth, on some falls a thin spike, under a raised right arm. It did before this change too: probably the side panel of the mesh is weighted to the arm. The stiff front panel of a captain's armour can lie a little off his legs on steps. `storm` 12 still shows orange stitching on the belt; its story text is changing elsewhere.

## 2026-12-31 — Story files kept in their own layout

`missions.json`, `confidences.json` and the border `gossip.json` had been written out again in another layout with the opening rewrite. They are back in the original one with the same content (compared as parsed data), so that the eleven changed texts can be read and merged.

## 2026-12-31 — New faces for Eli's squad

The owner chose who plays the squad: Owens p011, Pike p045, Captain Dolan p013, Vega lucia; Eli keeps `lead`. They are private Atum performers, installed on the Mac as ignored files by `sh tools/play_cast.sh --squad`; without them the game shows the faces it ships with. How it works is in `docs/ATUM_V32.md`, "The squad's faces".

- `people/v32/cast.gd`: one table, `SQUAD`, read by the truck and by the city. `own` reads a pack at once and keeps it. Old Shu, who had p013, is p024 now; p028 and p071 joined the crowd. All 99 still have one part each.
- `people/person.gd`, `game/sets/squad.gd`: the men are the performer himself, wherever they turn up. `game/main.gd` still asks for "p071" for Pike on the pier; `fit_market_actor` gives him his own face by his role. Vega wears hers over Veil's frame, with a braid.
- `tools/workshop/cast32/build.py`: `--squad` fits and installs only the four, `--from DIR` installs packs made before.
- Found while looking, and put right for every performer: expressions with zero normals turned the face to glass as the mouth opened; the eyes turned about a fixed point although heads hang at different heights, so irises went under the white.
- For the squad only: two stray lower teeth are left out, Owens's neck and hands match his face, Dolan sits 3.4 cm lower, Vega's hairline comes down to her own and her hair is closed above the ears.

Skipped: a new fit with those things right in the packs themselves. It needs the 1.4 GB studio again, and correcting them on reading costs about 36 ms for each face. Vega keeps Veil's height of 1.71 m; lucia is 1.55 m, and her clothes and seat are made for the former.

Verified on the Mac mini (M2, Metal, other work running beside it):

- `squad32` 259/0 and `cast32` 4 packs, 0 failures, with the squad installed. `squad32` also takes the files away and gives a list with no files behind it. Left for GitHub, where there are no private files: `first_light`, `eli`, `body`, `story`, `endings`, `practice`, `traveller`.
- `sh tools/play.sh` in a fresh clone: the shipped faces without the files, the new ones after `--squad --from`, and still there, byte for byte, after it updated itself. The four fitted packs are 16 MB. `--squad` with the download was run step by step, not as one command.
- Pictures looked at, close and in the shot, speaking and still: `storm` 3, 10, 13, 22, 28, `reunion` 1, `end_thunder_master_with` 2, `end_weather_home` 1 and 3. No fence timeouts in the set kept.
- Frame at 1080p, old and new in turn, two runs of each: `storm` 3 from 26.2 to 27.6 ms, `storm` 22 from 27.3 to 27.9 ms, 0.13 to 0.15M more primitives.
- Hands against where each shot wants them, all of `storm` and `end_weather_home`: Owens stays on the wheel, Pike differs from his stand-in by up to 3.1 mm, Dolan by up to 0.6 mm, Vega and Eli not at all.

Next: run the suites above on GitHub, then install in the owner's checkout.

## 2026-12-31 — Immediate Map to Missions taps

The Linux touch failure on 3960b9e exposed a practice-only guard added after
the earlier local result. The fixture explicitly opened Map while sparring.
The headerless practice path swallowed Next. Practice now allows the map and
journal pair when a scenario explicitly opens them, without exposing the rest
of a campaign from the practice manual. A campaign tap recomputes the header
hit boxes from the current page geometry so a tap after a resize never uses
the previous draw.

`tests/game_touch.gd` keeps the original practice case, then checks the
campaign tabs at 844×390 and 1280×720. It pushes pixel events through a
stretched SubViewport, switches size after opening Map, and presses Missions
and Back with no intervening frame. Five alternating cycles per size passed
in each of three independent runs (55 checks, 0 failures each). That is
15 immediate round trips per size. Hub passed 61 and fieldbook 486. Guide
initially failed on its fixed 40-point map offset. With street-scale zoom it
can fall inside the 4 m arrival radius after snapping. Its fixture now
projects a point 25 m east, checks that the map is exposed there, verifies
the precise saved coordinates and taps again to clear. Guide passed 67.

## 2026-12-31 — Street map, phone layout and frame time

After the first hub review, the map now fills the window below the tabs.
It opens around the player, folds the legend and search independently,
and prioritizes current work, useful contacts, services and named places.
The Field filter and explicit searches show the nearest of each repeated
object. Name placement tests actual ink bounds plus padding. The retained
street geometry moves by transform. The opaque map suspends rendering of
the world until the next page, preserving an already disabled viewport.

The You entry holds the player's reputation. The character sheet now pairs a larger
portrait with what is known, current business and directions. Missions show
checked steps, the objective's local map and reliable coin rewards. Details
and the lesson page scroll independently. Touch uses the header and lists
directly, with larger type, fewer rows and no duplicate navigation rail.
Ward headings have shade. Routine map notices yield to combat, and a phone
lesson and notice no longer compete for the middle.

The first Metal pass covered all 39 requested states. Play and combat were
recaptured at every size after minimap batching and visually rechecked. The review
caught a truncated Available button, and the result ranking needed to prefer
a known contact over a same-name shop. Both were corrected before the final
map and mission pictures. The capture harness checks visible label pairs
and phone hit areas. Reviewed all 43 JPEGs, 2,837,254 bytes total. The extra
views show the folded map, the legend, the Field filter and You. Checked
label bounds at nine zoom levels from 0.34 to 6.0. Earlier steps remain
below the current objective when the history grows long.

The Medium trial uses a 1920×1080 SubViewport, fixed 60 Hz simulation,
uncapped presentation, seed 821 and the engine's Pace.measure with 20 warmup
frames and 60 samples per view. Compare against the performance branch, using
the same camera yaw sweep in the market and the same pan/zoom path. Forward+
in the full city measured 25.46 → 20.96 ms mean HUD and 22.20 → 7.54 ms mean
map. Median HUD was 19.66 → 19.64 ms. The before run had a 262 ms outlier.
The Mac restarted while the full-city compatibility trial was running. After
texture conversion and shader instance-limit warnings, both compatibility
samples use the greybox to avoid repeating that memory pressure.

Compatibility HUD mean initially rose from 39.95 to 47.48 ms (including a
514 ms frame). A longer test still showed 36.06 → 39.52 ms. The minimap now
submits nearby building quads in one triangle array per neighbourhood.
It culls off-screen guards, and HUD type measurements share a cached text
scale. The final 240-frame compatibility run gave 35.96 ms in play and
10.37 ms on the map. Sampled draw calls in play dropped from 1,729 to 766.
With the same batching, final Forward+ means were 19.09 ms in play and 6.28 ms
on the moving map. See the [frame study](docs/GAME.md#frame-study) for median,
95th percentile, sample counts, runner commands and limitations.
This is the desktop OpenGL compatibility backend, without a browser or
physical mobile device. The map and guide still use the original save format.

## 2026-12-31 — Campaign pause hub, discovery-aware map, controls and HUD

Local branch `t3/menu-hud-and-map-overhaul-with` started at `8c99c47` and
merged `origin/fix/perf-merge` through `6ec4853`. The merge adds `hub` to
GitHub's boxes 3 suite list. No push, CI launch or PR from this worktree.

- One campaign hub remembers its tab and selection. Q/E, bumpers and touch
  switch tabs. Targets sits inside People, crafting and clothes inside
  Inventory. Shortcuts and the tutorial's old page ids are preserved. Papers
  returns from the original artifact reader. Title and practice remain separate.
- Map search uses only discovered sites, public services visible on the map,
  met people, identified targets present now and eligible mission marks.
  Map panning transforms recorded geometry. The controller and touch share
  a letter grid. Desktop uses a themed LineEdit. Waypoints use the existing
  Guide, with journey eligibility still decided by Travel.
- People renders one still per selection using the existing actors and seeds.
  Missions labels an untouched, unfollowed open step Available. Quick choices
  can reorder a shared wheel sector but cannot bypass ownership or training.
- The controls editor previews conflicts and can reclaim defaults per action or
  globally. Escape is always available. A round trip caught Godot serializing
  Resource.changed instead of the key dictionary. Settings now calls an explicit
  getter. Legacy files with that signal keep all other settings and use defaults
  for unavailable bindings. HUD and subtitle size are independent of save slots.
- The touch layout reserves the stick, action buttons and marker labels. Alert
  and objective detail recede in combat. Subtitles wrap over a dark background.
  Reviewing the phone frames led to a shorter System summary and inset witnesses.
- Verification during assembly, zero failed checks in each completed suite:
  hub 48, guide 65, fieldbook 486, touch 31 and craft 49. The coordinator
  moved the remaining checks to GitHub because the 8 GB host was under pressure.
  Street was stopped mid-run. Flow, saves, visits, places, practice, first_light,
  acts, regard, body, arms, fight and workshop are for GitHub. The street search
  fixture now records the lookout and market before searching for them.
- [All 39 JPEGs](docs/GAME.md#ui-captures) were checked in Metal at 1280×720,
  1920×1080 and 844×390, including play, alert combat, dialogue and a subtitled
  cutscene. A GPU fence timeout interrupted the last phone frame. A separate
  phone capture completed. Metal reported a particle shader RID at shutdown.
  Controller and touch input used Godot events. No physical device, WebGL2
  frame-time or comparative GPU measurements. [Copy list](docs/UI_COPY.md).

## 2026-12-31 — Grant clothes from completed prior missions in ways _past_one (held_letters, the_cells)

`tests/game_ways.gd`: Act II main mission `mei_debt` grants `"clothes watchman"` in `m.then` (and `mountain_kept` / `night_tea` grant `"clothes field"` / `"clothes servant"` in single-`use` `do`). Because `_past_one()` did not apply `clothes` from completed prior missions, Act III steps `held_letters/letters` and `the_cells/cell` started without `"watchman"` in `state.clothes`, triggering `frontier.missing_coat()` and redirecting both steps to Nara's spare-coat recovery lead (`"Undo Nara’s red cords"`). Updated `_past_one()` to apply `clothes` lines from prior missions' `then` and single-`use` `do`. Verified `tests/game_ways.gd -- world only=ledge,night_tea,weather,palace_ring,held_letters,the_cells`: 22 steps can be done where they are marked (0 wrong; 6 held, 0 did not; previously 14 fine, 8 wrong).

## 2026-12-31 — Raise ways deal/shoot loop bound for ten-blade palace_ring

`tests/game_ways.gd`: `game/story/scenes.json` `palace_ring` spawns 10 clan blades (`captain`, `second`, `one`..`eight`), the only stage with more than 8 actors. `_do()` looped `for i in 8:` on `"deal", "shoot"`, leaving 2 actors standing so `palace_ring.clear` never triggered. Raised the upper bound to `16` (loop still exits as soon as `all.is_empty() or _over(s, way)`).

## 2026-12-31 — Confirm the crossing dialog in ways _through (weather/choose)

`tests/game_ways.gd`: `"Go home through the storm"` and `"Stay in Stone Ford"` run `do crossing home` / `do crossing stay`, which call `game.missions.winter.decision()` and open the `"crossing"` confirmation page (`game/winter.gd:134-152`). `_through()` fell through to `game.open("")`, cancelling the choice instead of confirming it, so `went.home` / `stayed` were never set. Playing `weather` from step 0 for both routes in `PLACE=world` confirmed the real game opens `"crossing"` and sets `went.home` / `stayed` on `winter.confirm()`. Updated `_through()` to call `game.missions.winter.confirm()` when `game.page == "crossing"`.

## 2026-12-31 — Carry single-use facts, clothes, and wears across steps in ways (night_tea)

`tests/game_ways.gd`: `_wants()` only applied `done` facts/items/papers and `then` facts from earlier steps of the current mission. In `night_tea`, step `bundle`'s single `use` action runs `clothes servant` and `fact pot.linen` (required by `palace_guard`'s `when` in `game/winter.gd:19`), and step `dress` requires `done: ["wears servant"]` (required by `night_tea/pass` in `game/winter.gd:77`). Playing `night_tea` from step 0 in `PLACE=world` confirmed all four steps (`bundle`, `listen`, `dress`, `pass`) complete cleanly for a real player. Updated `_step()` to run `_before(r)` before `_wants(r, i)` and updated `_wants()` to apply `fact`/`clothes` from single-`use` `do` and `wears <outfit>` from earlier steps' `done`.

## 2026-12-31 — Filter conditional tell lines in ways _step (ledge/talk)

`tests/game_ways.gd`: `ledge/talk` has `on: ["if !lan.dead: tell ledge"]`, the only conditional `tell` in `missions.json`. `_step()` only filtered `not l.begins_with("tell")`, so `tell ledge` slipped through, opened `cinema.play("ledge")` (`page = "scene"`), and froze `_physics_process` / `_sort_near()` while `_step()` checked offers at `(494.7, 38.8, -44.7)`. Playing `ledge` from step 0 in `PLACE=world` confirmed the real game works: after the cutscene ends, `Speak to Tian Lan` is offered on `farm_ledge` and the mission completes. Updated the filter to exclude `: tell ` as well.

## 2026-12-31 — Reclaim distant zero-share crowd stragglers in crowd.gd

`game/people/crowd.gd`: `_even_out()` checked `elif short < -1:`, so whenever a distant field's target share dropped to `0` while `1` person remained (`short == -1`), that straggler was never dismissed. In Yunjing (`tests/game_capital.gd` `_lively`), arriving at the harbour populated 7 far-away fields (`rope_lane`, `reeds_square`, `reeds_0/2/3/5`, `ferry`) with 1 person each; moving to the cross street permanently leaked those 7 slots out of `MOST = 64` and starved `street_w2` from 22 down to 16–17. Also cleared `p.site` on occupants when `_open_sites()` closes a site or porter file so nearby excess crowds can actually leave. `_even_out()` now dismisses out-of-view distant stragglers (`away > 60 m`) whenever `short < 0` while keeping `short < -1` for nearby `p.leave()`. `MOST` stays 64 and `_lively`'s threshold stays 18. Verified in `PLACE=world`: all 7 quarters of `_lively` pass (`the cross street`: 30 of 64; seeds 1–4: 30, 29, 29, 30 of 64 with 0 leaked distant fields).

## 2026-12-31 — Update breakin _palace setup for Act V Emperor Zhao and night_tea

`tests/game_breakin.gd`: `_palace` (runs only in `PLACE=world`) still set `game.state.missions.act = 4` and omitted `night_tea` from `done`. Commit `ec5ef8e` gated Emperor Zhao's active schedule in `game/story/court.json` behind `when: ["act 5"]` (defaulting to `away: true` earlier, so `zhao.visible` was `false`), and commit `dda275f` gated `clan_letters` in `game/winter.gd` behind `when: ["mission night_tea"]`. In real play, entering the palace as a servant happens in Act V (`cold_tea` sets `act = 5`) and walking through the gate finishes `night_tea`, so a player meets both conditions. Updated `_palace` to set `act = 5`, `night_tea` done, and `court.settle()`. Verified `PLACE=world sh tests/check.sh breakin`: 43 held, 0 failed.

## 2026-12-31 — Do not charge horse theft for outlaw mounts or lone-outlaw witnesses

`game/riding/riding.gd`, `tests/game_riding.gd`: in `_caravan` (`pay_caravan` raid), when dismounted near a fallen robber's staged horse (`owner_of == "nobody"`, `staged == true`), pressing E mounted the robber's horse and triggered `theft()` + `robbed()`, where a lone robber (`g.alone == true` in `watch.guards`) accused the player to the city watch ("A guard saw you steal a horse.", 2 stars). Added `_owned_by_other(s)` so unowned/outlaw mounts (`owner_of == ""` or `"nobody"`) are not treated as stolen property across `mount_label`, `offers`, `take`, `leap`, `shot`, and `theft`, and skipped `g.alone` in `robbed()` so outlaws never report crimes to the watch. Added checks in `tests/game_riding.gd` `_steals` for both rules. Verified `PLACE=world sh tests/check.sh act3` (69 held, 0 failed) and `sh tests/check.sh riding` (184 held, 0 failed).

## 2026-12-31 — Open Meng's real cell door and story-unlocked doors

`game/doors.gd`, `game/player/reach.gd`, `tests/game_act3.gd`: `the_cells` step `cell` ("Open the cell") only set `meng.freed` and played `cue door`, leaving the real `prison_2` door in Last Well shut and locked at night so `reach.gd` offered "Pick the lock" and `can_reach` blocked speaking to Captain Meng. `doors.gd` now tracks story-opened doors (`STORY_OPEN` for `border/prison_2` on `meng.freed`), unlocks and swings the real door open on mission step / tick / save-load (`setup`, `unpack`, `tick`, `can_open`), and keeps it closed and non-pickable beforehand. Also fixed two matching story-door mismatches found in the audit: Yunjing's `hideout` (`tag == "shelter"`, Act IV Lu's store) no longer locks at night in `_keeps_hours`, and Lingzhou's `palace_gate` (Act V `night_tea`) lets a servant with `zhao.ill` open it at night. Added checks in `tests/game_act3.gd` `_cell` verifying the real door opens, "Pick the lock" is gone, and the door stays open after a mid-mission save/reload (`_cell` in `PLACE=world`: 14 held, 0 failed).

## 2026-12-31 — Checks show why a long suite failed

`tests/check.sh` printed only the first 200 lines of a suite, so `ways` failed in the real town without a word about where. After those lines it now also prints the late failures and the count of a suite that did not pass. `.github/workflows/checks.yml` plays `ways` in a part of its own, `city 5`, beside the others instead of after them.

Known on `main` (8c99c47) too, and not from the performance work: `act3`, `breakin` (Emperor Zhao), `capital` (cross street, 17 people of 18) and `ways`, all in the real town. Still to be fixed.

## 2026-12-31 — Launcher re-prepares artwork after an update

`tools/play.sh`: the check for a needed import looked at the dates of scripts and import notes four folders deep, so a changed picture or model, or anything deeper, could be played stale. The stamp in `.godot/import.stamp` now names the commit and the edits by hand; any difference prepares the artwork again.

`props/props.gd`, `nature/trees.gd`: now that shared materials survive a journey between places, the world that was left could still be told about new ones, which threw errors in the border town. Worlds that are gone are skipped.

`.github/workflows/checks.yml`: two more parts play the suites that no check ran before, `first_light` among them.

Verified on the Mac mini: first run prepares (23 s), second skips (7 s). All 73 pictures of `storm`, `found`, `wake` and `end_thunder_road` were drawn before and after the performance work below and compared: no loss seen. One picture of `end_thunder_road` came out with black shadows while the Mac was out of memory; drawn again it matched.

## 2026-12-31 — Stage 4 Perf Worker 1: Desktop Metal, Cutscenes, Shaders, World Load & PSO Compilation

Optimized the Desktop Metal photoreal cutscene pipeline, Track B lens dissolve & night face fill, world load/travel/rebuild caching, and Metal PSO (`MTLCompilerService`) startup compilation on `perf/stage4-desktop-cutscenes` from `8c99c47` with **zero visual quality loss** (verified across 7 BEFORE vs AFTER Metal frames).

- **Cutscene shaders (`game/sets/glass.gdshader`, `gear.gdshader`, `wall.gdshaderinc`, `desert.gdshader`):**
  - `glass.gdshader`: gated `shear`/rift math on `shear > 0.0001`; replaced per-tap `mat4 * vec4` depth reconstruction with exact `INV_PROJECTION_MATRIX[2..3].zw` linear multiply; replaced per-tap `cos`/`sin` with a golden-angle `mat2` rotation; skipped full-res `plate` fetches when `covers <= 0.0001`; early-out sharp pixels after 4 quadrant taps (`i == 3`); gated `fringe` (2 fetches) and `bite` (4 fetches) on `sharp > 0.001`; fused contrast + gamma `pow()` into one `pow()`.
  - `gear.gdshader`: eliminated per-vertex `inverse(MODEL_MATRIX)` for `up_`; skipped triplanar texture reads on axes with `w < 0.005` and skipped `surface_albedo`/`mean` when `grain <= 0.0`; gated box-bevel tangent frame math on `edge > 0.001` while keeping derivatives derivative-safe.
  - `wall.gdshaderinc`: replaced 3× `bulk()` finite-difference Voronoi loops (81 cells/px) with single-pass analytical Voronoi gradient `ball_g()` (27 cells/px) and early-out above crest.
  - `desert.gdshader`: gated asphalt texture/crack/lane/oil/paint/snakes math on `asphalt > 0.001` and `drift > 0.001`, and wind-ripple trig on `open * near > 0.001 && asphalt < 0.999`.
- **Cutscene sets & film (`game/sets/storm.gd`, `convoy.gd`, `shelter.gd`, `props.gd`, `film.gd`, `first_light.gd`):**
  - `convoy.gd`: switched `road.environment.sky.process_mode` from `Sky.PROCESS_MODE_REALTIME` (which triggered Godot's warning and forced a 256×256×6 radiance cubemap rebuild every frame) to `Sky.PROCESS_MODE_INCREMENTAL`; cached `_emissive` materials; set `GI_MODE_DISABLED` on banners.
  - `storm.gd`: spatially chunked `_strew()` into left/right × 60 m Z-band MultiMeshes with distance ranges so desert litter no longer wraps the Humvee cabin spotlights or draws behind the camera; disabled shadows on distant (>36 m off-road) stones/thorns and set `detail = 0.2` / `GI_MODE_DISABLED`; hid `_field` inside opaque storm fog (`storm >= 0.88`); eliminated redundant environment mutations overwritten by `convoy.step()`; inlined & cached `_sounds()` WAV synthesis and `_lump()` texture.
  - `shelter.gd`: split `found`'s 69 high-poly near millet stalks into visible-only (`7,764` tris) + shadows-only matching silhouette (`664` tris), split outer background stalks out of shadow maps, and disabled shadows on flat 1–3 cm ground clods/straws; in `wake`, moved the 760 microscopic porridge grains + onion rings inside the opaque bowl to a non-shadow-casting child mesh and cached `_quilt()` weave textures.
  - `props.gd`, `film.gd`, `first_light.gd`: cached unit primitive arrays (`box`/`sphere`/`cylinder`) and shared `gear.gdshader` / plain materials in `Props`; dirty-checked `Environment` reprojection and shader uniforms in `film.gd` & `first_light.gd`; cached `_soft()` radial particle texture.
- **Track B lens dissolve & night face fill (`props/part.gdshaderinc`, `game/player/view.gd`, `world/dressing.gd`):**
  - `part.gdshaderinc`: squared-distance fast exit when `veil_part.w <= 1.0 && d2 >= 1.1025`, moving `to`/`t` line-distance math inside `if (veil_part.w > 1.0)`.
  - `view.gd`: dirty-checked `veil_part` global uniform writes (skipping `limb("Pelvis")` when off); fast-pathed `_night_fill()` by day and throttled the 3.4 m partner scan at night to 10 Hz / 0.25 m movement while dirty-checking light energy/visibility.
  - `dressing.gd` + `props/props.gd`: routed street lantern cords through shared `Props.surface_material()` (`props/made.gdshader`) with pre-encoded vertex colour instead of compiling a separate `props/cord.gdshader`.
- **World load/travel/rebuild, VRAM & Metal PSO startup (`game/main.gd`, `world/world.gd`, `world/city.gd`, `world/country.gd`, `world/rocks.gd`, `world/lamps.gd`, `nature/trees.gd`, `project.godot`, `tools/play.sh`):**
  - Added `world.switching` handoff in `game/main.gd` `raise_world()` so city travel/rebuild retains shared `Kit`/`Props`/`Materials`/`City._forms` caches and prunes only unused assets (`Kit.keep`, `Props.keep`, `Country.keep`, `Rocks.clear_cache` when destination has no stones), while full teardown (`switching == false`) still clears every cache (teardown VRAM unchanged at ~643 MiB).
  - Reused precomputed `_kinds[kind].hull` in `world/rocks.gd`; cached parsed `plain.bin` forms and avoided repeated `Kit.piece()` lookups in `world/city.gd`; dirty-checked lamp light energy/visibility writes in `world/lamps.gd`.
  - **Metal PSO / `MTLCompilerService` & `tools/play.sh`:** set `shader_compiler/shader_cache/strip_debug=true`, `pipeline_cache/save_chunk_size_mb=10.0`, and aligned `project.godot` defaults (`screen_space_aa=2`, `positional_shadow/soft_shadow_filter_quality=1`, `environment/ssao/quality=0`) with Medium/High Mac settings so frame-1 `settings.apply()` no longer stalls compiling new PSOs (14.95 s → 0.50 s); defaulted `nature/trees.gd` `_samples := 1` (eliminating 3 unused alpha-to-coverage tree shaders × 2 groups = 6 compiles on Low/Medium/High launch); gated `tools/play.sh`'s unconditional `--import` behind a `.godot/import.stamp` timestamp check.

### Apple M2 Metal 4.0 Forward+ (Before `8c99c47` → After, Medium quality)

| Metric / Scene | Before | After | Delta |
| --- | ---: | ---: | ---: |
| Cold-cache launch (`trace_pso.gd` init / apply / campaign) | 61.0 s / +14.95 s / 83.1 s | 40.3 s / +0.50 s / 43.9 s | **-47% total** (apply **30× faster**, misses 120 → 112) |
| `storm` s00 (1080p / 720p / prims) | 38.94 ms / 24.46 ms / 15.16M | **17.84 ms / 7.94 ms / 5.81M** | **-54% 1080p, -68% 720p, -62% prims** |
| `storm` s08 cabin (1080p / 720p / prims) | 25.82 ms / 18.76 ms / 13.89M | **12.11 ms / 6.52 ms / 4.82M** | **-53% 1080p, -65% 720p, -65% prims** |
| `storm` s29 vanish (1080p / 720p / prims) | 30.55 ms / 20.48 ms / 13.87M | **11.69 ms / 6.19 ms / 3.04M** | **-62% 1080p, -70% 720p, -78% prims** |
| `found` s01 millet (1080p / setup / prims) | 29.66 ms / 1851 ms / 7.02M | **22.54 ms / 420 ms / 3.87M** | **-24% 1080p, 4.4× setup, -45% prims** |
| `wake` s01 hearth (1080p / p95 / setup / prims) | 16.92 ms / 27.25 ms / 12.90 s / 3.20M | **15.86 ms / 17.67 ms / 2.13 s / 2.93M** | **-6% mean, -35% p95, 6.0× setup** |
| `end_thunder_road` s01 (1080p / render CPU / setup) | 19.68 ms / 3.79 ms / 164 ms | **19.75 ms / 2.39 ms / 105 ms** | **-37% CPU, -36% setup** |
| Real Lingzhou Day 720p (wall / CPU) | 15.92 ms / 4.34 ms | **11.25 ms / 1.76 ms** | **-29% wall, -59% CPU** |
| Real Lingzhou Night 20:30 720p (wall / CPU) | 20.85 ms / 9.14 ms | **13.18 ms / 2.00 ms** | **-37% wall, -78% CPU** |
| Travel Lingzhou → Yunjing (total / world build) | 44.64 s / 38.77 s | **7.97 s / 6.77 s** | **5.6× faster travel / 5.7× build** |
| Rebuild Lingzhou (Metal) | 10.35 s | **6.40 s** (10.29 s under contention) | **-38% uncontended** |
| Live / Teardown VRAM | 1536.9 / 642.9 MiB | **1537.7 / 643.6 MiB** | Clean teardown parity |

Visual parity (7 BEFORE vs AFTER Metal frames inspected): `lingzhou_day` RMS 0.16/255, `storm` 1.57/255, `wake` 2.07/255, `lingzhou_night` 4.68/255, `end_thunder_road` 5.21/255 — zero quality loss.
Tests: `sh -n tools/play.sh` OK; `first_light` 443/0, `endings` 9/0 (203 scenes), `budget` 3/0, `watch` 99/0, `street` 127/0, `fight` pass/0, `social` 71/0, `eli` 33/0, `body` 38/0; real-city `PLACE=world` `budget` Lingzhou 3/0 (calm 5.58 / search 2.43 / hunt 2.54 ms) and Yunjing 3/0 (calm 6.10 / search 3.44 / hunt 4.38 ms).

## 2026-12-31 — 3-Auditor Full-Game Audit: Systems, Narrative & Test Fixes (Track A)

Implemented the adjudicated Track A systems, narrative, continuity, and JSON visual fixes on `fix/audit-systems-story` from `050fb06` with zero overlap against parallel Track B visual/animation files.

- **P0 systems & test suites (5 previously failing suites restored to 100% green):**
  - `game/healing.gd`: suspended exhaustion drain and forced street-sleep during `yard.live()`, active lessons, combat/brawls, riding, grabs, and scripted actions; deferred collapse until grounded and calm; prevented street sleep from clearing witnessed pursuit (`campaign` `stage_lessons/spin`).
  - `game/riding/places.json`, `game/main.gd`, `tests/game_act4.gd`: relocated Yunjing courier tether seed 63 (`inn`) clear of Bai Ruo's inn entrance/ship-stop approach; guarded `choices()` against missing conversation nodes; guarded `game_act4.gd` callable invocations (`act4` 134/0).
  - `tests/game_campaign.gd`, `game/main.gd`: gated `mark` check on `v is Dictionary`, added `"dark"`/`"blackout"` condition validation, separated dialogue-reachability failures; excluded indoor ceiling lamps from outdoor `blackout` checks so shooting `salt_store_111`'s yard lantern completes `lights_out` (`campaign` 335/0).
  - `game/story/folk.json`, `game/story/talks.json`, `tests/game_hours.gd`: added Wu Qing's 08:00 departure entries while preserving range training, gated `butts`/`wide`/`fine` on `hour 5-8` and `wu_returns`/`face` on `!qing.with`/`!qing.against`, searched `rows("wait")` for mission wait (`hours` 1/0).
  - `game/watch/guard.gd`: tracked stranger scrutiny separately from ordinary movement suspicion so high notoriety reaches `1.0` `CHALLENGE`; replaced the `1.3..1.6 s` `_wonder()`/`_shies()` upper window with one-shot flags reset on entering `CURIOUS`; kept `escort` duty parked when its noble is merely `away` (`ghost` 107/0).
  - `places/capital/plan.py`, `places/capital/plan.json`, `places/capital/navigation.res`, `tests/game_capital.gd`: shifted the Reeds temple incense burner laterally clear of the entrance, raised the `south_wall` perch to `CS + 1.9` (`229.9`) for harbour sightlines, rebaked `navigation.res` via `tools/navigate.gd`, and completed `back_way` in the rope-climb fixture (`capital` 140/0).
- **P1/P2 systems:** serialized and clearance-checked hidden exit `_hide_from` (`game/player/player.gd`); revalidated sightline, elevation, closed doors, and swept capsule clearance before chain takedowns (`game/player/reach.gd`); preserved IDs and placed extra transferred horses cleanly on multi-horse travel (`places/travel.gd`, `game/riding/riding.gd`); added barracks path-end validation and stranded-reserve reclamation (`game/watch/watch.gd`); extracted side-effect-free `cinema.abort()` for reload cleanup plus overhead clearance guard and `end_taken_back` shot 0 lowering (`game/cinema.gd`, `game/main.gd`, `game/story/endings.json`); freed capture bus/world and switched watchdog to monotonic wall time (`tests/sound_town.gd`); switched `tests/game_fight.gd` closed-errand check to `passage/pier`.
- **Narrative, continuity & 6 JSON visual tweaks:** fixed `short_iron` pistol fact/help/fieldbook, `tian.nodes.work` seed-gift split, `novice.nodes.after` post-rescue dialogue, `hua_pin/pin` hours, `after_shot`/`after_shot_dead` gating, `lessons.json` mission keys, Act V spoilers in Act II (`winter.gd`, `gossip.json`, `court.json`), `!pike.with` Act V variants plus `end_act_4_alone_sail`, Yunjing relocation of legacy Pike gossip, Act II free-travel paper/dialogue gates, door/handcart alignment, `end_open_hand` dedupe, Act IV gating of Hong/Hu paid drills, Wave 2B `arrest_order` formatting (`game/yunjing.gd`), `episodes.json` sync (85 mainline + `six_chests`), P2 copy fixes, and the 6 JSON visual adjustments (`end_pay_caravan`, `court_opens`, `wake`, `end_nine_letters_persuaded`, `end_chair`/`court_falls` hours, and cutscene moods).

Verification: all 48 JSON files valid; `python3 tools/check_episodes.py` OK. Previously failing suites: `act4` 134/0, `campaign` 335/0, `capital` 140/0, `hours` 1/0, `ghost` 107/0. Regression batches: `story` 43/0, `acts` 120/0, `endings` 9/0, `first_light` 443/0, `act3` 65/0, `border` 105/0, `palace` 129/0, `ford` 26/0, `river` 64/0, `watch` 99/0, `street` 127/0, `brawls` 39/0, `fight` 267/0, `riding` pass/0, `places` 67/0, `saves` 30/0, `social` 56/0, `guide` 65/0, and real-time `sound_town` 39/0. Zero script errors across all 24 verified suites.

## 2026-12-31 — Audit fixes: visuals, combat effects and UI

Branch `fix/audit-visuals-combat-ui` from `050fb06`. Story JSON, `game/main.gd`, `cinema.gd`, `healing.gd`, `player.gd`, `reach.gd`, `game/watch/*`, riding and travel were left alone; another branch owns them.

- **Haze and hills (`game/sets/film.gd`):** the haze box ends some way out, so on wide shots the hills inside it were pale and those beyond it were not. Haze now thins by how far the shot looks and how high it stands. A shot may set `haze` from 0 to 1 itself. The `hearth` print is less yellow and less hard.
- **Sets:** `found` has Lan's sleeves gathered at mid-forearm; `storm` seats Vega where her helmet is in frame; `wake` has a face light and porridge that no longer burns out; the field radio is in real materials with dim LEDs, and makes its noise player only when there is a screen (it leaked in headless runs).
- **Finisher trails (`streak.gd`, `fight.gd`):** the white fan is now a ribbon of the outer quarter of the blade, brightest just inside the edge, fading inward and toward the tail.
- **Lens (`view.gd`, new `props/part.gdshaderinc`, `props/cord.gdshader`, global `veil_part`):** lanterns, cords, flags, awning posts and other street dressing between the lens and Eli dissolve. Off whenever another camera is current.
- **Wall push (`knockback.gd`, `grab.gd`):** a push by a merlon looks 1.4 m each way for a gap a body fits, steers to it and carries him over in a short arc before he goes limp.
- **People:** short hair under the townsman's headcloth; `dress_master` for the palace master; the thighs of the riding coat follow its panels. The meshes come from the new `people/make/refit.gd`.
- **Faces after dark (`view.gd`, `person.gd`):** one soft unshadowed light by the lens, on the actor layer only, for the player and those within 3.4 m, a little stronger in talk. Not by day, in films, in a scope or in a fight.
- **Map (`ui/book.gd`):** a name takes the first free place round its sign, important ones first; otherwise the sign stands alone. A ward laid out in several boxes is named once, and narrow wards wait for a closer zoom. The legend shows all fourteen signs as they are drawn.
- **Papers (`ui/artifact.gd`):** a column of sums has its heading over the numbers; ticks have their own margin; the signing line is as long as the name; the ridge map is larger with readable names.
- **Notices (`ui/hud.gd`):** a notice stands beside the lesson card, or under it, never on it.

Looked at in Metal before and after, for every item above.

Tests: `first_light` 443, `fight` 179 checks, `social` 71 (15 new, for the merlons), `eli` 33, `traveller` 86, `body` 38, `guide` 65, `endings` 9, `palace` 129, `flow` 184 checks, `watch` 99, `practice` 17, `street` 127, `brawls` 39, `fieldbook` 486, `touch` 31 and `tests/people.gd`: none failed, and no `AudioStreamPlayer` was reported leaked. Along the real east and west walls of Lingzhou 134 of 136 places find an edge, and 33 of 34 pushes went over; the other, at a bastion (x -157.5, z 44.8), knocked the guard down where he stood.

Known: a brown patch behind Eli's ear is in the picture of the face and was left. The frame cost of the face light and of the dissolve was not measured.

## 2026-12-31 — Film direction and photoreal cutscenes (Stage 2B)

Rebuilt the look of the opening (`storm`, `found`, `wake`) and directed the finales of all five Acts on `feat/cutscene-direction-photoreal` from `b784d2f`. No spoken line, title card, voice take or voiced shot length was changed; the script that wrote the JSON compared every `says`, `text`, `voice` and `title` with `b784d2f` before saving.

- **One lens and one print (`game/sets/glass.gdshader`, new `game/sets/film.gd`):** depth-aware bokeh, halation, edge fringe, vignette, split toning and grain. A scene asks for it with `mood` in its JSON row: a name from `MOODS`, or `{of: name}` with what differs. A mood also gives the cast a daytime key and rim (the actor light layer of `people/v25/light.gd`, used as it is), volumetric haze, and dust, mist, snow or motes. `film.gd` borrows the daylight environment and puts every value back when the scene ends. Low and the web renderer get the lens without haze.
- **Props with real materials (`gear.gdshader`, `props.gd`):** set `of` before adding pieces and they are drawn in moulded polymer, webbing, camouflage, chipped paint, steel, glaze, straw and so on, from the town's own scans. Props that never set `of` look as before.
- **`storm` (`storm.gd`, `convoy.gd`, `squad.gd`, `desert`/`strata`/`road_sky`/`wall`/`fort`/`pane` shaders):** scanned earth and asphalt, a billowing wall of dust, a PBR Humvee with dusty scratched glass and full trucks behind, shadowed window light, high-cut helmets with goggles and headsets, cloth-covered vests, volumetric dust from gold to copper to electric blue.
- **`found` and `wake` (`shelter.gd`, `steam.gdshader`):** jointed millet with leaves, seed heads and dew; clods and straw under Eli; low sun behind the stalks. Indoors a flickering hearth with shadows against a cooler window shaft, a lathed glazed bowl, folding steam. Tian's head is no longer cropped in `door`.
- **Sound (`first_light.gd`):** the bed ducks 4.5 dB under speech and recovers; effects are panned to their place in the scene; effects cut by a new shot die away; the bed fades in. The `.ogg` files are untouched. The mix has been run but not listened to.
- **Finales (`endings.json`, `cutscenes.json`, border and capital `cutscenes.json`):** 47 scenes. Close shots now move slowly toward whoever speaks; openings descend and endings rise. Hours moved to where the winter sun clears the ridges. `storm_back` has the storm wall over the western hills; `end_act_4_pike` is played against the sunset on the water; the guards of `end_chair_drum` and `court_falls` no longer hide their captain; `end_steward_beaten` shows Cao kneeling.
- **`tests/scene_views.gd`** draws ten frames before it keeps one, and also draws the `insert` cameras.

Decisions and known limits: the hour of `five_seconds` moved from 7.42 to 8.3 and `end_act_4_pike` from 18.0 to 16.0, both for light. Faces, hair and skin belong to `people/*` and were not touched. Cost at 1920x1080 on an M2 Air at Medium (0.85 render scale), with other work running on the machine: `storm` 25 ms a frame, `found` 25, `wake` 21, `end_thunder_road` 31; 13 to 18 ms of that remains with lens, haze, SSAO and shadows off.

Tests: `check_episodes.py` OK; `first_light` 443, `endings` 9, `story` 43, `acts` 120, `border` 105, `palace` 129, `ford` 26, `river` 64, `saves` 30, `act3` 65, `guide` 65, `traveller` 86, `revision` 158 and `regard` 186, all held. `act4` 121 held, 11 did not: the same inn/weigh/lu/store failures the entry below this one records. `campaign` did not pass: a script error at `tests/game_campaign.gd:232` and a complaint about `salt_store_111` in `missions.json`, neither file changed here; it was not run on `b784d2f` to compare. Every sheet was looked at, before and after.

## 2026-12-31 — Faces, hair, dress and builds for the women of the story and the street

The player found "like 2 faces for all young women" and asked for more variety of
face and body, the love interests first. Branch `feat/character-variety-and-cast`
from `6230128`. Everything below is in the default build; nothing is downloaded.

- **Where the people come from.** atum-world's own people are the same Rocketbox
  avatars (MIT) as ours, kept only as distant-grade meshes, so instead of copying
  those the recipe in `people/make` was fed 11 more avatars (`sources.json`). 27 new
  heads: `f9`–`f29`, `m13`–`m18`. An avatar whose one eye is pictured mirrored
  (Female_Adult_10) is now fitted by place, not by picture.
- **The women of the story** (`STORY`, `COLOURS` in `people/stock.gd`): Lan, Su,
  Qing, Vega, Mei, Hua, Yun, Fen, Zhen, Ning, Roshan, Nara, Wen, Yan and Feng each
  have a face, height, build, neck, hair, make-up, dress and colours of their own,
  and their faces are kept out of the street.
- **Bodies.** Four blended shapes of every garment (`people/make/figures.gd`) and
  a width of shoulder make twelve builds (`FIGURES`), given out to the crowd too.
  Crowd heads vary by four shapes of their own.
- **Dress and hair.** Five women's dresses (skirt tied under the bust, open coat,
  long robe, long vest, riding coat) and nine hairstyles (`people/make/tresses.py`)
  with pins, ribbons and flowers; twelve sets of colours for the street.
- **Skin was made linear twice.** `dye_skin` went to the engine as a `Color`, which
  linearises it again, so every bare hand and every far face in the game was dark
  and red. It now goes as four numbers. Far faces also keep the tone of the cheek
  round each point, and dark eyes.
- **Fitted performers** (`people/v32/cast.gd`): up to two of the six may be people
  walking by within 10 m and in view, after talkers and fighters, never on Web.
  `PRINCIPALS` is unchanged: neither packs nor previews are on this Mac, and
  choosing faces unseen would be guessing.

Looked at in Metal renders and corrected until clean: busts and whole figures of the
women above, ten townswomen, eight townsmen, walking, running, sitting, talking,
a guard and a thrust, backs of the hair, and level 1.

Known: with the head turned far aside long loose hair still bends at the nape;
the last fold of the riding coat's sleeve shows beyond the fist in a thrust;
`art/people` grew from 35 to 83 MB. Next: run `sh tools/play_cast.sh --prepare` on
a Mac with the private snapshot, look at the performers, then curate `PRINCIPALS`.

Verification: `tests/people.gd` ok; `eli` 33, `traveller` 86, `body` 38, `fight` (179
checks), `social` 56, `regard` 186, `story` 43 and `budget` 3 held, none failed, no
leaks or script errors printed. Against `6230128` in turns on a busy Mac: the street of
70 (`people_cost.gd`) draws in 5.5–5.9 ms against 5.6–6.1; `budget` means of the two
calmer pairs 1.7–2.1 ms against 1.5–2.1 (limit 12). `cast32` was not run: it needs the
99 private packs, so walkers-by in fitted performers are untested in the engine.

## 2026-12-31 — Act I–V Finale Cutscenes & Director's Brief (Stage 2A)

Wrote and wired substantial, prestige-TV-grade Act-Finale / Act-Bridge cutscenes across all five acts plus the Stage 2B Director's Brief for Opus 5.6 on `feat/act-finale-scripts` from `04c5c58`.

- **Act I Finale (`game/story/endings.json`):** Elevated `end_ford_alive`, `end_ford_dead`, all 6 `end_thunder_*` variants, and expanded `end_thunder_road` into a full 7-shot dawn farewell at the Stone Ford gate with Eli, Old Tian, Lan, and Auntie Zhou — connecting Kou's rout, Shen's broken seal, Zhou's three red stitches, Eli's refusal-to-threshold turn (honoring Danny Owens and hunting Vega, Pike, and Dolan's signal), and launching **Act II · Lingzhou**.
- **Act II Finale (`game/story/endings.json`):** Elevated `end_only_door_beds` (and solo `end_only_door_receipt`) + palace escalation `end_act_2` / `end_act_2_shot` + `end_act_2_road*` into a 2-part finale: Eli and Vega connect Shen's double books, Jin's lime-cut salt, the forged General Wu receipt, and the burned boy's sketch of Pike's fuse rig near the western desert pass; Part 2 cuts to the palace clerk dispatching unsigned orders to Inspector Pei to starve General Wu into marching on Lingzhou and move the foreign craftsman, launching **Act III · Last Well**.
- **Act III Finale (`places/border/story/cutscenes.json`, `game/story/episodes.json`):** Elevated all 4 `end_nine_letters_*` camp reckonings (`persuaded`, `beaten`, `arrested`, `dead`), upgraded `end_act_3` / `end_act_3_broken`, and added solo fallback `end_act_3_alone` — resolving Wu's nine hidden letters and Pei's forged seal while driving forward Pei's transport warrant shipping Pike to Yunjing, the spent 5.56 brass casings, and desert caravan logs showing the copper-yellow storm cycles seasonally east-to-west, launching **Act IV · Yunjing**.
- **Act IV Finale (`places/capital/story/cutscenes.json`, `game/story/episodes.json`):** Elevated all 4 `end_steward_*` outcomes, `end_act_4` / `end_act_4_wen` / `end_act_4_alone`, and `end_act_4_gate` (unmasking Emperor Zhao's crimson hooked approval stroke and the empty-palace twist pointing back to Lingzhou's Winter Court), and added `end_act_4_pike` (`when: ["pike.with", "!pike.dead"]` at `harbour`) paying off Pike & Eli's reunion and the copper storm cycling back toward Cloud Mountain, launching **Act V · The Winter Court**.
- **Act V Finale & Endings (`game/story/cutscenes.json`, `game/story/endings.json`, `game/story/tales.json`, `game/story/episodes.json`):** Strengthened `court_opens`, `court_falls`, `boat`, `cao_walks`, `storm_back`, `end_chair_open`, `end_chair_drum`, `end_chair`, `end_chair_grain`, `end_cargo_taken`, `end_cargo_dead`, `end_cargo_gone`, and the `home` / `stay` / `stay_after` epilogue pages while keeping all 68 voiced `.ogg` takes (`storm`, `found`, `wake`, `last_carrier`, `five_seconds`, `end_weather_home`, `end_weather_stay`) 100% locked and untouched.
- **Director's Brief & Episode Validation (`docs/DIRECTOR_BRIEF_CUTSCENES.md`, `tools/check_episodes.py`):** Wrote the Stage 2B visual direction brief for Opus 5.6 covering all 39 Act-Finale scenes plus a 54-shot opening cutscene (`storm`, `found`, `wake`) audio/SFX/video-slot audit, and updated `tools/check_episodes.py` to also validate regional cutscenes in `places/{border,capital}/story/cutscenes.json`.

Verification: all 6 modified JSON files pass `python3 -m json.tool`; `python3 tools/check_episodes.py` passes (6/6 episodes). Headless suites: `story` (43/43), `acts` (120/120), `endings` (9/9, all 202 playable scenes across lingzhou/border/capital), `border` (105/105), `east` (107/107), `frontier` (pass, 0 failures), `ford` (26/26), `river` (64/64), `palace` (129/129, all 17 Act V radio takes), `guide` (65/65), `saves` (30/30), `act3` (65/65), `first_light` (443/443, all 43 opening takes). Pre-existing failures unrelated to story scripts: `capital` (133/140, greybox temple/wall-rope navmesh) and `act4` (121/132 — `_ends` 12/12 and `_seen` 39/39 Yunjing cutscenes passed; 11 failures in `_stranger` caused by `04c5c58`'s tethered horse outside Bai Ruo's inn).

## 2026-12-30 — Yunjing horses, street tethers, passing riders, in-city stables, and cross-city recall

Populated Yunjing with street horses, in-city stables, passing mounted traffic, immediate map discovery of main city stables, and cross-city horse recall on `feat/yunjing-horses` from `6230128`.

- **Yunjing street tethers & carriages (`game/riding/places.json`):** Added 7 tethered mounts/carriages across Yunjing's landmarks — courier horse outside the Inn on Grand Avenue (`inn`), pony at the Drum Tower (`drum_tower`), merchant's mule + farm cart at West Market (`west_market`), patron's mule + covered carriage outside Moon Garden Theatre (`opera_gate`), courier horse outside South Gate (`south_gate`), garrison warhorse outside Guard Barracks (`barracks_gate`), and post rider's courier horse outside East Gate (`east_gate`).
- **In-city Yunjing stables & immediate map discovery (`game/riding/places.json`, `game/riding/riding.gd`):** Added two in-city stables — `stable_avenue` ("Grand Avenue stable" inside South Gate West, selling `pony`/`courier`/`war`/`mule` with `courier`, `war`, and `pony` standing at the rail) and `stable_north` ("North Avenue stable" on the wide avenue outside Guard Barracks, selling all four kinds with `war` and `courier` at the rail) — bringing Yunjing to 4 stables total. Fixed `stable_west`'s pre-existing offset so it sits on flat ground (`y = 0`) clear of `reed_shade_014`. Added `"known": true` support (`_mark_known_stables()`) marking `stable_harbour`, `stable_avenue`, and Border's `stable_town` immediately found on the map/minimap while keeping Lingzhou's discovery progression untouched.
- **Passing riders on Yunjing's avenues & roads (`game/riding/places.json`, `game/riding/road.gd`, `game/riding/riding.gd`):** Extended `road.gd` to support multi-route traffic (`ways`) and polyline street routes (`{"line": [...]}`), validating walkable spawn points and end-to-end navigability. Configured 4 Yunjing riding routes: Grand Avenue (`[0, 214] <-> [0, -104]`), Cross Street (`[-222, 8] <-> [222, 8]`), Harbour Quay Road (`[-220, 288] <-> [220, 288]`), and `ring_east`, keeping inner avenues inside city gates so evening traffic never snags on closed gates.
- **Cross-city horse recall (`game/riding/riding.gd`, `game/riding/stalls.gd`):** Added `away_horses()` and `recall_from()` so any stable offers `"Send for <horse.title> (from <city>)"` for owned horses left in `game.state.elsewhere`, moving the horse (with trust, gear, and favourite status intact) cleanly to the local stable rail and removing it from `elsewhere` so zero duplicates occur. Guarded Lingzhou's Cloud recovery check with `_elsewhere_has_cloud()` so returning to Lingzhou while Cloud is in Yunjing never spawns a duplicate.

Verification: added `_recall` and `_yunjing` regression checks in `tests/game_riding.gd`. Passed: `riding` (pass, greybox), `places` (67/67), `street` (127/127), `saves` (30/30), real-city `game_riding.gd -- world _recall _yunjing` (18/18), and real-city Yunjing `game_budget.gd -- world place=capital` (3/3: calm mean 5.70 ms, searching mean 5.55 ms, hunting mean 1.54 ms / 95th 2.72 ms).

## 2026-12-30 — Yunjing street patrols, nearby reserve spawning, and wanted reinforcement waves

Fixed Yunjing guard scarcity and non-responsive 5-star manhunts on `feat/yunjing-wanted-response` from `e082af1`.

- **Nearby off-screen reserve spawning (`game/watch/watch.gd`):** `_reserve_origin()` now prefers the barracks only when within `135 m` of the disturbance (preserving Lingzhou's barracks muster) and otherwise selects among the top 3 reachable off-screen ground-level street approaches (`45–95 m`, navmesh-verified, varying direction across waves) instead of spawning reserves 350–440 m away in Yunjing's NE barracks where they timed out before arriving. Raised `RESERVES` cap to `14`, scaled reserve search duration to travel distance (`maxf(75.0, d / 2.6 + 35.0)`), sprinted reserves briskly (`3.8–4.4 m/s`) during active alarms/hunts, reclaimed stale reserves >150 m away off-screen, and assigned an Inner-Court Master (`elite = true`, up to 2 reserve masters out) to lead 5-star city-alarm squads.
- **Ongoing reinforcement waves & witness reporting (`game/watch/watch.gd`, `game/people/crowd.gd`, `game/people/townsman.gd`):** Added `_reinforce(dt)` driven by non-cheating disturbance tracking (`_alarm_at`, `_alarm_at_time`, `_report_at`) to rally idle ground guards within `115 m` and dispatch off-screen squads up to heat-scaled local responder targets (3-star/ward: 5, 4-star: 7, 5-star/city: 10), pausing cleanly when the player is hidden or sheltered (`cooling() >= HIDDEN or sheltered()`) or when a disturbance goes cold (>35 s). Expanded `crowd.nearest_guard()` reach to `120 m` (ground-level watchmen only), passed `saw_at` and reporting guard into `watch.reported()`, and rallied nearby watchmen within `55 m` without pulling an already-hunting guard out of `HUNT`.
- **Helper cooling tuning (`game/watch/watch.gd`):** Added `_help_boost(fast)` so ally help (`helpers` / `ear.qi`) only boosts cooling while actually hidden or sheltered (`fast >= HIDDEN`) and softens the multiplier (`1.0 + (h - 1.0) * 0.5`, i.e., `1.25x` effective instead of `1.5x`), keeping `w.helped()` intact while preventing 5-star hunts from melting away while walking openly in the streets.
- **Yunjing public street patrols (`places/capital/plan.json`, `places/capital/place.json`):** Added 11 melee-only 2-man street routes (+22 patrol men, 0 crossbows, +1 Grand Avenue Palace Master on `avenue_mid`): West Market `2 -> 6`, Canal Market `0 -> 4`, Grand Avenue `6 -> 12` (+`avenue_south` 3), The Reeds `2 (night) -> 6 (4 day / 6 night)`, Harbour `7 -> 11`. Total Yunjing watch at noon (palace shut) rises from `155` to `177` (crossbows `33`, `18.6%`; Palace Masters `7` shut / `20` open).

Verification: added regression checks in `tests/game_watch.gd` (`_reinforcements`, `_yunjing_response`) and updated `tests/game_capital.gd` `_manned` ceiling. Passed: `watch` (99/99 greybox, 104/104 real city), `street` (127/127), `brawls` (39/39), `fight` (pass), `social` (56/56), `saves` (30/30), `act4` (132/132), `PLACE=world budget` (Lingzhou mean 3.25–4.25 ms), `PLACE=world capital _manned` (4/4), and Yunjing real-city budget (palace shut: mean 1.17–1.74 ms, 95th 2.06–4.08 ms; palace open: mean 1.32–2.50 ms, 95th 2.28–4.44 ms; limit 12 ms).

## 2026-12-30 — Visual artifact copywriting, mainline tactical kit, and time-traveler identity

Completed Wave 2B on `feat/narrative-master-architecture` from `037aac3`.

- **60/60 visual artifacts (`game/story/papers.json`):** Rewrote every paper to
  Opus's three-voice `ui/artifact.gd` schema (`about` off-sheet context, pure
  in-world `text` + structured `columns`/`rows` tables + explicit `kind`,
  `heading`, `seal`, `visual`, `labels`, `thumbprint`, `sign`, `stock`,
  `ribbon`, `burnt`, and Eli's separate `eli` deduction box below). Removed all
  narrated descriptions of drawn seals, thumbprints, stitches, ducks, and
  blank lines, plus all in-sheet "What this proves:" / "Note (Eli):" leaks.
- **Mainline spine & modern tactical kit (`game/story/missions.json`):**
  Audited all 99 missions. All 85 mainline missions across Acts I–V already
  carry every move-learning, mechanics-intro, and key relationship arc (16 / 24
  / 16 / 17 / 12, matching `ford`, `river`, `frontier`, `east`, `palace`, and
  `acts`); kept the 14 optional errands, extra hideouts, romance invites, and
  bounty/showcase encounters on `side: true` and fixed `salt_ring`'s broken
  prerequisite (`mission salt_yards` → `mission one_part`). Grounded all 5 Act
  summaries in Eli's personal stakes and surfaced suppressed pistol, sniper
  rifle, flashbangs/smoke, and night-vision goggles across mainline mission
  briefs and hints.
- **Time-traveler believability, Palace Master barks & grab resistance:**
  Updated `game/story/talks.json`, `game/story/cutscenes.json`,
  `game/story/endings.json`, `places/border/story/{talks,cutscenes}.json`, and
  `places/capital/story/{talks,cutscenes}.json` so Mei, Hong, Wei, Wu Qing,
  Sergeant Hu, General Wu, Sai Feng, Cao, and Emperor Zhao visibly react to
  Eli's tall/broad modern build, strange laced boots, non-Jianghu Army CQC, and
  modern kit ("unseen thunder", "blinding sun-powder", "green ghost-eyes").
  Rewrote `arrive_capital` so it reads naturally on both early free travel and
  the Act IV story boat. Polished `master_challenge`, `master_hunt`, and
  `master_turned` barks in `game/story/calls.json`, and added
  `if whom.get("master"): odds *= 0.6` in `game/player/grab.gd`.

Verification: all 14 story JSON files parse cleanly; 15 headless test suites
passed with 0 failures (`story` 43, `guide` 65, `saves` 30, `fieldbook` 486,
`border` 105, `east` 107, `frontier` 119, `places` 67, `acts` 120, `regard`
185, `endings` 9, `act4` 132, `watch` 85, `fight` 177, `social` 56). Known
gaps: visual Metal rendering of the 60 rewritten papers and live playthrough
pacing were not manually re-inspected in-window.

## 2026-12-30 — Papers look like what they are

The player found every note hard to follow because what is written on it, what
it looks like and what Eli thinks of it stood as one text on one sheet.
`ui/artifact.gd` now draws six kinds of thing (field notebook, official sheet,
account book, contract, drawing or object, folded letter), with seals, a
thumbprint, tables, crossed-out rows and fourteen drawings, all as strokes. The
reader (`ui/page.gd`) and the leaf of papers (`ui/book.gd`) both use it. Name and
place found stand above the thing, Eli's words in a box of his own below it.

- No story text was changed. `Artifact.view` takes the old rows apart as they
  are, and a table there gives each a look. The fields for writing them
  properly are listed at the head of the file and in `docs/GAME.md`.
- The seals are drawn from a small table of strokes, because the fonts here
  have no Chinese characters.
- A paper widens, then its words get smaller, and past that it scrolls (arrows,
  wheel, swipe). In the leaf of papers the wheel scrolls it under the pointer.
- Long names in the lists of the book are written smaller instead of over what
  is beside them.
- `game/main.gd` was left alone: the box below the paper is enough, and no
  spoken remark after closing was added.

Verification: story, guide, saves, fieldbook and craft pass. `tests/game_guide.gd`
opens every paper, seal and drawing. All 60 papers were rendered in Metal at
1280x720 in the reader and looked at, and samples of every kind in the leaf of
papers, at 4:3 and with the largest text.

Known gaps: some papers still describe in words what is now drawn (the thumb on
the indenture, the duck). That is for the rewrite of `papers.json`. Not tried on
a phone.

## 2026-12-30 — Palace masters, a denser Yunjing, fewer crossbows

The player likes guards who fight hand to hand and not crossbows, and found
Yunjing thin.

| Enlisted at noon | Before | After | Crossbows before | after |
| --- | --- | --- | --- | --- |
| Lingzhou | 87 | 87 | 32 (37%) | 17 (20%) |
| Last Well | 82 | 82 | 31 (38%) | 15 (18%) |
| Yunjing, palace shut | 111 | 155 | 40 (36%) | 33 (21%) |
| Yunjing, palace open | 157 | 222 | 57 (36%) | 43 (19%) |

- Who has a bow is settled in `watch.gd`: `BOWS_UP`, `BOWS_BELOW`, `_beat`,
  `_turn_out`. Escorts at court are as they were.
- New elite `palace_master` (`guard.master`), 3 in Lingzhou, 2 in Last Well, 6
  in Yunjing and 19 once its palace opens. Rules in docs/GAME.md, the
  `masters` key in docs/PLACES.md. Their lines (`master_*` in `calls.json`)
  are not recorded and have had no copy pass.
- `man_opened()` now mans indoor posts too, 40 m or more from the player and
  out of view. Before, an indoor post of the palace stayed empty.

Verification, on an M2. Pass: watch, fight, body, arms, revision, flow,
border, palace, story, practice, reed, places, breakin, brawls, saves and
`tests/people.gd`; in the real city budget and watch. Yunjing's budget: mean
1.20 ms shut, 1.44 ms open, 95th at most 3.4, limit 12. act3 (3) and act4 (2)
fail the same checks on clean ff1e15a, and capital the same 7. Looks were
checked in renders, front, three quarters, back and beside a guard and a
captain. Not run: the campaign and endings suites, and nobody has played a
fight with a master by hand.

Known gaps: `plan.py` still has the old numbers of men per round, so a
regenerated `plan.json` loses the new ones. A save made before this finds
its guards by number in a new roster, so posts can differ from what it left. `grab.gd`
knows a master only as a captain: his odds against E from the front are the same.

## 2026-12-30 — Sword and spear finishers

E with a sword or spear in the hand now plays one of six endings in place of a
single cut or thrust. Sword: whirlwind slash (leap, full turn in the air, cleave
on the way down), crescent cut (low pivot, rising cut, overhead flourish),
swallow cut (long step, draw cut, run out past the shoulder). Spear: vaulting
thrust (butt planted, turn in the air, plunge), whirling thrust (two rolls of
the shaft, lunge that throws the man back), sweep and drop (low sweep, leap,
overhead crash). The poses are keyframe tables in `people/v25/finishes.gd`;
timing, room and rotation are in `people/v25/repertoire.gd`.

- Choice. Distance picks the first, then the three rotate. `fight.room_for`
  measures headroom, elbow room and the run-out by ray, because the capsule
  stays on the ground in a leap. There was no such check before. With no room
  for any of the three the plain thrust is used.
- Timing. Contact comes at 0.58–0.96 s against 0.35–0.46 s for the hand
  finishers. He is safe until 0.45 s after contact.
- Camera. `camera.gd` has a `wide` value for these six. It stands back and
  lifts the frame with the jump. The push-in is mostly off.
- Trail. The arc of a long weapon is drawn in `fight._process`, after the pose,
  since the physics tick showed it one frame behind the steel.
- Prompt. "Sword finish" or "Spear finish". The knife and the stealth prompts
  are unchanged.

Verification: fight, flow, arms, practice, eli, traveller and body pass. New
checks in `tests/game_fight.gd` cover rotation, kill, safety, reach at 1.2 and
3.2 m, a beam at 3.1 m, a low passage, a wall behind the man and the prompt.
All six were rendered in Metal against a guard at 2.2 m from the side, and with
the game camera at 1.2, 2.2 and 3.4 m, and looked at frame by frame.

Known gaps: at the top of the vault and of the drop the last hand of the
spearhead can leave a 4:3 frame. Uneven ground and a finisher with a second
guard close by were not rendered. Only the ordinary guard was filmed.

## 2026-12-30 — Free travel between places from Act II

The player asked to move between cities with missions unfinished. From Act II
(`barrow` begun or done) Lingzhou, Last Well and Yunjing are all open, from the
map as well as from a stop, first journey included. Act I is unchanged. Chase,
search, a body or chest in the arms, a mid-action pose and a walking companion
still block leaving. Story facts that open a place are still set by the same
missions, and the Travel page says that active missions wait.

Verification: places, story, guide, saves, border, east, frontier and acts
pass. capital (7), act3 (3) and act4 (2) fail the same named checks as clean
`origin/main` c1ac90a. Not run: the full campaign suite; no visual check.

Known gaps: the arrival scenes were written for the story's first visit
(Yunjing's captain mentions Lu), and an early visitor can reach people before
their Act. Attacking them early is untested.

## 2026-12-30 — Acts II-V narrative clarity pass

Story JSON only, 13 files under `game/story` and the border and capital
`story` folders. Plainer English, cutscenes that connect the plot, an Act III
Pike and storm thread, and a larger Vega arc. No code changes.

Verification: all 13 files parse. story, border, guide, saves, regard,
endings, fieldbook and acts pass (0 failures). act3 (3), act4 (2) and capital
(7) fail the same named checks on clean `origin/main` c1ac90a, so they predate
this change and are still open.

## 2026-12-30 — Neon integration fixes and verification

Merged 6a7268f, a85315a and c4df9b5 on 78bc71c in f685cd5. The three
patches matched the staged merge byte for byte across 59 disjoint files.
The coordinator owns promotion to main.

- World. A first Metal comparison showed dimmer market shops with the smaller
  light pool. Restored 14/20/40/64 lights and the 62–78 m fade, keeping the
  smaller shadow budget and dual paraboloids. Moon, fill, lantern power,
  shell mask, Stone Ford placements, gameplay reach and goggles retain their
  existing values. A sky time jump uses Quality because Realtime forces a
  256 px radiance map. Corrected the initial terrain shadow state. Only use
  desktop plain meshes when both files exist. The four tall corner towers
  stay on their original meshes. Door and collision nodes remain separate.
  The kit drops face arrays after building shapes and can regenerate them
  from solid meshes. Teardown clears cached meshes and materials.
- People. Dismissal removes the guard from both lists and the watch group
  before an actor walks away. A mind change cannot re-enlist that actor.
  Kept full exposure tests during a hunt and regular checks for a downed
  partner. Refresh facing on new paths and jumps, refresh held poses across
  actions, and recheck stationary offscreen actors every 12 frames. Let
  reverse speed settle after dismount and let distant horses finish falling.
- Game, UI and sound. Discovery now skips only an unchanged position. Keep
  idle HUD refresh bounded to 0.1 s plus frame rounding and compare the
  actual prompt list. Refresh combat objectives immediately and keep the
  minimap's periodic refresh. Let indoor muffling interpolate each frame.
  Tests exercise dismissal, distant falls, reverse movement and live access
  to the cached teahouse room by bond or love.

### Apple M2, Godot 4.7.2 Forward+ Metal 4

Two local source snapshots, same imported assets, real Lingzhou, seed 821,
87 guards and 64 civilians at entry. Fixed 60 Hz simulation with VSync off,
1280×720 window, 0.5 internal scale, Dummy audio. Lessons off. Market near
(38, 0, 1), yaw π/2. After 6.5 simulated seconds, 84 warmup and 180 measured
frames per view. Night at 22h and the NW tower use Medium. Headless tests
also ran on this fanless machine. Timings are directional single runs.
Wall time includes presentation. Primitive counts are Godot totals, a
proxy for triangle load. VRAM is Godot video memory on unified memory.

| View | Wall ms/frame | Draws/frame | Primitives M | Video MiB |
| --- | ---: | ---: | ---: | ---: |
| Medium | 18.00 → 10.87 | 2271 → 1811 | 4.85 → 3.24 | 1910 → 1495 |
| High | 25.59 → 15.75 | 3046 → 1963 | 9.60 → 4.13 | 1925 → 1530 |
| Low | 12.81 → 8.95 | 2135 → 1616 | 4.00 → 2.02 | 1889 → 1486 |
| Night | 24.94 → 14.08 | 2802 → 1939 | 7.71 → 4.04 | 1931 → 1509 |
| NW tower | 9.04 → 5.11 | 678 → 623 | 1.34 → 1.09 | 1938 → 1497 |

Medium averages in ms per frame. TIME_PROCESS 17.04 → 16.91, viewport
render CPU 1.64 → 1.19. Microsecond timers wrapped main physics
1.72 → 1.14 and all Person processing 1.04 → 1.03 (combined 2.75 → 2.16).
Watch 0.272 → 0.196 and crowd 0.297 → 0.116 are inside physics.
Sound process 0.488 → 0.154. HUD and minimap draw signals per 180 idle
frames went from 180/59 to 26/23. AudioStreamWAV data held in the bank
fell from 26.44 MiB to zero on entry and to 6.25 MiB in the market.

First scene ready 9.450 → 9.825 s. The second build in the same process
cost 7.585 → 9.469 s as the assets are now released. Both builds drew
Lingzhou with no missing city meshes. After leaving audio, freeing world
and scene and waiting 20 frames, video memory was 1403 → 543 MiB
(first cycle) and 1430 → 561 MiB (second cycle). Medium MEMORY_STATIC
505.7 → 463.9 MiB. Peak RSS over both cycles via /usr/bin/time -l was
1661 → 1662 MiB. No Metal fence timeouts. Both revisions emitted the
same one ParticlesShaderRD and shader RID diagnostic on engine shutdown.

The table uses the final source and a repeat of the baseline. An earlier
pair before the cart reach fix measured Medium wall time 20.39 → 16.67 ms,
video memory 1906 → 1492 MiB and peak RSS 1362 → 1318 MiB. Display pacing,
system memory pressure and concurrent tests varied. Avoid projecting
precise speedups or resident-memory savings from these samples.

Godot's viewport reported zero GPU time and RenderingDevice exposed no
usable GPU timestamp pairs. An Instruments trace could not be exported
under local disk pressure. GPU-only latency remains unmeasured. The
wall times above include CPU time and display pacing.

### Street failures and verification

A focused reproduction on 78bc71c gave the same three real-city street
failures as the first merged run. The closet test approached from outside
the teahouse. Use the building's local direction to approach from inside.
The chest test snapped back to the near side of the wall. Stand 2.2 m
away without snapping and require an actual obstruction in use range.
On the real map both eye and chest rays hit the wall at x=42.18, while
both lane-side rays were clear. No change to wall blocking.

The cart itself intercepted the hay ray over 2 m from the mark. At the
rear the player stood 2.53 m from its centre, past the 2.4 m selection
limit. Tag just the matching collision shape in a batch of props and
adjust selection weight only for hay carts. Both maps now test the prompt.
The kit test also freed an unused ground shape on each water crossing,
eliminating five leaked Jolt shapes.

- Greybox via tests/check.sh, including corrected watch and street reruns.
  Place 4 checks, slice 17, watch 62, street 125, budget 3, eli 33,
  traveller 86, body 38, fight 188, riding 163, social 39, flow 374,
  guide 59, saves 30, regard 180, breakin 33, arms 57, practice 17,
  perches 64. The first watch run had a new test dismiss the guard before
  checking its hit arrow. The final order checks the arrow first.
- Real world via PLACE=world passed place 4 checks, watch 65, street 125,
  budget 3 and perches 64.
  Extra game_places scenarios _there, _refused, _saved and _back passed
  32 checks, including place-specific save data and extinguished lamps.
- Standalone headless kit_test 116 types, people OK, sound_town 39 checks
  including live-bed continuity, idle effect eviction and byte-identical
  reload. Stone Ford and dinner quieting passed. These are automated
  audio checks, without a subjective listening pass.
- Real-world headless runs still report one dummy shader RID at shutdown,
  also present in the baseline probe. No script exceptions in the final
  suites. The separate hours, ghost and campaign known failures were
  outside this run. Hosted checks run on PR or manual dispatch.

## 2026-12-30 — Nights one can see in

Playtest report: the dark is too dark without the goggles.

- `world/daylight.gd`: moon 0.3 to 0.75 and bluer, moonlit sky 0.075 to 0.14, night fill 0.14 to 0.30.
  Noon is the same to the pixel, and every value of the rig from 7:15 to 16:45.
- `world/lamps.gd`: `POWER` 1.5 to 1.8. Lanterns are drawn 1.35 times as far as their `reach` (`SPILL`);
  `light_at()` still goes by `reach`. After 23:12 one lantern in five is out, not every second one, so
  late streets are brighter for the watch as well. Indoor lamps keep to one in two.
- A lamp with shadows was shut in by the paper of its own lantern. Lit lantern props are now on a render
  layer (`SHELL`) that such lamps pass over. Lanterns modelled into a building still have that fault.
- `city/plan.py` hangs nine `lantern_small` by the doors of Stone Ford and at the farm gate, last in `props`,
  so the lamp numbers in saves hold. Window paper glows 1.4 times as bright by night. Goggles gain 5.5 to 3.8.
- `hours` and one check of `ghost` ("a stranger alone is stopped") fail with and without this.

## 2026-12-30 — Eli walks with a spear or a sword

Playtest report: walking with a spear or a sword looks broken.

- `people/v25/motion.gd` also took the pose `idle` for the combat driver when the body was fitted. So Eli
  shuffled in a fencing stance at any speed with nobody near. Now only `ready`, `sword` and `winded` do that.
- The spear has gaits of its own, as the watch. The sword had none: it swung with the arm and went
  through his neck at a run. `people/v25/carry.gd` holds the fist, the wrist and the line of the blade, also for
  a spear carried crouched, and hands the weapon to the guard from where it is seen.
- `game/player/fight.gd` keeps `ready` for 1.23 s after a blow, as the bare fists already did.
- The watch moves as before, bone for bone. New checks in `tests/game_eli.gd`.
- Known: sprinting away within 5 m of an enemy still uses the combat steps, as with bare hands.

## 2026-12-30 — Four tall watchtowers in the corners of Lingzhou

Owner request: hidden perches to shoot from, at least twice the height of the
lookouts, in the four corners of the town.

- New kit type `watchtower` (`city/kit/towers.py`): deck 18.0 m, 22.7 m in all
  (lookout 8.0 and 10.8), 14 thousand triangles. One ladder from the ground, a boarded
  parapet, all four corners open to shoot from. No drum, no post, no lantern.
- `city/plan.py` places `watchtower_nw/ne/sw/se` at (±139, ±163), behind the last
  yards. They are placed after all else, so `plan.json` gains four rows and no
  other row changes. `cover.png` is the same to the byte.
- Lingzhou's `ways_high` is now 20 and `city/navigation.res` is baked again; the outside map
  is as it was. Without that the watch took a man on the deck to be on foot.
- The outer half of each deck lies over the strip where `zones.gd` forbids whatever is
  higher than 4 m, as the wall. A new zone rule `perches` in `place.json` excepts them.
- `tests/game_perches.gd` finds, climbs, circles and leaves each tower, in the
  greybox and with `PLACE=world`.
- Lingzhou's building files are now 188.73 MB of the 188.74 that `kit_test.gd` allows. The next
  new type there has to take the place of something.
- `art/far/plain.bin` was not built again: what is over 13.5 m is never drawn plain.

## 2026-12-29 — `main` reconciliation: `perf/browser-5x` + Atum-World V32 Lead (Eli)

Reconciled and merged `perf/browser-5x` (`5441472`) and `t3/v32-eli-character-integration` (`1ce9606`) cleanly onto single canonical repo `main` (`anka-ventures-labs/veil`), with cloud-session handoff in [docs/HANDOFF_CLOUD.md](docs/HANDOFF_CLOUD.md).

## 2026-12-29 — `perf/browser-5x`, browser performance review

Reviewed `8574b41..ae5b720`. Kept the shipped texture resolution and original
guard, crowd, interaction, pose and contact timing. Fixed HUD initialization,
map refresh, page fades, blocked storage and asynchronous packing failures.
Web draws the combat grade in the depth pass when available and warms the
market and FX before showing the title. See `docs/WEB.md` for reproduction.

Local reference on Chrome 159, 1280×720: 42.04/34.03 s cold/warm, 6.64 s
practice entry, 10.72 FPS with a 2.07 s maximum stall during 12 seconds of
Finishing moves. A preliminary Forward+ comparison measured under 0.07/255
mean absolute error in every RGB channel on street, title and people. The
Compatibility warm-up reached the title; Web delivery tests passed. This is
a local review checkpoint; the 5× target requires measured evidence.

## 2026-12-29 — V32 Eli character integration

Owner request: “Wire our characters into the Veil game, starting with Eli
(which uses the Lead character) … Wire into movement, combat etc. too.”
Built on `t3/v32-eli-character-integration` (`1ce9606`) from `8574b41` and
merged into `main`. [Source, bake and cast budget](docs/ATUM_V32.md).
Only Lead receives the V32 skin, iris calibration, strand groom and upper
run cycles. Keep existing wardrobe, story, saves, feet, horse and combat
contracts. Veil has wading; full swimming and the other 99 conversions are
outside this prototype.

Godot 4.7.2, isolated profiles: fight 186, flow 374, practice 17, traveller 88,
eli 3 (all 67 contact poses), body 38, first_light 443 (54 shots, 43 lines,
0.25 mm max hand error), riding `_on_and_off _gaits _arms` 39. All passed.
The focused Web export rendered the actual head, body and groom through
Chromium WebGL 2 with no shader errors. Full Web campaign export untested.
The headless opening replay still reports one dummy shader RID on exit.
Workshop lint and Web tooling tests passed. Forward+ and native GL
Compatibility rendered the five scenes. Inspected all five 1280×720
Forward+ stills again after fitting the forehead and neck wraps, then
rechecked the final shader in Chromium. The stills use a dedicated camera,
an emptied daytime street, the injury wrap, Practice guard pose and a
seated wake shot. Native renderers still log the existing particle shader
and RID leak at shutdown; GL also reports AA and BPTC fallbacks.

## 2026-12-28 — private `web-and-perf`, Freeflow 17 + Act V

Ported the Web delivery, Compatibility fixes and repeated-work reductions
from `1b598c8`, `3b47b17` and `da78c97` onto private `1a1b1c1`. The project
is a subdirectory. Both clone and tar release paths use `git ls-files -z -- .`
from `Veil/`. Stage new files before exporting. Keep the bundle local.
Godot 4.7.2 reports `Stream,Sample` for `audio/general/default_playback_type`;
the Web override is **0** for Stream. Practice, Freeflow animation logic,
actor resources, all five acts (95 missions) and vendored sources are unchanged.
Kept the private guard suspicion rules, full-rate combat floor checks and
poses, the guide's route and the ridge camera detail override.

First headless import crashed at the transition from texture arrays to fonts;
stopped the incomplete baseline attempts. A second `bash tools/godot.sh
--headless --import` reused the arrays and completed without diagnostics.
Included the four missing UIDs generated for the existing Act V set files.

On M2, `PLACE=world sh tests/check.sh budget`, then repeat with
`PLACE="world place=border"` and `PLACE="world place=capital"`. Same imported
assets, seeded runs, 300 physics frames per cell, matching actor counts.
Values are mean / p95 milliseconds before → after:

| Place | Calm | Search | Hunt |
| --- | --- | --- | --- |
| Lingzhou | 1.59/2.94 → 1.31/2.61 | 1.51/2.42 → 1.29/2.23 | 1.67/4.09 → 1.77/4.19 |
| Border | 1.66/2.88 → 1.40/2.51 | 1.55/2.46 → 1.54/2.54 | 1.39/2.44 → 1.22/2.28 |
| Capital | 1.99/3.94 → 1.69/3.64 | 1.75/2.81 → 1.41/2.36 | 1.53/2.51 → 1.34/2.28 |

One pair per place; Lingzhou hunt was slower. Forward+ `tests/game_views.gd`
(`world street title`, fixed 60 fps) retained 4,444 / 2,250 draws respectively.
Mean absolute difference per RGB channel below 0.0014/255 across both images.
This covers those views only. Compatibility loaded 20 character, opening,
UI, animal and terrain shaders. `tests/scene_views.gd` rendered `found#0`
without compile errors. Native GL reported unsupported screen-space AA and
BPTC conversion. Both native renderers reported a particle shader/RID leak
at exit, also present in the original Forward+ capture.

`bash tools/workshop/lint.sh` and `node tools/web/test.mjs` passed. Added
`tests/game_practice.gd`: `sh tests/check.sh practice` passed 17 checks
covering all twelve rooms, Endless on/off, the lead mesh and save isolation.
`sh tests/check.sh guide saves story watch brawls` passed 59/30/43/52/38.
Fight (162 passed, 3 failed) and flow (328 passed, 8 failed) remain red.
Repeated both using an archive of the unmodified private backup project
with the same imports via `VEIL_GODOT_PROJECT`. All eleven failing checks
and reported values matched. Fight covers stagger count, Auntie Zhou's help
dialogue and crossbow access; flow covers buffered finishers, counter
timing and turning between opponents. Left those existing WIP behaviors
and assertions intact. The check runner prints only the first 200 lines
per suite; inspect the full flow log for all eight failures.

`sh tools/web/build.sh` installed `v-ce3507a29997` locally (662 MiB).
`node tools/web/check-live.mjs` verified the 39,514,754-byte WASM, 53
pieces totaling 872,931,548 decoded bytes, and private resources in the
pack directory. Kept the existing loopback listener on 8766, verified the
launcher in quiet mode and removed `v-30988d79edfb`.

Headed Chrome 159.0.8154.113, ANGLE Metal on M2. Fresh test profile:
preparing at 14.71 s, loader removed at 34.70 s, same-profile reload 26.32 s.
Observed all practice entries by scrolling and switched Endless off and on.
In Finishing moves, the V25 pair had intact clothes, faces and shadows.
E landed a flying side kick (one knockout), then a new partner took a
flying knee. Web Audio went from suspended to running after input;
8,192-sample analyser windows peaked at 0.13994 RMS in combat. No physical
speaker check. Ten-second samples of animation frames with draws gave
21.7 fps in the drill at 1280×720 and 16.3 fps in the restored farmhouse
at 2560×1440. These include diagnostic hooks and concurrent system load.

New campaign showed the convoy, the rescue on textured, shaded ground and
the Stone Ford farmhouse. F5 wrote 53,324 bytes in IndexedDB. Reload and
Continue returned to Auntie Zhou. Chrome denied pointer lock on click
(`WrongDocumentError` warning); successful capture needs a foreground
desktop check. Across both loads, zero observed WebGL errors, console
errors, unexpected renderer matches, sampler collisions or transfer retries.
The lit terrain used unit 9 for `dusk_b` and 13 for directional shadows.
Closed the disposable browser and removed its profile. No publication or push.

## 2026-12-23, branch `feat/lingzhou`: from prototype to the full game

Goal: the whole of Veil at the visual level of Wanderlust and Mirasa, on Atum
World's engines, starting each thing from scans, manuals and measurements.

Decided:

- Forward+ on Metal with BPTC textures. The Compatibility renderer of the
  prototype cannot carry the light rig.
- One shared material for everything built: two arrays of twenty scans.
- The city is data, `city/plan.json`, written and checked by `city/plan.py`.
  The check covers overlaps, buried chests and beats that cross a wall.
- Weather follows from the date, so saves hold only the hour and day.
- The rifle is the model made in Atum World's weapons thread (CC BY, credit
  must show), not one of our own.

State: see `git log`. World, light, ground, water, weather and assembly are in.
Kit, people, trees and props, gameplay and sound are being built in parallel.

Traps: the first import of `art/materials` takes about six minutes. Godot on
PATH may be 4.8; use `tools/godot.sh`. Disk on the build Mac is nearly full.

Published the same evening at the owner's word: public, all rights reserved,
`anka-ventures-labs/veil`, so that checks run on free GitHub runners. Push
branches by name. Never `git push --all` or `--mirror`: T3 keeps snapshots of
unfinished work under `refs/t3`.

Since assembly the weapons module is Atum World's own from `main`, noted in
`engine.lock.json`. Shots now hit a solid they start inside; a pierced shot goes
on from 2 cm past the far face, so paper, cloth and wood still let it through.

### Assembled, 24 December

Every building, prop, tree and hill stands, and the game runs in it. All nine
suites pass in the greybox and in the real city (`PLACE=world sh tests/check.sh`).

- Rooms are furnished from the kit's marks (`world/dressing.gd`, table `AT`). By
  day the lamp pool lights them from their windows, by night from their lamps.
- The kit offers a post at every wall module and shop. `POSTS` in
  `game/watch/watch.gd` says which are manned: 88 guards, not 323. Shop posts and
  the places behind stalls belong to sellers.
- Navigation synchronises at load. Left to threads, the first seconds had no map.
  Its surface lies up to 0.4 m over the floor; put people down with a ray.
- Courtyard gates moved out 0.8 m, since a side wing blocked four of them.
- Three papers lay in houses that are sealed. `game.spot()` now falls back to the
  porch bench, then the door.
- The mansion's board read 大和, which is Japan. It is 太和 now, and the
  pavilion's 和風 is 風和.
- Guards speak the recorded line and the subtitle is that line's meaning.
- Credits page from `tools/credits.py`. Run it after changing `sound/recipe.json`.

### Frame times by tier

`tests/game_pace.gd` measures six views. With the build Mac busy indexing:
Low 11 to 18 ms, Medium 15 to 31, High 20 to 55. High is not for a fanless
laptop, so first runs there start on Medium. Measure again on a quiet Mac.

- Bare twigs by noise below High, saving 7 ms on the avenue. Soft lamp shadows
  from High up, saving 3 ms at night. Lanterns on one string share a light: 837
  lamps became 634, and 20 lights fill the night market that wanted 28.
- Blown leaves lay in a straight row: the shader took the eye from the node's
  matrix, which a MultiMesh does not give. It is a uniform now (`Trees.gather`).
- A willow's trunk beside the camera filled half the picture. Bark within 1.1 m
  of a camera over the shoulder fades out; with the rifle up it stays solid.

### Seen in play, and put right

- A body never left the place where it fell: `stride()` put it back every
  frame, so carrying and hiding only looked right to the old test. The fallen are
  not walked any more; `tests/game_social.gd` follows one on the shoulder.
- It never rained. The noise behind the weather keeps between 0.3 and 0.7 and
  the thresholds lay above. Now an hour in ten is wet, never the first evening.
  Overcast noon is exposed as a camera would, and hills take the deck's grey.
- A takedown lines the two people up (0.42 m, facing one way). Reloading shows
  the magazine and both hands. The spent case is the real one, and falls.
- People take the world's light field (`people/stock.gd`, `bind`).
- Tests save as `test_veil_*.save`, apart from anyone's campaign.
- Licences: five motions are CMU's, free in a sold game, not for resale as data.
  Lettering on props is drawn with LXGW WenKai TC (OFL covers the font, not
  pictures made with it). Both are on the credits page.
- War drums hang in the lookouts, and a runner had no way up: he stood at the
  foot for ever and the hunt with him. `walker.climb()` takes him up and down.
- A guard with a drawn rifle in front of him no longer turns away at a scream.
  One who cannot reach the last place he saw you gives up after 20 seconds.
- Conversations have their own camera (`view.gd`, `_converse`).
- Exported for macOS as a pack (no templates are installed on this Mac) and run
  from an empty folder: it plays. 895 MB, 720 MB zipped, over the 600 MB goal.
  Nearly all is textures; the shared surfaces are 224 MB and the rifle about 50.
  `build/` and `docs/` no longer slip into exports.
- Faces were rebuilt from Chinese head measurements, with hair in strands
  (docs/PEOPLE.md). The player's town robe is a mid indigo (`people/person.gd`):
  the drawn dye was nearly black and hid its folds, seen from behind all game.
- The talk camera moves to whichever side has nobody standing in front of the
  face (`view.gd`, `_clear`).
- GitHub's Linux checks pass on this branch in 13 minutes, without a cache.

### 24 December, checkpoint review

- Load offers the prototype campaign read-only. Its lookout, streets, chests
  and watch no longer exist. Start on the new lookout on day one, keeping
  the hour, kit, health, shelter by index, tracked mark and six vacancies.
  Old favour becomes a penalty from neutral in each ward. Timers, position,
  camera and alerts start fresh. Only the six deaths were recorded.
- A bad slot no longer replaces its good backup. Each campaign starts its own
  autosave clock. Loads restore ladder holds, fallen townspeople, Jin after a
  ransom and guard identities even when reserves came before martial law.
  Gate hinges now keep their original angle across campaigns.
- Drowning goes through the death rules. Hidden story characters wake unless
  held for ransom. Dismissals during a grab or conversation, a missing key
  binding and cutting the last drum could raise script errors. A guard now
  leaves a search when time runs out even on a long route.
- Added Microsoft's Rocketbox notice, included licence files in each preset
  and credited rifle changes and attribution terms in the game. Checked all
  51 named recordings against the recipe. Rebuilt the plan and paving in a
  temporary folder, both byte-identical. Reproduced gameplay failures in the
  isolated suites, then checked fixes with Godot 4.7.2 and synthetic saves.

The checkout action in `checks.yml` is pinned to its commit, as the review asked.

## 24 December 2026, branch `claude/gifted-johnson-78beq0`: the Lightning Ghost

The owner asked for a proper game: story, missions, progression, better guns, "GTA 6 and
Splinter Cell in ancient China", told with cutscenes and overheard talk. This replaces
"no compulsory list and no final mission". [docs/STORY.md](docs/STORY.md) is the plan and the rules.

- Everything told is data in `game/story/`. `tests/game_campaign.gd` checks that every
  fact asked for can come true, that every line can be reached, and plays all main missions.
- Weapons are Atum World's d5d070a, **not merged there yet** (`engine.lock.json`). Move the pin when it is.
- The private repository `atum-world-assets` holds scans of real people. Nothing of it may
  come here: this repository is public.
- Old saves join at the second ledger with act 1 behind them (`saves.gd`, `_to_campaign`).

Traps found on the way:

- Heights over the street are not heights over the ground. Outside the walls everybody was
  "on a roof". Use `game.over(p)`.
- A test that strikes a target by a call does not know that it lies 18 m inside a mountain.
  Ask first whether it can be seen from where the mission sends you.
- The greybox and the real city differ in what stands about. The checks play the campaign in both.
- Suites shared one home, so saves of one were found by the next.
- Touching a freed person crashes the release engine and is no script error.
- Drawing the whole world in software takes 7 GB. One at a time.

Left: somebody has to play it and listen to it. Nothing was timed on a graphics card since
the country and the new guns came in. New people have no recorded voices. The ground outside is plain up close, the broken
shrine bare. The watch does not leave paths by more than some 20 m in the woods.

### Breaking in, tested on foot

A bot with real legs walked, climbed and crept into every compound of the real city. It
found what the campaign test, which stands before people and reads by a call, could not:

- The player stopped at every doorsill (0.23 to 0.55 m). `player._step_up` walks up to 0.6 m now.
- No wall could be climbed (2.6 m against a reach of 2.3), and at night every gate and door was
  barred, so there was no way in after the drum. Now a yard wall costs a third of his wind, doors
  can be picked in four seconds, the censor's south door is left open as the papers say, and Su
  Yin gives him a rope and hook for the palace and the city wall.
- Vega, Pike, Cao, the abbess and the novice stood inside sealed houses at some hours.

`tests/game_breakin.gd` keeps all of it. What the bot did in uniform by day, or crouched at
23:00: archive never noticed, exchange once clean and lost when it went the straight way at two,
yamen, barracks and the palace's granary paper reached but hunted. The Emperor's rooms at night
beat it every time over the wall and never as a servant who came in before the drum.

### A Mac app and a browser version

`tools/release.sh mac|web OUT` builds either from a copy of the project, as Mirasa does from one
Godot project. (Wanderlust's browser game is other code, in Three.js.)

- The Mac export never worked before: Apple chips need `import_etc2_astc`, which is off here
  because it converts 220 textures for some half an hour. The script turns it on in its copy.
- The browser draws with Compatibility on WebGL 2, on one thread. Only three things broke: `textureQueryLod`
  (measured from the slope there), values per mesh (256 meshes at most, so each mesh wears its own
  material, `Stock.tint`), and the coverage trick for twigs (`Trees.samples(1)`).
- `tools/lighter.py` halves and caps pictures for it: 945 MB came down to 502, 414 when compressed.
  Mirasa allows itself 32. It has to load by district before strangers are sent a link.
- Seen in Chromium on a software renderer: title, menus by key and mouse, the opening. Nobody has
  measured frames on a graphics card, and nothing culls hidden houses there: 2966 draws in the market.

### After the owner first played it

What was said: no lead in, hard to understand, no tutorial, no way to find anything, controls unlike
any shooter. All of it was right. What there is now, and where:

- `game/sets/storm.gd` and the scenes `storm`, `found`, `wake`: two minutes that say who, where and why.
  A scene is skipped only by a second press.
- `game/lessons.gd`, `story/lessons.json`: one card a key, gone when it has been done.
- `game/guide.gd`, `game/trail.gd`, `ui/minimap.gd`: the way as a line on both maps and arrows on the
  ground, a marker that waits at the edge, cards for missions begun and done, waypoints by a click on the map.
- Controls after GTA. On a Mac's trackpad both sides of the pad are a left click, and Ctrl with a click is
  a right one: so Enter works the scope, a tap keeps the aim, and nothing is on Ctrl.
- `ui/bag.gd`: health, stamina, weapons, clothes, supplies and crafting on one page.
- Titles, objectives and messages are in plain words. **The talks, tales, papers and gossip are not: the owner
  has them rewritten elsewhere. Do not write in the old voice again.**
- `tests/game_guide.gd` walks to the shrine by the arrows alone and presses the real keys.

A suite can hold every check while the interface does not even compile. Look for SCRIPT ERROR as
`tests/check.sh` does.

### Hands, kit and healing

- `game/player/fight.gd`: a string of blows, a kick, a guard held up, a step aside. `guard.gd` has `grit` for it,
  takes turns (`AT_ONCE`) and reels. The motions are set by hand in `people/fight.gd` and solved at the start.
- `main.friendly()`: nobody of the story but Cao can be struck, taken hold of, or offered for it.
- The case at the shrine holds the whole kit. Saves from before get it too (`saves.gd`, `_to_kit`, version 3).
- `game/healing.gd` has every way to get well, and `ui/bag.gd` lists them under Health.
- Kept from before: a takedown from behind, holding somebody, the knife from behind.

Not there: fists against townspeople, and wounds that show.

### After the owner's second play-through, 25 December

- **Faces in scenes.** People were drawn as near or far as they stood from the player, not from the
  camera of the scene. Carried home, or on the mountain, he is far away, and the far model has no real
  eyes. `Cinema._sharpen` now goes by the camera. `scene_views.gd far` draws the old way to compare.
- **Bodies** are our own Verlet points and not Godot's `PhysicalBone3D`, because people are scaled a
  little and scaled physics bodies are not supported there.
- A dropped prop came back into the hand one frame later: `_wanted` must know every motion that drops it.
- Hit-stop and slow motion set `Engine.time_scale` and are off while `game.testing`. The one test that
  covers them turns that off for a second.
- The spare knife: `bow.knife_out` is not saved on purpose, so that a save can never lose the knife.

### After the third play-through

- **The crossbow that was not there.** A save from before crossbows had no `bolt` in its bag, and the HUD
  read it every frame: the error stopped everything drawn after it, the weapon wheel too. `State.unpack` now
  fills in what a save does not know. A weapon the guards took says where it is instead of "none left".
- **F** lifted a body in the middle of a fight. Bodies are on E now.
- A guard who fought and saw a body went off to search for the man before him. Not any more.
- Tests start from a fresh game. `game_fight.gd`, `_older`, starts from an old one: extend it with each
  thing that a save can lack.

### The fight, looked at as it moves

- Single pictures had hidden what was wrong. Ten a second showed it: the camera stood right behind the
  player, who hid the guard; they fought chest to chest; blows went past him; "Kill" flickered, because a
  man who fights turns his back for a moment. `game_fight.gd`, `_picture`, holds all four.
- F had eight meanings. See "Keys of a fight" in docs/GAME.md, and give no key a second one.
- `play.sh` refused to update whenever Godot had rewritten `project.godot` or a `.uid`. It now leaves the
  judgement to git, and only puts back what Godot writes by itself.

### Two dozen things from playing

`tests/game_street.gd` holds them all: read it for what the game should do. The ones worth remembering:

- `_settle` turned him and played the pose, and never moved him to the seat. The ladder of the towers leans
  28 cm, and he went straight up. He whistled without a sound for want of a line in a table. A test that asks
  whether a thing was called says nothing about whether it can be seen or heard.
- A thief can be hit, but has no guard's mind, stamina bar or grit: ask `fight.after`, not `hostile`.
- Ma Kuan sells what there is in his day. Whatever is modern is made, for half in the hideout.

### Hands, endings, and what people think

- The grab, taught moves, endings and opinions are described in docs/GAME.md. `game_regard.gd` and
  `game_endings.gd` hold the last two, and `game_ways.gd` now carries out every step a day late.
- Every kick raised an error where there is a picture, and in no headless test: `R Foot` was not among the
  bones that `Person.limb` knows, and trails are skipped without a screen. `game_street.gd` asks for the limbs now.
- Next: the owner reads docs/ACTS.md and decides the three questions at its end. Then docs/GIVING_BACK.md.

### The seventh play-through

- Left button also meant "finish him", and the Mantis Elbow stuns: so hammering it choked people. No key has a second meaning now.
- He was pulled through the ridge of a roof by a straight tween to somebody on the other slope. Move people over
  the ground with `Player.slide_to`.
- The knee of a raised leg pointed sideways, because the pole of the leg stayed where it was. Look at motions as
  bones from the side: it takes a second, where a picture takes minutes.
- A lambda in GDScript copies the numbers it uses: every row of the page of moves was drawn on the first.
- Between being caught and waking up the game did not know that his things were locked up, and a mission ended itself.
- The pistol said to be lost could not be lost in eighteen tries. Both guns came back empty, though. `Rifle.never_lost` rules it out.
- Four builders on four cores: tests run out of time and nothing is wrong with them.

### Four parts built side by side, and what was found by playing meanwhile

- Acts 1 and 2 (`game/acts*`), horses (`animals/`, `game/riding/`, `people/ride.gd`), and a second place
  (`places/`, docs/PLACES.md) were built in four folders and merged one after another. Nobody has played them by hand.
- The hours of a mission were words in the help, and nothing kept them. `Missions.shut` does, and any new step
  with `open` is tried by `game_hours.gd`. A test that goes to somebody has to go at the right hour.
- One star came from the talk he was told to listen to: whoever stood within 9 m was a stranger to be questioned,
  and the talkers broke off. And a guard whose partner was dead went looking for him every four minutes for ever.
- Two mouths meet when they are moved together by what is measured on the heads, not by a distance in a table.
- When a label changes, look for it in tests of the other folders too.
- Next: the story of Act 3 at Last Well (`"land": "border"`, opened by the fact `place.border.open`), then Acts 4
  and 5, then docs/GIVING_BACK.md.

### Act 3 and Yunjing merged

- A rule that keeps him from walking into a man also pushed him back while he slipped past one, and a guard who had lost sight
  of him turned round within a third of a second. Moves that promise something have to be measured where both stand afterwards.
- `Watch.heat()` is what is shown and `_raw()` what is so. Name no function `ease`: GDScript has one.
- Next: Act 4 at Yunjing (`"land": "capital"`), the palace of Act 5, then docs/GIVING_BACK.md.

### Act 4, the palace, and the end of this session

- [docs/HANDOVER.md](docs/HANDOVER.md) says where everything stands and what comes next.
- Captain Kou left with the grain and stood there again with a fresh clock, when the once-a-second look for stages came between his leaving and the
  mission noticing it. `Scenes.needed` now waits four seconds after an end.
- A terrace that stairs lead up to counted as a roof, and a servant on the way to the Emperor was attacked for standing on one. `disguise.gd` now asks
  `climbs.way_to`. A test had always gone round it by way of somebody who has moved: when people move, look at what their place was the way to.

### V25 Freeflow Round 3 checkpoint

- The greybox drum tower pier reached through Blind Qi at local z = 6. Moved the shared origin of
  `end_ear_qi` two metres toward the street so both actors and the seven camera paths keep their spacing.
  The existing Act 4 scene check reproduced five blocked shots before the change and passed all 37 scenes
  afterwards. A headless probe sampled each shot at 101 positions in both the greybox and real Yunjing.
  The lens stayed on its authored path with clear sightlines to the subjects in both maps.
- Removed the ambiguous group reference in Jin Luo's fieldbook outcome while keeping the six salt guilds.
  All 40 story files parsed and the runtime text scan passed. The five voiced sequences kept their timings.

### Opening script rewrite, strange-clothes wonder, and silent opening voices

- **What:** Rewrote `storm`, `found`, and `wake` in `game/story/cutscenes.json` and updated every downstream story,
  legacy, regional, and doc reference (`papers.json`, `missions.json`, `talks.json`, `banter.json`, `confidences.json`,
  `visits.json`, `endings.json`, `epilogue.json`, `episodes.json`, `*_legacy.json`, `places/border/story/gossip.json`,
  `places/capital/story/cutscenes.json`, `docs/STORY.md`).
  - `found` and `wake` now center on the Tians' genuine shock at Eli's impossible synthetic cloth, clasps, helmet, zipper,
    and glowing wrist-light, with zero "army boots" or "deserter" recognition.
  - Removed all kitchen-door carrying, hinge-prying, hammer, door-mark, and frost-on-door beats across the campaign;
    Tian and Lan haul Eli home in the farm's handcart, and `four_bowls/door` is now fixing the sticking front-door latch
    with Fen's spare iron catch (paying off `ledge`).
  - Replaced Pike's orange thread/belt/knife motif everywhere with one consistent token: Pike's sand-jammed steel carabiner
    holding his truck key and sister's house key, planted in `storm` (`pliers`/`house_key`/`jammed`) and paid off in
    `found_here`, `torn_webbing`, `pike_found`, `talks.json` (`pike`), and `end_act_4_pike`.
  - Silenced synthetic speech in the opening by removing only the 43 synthetic opening voice `.ogg`/`.ogg.import` pairs
    from `game/sets/lines/` (keeping all 12 SFX/ambient beds and all 25 Act V `home_*`/`ford_*` clips intact) and adding
    an existence guard in `game/sets/first_light.gd` `say()` so real recordings dropped in later play automatically.
  - Reset opening spoken shot lengths to comfortable reading pace (14–16 chars/s, >= 1.6 s speech + breath) and
    regenerated 30 fps text-driven lip-sync tracks in `game/story/performances.json`.
  - Added `docs/OPENING_VOICE_SHEET.md` (all 47 opening lines + 12 SFX upgrade notes) and
    `tools/install_opening_voices.py` (ffmpeg Vorbis converter with loudness normalization, timing/lip-sync updater, and `--check`).
- **Why:** Fulfill the owner's long-standing story revisions (lost across branches and previously blocked by treating the
  synthetic opening audio as locked) while keeping real-voice drop-in frictionless.
- **How verified:** `first_light` (630/0), `story` with new live-story canon guard (49/0), `traveller` (86/0), `acts`
  (120/0), `act3` (65/0), `act4` (134/0), `python3 tools/check_episodes.py` (6/6 OK), `python3 tools/install_opening_voices.py --check`
  (0/47 installed, 47 missing reported cleanly) plus a temporary ffmpeg conversion smoke test, and repo-wide grep audits.
  Remaining suites (`endings`, `campaign`, `border`, `palace`, `saves`) deferred for GitHub CI per coordinator instruction.

### Act V synthetic voices silenced & unified voice sheet/installer

- **What:** Silenced all 25 Act V synthetic speech clips (`17` `ford_*.ogg` + `8` `home_*.ogg` and their `.ogg.import`
  sidecars, `50` files total) in `game/sets/lines/`, keeping all `12` SFX/ambient beds (`bowl`, `buckle`, `crossing`,
  `diesel`, `fall`, `field`, `halt`, `hum`, `keys`, `radio`, `rustle`, `toll`) untouched.
  - Added the same existence guard in `game/sets/last_call.gd` `say()` as `game/sets/first_light.gd`, so real Act V
    recordings dropped into `game/sets/lines/` play automatically without code changes.
  - Audited all 25 Act V lines (`last_carrier`, `five_seconds`, `end_weather_home`, `end_weather_stay`) for canon fit
    with the new opening (no old beats remained), updated their shot durations in place in `game/story/cutscenes.json`,
    `game/story/endings.json`, and `game/story/episodes.json` (14–15 chars/s, >= 1.6 s speech + breath, no JSON
    re-serialisation), and updated their 25 lip-sync entries in place in `game/story/performances.json`.
  - Extended `docs/OPENING_VOICE_SHEET.md` and `tools/install_opening_voices.py` to cover all 72 spoken lines (47 opening
    + 25 Act V) with consistent character voice direction and in-place JSON duration updates.
  - Audited the full repo for any other synthetic speech: `sound/town.bin` holds 86 real Mozilla Common Voice (CC0)
    Mandarin clips + Freesound crowd ambience; `game/cues.gd` `_stand_in("voice")` is only a fallback when `town.bin`
    is absent; `game/sets/field_radio.gd` is static noise only. Zero synthetic TTS speech remains anywhere.
  - Updated `tests/game_traveller.gd` and `tests/game_palace.gd` to verify silent playback, timings, and lip-sync when
    Act V `.ogg` files are absent (and real clip lengths once installed).
- **Why:** Eliminate the remaining synthetic TTS voice lines in Act V so the whole game follows one consistent
  silent-until-recorded rule and one voice sheet/installer.
- **How verified:** `first_light` (630/0), `traveller` (94/0, 1872 frames, 8 spoken lines), `python3 tools/check_episodes.py`
  (6/6 OK), `python3 tools/install_opening_voices.py --check` (0/72 installed, 72 missing across all 7 scenes), and
  zero remaining references to deleted `ford_*`/`home_*` `.ogg` files. Remaining suites deferred to GitHub CI.

### Plain-words editorial pass & character intro cards (`feat/plain-words`)

- **What:**
  - Added `game/story/cards.json` with 60 spoiler-free character intro cards (age and <= 4-word first-meeting role) covering every named character across all scenes, talks, and missions, matching exact speaker display names.
  - Plain-words pass on core story JSONs (`papers.json`, `cutscenes.json`, `endings.json`, `epilogue.json`, `tales.json`, `episodes.json`, `court.json`, `goods.json`), replacing millet->rice, police watch->guards, carabiner->key clip, Observer->Sniper, and archaic/army jargon while leaving all 7 voiced scenes untouched.
  - Plain-words pass on talks and social JSONs (`talks.json`, `confidences.json`, `regards.json`, `banter.json`, `gossip.json`, `remarks.json`, `calls.json`, `encounters.json`, `questions.json`, `visits.json`, `scenes.json`), including renaming `Watchman Bao` to `Guard Bao` and syncing Old Tian's age (`68`) in `scenes.json`.
  - Plain-words pass on missions, fieldbook, options, lessons, places, and all five legacy JSONs (`missions.json`, `fieldbook.json`, `options.json`, `lessons.json`, `ford_legacy.json`, `river_legacy.json`, `frontier_legacy.json`, `capital_legacy.json`, `palace_legacy.json`, `places/*/place.json`, `places/*/story/*.json`), keeping all 7 voiced scenes (including `palace_legacy.json:end_weather_stay`) untouched.
  - Plain-words pass on player-visible strings in GDScript (`game/`, `ui/`), `docs/STORY.md`, `docs/UI_COPY.md`, `docs/GAME.md`, and `tests/game_story.gd`; regenerated `game/story/mimed.json` via `uv run tools/install_opening_voices.py --words`.
  - Refined `game/story/cards.json` (64 spoiler-free cards including the 4 named stable keepers) and updated `tests/game_campaign.gd` (`"Your granary"` -> `"Your grain store"`) to match the updated dialogue choice.
- **Why:** Make every character's identity immediately readable on first appearance and replace cryptic historical/military wording across the entire game with plain spoken English.
- **How verified:**
  - Structural & ID diff against base `3e9871f` with all visible strings blanked: 0 ID, key, fact, or condition changes across all 36 modified JSON files (687 text entries updated), plus `game/story/cards.json` (64 cards) and regenerated `game/story/mimed.json` (52 lines via `uv run tools/install_opening_voices.py --words`).
  - All 7 voiced scenes (`storm`, `found`, `wake`, `last_carrier`, `five_seconds` in `game/story/cutscenes.json`, and `end_weather_home`, `end_weather_stay` in `game/story/endings.json`, plus `palace_legacy.json:end_weather_stay`) verified identical to `3e9871f`.
  - Remaining visible `millet` / `watch` / `watchman` / `carabiner` audit across all JSON files: 0 unintended hits (only untouched voiced scenes, wristwatch references, plain-English `keep watch` / `watcher`, and the verb `watch`).
  - `python3 tools/check_episodes.py`: 6/6 OK.
  - Headless Godot suites (`export GODOT=~/.local/bin/veil-godot`): `story` 49/0, `campaign` pass (0 failures / 0 script errors), `guide` 67/0, `hub` 61/0, `endings` 9/0, `fieldbook` 486/0 (53 actions / 68 topics), `lipsync` 492/0 (including all 58 mimed squad lines).
- **Review:** the coordinator read all 455 changed phrases; one leftover "granary" in `missions.json` is now "grain store".
