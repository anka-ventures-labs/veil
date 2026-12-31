# The game systems

How `game/` and `ui/` fit together, for whoever takes them over. What the game
is for is in [DESIGN.md](DESIGN.md). The interfaces to the city and the people
are in [ARCHITECTURE.md](ARCHITECTURE.md).

`main.tscn` runs `game/main.gd`. It uses `world/world.gd` once
`city/navigation.res` has been baked, and `tests/greybox.gd`, the same city in
plain boxes, until then.

## Where things are

| File | Job |
|---|---|
| `game/main.gd` | Puts it together: campaign, frame order, pages, talk, and what follows from a death |
| `game/state.gd` | Everything a campaign remembers |
| `game/story.gd`, `game/story/*.json` | Conditions and results in short words, and all the prose. See [STORY.md](STORY.md) |
| `game/missions.gd` | Which missions are open, their steps, what follows |
| `game/acts.gd`, `ui/act_card.gd` | Acts: how far one is, who their boss is, how one ends, and the title and card of each |
| `game/scenes.gd` | People put on a stage for a mission, friends who walk along, their talk on the way |
| `game/cinema.gd` | Scenes that are watched: shots, cast, camera |
| `game/sets/cutaways.gd` | Close views of a thing inside a shot of the opening, as shares (0 to 1) of that shot, so they keep step when a line gets longer |
| `places/` | The places, one folder of data each, and `travel.gd`, which goes from one to another. See [PLACES.md](PLACES.md) |
| `game/legend.gd` | How feared and how known the Ghost is |
| `game/saves.gd` | Three slots and an autosave. Writes beside the old file, swaps, keeps the one before |
| `game/controls.gd`, `settings.gd` | Actions, keys, gamepad, rebinding. Picture, sound, difficulty |
| `game/cues.gd` | Every sound by name. Plays `sound/sound.gd` when its recordings exist, rough synthetic ones until then |
| `game/marks.gd`, `zones.gd` | Places to use, and what ground is open to whom at what hour |
| `game/disguise.gd` | How wrong the player looks, 0 to 1, and why |
| `game/economy.gd` | Prices and recipes from `goods.json` |
| `game/player/` | Body, camera, the two guns (`rifle.gd`), the hands and models that hold them (`held.gd`), throwing, reach |
| `game/people/` | Walkers and their paths, townspeople, the six and the friends, overheard talk, remarks, bodies |
| `game/watch/` | Eyes and ears as numbers, one guard's mind, the watch as a whole, crossbow bolts. `climbs.gd`: ways up a ladder or onto a low roof and who may take them. `hunt.gd`: the search after a shot, and places remembered |
| `game/player/bow.gd` | The crossbow, its bolts, and the knife when it is thrown |
| `game/chests.gd` | Chests that can be carried, hide a body, or be made a safehouse with a stash |
| `game/story/options.json` | Every way to deal with somebody, step by step |
| `game/riding/` | Horses. `riding.gd` getting on and off, the keys in the saddle, stealing, the whistle, saves. `steed.gd` one horse: ground, walls, fright, breath. `stalls.gd` stables and travel. `road.gd` those who ride past, and mounted guards. `company.gd` somebody of the story who rides along. `cart.gd`. `places.json` where all of it stands |
| `people/ride.gd` | How one sits on a horse and gets on it, worked out from its saddle, stirrups and reins |
| `game/people/spoils.gd` | What somebody who is down has on him, fixed for each person |
| `people/tumble.gd` | How a body falls: sixteen points on sticks, then the bones laid along them |
| `game/sets/hands.gd` | Hands on things in filmed scenes, from the thing to the hand: `grip` a bar, `lay` a palm, `lap`, `ease`. An open hand (`OPEN`) and one at rest (`LOOSE`) are counted from the modelled one, with all four fingers turned nearly alike |
| `game/sets/drop.gd` | Eli from the flash to the title: in his seat without a seat, the fall, the calls, the storm over him. Keys on one timeline over the shots `drop`, `danny`, `empty` |
| `game/player/grab.gd` | An arm round somebody's neck, and what then becomes of him |
| `game/people/sites.gd` | Where people stand together: stalls, queues, a storyteller, prayer |
| `ui/stealth.gd` | Light and the last footstep, on the screen |
| `ui/interface.gd` | Which page is up, and input to it |
| `ui/artifact.gd` | A paper as the thing it is: notebook, edict, ledger, contract, drawing or letter, for the reader and the leaf of papers |
| `ui/hud.gd`, `page.gd`, `pages.gd`, `book.gd` | Play view; a page of choices; what each page offers; map, dossiers and papers |

