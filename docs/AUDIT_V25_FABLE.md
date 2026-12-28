# V25 Freeflow: look, staging, UI and story-feel audit

Commit `dda275f`, branch `v25-freeflow`, inspected cold on 29 December 2026. Read-only: this file is the only change.

## How this was checked

| Evidence | What it covers |
| --- | --- |
| **[seen]** 195 stills rendered at `dda275f` on Mac native Forward+ (M2, default quality), through `tests/scene_views.gd`, `tests/guide_views.gd` and `tests/act_views.gd` | Opening (`storm`, `found`, `wake`), `first_watch`, `four_places`, `twelve_cases`, `ridge_signal`, `cart_seventeen`, `end_teahouse`, `end_canal_walk`, Act V (`end_night_tea`, `last_carrier`, `five_seconds`, `end_supper`, both `end_weather_*`), Act IV (`arrive_capital`, `end_curtain`, `end_steward_beaten`, `end_act_4`), title, farm and city HUD, armed HUD, weapon wheel, map, inventory, Act I boss fight, act title and act-complete cards |
| **[code]** Source and story data only | Everything else, including all numbers about shots and menus |

**Not judged by eye:** combat in motion (one fight still only), the twelve practice rooms, the scope, binoculars and NVG views, Act III scenes, sound, and the WebGL 2 build (not built or run). Stills are the middle frame of each shot, so timing and lip movement are inferred from the data.

## Top findings

1. **P0** The key-hint strip runs off the right edge at 1280×720 in the default walking state (`All contr…`).
2. **P0** The title menu shows six rows; `Quit` (and with a save, `Settings` and `Credits` too) sits below the fold behind a 2 px scrollbar.
3. **P0** Top-centre HUD panels share one rectangle with no arbitration: in the Kou fight the `KEEP KOU BACK` panel covers the boss bar and compass, and world subtitles draw across the fighters.
4. **P0 (finale)** Eli's close-ups in the last call and the stay ending read startled and half-grinning on the game's most serious lines.
5. **P1** The supper and stamped-orders scenes are filmed on a flat, unlit stand-in for the Tian kitchen, which the `wake` scene shows fully textured and lit.
6. **P1** Acts III and IV fall back to a talking-head template: 80% of dialogue shots are locked-off singles and 54 of 63 scenes have no actor movement.
7. **P1** Night scenes away from lanterns lose the faces (`end_curtain`); the fight's actor-only fill and rim rig already solves this and is not used in cutscenes.
8. **P1** The mission marker has no above/below cue, and Cao's real body is still bracketed and named among his doubles.

---

## 1. Protect list (Keep / Leave alone)

All `[Opus/Fable/Astra]` unless marked.

