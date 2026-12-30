# The building kit

`city/kit` makes every building of Lingzhou from numbers and writes one GLB and
one JSON a type into `art/city`, to the contract in
[ARCHITECTURE.md](ARCHITECTURE.md) ("Building files"). 66 types, 188 MB, all
made here: no outside model, texture, font or scan is in these files.

    uv venv kitenv && uv pip install --python kitenv/bin/python numpy embreex
    kitenv/bin/python city/kit/build.py                  # everything, about 2 minutes
    kitenv/bin/python city/kit/build.py shop_a pagoda    # some of it
    tools/godot.sh --headless --import

    # look at types without importing them (--fast bakes with fewer rays)
    kitenv/bin/python city/kit/build.py shop_a --out /tmp/kit --fast
    tools/godot.sh --script res://tests/kit_views.gd -- /tmp/kit from=/tmp/kit shop_a:eye:sun shop_a:near:blue

    # the contract, and a capsule walked through every door and stair
    tools/godot.sh --headless --script res://tests/kit_test.gd [-- type ...]

The build is repeatable: the same source gives the same bytes. Commit the GLB,
JSON and `.import` together with the source that made them.

## Files

| file | holds |
| --- | --- |
| `mesh.py` | shapes in metres: beam, tube, lathe, sweep, plate, stamp. UVs in metres, grain or course along the scan's axis |
| `looks.py` | the palette: slice of `art/materials`, tint, finish |
| `roof.py` | tiled roofs of every kind from one rule |
| `parts.py` | columns, walls, lattice, doors, railings, brackets, beam painting, lanterns |
| `goods.py` | jars, sacks, cloth, shelves, tables |
| `glyphs.py` | the characters on signs, drawn by hand here, so no font licence applies. A sign can use only what is in this file |
| `houses.py` | shops with one and two storeys, dwellings |
| `halls.py` | yamen, library, barracks, mansion, teahouse (`shop_c`), warehouse, house gate, poor house |
| `palace.py` | temple, throne hall, palace gate and side hall, bell pavilion |
| `pagoda.py`, `towers.py` | pagoda; market tower, lookout, watchtower |
| `walls.py` | yard, palace and city walls, bastion, corner, ramp, gate, water gate |
| `farm.py` | the farmhouse one can enter, earth walls, farm gate, field shrine, levy pole, straw stack, maize rack, graves, ruined shrine and its half-cave |
| `fort.py` | the dry frontier: rammed earth walls, bastion, corner, horse ramp and gate of the fort, the plain earth wall and gate of its town, flat-roofed houses, shops, rooms in a row, stalls, smithy, prison, signal tower, tents, the old reed wall. 26 types, sources of the numbers at its head |
| `capital.py` | theatre stage and gallery, house of files, tall poor houses, planks and drying floors for their roofs, pier, two river ships, crane, covered walk, two shops for a rich street. 14 types, sources of the numbers at its head |
| `court.py` | the inside of a palace: hall of audience, private rooms, side rooms in a row, doors in red walls, the high tower, a drain under a wall. 8 types, sources at its head |
| `plain.py` | how each of them looks from far off, see PLACES.md, "Large places" |
| `street.py` | bridges, quays, arches, stalls, shelters, well, stele |
| `kit.py` | one building being made: mesh, solids, doors, lights, marks |
| `bake.py` | share of sky each vertex sees, into COLOR_0 alpha |
| `glb.py`, `build.py` | writing |

A new type is a function `def name(k)` in one of the modules, listed in that
module's `TYPES`. Three switches keep triangles where eyes are: `k.far` draws
brackets and panels plainer high up, `Style.fine / plainest / round / rear` set
what a tile and a rafter cost, `k.shut` is a house nobody enters.

## What the files say beyond the contract

- **JSON** also has `low` and `high` (the true bounds; `size` is their
  difference, eaves included), `triangles`, `solid` (triangles of it) and
  `stairs` [{at, to}], foot and head of the flights inside a building.
- **Paper surface**: COLOR_0.r seed of the pane, .g 0 window paper or 1 lantern
  silk, .b above 0 always lit. `world/paper.gdshader` reads them with the global
  `veil_night`.
- **Lanterns** are modelled in the mesh. `lanterns` and `lamps` are only where
  the light goes.
- **Doors** open about the hinge at the sill; `_l` is the leaf on −X. Shops,
  halls and gates have them. `house_main*`, `house_wing` and `house_poor` are
  sealed: leaves are drawn into the mesh and `doors` is empty, though a `door`
  mark still says where people come out.