## The pause hub

In a campaign, Pause opens System the first time and then the most recent tab.
Q and E, LB and RB, or the tab names move between Map, Missions, Inventory,
People, Papers, Lessons, Controls, Settings and System. Right click, Escape,
B or Back step out. The shortcuts M, J, I, O, B, K and ? still open the map,
journal, bag, clothes, crafting, lessons and controls directly. These are
defaults. Field actions can be reassigned. Menu navigation stays fixed, so a
lost binding cannot lock the player out. The title and practice menus keep
their own, smaller set of choices.

- **Map.** Drag, use WASD or move the left stick. Zoom at the pointer with the
  wheel, use + and −, pinch or use the triggers. Search with /, X or a tap.
  Arrow keys or the D-pad browse results and filters. Enter or A jumps to the
  selected result. Click, tap, Space or R3 marks a spot. Delete or Clear
  marker goes back to the mission. Tab, L3 or the close button folds the
  search panel away. L or Legend reveals the symbols. With the list folded,
  D-pad up opens the legend and Down clears the marker. Field lists nearby
  cover, drums and ladders. Searching for them works in All too. Equal names
  share one result at the nearest known position. Travel opens the existing journey picker
  with T, Y or a tap. The same stops, costs and refusals apply.
- **Missions.** Active includes the followed mission and work already underway.
  Available lists other eligible missions still at their first step. The
  engine starts these automatically. Done is the journal of completed work.
  A tick marks each finished step. The next stop shows the current objective,
  the district and the person if met or named in the objective. Only explicit, unconditional
  coin payouts appear. Choices with a possible deduction omit the amount.
  Choose a way by number, with Y or by selecting its button. Show on map
  follows the current step, accounting for the chosen way, hours and travel.
- **Inventory.** Tab, X or a category name changes category. Select a tile to
  compare it with the current equipment. Enter or A uses it. Delete or Y
  drops a droppable weapon. P, R3 or the slot button makes a blade, grenade
  or lure first in its existing sector. Repeated presses still cycle through
  owned items. The preference is per machine.
- **People.** You holds the player’s standing, fear and renown. Other names appear after meeting someone or forming a bond. A still
  portrait uses the actor's role and seed. The dossier lists regard, known
  interests, recent conversation and relevant business. Show on map follows
  the person while present. Targets keeps the evidence for each known case.
- **Papers and Lessons.** Papers opens the same artifact reader used in the
  street. Closing a paper returns to its row. Lessons keeps the original six
  sections and search. Only visits to the required pages advance the fieldbook
  lesson. The old book indices are deliberately separate from tab order.
- **Controls.** Select one action and press a new keyboard, mouse or gamepad
  input. If another action uses it, review the conflict and either move it or
  cancel. Existing intentional pairs, such as aim and counter, keep sharing.
  Reset one action with Delete or X, or all actions with Home or Y. Escape
  remains a pause binding. The two binding lists, look migration flag, quick
  slots, HUD and subtitle sizes live in `user://settings.cfg`. An old file
  without a value keeps the default. Campaign saves use the original tracking
  fields and require no migration.
- **HUD.** The minimap moves above the left thumb on touch screens. Nearby
  speech wraps on a dark plate. Settings offers HUD and subtitle sizes under
  Help on the screen. Sound and words keeps the subtitle switch. The district
  name has its own shade, a fight suppresses waypoint notices and touch
  lessons take precedence over notices.

The full map opens at street level on the player. Returning to a tab without
walking away keeps its view. The map temporarily disables the 3D viewport
underneath its opaque surface. Every exit restores the previous drawing mode.
Label placement reserves the floating panels, icons and the full ascent and
descent of each name. On touch, tap a tab or swipe a list directly. At
844×390 the landscape canvas uses at least 25 design points for type and
92 for touch targets in the hub. For longer descriptions use the wheel,
Page Up / Page Down, the right stick or a vertical swipe in the detail column.

`ui/interface.gd` owns navigation and the selected row. `ui/book.gd` snapshots
searchable entries on map entry and retains the clipped ground drawing until
the place or discovery set changes. Only its transform moves during a pan.
The route, markers and minimap all use `game.guide`. `ui/portrait.gd` draws
once per change of sitter. `game/controls.gd` installs InputMap actions and
formats help. `InputView` in main keeps the original analogue stick response
until a camera axis is edited, then uses the mapped look actions.