| What | Where | Why it works |
| --- | --- | --- |
| The opening | `game/story/cutscenes.json:3` `storm`, `game/sets/storm.gd`, `convoy.gd`, `first_light.gd` | **[seen]** 33 shots in about 118 s, voiced, never on one face for more than 5 s. Grace's crayon drawing behind the visor, the gate tower with banners in the haze, `NO SIGNAL`, the hand glowing, Eli seated in the air after the truck is gone. This is the best sequence in the build. |
| Drawing reprise in the home ending | `endings.json:74` `end_weather_home` shot 7 | **[seen]** "I promised I'd tell his little girl" over the same drawing. Do not add anything to it. |
| The `wake` kitchen | `cutscenes.json:4`, `game/sets/shelter.gd` | **[seen]** Warm key, real textures, steam on the bowl, three distinct faces. This is the reference look for interiors. |
| Prop inserts | `game/sets/field_radio.gd`, `gate_book.gd`, `parcel.gd`, `accounts.gd` pages, `convoy.gd:395` | **[seen]** The radio with `EMER 1` and the receive light, cart seventeen and the duck mark, twelve spent cases, the Emperor's red stroke across two orders. Evidence is something the player looks at, as `docs/STORY.md` asks. |
| Lantern nights | Lingzhou canal, palace court, Moon Garden stage | **[seen]** `end_canal_walk`, `end_night_tea` and `end_steward_beaten` are readable and handsome. Practical light does the work. |
| The tea pail | `game/sets/tea_carrier.gd`, `game/winter.gd:106` | **[seen]** Reads at once in the wide and the insert, and carries into play. |
| Daytime Lingzhou and Stone Ford | `world/*`, `city/*` | **[seen]** The market street and the farm yard hold up at 1280×720. |
| First-person rifle | `props/rifle.gd` | **[seen]** A tan chassis rifle and scope on a navy farmer's sleeve is the clearest "man from the future" image in play. |
| Lead silhouette | `people/v25/tailor.gd:6-16` | **[seen]** Navy jacket, madder sash at the pelvis, pale gaiters. Hips and feet read from behind and in the fight still. |
| Fight camera and impact restraint | `people/v25/camera.gd`, `game/player/view.gd`, `ui/fight_light.gdshader`, `docs/COMBAT_FEEL.md` | **[code]** Two-shot scoring, crossing prediction, ripple on heavy contacts only, HUD drawn after the distortion. Leave the tuning alone until someone plays it. |
| Pages | `ui/act_card.gd`, `ui/book.gd`, `ui/bag.gd` | **[seen]** Act title, act-complete card, map and inventory are clean and consistent. Subtitle plates stay legible on sand and in the dark (`ui/page.gd:421-431`). |
| Skip and hurry rules | `game/cinema.gd:484-499` | **[code]** Two presses to skip, one to advance a line. Keep. |
| Writing `[Neon]` | `end_supper`, `end_night_tea`, `five_seconds`, `tales.json` | Dry, short, kind. "Eli, you asked me five seconds ago." "No. That's where I sleep." Leave the lines as they are. |

---

## 2. P0: must fix

### P0-1. Key strip clipped at the default window `[Opus/Fable/Astra]`
**[seen]** in `farm_yard`, `farm_behind` and `city`: the last entry reads `? All contr`.
`ui/hud.gd:1099-1110` clamps the strip's left edge to the minimap (`CHART.end.x + 40`) and never checks the right edge. The walking state has nine entries (`ui/hud.gd:1258-1264`); the fight state can have nine as well, and Text size above 100% makes both worse.
**Fix:** measure against `size.x - 40`; drop entries from the low-priority end, or wrap to a second row. `All controls` must always survive.

### P0-2. Title menu hides its last rows `[Opus/Fable/Astra]`
**[seen]** First launch shows New campaign, Combat practice, Replay opening, Controls, Settings, Credits. `Quit` is off the bottom.
`ui/page.gd:251` gives the list `size.y - 458 - 74` = 278 px, which fits six rows of 44 px. With a save there are nine rows (`ui/pages.gd:133-153`), so Settings, Credits and Quit are all hidden. The only cue is a 2 px bar (`ui/page.gd:217-221`). At Text size 135% five rows fit.
**Fix:** start the list higher or tighten the row, so nine rows fit at 810 px canvas height; fold `Replay opening` and `Credits` into one row if needed.

### P0-3. No arbitration for the top-centre slot, and subtitles over the fight `[Opus/Fable/Astra]`
**[seen]** `tests/act_views.gd` fight state: `KEEP KOU BACK 17` (`ui/hud.gd:1290-1305`, y 31 to 111) sits on top of the boss bar (`ui/act_card.gd:66-76`, y 76 to 130) and the compass and clock (`ui/hud.gd:611-622`). The boss name reads `CAPTAI… KOU`. At the same moment the screen carries the ward name, a notice banner, WANTED stars, the tracker, the combo counter, the trouble panel, the minimap, the goods line and the key strip, and three lines of bystander speech are stacked across the fighters' legs (`ui/hud.gd:878-891`).
The test forces this state, so confirm it in live play. The overlap itself is structural: nothing decides which panel owns that rectangle.
**Fix:** one owner for the top-centre slot (boss bar > mission clock > notice > compass clock). While `fight.hot()`, hide lesson cards and the goods line, and show only speech from the person being fought.

