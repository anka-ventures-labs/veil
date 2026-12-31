# How it fits together

Godot 4.7.2, Forward+. Metres, seconds. +Y up, north is -Z, east is +X. Street
level is y = 0. Colours are linear unless a name says otherwise.

| Folder | Holds | Depends on |
| --- | --- | --- |
| `addons/anka_world` | Atum World, copied whole at the commit in `engine.lock.json`. Never edited here | nothing |
| `world/` | Daylight and weather, the shared scanned surface, ground, water, the country outside the walls, `world.gd` which assembles the city | engine, `art/`, `city/` |
| `city/` | `plan.py` writes `plan.json`, the one definition of what stands where. `kit/` makes building meshes | numpy |
| `places/` | The places: `places.gd` reads `<id>/place.json`, which names a plan, a land and a map of ways. `border/` is Last Well, `capital/` Yunjing. [PLACES.md](PLACES.md) | numpy for what it is made with |
| `nature/` | Trees, planting, hills, props | engine, `art/` |
| `people/` | Bodies, period dress, motion, faces | engine |
| `animals/` | Horses, mule, ox: bodies, tack, gaits | engine, `people/per_mesh.gdshaderinc` |
| `game/` | Player, watch, court, economy, saves, missions | `world.gd`, `person.gd` interfaces |
| `ui/` | HUD, map, menus, settings | `game/` |
| `sound/` | Recordings and what plays them | engine audio |
| `art/` | Built assets, committed. `art/.src` is downloads, not committed | |
| `tools/` | `fetch.py` with `sources.json` pins, `godot.sh` | |

## Rules

- Start each visible thing from a photograph, scan, survey, manual or published
  dimension, and record outside sources in `docs/SOURCES.md`.
- A place exists once, in its plan (`city/plan.json`, `places/<id>/plan.json`). Meshes, contact, navigation, map
  and AI all read it.
- Reusable systems are written so they could move to Atum World: no place
  names, no game state in them.
- Run Godot only through `tools/godot.sh`. It holds a lock, so runs queue.
- Budget on an M2: 16.6 ms a frame is the aim and 25 ms the ceiling at
  1280 x 720 internal, 2.5 GB of video memory, 600 MB of packed assets.

## Building files (city/kit → world)

`city/kit/build.py` writes `art/city/<type>.glb` and `art/city/<type>.json`.
Origin is the middle of the footprint on the ground, front facing +Z.

GLB nodes:

- `mesh`: the building. Surface 0 material name `surface` uses
  `world/surface.gdshader`: UV in metres, TEXCOORD_1 = (slice, finish),
  COLOR_0 = tint rgb and baked sky share in alpha. Surface 1, where present,
  material name `paper`, is window paper: COLOR_0.r is a seed for the pane.
- `solid`: few triangles, for contact, navigation and sight. Roof slopes and
  stairs are smooth ramps here.
- `door_<n>_l`, `door_<n>_r`: leaves with the pivot on the hinge at the sill.

JSON: `size` [w, h, d]; `boxes` [{at, size}] solid volumes that hide what is
behind them; `rooms` [{at, size}] indoor air; `lanterns`, `lamps` (indoor)
[[x, y, z]]; `doors` [{at, yaw, width, height}]; `marks`
[{kind, at, yaw}] for seats, desks, chests, posts, hiding places, ladders.

## People (people/person.gd)

```gdscript
var p := Person.create(role: String, seed: int)   # Node3D, feet at origin, faces -Z
p.move(velocity: Vector3, crouched := false)       # every frame; picks gait and foot speed
p.act(name: String) -> float                       # one-shot, returns seconds
p.pose(name: String)                               # held state: idle, guard, talk, sit, kneel, sweep, carry_pole, aim ...
p.look_at_point(point)                             # Vector3 or null
p.fall(push: Vector3)                              # dies; p.limp() for carrying
p.detail(level: int)                               # 0 near, 1, 2 far
p.head() -> Vector3
```

Roles: player, guard, guard_captain, imperial, palace_master, monk, merchant, trader,
servant, farmer, townsman, townswoman, elder, noble_0 to noble_5.

## Animals (animals/horse.gd)

```gdscript
var h := Horse.create(kind: String, seed: int, coat := "")   # pony courier war mule ox. Feet at origin, faces -Z
h.move(velocity: Vector3, turn: float)   # every frame. stand, walk, trot, canter, gallop; feet pinned where they land
h.act(name) -> float                     # rear kick shy graze drink whinny fall mount_dip
h.pose(name)                             # stand graze rest tied down
h.look_at_point(point)
h.saddle() -> Transform3D ; h.stirrup(side) ; h.rein(side) ; h.bit(side) ; h.mouth()
h.tack(on) ; h.detail(level) ; h.wear(coat) ; h.size
```

`h.hoof` tells of every hoof that comes down: which, where, how hard. After `fall` he
lies until `pose()` names another pose. Whoever moves the node moves the horse: it only
looks at the speed it is told and at where it is. Bodies are made again with
`python3 animals/make/fetch.py && python3 animals/make/build.py`.

## World (world/world.gd)

`hour` 0 to 24, `night` 0 to 1, `rain` 0 to 1, `light_at(p)` 0 dark to 1 lit,
`marks(kind)`, `place(id)`, `places(tag)`, `district(p)`, `surface_at(p)`.

`country.height(x, z)` is the land outside the walls (docs/NATURE.md). `place()` also
knows the plan's `spots`: places that are no building. `marks("perch")` are the ledges.

`camera` overrides which camera the world is drawn about, for tests with several
views. `part_trunks(metres)` lets tree trunks beside a camera over the shoulder
fade out.
Lanterns, flags and other props do the same for the global `veil_part`, the
place of the player and how strongly, set by `game/player/view.gd` and read through
`props/part.gdshaderinc`; the instance uniform `street` marks what hangs over a street.

## What each part of the picture costs

Measured on a fanless M2 with `tests/game_pace.gd`, which walks six views in each
quality tier. Medium is the first choice on graphics that share memory.

- **Lamps** (`world/lamps.gd`): 0.3 ms for each light in view at night. Lanterns
  on one string or house front share a light; the nearest 20 (Medium) burn.
  By day the same pool stands in for light from the windows of rooms at hand.
  A lamp's `reach` is where the watch sees by it; `SPILL` only draws it farther.
- **Bare twigs** (`nature/twig.gdshader`): drawn by the sample from High up, 7 ms
  on an avenue. Below that, by noise.
- **Sun shadow**: two splits below High.
- **Multisampling** 5 ms, **ambient occlusion** 3 ms, both off on Low.
- On a dense screen the world is drawn at one pixel a point and rebuilt to the
  panel's own by MetalFX (`game/settings.gd`).