Run `sh tests/check.sh hub guide fieldbook touch` for focused checks. For the
visual matrix, run the following with the project Godot wrapper.

    bash tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/ui_views.gd -- "$PWD/docs/pictures/ui" world

Add `wide` after `world` and use a temporary output directory for the 1440p
and ultrawide checks. Use `phone` to draw only the touch viewport, and append
one or more labels such as `system combat scene` to limit output. Portrait
phones retain the game's rotate-to-landscape screen. The GitHub boxes 3 job
includes the hub suite alongside the fieldbook and touch checks.

### Frame study

Apple M2, 8 GB, desktop Medium, 1920×1080 SubViewport with normal Medium 3D
resolution scaling. Times in milliseconds per frame, lower is better.
Each arrow compares `6ec4853` with the revised HUD and minimap (`4f11016`).
The game and benchmark were rendered, with no vsync. The full city uses
Forward+ via Metal. The OpenGL comparison uses the same greybox for both
revisions. See the limits below before comparing rows.

| Scene and renderer | View | Mean | Median | 95th percentile |
| --- | --- | --- | --- | --- |
| City, Forward+ | In play | 25.46 → 19.09 | 19.66 → 18.43 | 32.62 → 20.24 |
| City, Forward+ | Map pan and zoom | 22.20 → 6.28 | 20.57 → 6.39 | 27.70 → 7.15 |
| Greybox, gl_compatibility | In play | 36.06 → 35.96 | 34.79 → 34.55 | 41.43 → 41.95 |
| Greybox, gl_compatibility | Map pan and zoom | 45.74 → 10.37 | 43.84 → 10.24 | 57.43 → 11.65 |

The script uses the same seed, market camera yaw sweep and map transforms on
both revisions. Use the absolute path of the current `tests/ui_pace.gd` for
both runs. Set `VEIL_GODOT_PROJECT` to the prepared baseline project to time
the previous version, and leave it unset to time this branch.

    bash tools/godot.sh --rendering-method forward_plus --fixed-fps 60 --audio-driver Dummy --script "$PWD/tests/ui_pace.gd"
    bash tools/godot.sh --rendering-method gl_compatibility --fixed-fps 60 --audio-driver Dummy --script "$PWD/tests/ui_pace.gd" -- greybox steady

Forward+ measured 60 frames after 20 warmup frames. The original city result
included a 262 ms frame in play. A first 60-frame OpenGL run on the greybox
recorded a 514 ms hitch in play, so both sides were measured with `steady`
(90 warmup frames and 240 measured). The compatibility HUD means are close,
with a slightly slower 95th percentile. Small differences on the shared host
may be noise. The map skips rendering the hidden 3D city, and the minimap
batches its projected buildings into one draw command per neighbourhood.

The full-city OpenGL baseline produced texture conversion and shader instance
limit errors before the host restarted. Its timing was unavailable. OpenGL
numbers cover the desktop compatibility backend with real game logic and
characters on simplified scenery. Browser WebGL2, phones and the full city on
OpenGL remain unmeasured. Metal logged a particle shader RID at shutdown on
both revisions.

### UI captures

Each row links the same view at 1280×720, 1920×1080 and 844×390. The phone
uses the landscape touch layer. The captures use Low quality in the real city.
Four more phone views show the [folded list](pictures/ui/844-town.jpg),
[legend](pictures/ui/844-legend.jpg), [nearest cover](pictures/ui/844-field.jpg)
and [personal standing](pictures/ui/844-standing.jpg). Add `examples` to the
capture arguments to render those four views separately.

