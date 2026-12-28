# Session log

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

## 2026-12-28 — Story and gameplay checkpoint

- Lights Out now checks the hours on both interactions. The middle store has one hanging lantern and two indoor lamps within eight metres. The old radius also counted windows and the adjacent stores. Both routes now cancel pending repairs when the blackout takes effect. Ordinary doused lamps can still be relit.
- Pistol shots use the watch's existing segment check up to the first obstruction. An impact alone missed hanging lanterns. A headless run in the full city put out all three lights with pistol shots and reached the tally. The master lantern, pending repair and save/reload checks also passed in both worlds.
- The walk with Lan now requires daylight to advance. The journal map uses the same group target and route as the minimap during Cao's fight. Loading a save with both court scenes queued in reverse order moves the gate opening before the grain handout without inserting a second scene.
- Regression checks live in the hours, arms, campaign and endings suites. Run them with `sh tests/check.sh hours arms campaign endings`. The court test covers save versions 6 through 8.

## 2026-12-28 — Main campaign review

- Save version 9 keeps already active optional errands from the earlier campaign as side missions. Completing one still awards its rewards but cannot launch a second main mission. New steps behind an old save's current objective count as complete. Earlier builds cannot read version 9 saves.
- Knocking out the runner no longer removes Yan from the required race. Old saves restore her schedule if she survived. The palace stand-down now applies to the local watch during the ring, leaving other opponents targetable.
- Learned elbow and sweep combinations still allow the next light uppercut. A fresh heavy and light still give the hip throw. Every advance of the campaign clock checks for expiry of a night pass at dawn.
- Story conditions use the current fate after a later death. The epilogue can still ask how an office first changed hands with `fate zhao was persuaded`.
- The focused revision run passed the new progress, combat and costume checks. Repeat with `sh tests/check.sh fight flow hours saves acts revision` after assembly. All 236 tracked JSON files parsed. The 86.66-second prologue `storm` remains the only film over one minute.

## 2026-12-28 — Frame costs and desktop WebGL 2

Branch `claude/gifted-johnson-78beq0`, baseline `d3370c6`. Reduced repeated
watch scans, light and floor queries, spatial lookups, rig updates, HUD text
work and beacon writes. The minimap retains street drawing commands and moves
them with the player. Animation detail, guard thinking rates, shadow budgets
and native texture settings are unchanged. A clothing merge saved 13 draws
but dropped mesh LODs and added 44,100 triangles, so it was discarded.

Forward+ street/hunt captures: 3,844 → 3,843 and 2,519 → 2,519 draws. Mean
absolute differences per RGB channel were below 0.18/255 for both scenes and
0.32/255 for the people capture. Compatibility street, hunt, title and horse
were inspected on M2. The horse shader now uses derivatives where WebGL lacks
`textureQueryLod`. The last title PNG failed to write under disk pressure;
the earlier title and corrected street, hunt and horse stills were available.
Existing navigation edge, macOS GL texture conversion and exit cleanup warnings
remain. The isolated 45-frame headless Compatibility boot exited successfully.

`sh tests/check.sh story fight flow watch ghost places guide saves` passed:
43, 165, 309, 50, 107, 51, 56 and 30 checks respectively. The separate
flow run supplied the count beyond the wrapper's 200-line cutoff. All 236
tracked JSON files parsed. `node tools/web/test.mjs` covers the loader,
stream failures, byte reassembly, HTTP caching, Brotli and WebGL hooks.
See [WEB.md](docs/WEB.md) for the local build and verification procedure.

`sh tests/check.sh budget` (default, `PLACE=place=border`, `PLACE=place=capital`):
300 frames per state, mean / p95 / worst in ms. The first full before and
after runs are below. Every mean rose. All passed the 12 ms shared-machine
guard; two Last Well means exceeded the 4 ms M2 target.