### P0-4. Eli's face in the finale close-ups `[Opus/Fable/Astra]`
**[seen]** `five_seconds` shots 1, 2, 5, 6 and `end_weather_stay` shots 2, 3: eyes wide with white showing all round, and a half-smile on "Tell his little girl we look after him here" and "I'm staying, sir." (`cutscenes.json:42`, `endings.json:75`). These are 30 to 31° singles at about 1.3 m, so the face is the whole picture.
The talking pose is driven in `game/sets/last_call.gd:98-135` (jaw and rounding only) with eye direction from `look_at_point`. Compare the opening, where the same head looks right (`storm` shots 4, 8, 14).
**Fix:** rest the lids (blend shape 0 is the blink in `people/person.gd:1268`) and remove the mouth-corner lift during transmit; give the two decision lines a held, lowered gaze at the handset (`"check": true` already exists in `last_call.gd:134`). Review in motion before and after.

---

## 3. P1: high-leverage upgrades

### Cutscenes and staging

| # | Finding | Where | Fix | Owner |
| --- | --- | --- | --- | --- |
| C1 | **[seen]** `ford_table` is a flat-coloured room with even light and no shadows. It hosts `end_supper` (the heart of Act V), `four_places` and `compare_seals`. The same house in `wake` is textured and warmly lit, so the farmhouse has two unrelated looks. | `game/sets/ford_table.gd:29` and its `_kitchen()`; `endings.json:129`; `cutscenes.json:31` | Dress the set from the `shelter.gd` kitchen (materials, lamp key, dusk through the lattice), or film at the real table. Keep the table-top inserts exactly as they are. | Opus/Fable/Astra |
| C2 | **[code]** Acts III and IV: 199 of 248 dialogue shots are locked-off singles with no `to`, `then` or `insert`, and 54 of 63 scenes have no `go`, `act` or `pose`. The pattern is wide, three to five 29° singles, wide. In `cutscenes.json` (Acts I, II, V) the locked share is 43%. | `places/border/story/cutscenes.json`, `places/capital/story/cutscenes.json`; also 350 of 548 in `game/story/endings.json` | Do not restage everything. Pick the act hinges (`duel_begins`, `end_nine_letters_*`, `end_act_3`, `stage_begins`, `end_steward_*`, `end_act_4*`) and give each one walk-in, one prop insert and one slow push. The engine already supports `go`, `insert`, `to` and `fov_to`. | Opus/Fable/Astra |
| C3 | **[seen]** `end_curtain` (22:48): Sai Feng's face is nearly lost and the two wides are figures in a dark empty yard. The camera lamp is one omni of 0.35 to 0.5 energy. | `game/cinema.gd:49, 476-477`; `places/capital/story/cutscenes.json:16` | At night give the cast the actor-only fill and edge lights from `people/v25/light.gd` (layer `ACTOR_LAYER`, no world spill), tinted from the nearest practical. Then re-look at every scene with `hour` after 19. | Opus/Fable/Astra |
| C4 | **[seen]** In lantern streets the faces stay cold grey while the street is orange (`end_canal_walk` shots 1 to 5). | `game/cinema.gd:80` lamp colour `fff1e2` | Same change as C3: warm the key when lamps are lit (`world.lamplight`). | Opus/Fable/Astra |
| C5 | **[seen]** The stay ending opens on a fine dawn view over the valley, then plays against a bare rock wall and ends on Eli small on empty dirt. It is the last picture of that ending. | `endings.json:75` shots 1 to 5 | Turn the singles toward the valley and end on the opening view with the farm below; the epilogue line is about Tian shouting up the hill. | Opus/Fable/Astra |
| C6 | **[seen, needs a live check]** `five_seconds` shot 4 ("There's a farmhouse in the middle of the road") frames a persimmon tree with no farmhouse; shot 7 ("I can see you") framed a blank slope in the test, where the dust wall of `ford_wind.gd` is not spawned. | `cutscenes.json:42`; `game/winter.gd:55-59`; `game/sets/ford_wind.gd` | Play it with `storm.back` set. Shot 4 should show the farmhouse from the road; shot 7 should show the dust and, if possible, the small figure at the gate. | Opus/Fable/Astra |
| C7 | **[seen]** Pike's note is set in Noto Serif Display while Eli says "I know that handwriting". | `game/sets/parcel.gd:41` | A hand-drawn stroke asset, like the crayon in `convoy.gd:395`. | Opus/Fable/Astra |
| C8 | **[seen]** `wake`: the neck dressing is three stacked grey discs and reads as a ring floating under his chin (shots 4, 5, 7, 11). The quilt in the wide is an untextured blue blob (shot 9). | `game/sets/squad.gd:117-122`; `game/sets/shelter.gd` | Wrap the collar to the neck and give it cloth colour; give the quilt a weave. | Opus/Fable/Astra |
| C9 | **[seen]** Tian's beard renders saturated blue in `wake` shots 3 and 6; Yan's hair is bright blue in `end_act_4` shot 6. Both are grey or black elsewhere. | `people/hair.gdshader`, `people/person.gd:671` (`grey`) | Check the dye and specular under warm interior and set lighting. | Opus/Fable/Astra |
| C10 | **[seen]** The Humvee is low-poly beside scanned faces; the wheel close-up (`storm` shot 1) and `end_weather_home` shot 0 show it most. | `game/sets/storm.gd` | Keep the cut. Add dust and motion blur over the wheel shot, or bevel the wheel arch and tyre only. | Opus/Fable/Astra |
| C11 | **[seen]** Eli's speaker label is `Eli Tang` in the opening, `Tang` in `wake` and the home ending, and `You` everywhere else. | `game/cinema.gd:191` default `"You"` | Pick one. `Tang` matches the radio traffic. | Neon |

