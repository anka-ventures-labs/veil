# Places

The game holds several places and shows one at a time. A place is a folder of data
under `places/`; the code that builds and runs it is the same for all. The first is
Lingzhou with Stone Ford. The second is **Last Well**, a garrison town at the edge of
the desert and the ground for Act 3.

## What belongs to a place

| File | Holds | Made by |
| --- | --- | --- |
| `places/places.json` | The ids, in the order of the story. The first is where a campaign begins | hand |
| `places/<id>/place.json` | Everything that is true of this place alone, see below | hand |
| its `plan` | Buildings, props, marks, areas, rounds, districts, plants, in the shape of `city/plan.json` | `places/<id>/plan.py` |
| its `land.folder` | `height.bin`, `land`, `cover`, `dusk_a/b.webp`, `ways.json` | `places/<id>/land.py` |
| its `far` folder | `horizon.bin`, `horizon.json`: what stands round the land to the end of sight. Empty means the first country's hills | `land.py` |
| its `navigation` and `outside` | Where people can walk, in the town and in the country | `tools/navigate.gd -- place=<id>` |
| its `story` folder | `folk`, `talks`, `gossip`, `cutscenes`.json, in the shapes of `game/story` | hand |

`places/places.gd` reads these and fills in what a `place.json` leaves out: its table
`USUAL` lists every key with a word on each. The ones that matter most:

- `streets`: the first city stands on ground of its own with a canal cut in it. A new
  place says `false`, and its land runs through under the houses. Keep the town
  itself at height 0: a few old rules of the game take the street to be there.
- `zones`: whose ground is what. `more` adds areas, an area may name its own `rank`
  (0 anybody's, 3 forbidden), `open` opens a tag for some hours, `walls` are the boxes
  whose walk is forbidden. Use the tags that clothes in `goods.json` already know
  (`barracks`, `temple`, `yamen`), and disguises work without another line.
- `travel`: where it lies on the chart, which facts open it, hours to the others,
  where one arrives and from where one sets off.

## Making one, step by step

1. **Read up and write it down.** Real plans with dimensions, the source beside the
   number, and "not checked" where there is none.
2. **The land.** Copy `places/border/land.py`. It lists level pads, roads, paths and
   forms by hand and writes the heights a metre apart. `--picture` draws a map of
   it. The walkable rectangle must be a multiple of 64 m each way. 20 seconds. Run `--import` after it: until then
   its pictures cannot be loaded, and all the ground is drawn as bare red rock.
3. **New buildings, if the look needs them.** `city/kit/fort.py` holds the 26 of the
   border. `kitenv/bin/python city/kit/build.py <names>` builds them (0.2 to 2 s each,
   a tiled gate tower 25 s), then `tools/godot.sh --headless --import`. Look at them with
   `tests/kit_views.gd -- OUT dry <type>:three:sun`. A type that repeats belongs in
   `RUNS` of `world/city.gd`; what it is made of in `STONE` or `BRICK` there.
4. **The plan.** Copy `places/border/plan.py`. It fails loudly: overlaps, chests in
   walls and rounds that meet a building are printed as faults. `--picture` draws it.
5. **Ways.** `tools/godot.sh --headless --script res://tools/navigate.gd -- place=<id>`.
   4 seconds. Again after every change of land, plan or kit.
6. **`place.json` and `places.json`.** Give `travel.open` a fact that nothing sets yet.
   Until then nobody can come there by accident, and nothing in the game says that
   there is such a place.
7. **The greybox.** New types need their size in `tests/greybox.gd`, or it cannot be tested
   without its meshes.
8. **Tests.** Copy `tests/game_border.gd`: a list of yards, halls and rooms walked into and out
   of on foot, ladders, ledges with what is seen from them, ground that holds.
   `tests/game_places.gd` runs over whatever `places.json` names second.
9. **Look at it.** `tests/place_views.gd -- OUT place=<id> street wall@18` draws named views.
   Then walk it: `sh tools/play.sh place=<id>` begins there with a full kit.

## People, missions and saves

- A row of the story that belongs to another place than the first says so:
  `"land": "border"`. That goes for missions, papers, people of the court and gossip in
  `game/story`. Rows in a place's own `story` folder get it by themselves. What does not
  say is of the first place. Elsewhere it is simply not there.
- A mission under way in one place waits while he is in another. Its marker then
  stands on the nearest stop, and the screen says "Travel to Lingzhou".
- What was set to happen `in 48` hours belongs to the place where it was set, and is
  made up for when he comes back.
- Talk in the street is `street_<id>` in the place's `talks.json`, if there is one.
- `State.LOCAL` lists what stays behind when he leaves: hideout, stashes, emptied
  chests, what the watch took, what he found on the map. The guards, the dead, the
  doors and the lamps stay too. Money, weapons, clothes and names go with him.
- Saves know the place. One from before there were places is in the first.

## Travel

Offered at a stop (`travel.leave`) once some other place is open, and from the map
(T) once he has been to both. Not while he is hunted or searched for, not with a body or a
chest in his arms, not with a friend at his side. A card shows the road while the one
place is taken down and the other built, some hours pass, and he stands on the spot that
`travel.arrive` names. Whoever would come after dark camps on the way and comes at 6:00.

Last Well is closed until the fact `place.border.open` is set. "The Border Road", the first mission of Act 3, does it.

The missions of a place stand in `game/story/missions.json` with `"land"`, their stages in `scenes.json`, their ways in `options.json`.
What is said and shown there, endings too, lies in the place's own `story` folder. Stables and horses are rows of `game/riding/places.json` with `"land"`.

## What it costs

Measured on 25 December 2026, headless, on a shared four-core Linux machine. **No M2 has
seen it yet**: nothing is known there of frames, of video memory, or of how long the
pictures take to load. `tests/game_pace.gd` measures frames.

| | Lingzhou | Last Well |
| --- | --- | --- |
| Buildings and pieces in the plan | 1,494 | 912 |
| World built, first time in a run | 4.6 s | 1.9 s |
| World built, again | 2.2 s | 1.5 s |
| Whole change of place with its people, machine busy with three other jobs | 8 to 13 s | 4 to 6 s |
| Memory after eight changes, headless | | 1,360 MB before, 1,362 MB after |
| New files | | 6 MB of land, 16 MB of buildings, 1 MB of plan and ways |

Making Last Well took a few hours of machine work from the first line to the last test,
counting what it took to make the game able to hold a second place. The land and the plan are
quick. Looking and correcting is what takes time.
