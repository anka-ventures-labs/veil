# What goes back to Atum World

The owner's word, 25 December: when the current round is built, look back to the last
time anything was given back and send everything reusable as one batch.

**Sent on 1 January 2027: the speed work** (Atum World pull request 142): `people/passes.gd`,
`web/own.mjs`, `web/horizon.js`, `web/probe.js`, `lab/glyphs.gd`, and the order of work in its
playbook. Veil keeps its own copies until it pins a commit that has them. Theirs are the better
ones since a review: `people/blend_bake.gd` here tells materials apart by a list of fields, which
was right for all 307 pairs of surfaces that Veil joins and would not be for every new figure.

**Everything else: never yet.** Veil has taken from Atum World (`engine.lock.json`), so the rest
of the batch covers the whole game. Checked against `main` at `9733dd1` (it stands at `4bda8bc` now, look again): its change
log and system table name nothing from here.

Rules there (`AGENTS.md` 3, `README.md` "Contributing from a game"): general code without names
of the place, a test on invented data, a second use unlike the first, cost, limits, a README, a line in the
change log, lessons that cost more than an hour. Then Veil pins that commit and drops its copy.

| What | Here | What must change on the way |
| --- | --- | --- |
| Conditions and results in plain words, missions, ways per target | `game/story.gd`, `game/missions.gd` | The words that ask the world come from the game |
| Guidance: marker, light, minimap, tracker, one next step | `game/guide.gd`, `game/beacon.gd`, `ui/minimap.gd` | Kinds of goal as a table |
| The test that does every step of every mission, a day late | `tests/game_ways.gd` | Hands over to the game how a step is done. **The most useful of all** |
| Watched scenes and endings | `game/cinema.gd`, `cutscenes.json`, `endings.json` | Cast from any figure. The shapes of scene as a tool |
| Blows that land, taught strings of keys, the grab | `game/player/fight.gd`, `grab.gd`, `streak.gd`, `moves.json` | Settle with `reacting` and the open pull request 66 first: both say what a blow does to whom |
| Fighting motions from a few poses | `people/fight.gd` | Bone names of the shared skeleton |
| Riding: ground without a stumble, a way round what is slim, fright, getting on and off, the whistle, stables | `game/riding/`, `people/ride.gd` | Theft and brands ask the watch of this game. `places.json` stays here |
| What people think of him | `game/people/regard.gd` | Nearly general already. "Told", "wife" and the like are this game's |
| Guards who see, hear, tell one another and forget | `game/watch/` | Large. Wards and drums stay here |
| Clothes that hide, and why not | `game/disguise.gd`, `ui/trouble.gd` | The reasons as a table |
| Talk that is overheard, people with hours of their own | `game/people/gossip.gd`, `court.gd` | Places come from the game |
| Several places in one game: what stays behind, travel, saves, a place as a folder of data | `places/`, docs/PLACES.md | Nearly general already |
| Hours that are kept: no marker, no way and nobody there outside of them | `Missions.shut`, `tests/game_hours.gd` | With the missions |
| Stars that go out one by one, and faster in hiding | `game/watch/watch.gd`, `heat`, `cooling` | With the watch |
| Pictures, motions and suites on a machine without a screen, and building in several folders at once | `tools/workshop/` | Into the playbook, with its README |
| How an Act is built | `docs/ACTS.md` | The rule of an Act goes into the playbook, not the five |

## Lessons for LESSONS.md

- A test that asks whether something was called does not say that it can be seen or heard. Kicks raised
  an error in every picture and in no headless test, because drawing was skipped there.
- Do every step of every mission by a test, and let a day pass first. It named 22 of 119 steps at first, some of them the fault of the test, that a check
  of the markers alone had passed.
- Look at a fight ten pictures a second. Single pictures hide what is wrong with it.
- A key has one meaning in a fight.
- A pose worked out from the thing itself (saddle, stirrup, rein) fits every size of horse. A recorded one fits one.
- New things in the world must roll dice of their own, or a test elsewhere that hangs on chance changes its mind.
- The meter that says how dangerous it is must ask the same thing that decides it.
- A scene is written in the frame of a place, and drawn before it is believed.
- Something that has just ended and something that looks every second whether it is there must not both decide on it: a captain who had left stood there again.
- After a merge compare what each side changed with what the merge has of it. Four settings once fell out of one JSON file, and nothing but a played mission noticed.