### Characters and the "man from the future" read

| # | Finding | Where | Fix | Owner |
| --- | --- | --- | --- | --- |
| H1 | **[seen]** In the farmer's coat Eli is a well-dressed local, which is correct for the disguise. In third person, for most of the game, nothing on him is modern. The contrast lives only in the opening kit, the first-person rifle, the radio inserts and NVG. | `people/v25/tailor.gd:6-16`, `game/sets/squad.gd:23-49` | One small persistent tell that the fiction allows: the watch that already exists for cutscenes (`squad.gd:75`, `_timepiece`) under the left cuff, or the handset at the sash. Guards need not react to it. | Opus/Fable/Astra |
| H2 | **[seen]** All four fitted squad faces come from the same five male scans as the market fighters, so Owens, Pike and Dolan read as locals would. "You're my wife's nephew" is meant to be Eli's particular cover. | `game/sets/squad.gd:5` `CAST` | No new scans needed for now: separate them by build, beard, hair and kit colour, and keep Eli the only clean-shaven one. Decide with the writer whether the squad's make-up is stated. | Opus/Fable/Astra, Neon |
| H3 | **[code]** Only the lead and four fitted actors have V25 bodies; every other person keeps the stock rig and gets the combat driver on demand (`people/person.gd:641-645`). Women, guards and companions were not compared side by side with the lead here. | `people/person.gd:631-660` | Render `people_views` line-ups of lead, guard, Lan, Su Yin and a captain in sun and at night before changing anything. | Opus/Fable/Astra |
| H4 | **[seen, one still]** The Kou fight reads: guard stance, sash, pale gaiters against dark armour. The 64 forms, leaps, throws and counters were not seen moving. | `people/v25/repertoire.gd`, `kicking.gd`, `partner.gd` | A capture pass of the three finishers and the hip throw in the practice square, day and night. | Opus/Fable/Astra |

### UI, HUD and practice