| View | 720p | 1080p | Phone |
| --- | --- | --- | --- |
| Map | [1280](pictures/ui/1280-map.jpg) | [1920](pictures/ui/1920-map.jpg) | [844](pictures/ui/844-map.jpg) |
| Missions | [1280](pictures/ui/1280-missions.jpg) | [1920](pictures/ui/1920-missions.jpg) | [844](pictures/ui/844-missions.jpg) |
| Inventory | [1280](pictures/ui/1280-inventory.jpg) | [1920](pictures/ui/1920-inventory.jpg) | [844](pictures/ui/844-inventory.jpg) |
| People | [1280](pictures/ui/1280-people.jpg) | [1920](pictures/ui/1920-people.jpg) | [844](pictures/ui/844-people.jpg) |
| Papers | [1280](pictures/ui/1280-papers.jpg) | [1920](pictures/ui/1920-papers.jpg) | [844](pictures/ui/844-papers.jpg) |
| Lessons | [1280](pictures/ui/1280-lessons.jpg) | [1920](pictures/ui/1920-lessons.jpg) | [844](pictures/ui/844-lessons.jpg) |
| Controls | [1280](pictures/ui/1280-controls.jpg) | [1920](pictures/ui/1920-controls.jpg) | [844](pictures/ui/844-controls.jpg) |
| Settings | [1280](pictures/ui/1280-settings.jpg) | [1920](pictures/ui/1920-settings.jpg) | [844](pictures/ui/844-settings.jpg) |
| System | [1280](pictures/ui/1280-system.jpg) | [1920](pictures/ui/1920-system.jpg) | [844](pictures/ui/844-system.jpg) |
| Play | [1280](pictures/ui/1280-play.jpg) | [1920](pictures/ui/1920-play.jpg) | [844](pictures/ui/844-play.jpg) |
| Combat | [1280](pictures/ui/1280-combat.jpg) | [1920](pictures/ui/1920-combat.jpg) | [844](pictures/ui/844-combat.jpg) |
| Dialogue | [1280](pictures/ui/1280-dialogue.jpg) | [1920](pictures/ui/1920-dialogue.jpg) | [844](pictures/ui/844-dialogue.jpg) |
| Scene | [1280](pictures/ui/1280-scene.jpg) | [1920](pictures/ui/1920-scene.jpg) | [844](pictures/ui/844-scene.jpg) |

## How it runs

Everything that decides or moves runs in `_physics_process` of `main.gd`, in
one order. Guards near the player think eight times a second, far ones once.
Two paths are found each frame. People further than 90 m move in steps of six
frames.

- **Being seen.** `Senses.sight` (distance, light, posture, speed, angle) times
  how much of the body shows, times `disguise.offence`, fills each guard's
  meter. At 0.35 the guard is curious. Full, they challenge, or attack if the
  offence is 0.68 or more. An offence near 0 never fills it, so clothes matter
  more than cover.
- **Noise.** `watch.noise(at, metres, kind)` for everything but shots.
  `watch.shot(from, to)` is separate: guards near the rifle hear where it stood,
  guards under the bullet hear the crack and look in the wrong place.
- **Alarm.** One guard runs for the ward's drum. Beaten, it brings others from
  the barracks on foot and lasts 100 s of quiet. A second ward, the palace or
  the barracks makes it the whole city, 260 s. Nobody hunting the player within
  16 m turns away to run.
- **Who carries what.** Most of the guards fight hand to hand. A crossbow goes
  to one in three of those who stand higher than 3.5 m, one in six of the posts
  on the ground, the third man of a round, the second of two on a wall, and one
  in five of those called out (`BOWS_UP`, `BOWS_BELOW`, `_beat`, `_turn_out`).
- **Masters of the inner court.** `guard.master`, role `palace_master`. Grit 250
  (a guard has 100, a captain 170), never a crossbow, 5.6 m/s when he closes in,
  three quarters of the usual wait between strokes. He turns the second light
  stroke, steel too, pushes the player back and answers. Half his strokes may be
  red, never two in a row. Above half his grit he brushes off a clinch and keeps
  his sword. A heavy blow, a parry, a throw while he reels, a wall, a hand from
  behind and a gun all work on him as on a captain. Where they stand: `masters`
  in `place.json`, or `MASTERS` in `watch.gd`.
- **Up after him.** `guard.go()` finds out by itself that a place needs
  climbing. Two may be on their way up one ladder, one on the rungs; blades wait
  4.5 m from its foot, bows 9 to 13 m off with the top in view. Roofs up to
  4.4 m over the ground are climbed with a leg up. The shops' upper roofs are not.
- **After a shot.** Up to twelve of those who heard it go back along its line in
  twos and threes, one stretch of 35 m after another, out to 450 m. The line is
  5 to 14 degrees wrong, and better with each round from the same place. Where the
  walkable map ends they look out from its edge and go on. Two uses of a
  perch within a day or so put two men by it, taken off the nearest rounds.
- **Being taken.** `watch.taken()` holds the rules. `state.evidence` says what lies
  in which strongroom; `watch.seized("rifle")` is asked before it is drawn.