| City | State | Original | Updated |
| --- | --- | ---: | ---: |
| Lingzhou | Calm | 3.02 / 5.14 / 76.91 | 3.62 / 7.31 / 22.71 |
| | Search | 2.63 / 5.23 / 37.28 | 3.68 / 5.52 / 30.55 |
| | Hunt | 2.45 / 4.13 / 61.65 | 3.06 / 4.67 / 12.86 |
| Last Well | Calm | 1.98 / 2.93 / 48.06 | 4.35 / 9.90 / 43.11 |
| | Search | 1.50 / 2.30 / 4.96 | 4.41 / 9.73 / 64.88 |
| | Hunt | 1.29 / 2.09 / 2.42 | 1.92 / 3.20 / 7.62 |
| Yunjing | Calm | 2.41 / 4.77 / 12.02 | 2.54 / 4.80 / 10.81 |
| | Search | 1.69 / 2.93 / 9.02 | 2.18 / 3.97 / 13.08 |
| | Hunt | 1.39 / 2.45 / 6.18 | 2.04 / 3.79 / 9.44 |

Concurrent work and swapping affected wall times. Even before the changes,
Last Well hunt averaged 1.29 ms then 7.64 ms on a repeat.
`bash tools/godot.sh --script res://tests/people_cost.gd` (70 people, 2×
MSAA, 1920×1200): scripts and motion 0.80 → 1.86 ms, whole draw 4.76 → 4.54 ms,
CPU submission 0.18 → 0.41 ms, construction 5,214 → 1,690 ms. Both showed 210
draws and 1,089,418 triangles. Whole draw is the available proxy on Metal;
there is no usable GPU clock here.

Repeating the people test with the original `person.gd` then the updated one
gave 1.99 → 1.98 ms scripts and motion, 4.27 → 4.22 ms whole draw, 0.51 → 0.45 ms
CPU submission and 1,375 → 1,771 ms construction. Treat this as roughly even;
the differences are small compared with run-to-run variation.

Second comparison, pairing the original game sources with the updated game
per city, same imported assets and tests, updated first for Last Well:

| City | State | Original mean / p95 / worst (ms) | Updated mean / p95 / worst (ms) |
| --- | --- | ---: | ---: |
| Lingzhou | Calm | 2.20 / 3.43 / 20.66 | 1.94 / 3.51 / 13.18 |
| | Search | 2.38 / 3.39 / 5.50 | 1.85 / 2.65 / 5.12 |
| | Hunt | 2.57 / 4.61 / 6.57 | 1.83 / 3.00 / 9.66 |
| Last Well | Calm | 1.31 / 2.07 / 4.44 | 1.35 / 2.08 / 23.58 |
| | Search | 1.30 / 1.90 / 4.14 | 1.30 / 1.97 / 4.70 |
| | Hunt | 1.13 / 1.84 / 3.43 | 1.22 / 2.08 / 14.57 |
| Yunjing | Calm | 1.97 / 3.62 / 8.96 | 1.29 / 2.56 / 6.91 |
| | Search | 1.88 / 3.39 / 12.44 | 1.23 / 2.31 / 7.89 |
| | Hunt | 1.77 / 3.15 / 8.13 | 1.14 / 2.16 / 5.89 |

All nine updated means were under 4 ms in the paired run. Last Well was
flat or slower, with worse outliers. Recheck on an idle machine before
attributing a speedup to these changes.

`bash tools/workshop/lint.sh` passed (168 scripts). Installed only the official
4.7.2 non-threaded Web release template. An early build stopped with 1.1 GiB
free after import. With space recovered, `sh tools/web/build.sh` produced
`~/Veil-browser/Play Veil.command` and version `v-a3cb711127aa` (625 MiB on
disk). The launcher and `node tools/web/check-live.mjs` passed on port 8766:
39,514,754 bytes WASM, 828,054,080 bytes PCK in 50 pieces. No binaries in git.

An initial localhost preview stayed on “Starting…” for over three minutes.
The published `http://127.0.0.1:8766/` rendered the title city and opened the
difficulty menu with Enter, with all 50 pieces loaded and zero retries or
unexpected shader matches. A separate test origin with console logging reached
the campaign convoy. The next outdoor scene (`found`) showed nearly uniform
pale ground. A WebGL `INVALID_OPERATION` was observed; its cause and relation
to the terrain are unconfirmed. Godot also reported that Web occlusion culling
is disabled at build time. No shader prewarming data was imported from Wanderlust.
The Mac reached critical swap and disk pressure during graphics diagnostics.
Stopped the test servers and closed the previews. Recheck the terrain and cold
start with more headroom before accepting Web visuals; browser movement,
pointer capture, save/reload and sustained frame times remain unverified.