- **Marks**: bed, bell, cabinet, chair, chest, desk, door, drum, fire, hideout,
  incense, ladder, notice, post, pray, seat, stall, table, throne, trader,
  wash, weapon_rack, well. A ladder also has `height`, and `lean`
  (metres it comes in by, for each metre up) where that is not the 0.035 of the lookout. Movable furniture is a
  mark only; the kit draws what is built in (altars, counters, shelves, the
  teahouse's tables, the throne).
- **Normals** are normalised bytes. The files name `KHR_mesh_quantization` under
  `extensionsUsed` and not `extensionsRequired`, because Godot refuses a file
  that requires it but reads the data correctly.

## Placing

- `city_corner` has its outer corner at +X +Z, so it is the south-east one at
  yaw 0. The others need yaw: north-east +90°, north-west 180°, south-west −90°.
- `city_ramp` climbs toward its own +X and lands on the walk at y = 10. The
  walk's inner kerb is 0.34 m high, low enough to step over.
- `city_wall_open` is `city_wall` without battlements, for the modules behind a
  bastion, so that its top can be reached from the walk.
- `water_gate` is 30 m long and fills the gap from z = 75 to 105 by itself.
- `watchtower` is the lookout carried up to a deck at 18 m, 22.7 m in all. It has no drum, `post`
  or lantern, so the watch leaves it alone and it is dark by night. One can walk through under it. Its ladder
  faces +Z, foot 4.12 m out. Tag it `lookout`: the rule that only the ladder leads up then holds for it, and
  `game/chests.gd` puts a chest on it. A place that has one needs `ways_high` 20, or the deck is off
  the map of ways and hunters take whoever is on it to be on the ground.
- `quay` kerbs stand 5 cm above the street; water is at y = −1.1.

## Numbers and where they come from

GZ, MBJ, LDK and YZFS are the standard books. Their figures were written from
knowledge of them and **not checked against a copy**; correct them if you have one.

| number | source |
| --- | --- |
| rise per purlin step 0.5, 0.65 to 0.7, 0.9 | GZ: *Gongcheng Zuofa* (1734) in Liang Sicheng's *Qing Structural Regulations* |
| overhang 3/10 of eave column height, a third of it flying rafter; rafter D/3 with gaps of one; corners out 3 and up 4 rafters | MBJ: Ma Bingjian on Qing carpentry |
| barrel tiles 11 to 14 cm wide, courses 22 to 25 cm, pan tiles lapping seven tenths; brick and stone work | LDK: Liu Dake on tile, brick and stone |
| older bracket and fence patterns | YZFS: *Yingzao Fashi* (1103) |
| market tower 18.5 m high, 133.4 m² | Pingyao's market tower, published figures, checked online |
| pagoda proportions, from 67.31 m high and 30.27 m across | Sakyamuni Pagoda, Fogong Temple, Yingxian (1056), checked online. Ours is 45 m |
| city wall about 10 m, merlons 2 m apart with a loophole in each | Pingyao's city wall, photographs and published figures |

Looked at while drawing, none of it copied into the repository: Wikimedia
Commons photographs of Pingyao's streets, courtyards, yamen, wall and market
tower (among them the series "CN Pingyao 0806" and "Wikiwyprawa 2015"), of the
Fogong pagoda ("Yingxian Fogong Si Shijia Ta 2013.08.30") and of Wutai's temples.

## Cost

Triangles before Godot's own levels of detail. Bold is over the budget
(60 thousand a house, 180 a hall, 260 the pagoda and throne hall).

| type | thousand | type | thousand |
| --- | --- | --- | --- |
| **hall_throne** | 329 | **shop_a, _2, _3** | 68, 68, 65 |
| **pagoda** | 279 | house_main, _2, _3 | 53, 41, 52 |
| **market_tower** | 211 | arch_stone | 49 |
| **hall_temple** | 211 | shop_d | 47 |
| hall_yamen | 158 | shelter_2 | 39 |
| library | 155 | city_corner | 37 |
| city_gate | 146 | house_wing, _poor, _gate | 33, 29, 27 |
| mansion | 144 | bridge_arch | 29 |
| shop_c (teahouse) | 141 | city_bastion | 21 |
| palace_gate, _side | 132, 131 | stall_a, _b, _c | 20, 9, 11 |
| barracks | 93 | lookout, watchtower | 17, 14 |
| warehouse | 87 | water_gate, shelter_1 | 11, 10 |
| **shop_b, _2, _3** | 87, 91, 83 | city_ramp, bridge_flat | 9, 9 |
| arch_wood | 84 | walls, quays, stele, well | 1 to 7 |
| bell_pavilion | 75 | | |

`solid` is over 600 triangles in hall_throne (1500), pagoda (928), shop_c (860),
barracks (824), library (800), city_gate (768), mansion (752), warehouse (728)
and hall_yamen (620): rooms, stairs and tables one can walk around.