- **Time.** `watch.pass_hours()` runs the drum, the wariness of a ward
  (`unrest`, in hours) and remembered perches down by the clock, and lets bodies be
  found. `forget_all()` wipes the hunt and is for tests.
- **People.** At most 64 of the streets, plus overheard talk, 70 in all. Fields near the player
  are served first and fuller. Most stand in groups. `disguise.degree` is how
  well he goes under, 0 to 1; from 0.6 on he is `blended`.
- **Talk of the ghost.** Everything in `watch/` asks `watch.legend("fear")` and
  `("known")`, which are 0 where there is no `game.legend`.
- **Hours.** One second is one minute. Curfew 19 to 5. Yamen yard open 14 to 17,
  the temple's east court and the gardens 5 to 19.

## Story data

The words for conditions and results are listed at the top of `game/story.gd`.
A fact is any string. Code itself sets `did.*`, `seen.<who>`,
`captive.<who>`, `cut.<drum>`, `key.<ground>`, `tally.clean`, `tally.many`,
`cracked`, `boat.leaving` and `lantern_pass`.

In a talk the first of `open` whose `when` holds is used, so a line without a
condition belongs last. In `epilogue.json` the first that holds in each group
is told.

### Who is who

`cards.json` holds the small card under a person the first time they appear, by
the name the game shows: `"Eli Tang": {"age": 26, "role": "Sniper"}`. Somebody
who is not in it gets no card. `ui/intro.gd` shows one at a time for 2.7 s, in
every scene of `cutscenes.json`, `endings.json` and the rest of the films as
soon as a face is near, lit from the front and stays in the picture, and in the
open game at the first talk. It follows the person, keeps off faces, words and
keys, and is said again if a cut took it away at once. A scene can say when
instead, with `"intro": {tag: second}` in a shot; then that whole scene goes by
what its shots say. Who has been introduced is saved (`introduced`); a save from
before this takes everybody as known. `sh tests/check.sh cards`.

### Papers

A row of `papers.json` keeps three voices apart: `text` is only what is written on the thing, `about`
says where it was found and is shown above it, and `eli` is what he makes of it, in his own box below.
`kind`, `visual`, `labels`, `seal`, `thumbprint`, `sign`, `columns`, `rows`, `heading`, `stock`, `ribbon` and
`burnt` say how it looks; the head of `ui/artifact.gd` lists what each may be. A row without `kind`
is dressed by `GUESS` there; once a row has `kind`, nothing more is guessed about its look, so it names
its seal and drawing too. A row without `eli` has the words after "What this proves:" or "Note (Eli):"
taken for his. `tests/game_guide.gd` draws every one.

## Tests

    sh tests/check.sh              # all, about two minutes on an M2
    sh tests/check.sh watch story  # some
    PLACE=world sh tests/check.sh  # in the real city instead of the greybox

Each suite is its own process with its own home directory, so real saves are
never touched. `tests/game_lab.gd` is the bench they share.  To look at every page
at 1280 by 720, without a window:

    tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/game_views.gd -- OUT [big] [world] [page ...]

`big` is the worst case for room: largest text, everything known, gamepad.

Measured in the greybox, headless, on a busy M2: 1.4 to 1.6 ms a frame on
average with 61 to 66 guards and 58 townspeople, against a budget of
4 ms. The worst single frames took 8 to 22 ms. Why has not been traced.

## Hands

The input timings live in `game/player/fight.gd`. The suites `fight`, `street`
and `revision` exercise hand combat, grabs and the transition into encounters.

| Input with empty hands | Action |
| --- | --- |
| Left mouse | Strike in the movement direction. Each buffered press retains the direction it had when pressed. Aim away from a lock to switch targets. |
| R | Kick through a guard or complete a learned combination. |
| Q | Make a quick cut with the knife. This can kill. Follow with R for a shoulder strike. |
| C (LT) | Tap to counter an ordinary blow. Hold to guard and release to recover balance. On Ghost one press can turn aside two blows in range. A counter in the last 0.30 seconds breaks balance. |
| Space (A) | Step aside or vault past an opponent. Dodge red attacks. The final 0.34 seconds open a 0.95 second opportunity to strike back. A riposte can drive the attacker into a wall or another guard. |
| E | Finish a staggered opponent. Eight charge points allow a standing finisher. A completed knockout restores 12 health. |
| F | During a combo, trap the arm. Follow with left mouse for an elbow, R for a knee, Q for a cut or F for a hip throw. From rest, approach from behind for a reliable hold. |