## 2026-12-28, `claude/gifted-johnson-78beq0`: WebGL countryside and startup

Reproduced the flat grey `found` shot in the previous local Web export on an
Apple M2. The depth pass succeeded. A lit indexed terrain draw (1,920 triangle
indices, unsigned short, offset zero) returned 1282. Reading active uniforms
at that draw showed both `m_dusk_b` and the directional shadow sampler on
texture unit 13 of 16. BPTC arrays uploaded with mipmaps. Moved the surface
and land samplers ahead of the sky declarations for both terrain materials.
The lit program now uses 9 for `dusk_b`, 10 for the sky lookup and 13 for
directional shadows. No vendor, native graphics quality or texture size changes.

The original launch reached the title in 58.302 s on Chrome/ANGLE Metal.
187 program links, about 29 s in program queries and 3 s in shader queries,
zero retries. Did not reproduce the earlier three-minute wait on this GPU.
The shell now paints a shader preparation message between transfer and Godot's
synchronous startup. Web skips redundant artwork loads and unsupported renderer
occluders. The first corrected export exposed 9,057 unsupported keyboard layout
calls while playing in the farmhouse; Web now uses physical key names. Capture
is requested on a gameplay click, with denied promises reported as warnings.

`sh tests/check.sh story places guide saves` passed 43 + 51 + 56 + 30 = 180
checks with zero failures. The four headless processes still reported four
resources in use each and 12/12/18/12 leaked objects at exit. The Web-only
HUD and occlusion changes followed the start of these native suites.

`bash tools/workshop/lint.sh` passed (168 scripts). `sh tools/web/build.sh`,
`node tools/web/test.mjs` and `node tools/web/check-live.mjs` passed. Local
`~/Veil-browser/Play Veil.command`, `v-6dba2674b8cf`, 625 MiB on disk,
39,514,754 bytes WASM and 828,054,728 bytes PCK in 50 pieces. Local only.

Chrome 159, ANGLE Metal, M2, 1280×720 DPR 1, localhost: preparation message
at 18.654 s, first WebGL draw at 43.653 s, title at 47.803 s (187 links).
Same-profile reload to title: 25.886 s. Fresh profile for the first run;
driver caches, tracing and concurrent machine load varied. No controlled
speedup claim. New shader variants still stall on first use. The embedded
software preview timed out twice; the observations below use headed Chrome.

Played from New campaign through `storm`, the act card, `found`, `wake` and
Stone Ford. Saw cracked soil, bank detail and shadows in place of flat grey.
Mouse movement and WASD changed yaw from 3.142 to 2.858 radians and position
from (427.40, 7.70, 50.60) to (426.88, 7.70, 52.11). F5 wrote 50,300 bytes to
slot 1 in IndexedDB. Reload, Continue and another save reproduced the exact
coordinates and yaw. Walked out into the yard. Chrome refused pointer lock
with WrongDocumentError on the locked desktop, including on a separate test
page. Capture and release still need verification in an active Mac window.

Ten-second samples of animation frames with WebGL draws, stationary after
scene entry. The last three used native saves loaded in slot 2 of the disposable
profile at (38,0,1), (262,-0.26,8) and (336,0.07,14), respectively.

| View | Intervals | FPS | Mean / median / p95 / max (ms) |
| --- | ---: | ---: | ---: |
| Stone Ford farmhouse | 191 | 19.0 | 52.5 / 52.3 / 70.5 / 95.1 |
| Stone Ford yard | 324 | 32.3 | 30.9 / 29.8 / 42.3 / 56.8 |
| Lingzhou, Silk Market | 189 | 18.8 | 53.1 / 50.5 / 67.6 / 223.1 |
| Last Well, Caravan Road | 294 | 29.5 | 34.0 / 33.1 / 41.2 / 50.7 |
| Yunjing, outside the walls | 328 | 32.8 | 30.5 / 29.2 / 41.1 / 49.6 |