| # | Finding | Where | Fix | Owner |
| --- | --- | --- | --- | --- |
| U1 | **[code]** The marker and beacon carry no height cue. The off-screen arrow uses a third of the vertical offset and the label is distance only. On roofs, towers and the palace terraces the player cannot tell "above me" from "ahead". The owner's first rule is that the next step is always clear. | `ui/hud.gd:658-700`, `game/beacon.gd:57-63` | When `abs(off.y) > 2.5`, add `▲ 6 m up` or `▼` beside the distance, and tint the beacon ring. | Opus/Fable/Astra |
| U2 | **[code]** Cao among his doubles: the mission mark has a `tag`, so the gold brackets and the named boss bar go to the real man. `docs/HANDOVER.md` lists this as known. | `game/guide.gd:152-154`, `ui/hud.gd:634-656`, `ui/act_card.gd:66-84` | Until one is struck or seen through the scope, bracket all three and show no name on the bar. | Opus/Fable/Astra |
| U3 | **[seen]** Hunted and armed: lesson card, WANTED, tracker, trouble panel, alert banner, subtitles, minimap, strip and ammunition all at once, with the `142 m` marker label printed over `Witness 11 m`. | `ui/hud.gd:658-700` (`beside()` covers boxes, not other labels), `ui/hud.gd:1085-1097` | Suppress lesson cards at two stars and above; register marker labels as boxes so they dodge each other. | Opus/Fable/Astra |
| U4 | **[seen]** Compass letters and `Day 1 07:13` are faint on a bright sky. | `ui/hud.gd:611-622` (13 px, `MUTE`) | A soft dark plate behind the compass band, as the bottom fade already does. | Opus/Fable/Astra |
| U5 | **[code]** Practice menu has 14 rows and the panel fits 11. `Palace watch`, the `Endless practice` toggle and `Fighting moves` start below the fold. `docs/WEB.md` tells players to press Up twice to reach the toggle. | `ui/practice.gd:21-33`, `ui/page.gd:254-271` | Put the toggle and `Fighting moves` first, or in the side column; group rooms as Unarmed, Weapons, Crowds. | Opus/Fable/Astra |
| U6 | **[code]** The binocular reticle is near-black (`0.05, 0.06, 0.06`), so it disappears at night and under NVG. | `ui/hud.gd:1162-1165` | Light reticle with a dark edge, as the scope text uses. | Opus/Fable/Astra |
| U7 | **[code]** Text size goes to 135%, but fixed-height slots do not grow: the title list, the strip, and the tracker's 336 px column. | `ui/pages.gd:261`, `ui/page.gd:251`, `ui/hud.gd:916` | Render `tests/act_views.gd … big` and `guide_views` at 1.35 and fix what clips. | Opus/Fable/Astra |

### Story and pacing

| # | Finding | Where | Fix | Owner |
| --- | --- | --- | --- | --- |
| S1 | The time-travel shock is shown superbly in the opening (the wall, "that was open desert") and then only said. In `no_tracks` Eli states it in a two-shot and Lan answers at once with a practical question. He never visibly reckons with it. | `cutscenes.json:27` shots 4, 5 | One silent beat before Lan's line: Eli looking at the unmarked ground, or his watch still running. No new dialogue is needed. | Opus/Fable/Astra, Neon |
| S2 | The nineteen-minutes and five-seconds idea is the best story device in the game, and it arrives only at the very end. Nothing earlier plants that the radio's time runs differently. | `cutscenes.json:36-37, 41-42` | In `ridge_signal`, let the receive pattern answer faster than a person could. One prop beat. | Neon, Opus/Fable/Astra |
| S3 | The Ghost legend lands in text: a tale card on black says the watch "has given you horns", and `game/legend.gd:5` speaks of drawings, but no drawing prop was found. | `game/story/tales.json` `ghost`, `game/legend.gd` | A notice-board drawing at the gates that changes with `known`: no face, then horns, then the mountain. | Opus/Fable/Astra |
| S4 | Act V as a finale is twelve short, quiet missions (tea, a ledger, a signature, a cart, a letter, supper, the call). The tone is right and the last four are strong. The main path has no set-piece, the Emperor is settled in a talk and then reported by three strangers at the gate, and the only pressure (`Six Chests`) is optional. | `missions.json` act 5; `endings.json` `end_chair*` | Keep the quiet ending. Give the hearing one staged scene with the Emperor on screen (he is charming in `court_opens`), and consider making the ferry pursuit the default bridge between the hearing and the farm. | Neon, Opus/Fable/Astra |
| S5 | The teahouse set carries 15 scenes with the same shelf wall behind every single. It is pleasant, and it will wear. | `game/sets/tea_room.gd` | Two more backgrounds on the same set (the back door, the window to the canal) and a time-of-day change by act. | Opus/Fable/Astra |