With a sword or a spear in the hand, E plays one of three finishers for that
weapon. Distance picks the first and they rotate after that. A leap needs about
3.4 m of headroom and a turn about 1.2 m on every side. Where neither fits, he
ends it with a plain thrust.

A missed counter keeps your feet on the ground. Right mouse still aims or
guards. Crouch with Option on macOS or Alt on other keyboards. You can change
the bindings in Controls.

After two points, time a single press in the last 0.10 seconds of recovery
or the next 0.24 seconds to earn double points. At three points, lunges
can cover up to six additional metres. Missing, taking a hit or waiting three
seconds breaks the chain. Some recovery time is still required between blows.
A finisher only spends its charge when the selected target is hit.

The crowd camera pulls back as additional attackers approach. The shapes over
the guards warn of a strike. The button and countdown appear as soon as you
can respond. `Fight.read_attack` uses the same rules as the button press.
It sets `fight.cue` for both the HUD and the slowdown. Turning slow motion
off leaves the button and countdown visible. Fight lighting can be disabled independently. The windows above use game time.

## Hours

A step with `open` can be done in those hours only. `Missions.shut` is true until 90 minutes before: no marker,
no way, and the first choice of waiting is until then. Whoever is to be met is not there outside of them
(`folk.json`, `away`), and stages are taken down (`Scenes.dismiss`). `tests/game_hours.gd` tries them all.

## One star

`heat()` says why. A search has a `cause` and counts only if it is `about_him`: a guard who misses his partner looks for
him once and is no suspicion. Guards who are listened to for a mission are `engrossed`, and nobody questions
somebody who stands and listens (`Gossip.listens`).

## Stars that go out

`Watch._raw` says how bad it is, `heat()` what is shown: from the moment they lose him the stars go out one by one with the bar
(`_peak`, `_whole`), and with each the farthest searchers go home. `cooling()` is how fast: 2 when nobody's eyes are on him, 3 in hay,
barrel or chest, 4 at home. Hidden, Z works while they still hunt, and its first row waits until it is over.

## Two whistles

H calls the horse, L lures a guard. In a walled court the horse comes in to the nearest open ground; it never enters a house.
A watchtower has one way up, its ladder (`Player.only_by_ladder`).

## Lying low

`Watch.sheltered`: in the trunk of a safehouse, at the hideout or with the Tians, and nobody who looks for
him has it in mind. Then all of it runs out four times as fast. Who saw him climb in comes and pulls him out.
Taken, he wakes at whichever of farm, hideout and safehouses is nearest.

## Bodies that are found

`Bodies.find` takes all within 25 m as one find. It is news, with stars, a runner and a
wary ward, only if that body was not there yet when they last found one in the ward and has
lain for less than 300 s. Sleepers are shaken awake; the dead are carried away 60 s later, out of the
player's sight. People of the story are left lying, because of what they carry.

## Horses

- **On it.** `player.doing` is `"ride"` and `riding.ride()` takes the place of his legs. `player.global_position` hangs
  0.93 m under the pelvis, so whatever asks for his eye or his chest is right without knowing about horses. `player.able()` says
  that the hands are free, on foot or in the saddle.
- **The pose** is not a motion. `person.seat` is a function that says for every picture where pelvis, wrists and ankles are in
  the world, and `person._sits` lays the bones along it. `Ride.climb` is getting on, and the same backwards is getting off.
- **Ground.** A steed stands on two pillars that hang 0.55 m over the ground, and its height is asked with rays. `_see_ahead`
  looks for walls, edges, water and porches, and it brakes by itself; `_way_round` takes it round a trunk or a post.
  `reset()` puts it back where it last stood free; the pause page has it too.
- **Fright** is loudness less nerve. Nerve is the kind's own and 0.55 of trust. Trust grows with metres ridden, food and grooming.
- **Theft.** `riding.theft` tells the watch and whoever stands by. `known_at` is when the brand is known; from then on
  `disguise.reasons` names it, until the smith of a stable has been paid.
- **On foot against a rider.** Guards run to where he will be, set their spears when he comes at them, and pull him down if he
  stands still and is hit twice. After nine seconds of a chase two mounted men come (`road.posse`).
- **Walkers on horses** are walkers: `riding.seat(who, steed)` puts the horse under them and `steed.paces` turns a pace on foot into a gait.
- **For missions:** a step may have `horse` {name, kind, at}, which is then his, and `rides` {who, kind, from, to, race} or
  {who, stand}. Marks are `{"horse": true}` and `{"stable": id}`. Deeds: `do horse gift pony stable_ford Cloud`, `do horse off`.