Five final loads: 44 terrain program samples, zero observed GL errors,
`INVALID_OPERATION`, console errors, uncaught exceptions, transfer retries or
`veilRenderer.strange` matches. 73 warning lines: 37 Chrome audio autoplay,
one pointer lock denial and five seven-line navigation warnings (11 overlapping
edges in Lingzhou). No Web keyboard layout errors or occlusion warnings.

Inspected the same scenes in native Forward+ and the opening in Compatibility.
The Compatibility yard changed from white to shaded earth. Web had darker
shadows and less haze than Forward+; the terrain detail was present in both.
No shader compile or script errors. Isolated native runs reported shader cache
creation and exit cleanup errors, Compatibility also converted BPTC to RGBA8,
and the extra three-place Metal run reported two fence timeouts assembling
people. All images were written. Stopped the local test server and Chrome,
removed disposable profiles and superseded bundles; 6.8 GiB free.

## 2026-12-28, `claude/gifted-johnson-78beq0`: browser sound and combat practice

Playtest reports: “no sound?” and “no combat practice mode?” on the local
browser launcher. Starting point `3b47b17`, bundle `v-6dba2674b8cf`. In a
fresh Chrome 159 profile the title loaded, both versioned worklet modules
resolved, the output processor registered and the Controls click opened its
page. The audio clock still read zero, state `suspended`, after both a city
click and the menu click. Parallel analysers on the two destination inputs
read silence in 35/35 title windows and 5/5 selection windows. The original
PCK's town and guns binaries, both indexes and `sound/cues.json` matched
the source byte for byte. The extra gun globs make inclusion explicit on
all four presets.

The packed shell now resumes Godot's context during input and displays a
hint while blocked. Web selects Stream so the Godot mixer and bus effects
feed the output worklet. Prepended the 32-line Wanderlust bridge to that
processor only. No vendored engine changes. The title and CLI share the same
four practice starters. Practice cannot write campaign saves or open the map;
defeat waits for restart or pause instead of starting a campaign rescue.
Returning to the title constructs a fresh crowd and restores normal saves.

`node tools/web/test.mjs` passed, including input resume, bridge fade,
crossfade and stereo tests. `sh tests/check.sh fight flow guide saves`
exited 0 (fight 165, guide 56, saves 73; the runner truncates flow output
at 200 lines). The save suite covers all four menu choices, restart, pause
after defeat, returning to title and an unchanged autosave hash. The visible
headless exit diagnostics still include four resources in use and 12/18/12
leaked objects for fight/guide/saves.

`bash tools/workshop/lint.sh`, `sh tools/web/build.sh` and
`node tools/web/check-live.mjs` passed. Local `~/Veil-browser/Play Veil.command`
now serves `v-30988d79edfb` (625 MiB, 50 pieces, PCK 828,056,248 bytes).
Removed the previous version. No push or remote deployment.

Chrome 159, 1280×720, localhost:8766, fresh profiles. A trusted city click
started the suspended context. An analyser in parallel with the worklet's
destination measured maximum 8,192-sample RMS 0.02014 at title, 0.02225
selecting Combat practice, 0.16636 during Surrounded attacks. A temporary
observer loaded via in-memory `override.cfg` confirmed `town.bin` readable,
`cues.sound` and `cues.guns` present with 203 and 46 clip groups, Stream
playback, limiter and reverb. Master, Air, World, Music, Voices and Interface
all showed signal; the observer played `bolt_open` at pause to test ReportRoom
(-9.11 dB peak). Six guards, seven moves, first hit health 150 → 143.5, armor
100 → 80.5. Enter restored both; Escape → Back to title cleared sparring,
crowd shut and save prefix. No observer files ship.

A separate run using the published page unchanged and Arrow Down as the
first gesture measured 0.02152 / 0.01881 / 0.15356 RMS for the same stages.
Zero console or WebGL errors, retries or unexpected renderer matches.
Modifier keys alone may not activate Chrome. Some silent windows remained
during scene transitions and long stalls; the bridge is time limited.
Safari and physical speaker output were not checked.

The embedded preview timed out twice and disk space temporarily fell to
1.7 GiB under swap pressure. Closed the preview and pruned regenerable
package, browser and shader caches older than three days. Held the export
until space recovered. Closed the temporary Chrome profiles; left the
pre-existing launcher server running.
