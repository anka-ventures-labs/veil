# Places

The game holds several places and shows one at a time. A place is a folder of data
under `places/`; the code that builds and runs it is the same for all. The first is
Lingzhou with Stone Ford. The second is **Last Well**, a garrison town at the edge of
the desert and the ground for Act 3. The third is **Yunjing**, the capital, with its river harbour: the
ground for Act 4.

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
- A place with streets of its own (`streets` true) says in `ground` how far its flat
  ground reaches, where water is cut into it, and which picture paves it. Yunjing does.
  `paved` and `joins` go with it, and `ways_high`, how high over it people walk.
- `plain_from`: past so many metres a block of 48 m is drawn as one plain mesh. For
  large places, see below.
- `sealed`: a gate, and the ground behind it if there is a `box`, that stay shut until a
  fact of the story holds. No men and no people are spent on it before. The map of ways
  leaves the ground out unless the row says `ways`. `left`: once open it is not barred by
  night either. The palace in Yunjing has three such rows.
- `zones`: whose ground is what. `more` adds areas, an area may name its own `rank`
  (0 anybody's, 3 forbidden), `open` opens a tag for some hours, `walls` are the boxes
  whose walk is forbidden, `roofs` where nobody minds people on them,
  `perches` what stands against the wall but is no part of it (the four watchtowers of Lingzhou). Use the tags that clothes in `goods.json` already know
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
   It keeps the place shut in the first Act only: from the second Act every place in
   `places.json` is open, so do not list one there before it can be visited.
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

Every place is open from the second Act (`barrow` begun or done), whatever the
story has asked of him there. Travel is offered at a stop (`travel.leave`) and from
the map (T), for a first journey too. Missions under way wait in their own place,
and the page of places says so. Not while he is hunted or searched for, not with a body or a
chest in his arms, not with a friend at his side. A card shows the road while the one
place is taken down and the other built, some hours pass, and he stands on the spot that
`travel.arrive` names. Whoever would come after dark camps on the way and comes at 6:00.

Before the second Act a place is shut until its `travel.open` fact is set. For Last Well that
is `place.border.open`, which "The Border Road", the first mission of Act 3, still sets.

The missions of a place stand in `game/story/missions.json` with `"land"`, their stages in `scenes.json`, their ways in `options.json`.
What is said and shown there, endings too, lies in the place's own `story` folder. Stables and horses are rows of `game/riding/places.json` with `"land"`.

Yunjing's fact is `place.capital.open`, which "A Cargo of Rice" in Act 4 still sets. Its palace opens with `place.palace.open`, which the end of Act 4 sets.

Three keys of `place.json` came with Act 4. `left_open`: a door, and the conditions under which
somebody leaves it unbarred. `helpers`: a fact, and how much faster the watch gives up while it
holds. `afloat`: kinds of buildings that float. Their decks are not on the map of ways, and
whoever has a place on one stands on whatever is under him there.

Two keys say who keeps watch. `posts`: a kind of building, and one in how many of the places to stand
it offers is manned; 0 is none. `masters`: `posts`, a building's id and how many of its places masters of the
inner court keep, whatever `posts` says of its kind; `routes`, the rounds one of them leads (two men or more).

## Yunjing: places with a name

For whoever writes Act 4. All of these are ids for `place`, `find` and `spot` in the
story's files. "In" means that there is a room to walk into; the others have a yard,
and their houses are shut.

| Where | Ids |
| --- | --- |
| Harbour | `harbour_square` below the south gate, `harbour`, `ship_stop` (where one arrives), `mooring`, `customs` in, `customs_gate`, `sailors_inn` in, `river_temple`, `crane`, `stables`, `stable_master`, `horse_yard`, stores `store_226` to `store_54`, `store_e124`, `store_e144` in, `boat_bridge` over the river |
| Avenue and streets | `drum_tower`, `south_gate`, `east_gate`, `west_gate`, `teahouse` in, `inn` in, `wine_house` in, `avenue_bridge`, `east_bridge`, `palace_square`, `palace_gate` shut |
| Markets | `west_market` with the trader, `canal_market`, `fishmonger`, `healer`, `smithy` |
| Moon Garden Theatre | `opera_gate`, `opera_side_gate`, `opera` the yard, `opera_stage`, `opera_back` behind it, galleries `opera_west` and `opera_east` with stairs, `opera_master`, `players_house` |
| Grand Steward Cao at home | `steward_gate`, `steward_side_gate` for the kitchens, `steward_street`, `steward_court`, `steward_hall` in, `steward_house` in, `steward_library` in, `steward_treasury` in, `steward_garden`, `steward_pavilion` |
| Cao at work | `secretariat_gate`, `secretariat_side_gate`, `secretariat_yard`, `secretariat` in, `clerks_room` in, `records_room` in, `seal_office` |
| Censors | `archive_gate`, `archive_back_gate`, `archive_yard`, `archive` in, the house of files, `censorate` in, `censor_house`, `reading_room`, `copyists_room` |
| Those who pay him | `guild_gate`, `guild_yard`, `guild_hall` in, `guild_vault` in, `guild_office` |
| Grain | `granary_gate`, `granary_north_gate`, `granary_yard`, `granary_1` and on in, `granary_office` |
| Guards | `barracks_gate`, `drill_yard`, `command_hall` in, `armoury` in, `prison` in, `prison_yard`, `captains_house` |
| The Reeds | `reeds_square`, `reeds_well`, `reeds_temple` in, `reeds_pavilion`, `hideout` in, the ferryman's store, `roof_deck_1` to `3` |
| Temple and garden | `temple_gate`, `temple_hall` in, `pagoda` in, `bell`, `drum`, `garden_pavilion` |
| Outside | `east_stop`, `west_stop`, `ferry_landing`, `ferry_south`, `ferry_hamlet`, `graves`, `kiln` (a second hideout), `river_shrine` |
| Ledges | `steward_view`, `harbour_view`, `market_view`, `granary_view` on fire towers; `south_wall`, `west_wall` over the archive, `east_wall`; `reed_hill`, `west_hill` |

- **Over the roofs.** The poor lanes, the Reeds, are 160 tall houses whose roofs all join:
  gable to gable, back to back, and by planks over the lanes. Ladders lead up at both ends
  of rows and on three drying floors. Nobody minds him up there, by `roofs` in `zones`; on
  any other roof they do. `over` in the plan is one way of 255 m from end to end.
- **By water.** Canal, moat and river are open to one another: the water gate's grille is
  up. Sampans and ships lie there, and all ships at the piers can be stepped onto.
  **There is no boat that he can steer.** That is work for the riding part.
- **Who is there**: Bai Ruo at the inn, Mrs. Qian the trader, Doctor Fang, Old Shu of the
  stables, Ferryman Lu. With Act 4 came Yan, Blind Qi, Ping, Wen, Sai Feng, Captain Rong,
  Pike, Lin Yue and Cao.

## The palace in Yunjing

For whoever writes Act 5. It stands inside the city, 247 by 199 m over its walls, with a
moat all round, and stays shut until `place.palace.open`. When a mission sets that fact its
gates open, and its guards and servants come to it, there and then.

| Court | Rank | Ids |
| --- | --- | --- |
| Before it | 0 | `palace_square`, `palace_bridge`, `palace_gate` |
| The great court, 116 by 51 m and level: room for the last fight | 2 | `great_court`, `throne` in, `throne_back`, doors `west_court_door`, `east_court_door` |
| Stores, west | 2 | `palace_west_gate`, `service_yard`, `palace_stores` in, `porters_rooms` in, `stores_door`, `cooks_door` |
| Kitchens, west | 2 | `kitchen_yard`, `palace_kitchens` in, `bakehouse` in, `cooks_rooms` in, `drain_pool`, `kitchens_door`, `kitchens_back_door` |
| Ladies' court, west | 3 | `ladies_court`, `ladies_rooms` in, `ladies_house` in, `ladies_pavilion`, `ladies_door`, `ladies_garden_door` |
| Guards, east | 3 | `guards_yard`, `palace_barracks` in, `barracks_door` |
| Archive, east | 3 | `palace_archive_yard`, `palace_archive` in, `palace_archive_door` |
| Treasury, east | 3 | `treasury_yard`, `treasury` in, `treasury_door` |
| Inner court | 3 | `inner_gate`, `inner_court`, `audience_hall` in, `secretaries_rooms` in, `tea_rooms` in, `eunuchs_rooms` in, `servants_door` |
| The Emperor | 3 | `emperor_rooms` in: bed, screen to listen behind, desk, a door at the back |
| Gardens | 3 | `palace_garden`, `garden_gate`, `garden_door`, `tower_garden`, `palace_north_gate`, `garden_west_pavilion`, `garden_east_pavilion` |
| The high tower | 3 | `sky_tower`, 24 m to its floor, three stairs; ledge `sky_view`: the whole city lies under it, for the last scene |

Between the middle and the sides runs a lane on either hand, five metres wide, for those
who must not be seen. Every door in a red wall is a choke point with a lock.

**Ways in**, each with a test in `tests/game_palace.gd`:

1. *Clothes.* The west gate is open from 5:00 to 19:00. Whoever may walk on ground with the
   tag `palace` is let in: servants' clothes, once `zhao.ill` holds, or what Act 5 adds to
   `goods.json`.
2. *Water.* From the moat at `palace_drain` (x -132, z -234) through a mouth in the wall
   with its bars rusted out, wading under the yard, up the steps at `drain_pool`.
3. *Roofs.* Along the top of the city's north wall onto the palace's, and down its ramp into
   the kitchens. Inside, one can go from the great court's side rooms over a door's roof
   and the red wall to those of the inner court without once coming down.
4. *Money.* The north gate stays barred until the fact `palace.north.paid`. After it the gate
   can be opened at any hour.
5. *Climbing by night.* The east wall along `tower_garden` is walked by day and not between
   19:00 and 5:00. Over the moat, and up with the hook.

By night there are more men in the yards and most of all in the inner court. The wards
Throne Hall, Treasury, Inner Court and Emperor's Rooms are `strict`: a drum there wakes the city.

## Large places

A city three times as large cannot be drawn like Lingzhou. What was done for it:

- `city/kit/plain.py` makes a plain form of every building from its solid shape, some
  ninety triangles in the surfaces of the real one. `world/city.gd` joins those of a
  block of 48 m, and the engine shows either the block or what stands in it
  (`visibility_parent`). What is taller than 13.5 m stays itself. Run `plain.py` when a
  building of the kit changes. Through a scope the plain forms begin farther off.
- `tools/navigate.gd` lets go of roofs and ledges that no way leads to, and
  `ways.lay_out` keeps the map of ways a second time in squares, to find quickly what
  is nearest to somebody.
- The crowd is as large as elsewhere and stands where he is.

## What it costs

Measured on 25 December 2026, headless, on a shared four-core Linux machine. **No M2 has
seen it yet**: nothing is known there of frames, of video memory, or of how long the
pictures take to load. `tests/game_pace.gd` measures frames.

| | Lingzhou | Last Well | Yunjing |
| --- | --- | --- | --- |
| Ground within walls and by the harbour | 102,000 m² | | 275,000 m² |
| Buildings and pieces in the plan | 1,466 | 912 | 3,201 |
| Triangles of all of them, each drawn whole | 19 M | | 42 M |
| Building files that must be loaded (the kit's test allows 188 MB) | 188 MB | 72 MB | 186 MB |
| Along the main street, Low | 840 draws, 5.2 M triangles | | 750 draws, 5.1 M |
| Over the roofs, Low | 846 draws, 5.7 M | | 716 draws, 4.8 M; without plain forms 821 draws, 6.2 M |
| Buffers and pictures on the card, Low | 1,258 MB | | 1,190 to 1,210 MB |
| A physics frame in the full street, headless | 4.1 ms, 95th 8.2 | | 5.4 ms, 95th 10.4 |
| In the palace, Low | | | great court 363 draws, 1.4 M; inner court 852, 2.9 M; from the high tower 815, 2.7 M |
| Men in the guard at noon | 87 | 82 | 155 enlisted, and 222 with the palace open: `game_budget` gives 1.4 ms, 95th 3.4, on an M2, where Lingzhou takes 1.2 and 3.1 |
| World built, first time in a run | 4.6 s | 1.9 s | 11 s |
| World built, again | 2.2 s | 1.5 s | |
| Whole change of place with its people, machine busy | 8 to 13 s | 4 to 6 s | 12 s |
| Memory after eight changes between the first two, headless | | 1,360 MB before, 1,362 MB after | |
| New files | | 6 MB of land, 16 MB of buildings, 1 MB of plan and ways | 5 MB of land and paving, 23 MB of buildings, 1.3 MB of plan and ways |

Making Last Well took a few hours of machine work from the first line to the last test,
counting what it took to make the game able to hold a second place. The land and the plan are
quick. Looking and correcting is what takes time.