- **Pictures:** `tests/riding_views.gd`. **Played with the keys:** `tests/game_riding.gd`, some of it by name: `-- world _gaits _arms`.

## How a mission ends

A step with a `milestone` queues an outcome scene when that step begins.
Completion uses the mission id in the same lookup. `Cinema.ending` selects
the first matching `ends` entry with a valid cast and follows its `next` chain.
The player must be clear of pursuit for the queue to run. Saved games retain
pending scene ids. A tale with `epilogue` opens the consequences on its last page.

## How an Act ends

An Act is over when its last main mission is done, whichever that was. After the ending of the mission come the scenes
that `ends` "act 1", then the card, then the title of the next Act. `acts.closing()` lists them, also after loading if
the card was never turned. In an ending `next` is one scene or page, or a list; each comes if its `when` holds.

- **A boss** is an actor with `boss` and `grit` in `scenes.json`: his strength is shown at the top, and half beaten he
  pulls himself together once and calls for the others. `acts` in `missions.json` says how he can end, for the
  card that comes at once ("won" or "lost").
- **Ways** in `options.json` go by `mission/step` for somebody who only stands on a stage. `tag` in a mark means one of
  that stage, `past` makes a step unnecessary, and `leaves` on a stage puts the time that is left on the screen.
- **Order.** `begin` in the data goes through `Missions.lead_on`: whoever has a main mission of an earlier Act still to do, or has done
  the next one already, is sent to the first that is left. `tests/game_acts.gd` plays old saves through to the storm.
- **On a stage** (`scenes.json`) an actor may also have: `role`, his looks. `steed`, the horse he sits on. `alone`: the watch has nothing to
  do with him, so that robbers and duels bring no stars. `attacks`: from so many metres he comes by himself. `by`: he only stands there. `as`: he takes the
  place of somebody of the story, who is then nowhere else. `then` {dead, out}: what follows when he falls. A stage may have `flees`, a way for whoever `runs`,
  `meets`, a scene when one comes near, and `straw`: a blade from the saddle breaks it.
- **In another place** a mission begins when he gets there: what its step sets going waits in `missions.waits`.
- **`horse`** on a step with `bring`: it stands there wherever he left it. `off` and `turn` are in the frame of `at`, a stable or any place.
- **Friends.** `friends` in a `place.json` says from when on nobody minds him on whose ground.
- **Scenes in a real place.** Whoever stands before the camera and is not in the scene is out of sight until it is over
  (`Cinema._step_aside`). `game_endings.gd` holds that nobody of the cast hides the one who speaks.

## What people think of him

`game/people/regard.gd` and `game/story/regards.json`: -5 to 10 for everybody with a name,
kept in `state.bonds`. In a talk it is the choice "(Personal)". One present, one talk and
one flirt in 480 seconds each. He may be with several; one who hears of another from
somebody else takes it badly, one who hears it from him does not. `after` names the mission that comes before courting and before
what she does for him. Killing somebody
innocent costs one with everybody he has met.

## Known gaps

- Only the owner has played it by hand, on an M2 laptop. Balance is a first guess.
- New people speak in subtitles over a murmur. There are no recordings of them.
- `tests/game_campaign.gd` plays every main mission, but takes the shortest way through
  acts 2 to 4. That each place can be got into is held by `tests/game_breakin.gd`.
- Bodies are hidden in hay, chests and the canal. "Behind a door" only works as
  any wall does: out of sight.

## The guns

`game.rifle` is whichever gun is in hand: `which` is `rifle` or `pistol`, and `gun`,
`aim`, `sheet`, `kick` are that one's. All numbers are in `GUNS` of `game/player/rifle.gd`,
laid over Atum World's data sheets.

- **Having them.** Neither is there until the facts `has.rifle` and `has.pistol`.
  Rounds lie in the bag as `rounds` and `pistol`, those in the guns are `state.loaded`
  and `state.sidearm`. A campaign saved before there were two guns gets `has.rifle`.
- **Trigger.** `pull()` and `let_go()`; `fire()` is both. The bolt is worked 0.22 s after
  the trigger is let go, so one can hold it and watch the hit through the scope.