---

## 4. Mac native against WebGL 2

**[code]** only. The Web build was not run. Each row is a thing to look at in a browser, with the reason.

| # | Gap | Where | Suggested action | Owner |
| --- | --- | --- | --- | --- |
| W1 | No screen-space AA on Compatibility, and MSAA is off at Low, so Low on the Web has no anti-aliasing at all. Roof tiles and lattice will shimmer. | `game/settings.gd:72-73`, `project.godot:31` | Keep MSAA 2× as the floor on the Web. | Opus/Fable/Astra |
| W2 | No SSAO and no SSR on the Web. Interiors and contact under feet lose depth; canal reflections fall back to the sky. | `world/world.gd:273-274` | Accept, but compare `wake`, the canal at night and the palace court side by side. | Opus/Fable/Astra |
| W3 | A fight stacks a spatial full-screen pass that reads colour and depth (`focus.gdshader`) and a canvas pass that reads the screen again (`fight_light.gdshader`); NVG adds a third. Each is a full copy on WebGL 2. | `people/v25/focus.gdshader`, `people/v25/light.gd:19-33`, `ui/fight_light.gdshader`, `game/goggles.gdshader` | Measure frame time in a sixteen-guard room in the browser. If needed, drop the depth blur on the Web and keep the light pools. | Opus/Fable/Astra |
| W4 | NVG brightness is camera exposure ×5.5, and `tools/web/renderer.js:7-27` rewrites the exposure lines of the GLES3 scene shader. | `game/goggles.gd:6, 33-34` | Check the `first_watch` lesson on the Web at night: the green picture must show the yard, not a dark frame. | Opus/Fable/Astra |
| W5 | The night look depends on soft-light glow and the dusk saturation adjustment; the opening uses AgX. Confirm each renders the same on Compatibility. | `world/daylight.gd:106-108, 183-184`, `game/sets/storm.gd:137` | Capture `storm` shot 15 and `end_canal_walk` shot 0 on both renderers. | Opus/Fable/Astra |
| W6 | People textures are capped at 1024 px for the Web, while the opening holds 22 to 28° close-ups inside the truck. | `tools/lighter.py:14` | Check the five principal faces on the Web; exempt them from the cap if they soften. | Opus/Fable/Astra |
| W7 | The documented Web check covers the title, practice, `found` and `wake`. It has no night scene, no fight, no NVG and no storm set. | `docs/WEB.md` "Verification" | Add those four to the list. | Opus/Fable/Astra |

Already handled and worth keeping: per-mesh tints become material copies on the Web (`people/stock.gd:99`, `animals/coats.gd:75`, `people/per_mesh.gdshaderinc`), the hair and leaf shaders replace `textureQueryLod` (`animals/hair.gdshader:19`, `nature/leaf.gdshaderinc:33`), the depth reconstruction in `focus.gdshader:19` and `glass.gdshader:30` branches by renderer, and the terrain sampler order is documented.

---

## 5. How it feels from the chair

**Where it soars.** The first two minutes, then waking to an argument about soup. The radio that answers with two long and one short. Every scene at the Tians' table. The guard who sleeps on the creaking boards. "Nineteen minutes." Both endings on paper.

**Where it sags.** The middle. Acts III and IV tell good story through the same five framings, at dusk or later, and the player's eye has nothing to do. The HUD under pressure is busier than the fight it reports.

**Where it confuses.** Above or below. Which of three robes. Who "You" is after having been "Eli Tang".

**The finale today.** It is the right ending, played too small. The last call works because of the writing and the radio prop. It is let down by Eli's face in the close-ups, by a supper filmed in a room that does not look like the house, and by a stay ending that turns away from its own best view.