- **Rest.** Something solid 0.1 to 0.65 m below the eye, just ahead, steadies the gun.
- **Used on the very spot.** Whatever is sat on, climbed, searched or prayed at goes through
  `Player.step_to`: he walks the last step, turns, and only then does it. `Player.heading` keeps the body
  there while the view goes round. On a ladder the motion goes by the height above its foot (`rung_from`),
  not by the clock. `guide_views.gd places` draws it from the side.
- **Climbing.** `_free_way` asks whether there is room over his head all the way up and over. Without it one
  climbs through vaults.
- **Who saw it.** `Watch.witnessed` runs at every kill and blow. A guard who saw it comes at once and counts
  three or four stars. People run, or run to a guard (`tellers`), and only when one gets there is it two.
  `Watch.eyes` counts who can see the player now.
- **Where to.** Everything that shows the way asks `Missions.now` and not `step_of`: it knows the way that was
  chosen in `options.json`, and where one has to stand (`stand`, `vantage`). `vantage <perch> <whom>` holds
  on the very spot or with a clear line. Four metres off Kiln Knoll the city wall is in the way.
  `Guide.objects` is what gets an edge of gold and brackets.
- **Sounds.** A cue that is not in `sound/cues.json` was silence. Such cues are made in `cues.gd`, and
  `game_street.gd` checks that there are no others.
- **Trouble.** `Disguise.verdict` says what a guard would do who saw the player now: nothing, look twice,
  stop him, attack. `reasons` holds why and what helps. `Watch.heat` is how hard they are after him, 0 to 5
  stars, and how long until it is over. `ui/trouble.gd` draws both, and ? and ! over the guards' heads.
- **Combat inputs** are listed under [Hands](#hands). Live targets use `reach.grip`.
  Body interactions use `reach.use` and disappear during nearby pursuit.
- **The view of a fight.** `View._brawl` stands `ASIDE` off the line between the two, so that nobody hides
  the other. `guide_views.gd strip` draws a fight ten times a second: look at it after touching any of this.
- **Health.** `State.FULL` is 150. Two thirds come back by themselves. How many guards strike at the same
  time is `crowd` in `Settings.LEVELS`.
- **Uniforms.** A guard's coat is never the one they look for: `Disguise.describe` passes over it. Other
  clothes are known for four minutes, or a day after a beating, and for no longer than the next night's sleep.
- **What is lost.** A beating costs guns, blades, ammunition and grenades, and half the coin over five. The
  knife, binoculars, food and medicine stay. `taken_back` is then followed by itself, and afterwards
  whichever mission was followed before.
- **Missions against the clock.** `limit` names the row in `state.later` that ends a mission; `open` on a
  step gives the hours it can be done in. `Missions.clock` puts both into words for the tracker and the log.
- **Seen.** `shows()` is the distance in metres at which somebody sees that he is
  armed: 0 with empty hands, INF with the rifle, 9 with the pistol lowered, 25 aimed.
- **Heard.** The rifle through `watch.shot` and `crowd.shot`. The pistol at 18 m, half
  that through a wall. Its first round in the body only staggers a guard.
- **Pictures** without a graphics card: `tests/arms_views.gd`.

## Where a mission goes on

`Guide.goal` says the very spot, what is done there and from how near; `game/beacon.gd` stands a light and a
ring on it, gold, and green once he is inside; `Reach.wanted` puts that before a bench or a gate beside it.
`tests/game_ways.gd` goes to every spot, of every step, of every way of every mission, and does what is asked.
It must pass whenever a mission is written: a mark is a `who`, `paper`, `listen` (an exchange of
`gossip.json`), `stage`, `group`, `talkers`, `home`, `hideout`, `notice` or `evidence` before it is a `place`,
since the middle of a building is nowhere. Steps with nowhere to go to say `free`.

## Yunjing: what is new for the hands

- **Over the roofs.** A stage whose `flees` is "over" runs along the way that the plan knows. Laid hold of, she gives up. With `race` she waits for nobody.
- **Those who listen.** A fact can make the watch give up faster (`helpers`), or leave a door open (`left_open`), in `place.json`.
- **A boss who is three.** `shades`, `swaps` and `late` in `scenes.json`: at so much of his strength there is smoke, and they change places. The bar at the top is that of the real one.
- **Hip Throw** (R, left): over the hip and into his friends. **Dragon's Tail** (left, left, left, R). **Two Swords** (left, left, R), with a sword in the hand and a second one carried. Sai Feng teaches them for 8 coins each.
- **A silk robe** passes in the guild and the galleries by day.
