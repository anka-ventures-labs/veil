# Props, trees, hills and the rifle

Owned folders: `props/`, `nature/`, `art/props`, `art/nature`, `art/hills`,
`art/rifle`. Pictures for judging: `tests/nature_views.gd`. Check:
`tools/godot.sh --headless --script res://tests/nature.gd`.

## Props

```gdscript
const Props := preload("res://props/props.gd")
add_child(Props.make("cart_hay"))      # a Node3D holding one MeshInstance3D
Props.mesh("stool")                    # the same Mesh, for a MultiMesh
Props.solid("vat")                     # Shape3D, or null
Props.solid_offset("vat")              # where that shape's centre stands
Props.names("lantern")                 # by kind; "" for all
Props.table()["lantern_medium"]        # its catalogue row
Props.bind(func(m): field.bind(m))     # every prop material, now and later
Props.burn(0.0)                        # put every lit lantern out
```

`art/props/props.json` is the catalogue. Sizes are metres, the origin stands
in the middle of the base, the front faces +Z. Fields beyond size, triangles,
kind, solid and source:

| Field | Meaning |
| --- | --- |
| `light` | where a light belongs, in the prop's own space |
| `lit` | how bright its flame is; the `*_dark` twin of each lantern has 0 |
| `hang` | height of the hook over the origin: place the node that far below a beam |
| `hides` | a body fits inside (hay cart, iron chest) |
| `smokes` | where smoke or steam rises |
| `stem` | the solid is a post this thick at the origin, not the whole width (`lantern_post`, whose lantern hangs 0.56 m toward +Z) |

`green_flag` hangs and streams by `veil_wind`; its cloth is placed by the
shader, so turning the node does not turn it out of the wind. Draw it through
a node with `extra_cull_margin` of 1.

A lit lantern's paper is worked out from the flame inside it and does not
need a light. A lamp placed at `light` lights the street; the paper ignores
most of it (`veil_night`), or it would burn out.

Materials: a modelled prop is one draw with `props/made.gdshader`, which reads
the town's own surface array. Its UV2.y carries more than the town's does: 0 to
1 polish, 2 to 3 clean metal, 4 to 5 bronze under a patina, 6 to 7 glaze. The
part after the point is the polish. A scanned prop is one draw with its own two
pictures (`_albedo`: colour and metal, `_relief`: normal, roughness, hollows).

### Making them again

```
python3 -m venv v && v/bin/pip install numpy pillow shapely mapbox_earcut manifold3d
v/bin/python props/make/scans.py [name ...]    # Poly Haven models to raw meshes and pictures
v/bin/python props/make/prints.py              # paintings, lettering
v/bin/python props/make/make.py [name ...]     # the modelled ones
tools/godot.sh --headless --script res://props/make/bake.gd    # raw meshes to .res with LODs
python3 props/make/catalogue.py                # art/props/props.json
```

`rays.py` bakes the share of sky each vertex sees; it needs a C compiler.

## Trees and low plants

```gdscript
const Trees := preload("res://nature/trees.gd")
Trees.bind(func(m): field.bind(m))     # every plant material, now and later
Trees.samples(4)                       # when msaa_3d changes: 1, 2, 4 or 8
Trees.zoom(6.0)                        # through a scope; 1 again after
Trees.scatter(parent, [                # a townful, once
    {"kind": "pine", "variant": 1, "at": Vector3(4, 0, 9), "yaw": 1.2, "scale": 1.0},
    {"kind": "carpet_ginkgo", "at": Vector3(8, 0, 9)},
    {"kind": "creeper", "at": Vector3(8, 0.5, 9), "up": Vector3.BACK},   # up: the wall's face; `at` is the middle, roots 0.5 below
])
Trees.make("willow", 2)                # one alone
Trees.solid("elm", 1)                  # its stem, 2.4 m, middle at 1.2 m
add_child(Trees.drift())               # blown leaves; keep it under the camera
```

Species: pine 3, scholar 3, elm 2, willow 3, ginkgo 2, persimmon 2, juniper
2, bamboo 3, plum 2; `art/nature/trees.json` has their heights and spreads.
Low plants are the keys of `Trees.PLANTS`: grass, grass_low, weed, rosette,
reed, creeper, creeper_red, carpet_ginkgo, carpet_brown, carpet_thin.

How it works. `make/growth.py` grows each tree toward points in a crown of
its own habit (space colonisation), thickens limbs by the pipe model, and
`make/trees.py` dresses it: bark tubes with scanned bark, and cards cut from
one atlas. `make/sprigs.py` models the sprigs of that atlas leaf by leaf and
photographs them. Three levels fade into one another by dither: the near mesh
to 32 m, a middle one of about a tenth the triangles to 115 m, then a card
showing one of eight photographs taken round the tree. The middle mesh also
throws the shadow at every distance to 120 m, since a material with
alpha_to_coverage cannot. Bare twigs need multisampling to look right; with
`samples(1)` they fall back to noise.

```
v/bin/python nature/make/bark.py                      # six barks into an array
v/bin/python nature/make/sprigs.py [name ...]         # the atlas; then --headless --import
v/bin/python nature/make/trees.py [name ...]          # raw meshes
tools/godot.sh --headless --script res://props/make/bake.gd
python3 nature/make/catalogue.py                      # art/nature/trees.json
tools/godot.sh --script res://nature/make/photograph.gd -- <dir> [species ...]
v/bin/python nature/make/far.py <dir>                 # the far cards; then --import
```

## The country one can walk

```gdscript
world.country.height(x, z)             # the ground over the streets, metres; 0 inside the town
world.country.normal(x, z); world.country.surface(p)     # "earth" or "stone"
world.place("farm_yard")               # {id, at, yaw, size, tag}: buildings and the plan's `spots` alike
world.marks("perch")                   # {id, name, at, yaw}: yaw as for buildings, +z looks out
```

`city/country.py` draws the land from x -448 to 640 and z -512 to 448: crests
by hand, worn by simulated rain, broken into beds of limestone, terraced where
a plough can go, with flat places (`PADS`), roads and footpaths cut in. It writes a
height a metre (`art/country/height.bin`) and four pictures for
`world/country.gdshader`: normals, open sky and bare rock; wood, ploughland,
trodden ground and scree; and the skyline toward the winter sun. `world/country.gd`
draws squares of 64 m that read their heights in the vertex shader, every 1, 2, 4
or 8 m by distance, and stands height maps under them. By the walls the earth is
`world/loess.gdshaderinc`, the town's own; in the fields it is
`nature/fields.gdshaderinc`, the hills' own, so neither border shows.

`outside()` and `wild()` in `city/plan.py` put houses, graves, woods, low plants and
stones on it, on dice of their own: the town inside the walls does not move when
the country changes. The wood is `Trees.scatter(parent, records, true)`, whose
trees give way to their photographs at 52 to 68 m instead of 90 to 115. Stones
are Atum World's scanned boulders (`world/rocks.gd`, `art/stones`).

```
tools/godot.sh --headless --script res://nature/make/unbake.gd   # the hills as numbers
v/bin/python city/country.py [--picture map.png]                 # ten seconds and more; numba, embreex, scipy
tools/godot.sh --headless --script res://props/make/bake.gd      # the hills with the country cut out
v/bin/python city/plan.py
tools/godot.sh --headless --import
tools/godot.sh --headless --script res://tools/navigate.gd       # or: -- outside
sh tests/check.sh country; PLACE=world sh tests/check.sh country
```

## Hills

```gdscript
const Hills := preload("res://nature/hills.gd")
var hills := Hills.build(); add_child(hills); hills.bind(daylight.rig)
Hills.skyline(rig.sun_direction)       # radians the hills stand over the plain that way
```

Real ground: a basin of the Taihang in She County, Hebei, turned 98 degrees
so that the winter sun goes down in the gap between its two highest
mountains (2 degrees over the plain at bearing 241; 10 to its left, 7 to its
right). `rig.sun_access` should follow `skyline()` in place of its fixed 1.5
degrees. The camera needs `far` of 16 km or more.

`make/hills.py` adds what thirty metre data lacks (ledges, gullies), cuts a
mesh of 225,000 triangles by how much each split shows from the town, and
bakes normals, sky, cover and the skyline toward the low sun into pictures in
polar form. The shader draws strips of ploughland, terraces, scrub, beds of
rock and a little snow by the metre. Far hills are beyond any shadow map, so
`dusk.gdshaderinc` shades one with another from the baked skyline. Air is the
rig's own, with the evening haze lying on the plain (`air.gdshaderinc`); it
takes its density from the environment's fog. It leaves a hole for
`world/ground.gd` and has no collision.

```
v/bin/python nature/make/hills.py <folder for tiles>  # then bake.gd, then --import
```

## The rifle

```gdscript
const Rifle := preload("res://props/rifle.gd")
var r := Rifle.create()                # muzzle to -Z, origin on the bore over the trigger
r.cycle(t); r.reload(t)                # 0 to 1; 0 is at rest
r.point("muzzle")                      # Marker3D: grip, support, muzzle, eye, shell_port, shoulder
r.shift("Bolt")                        # how far a part has moved, for the hand on it
r.bipod(true)                          # hidden until asked for: 21,000 of 45,000 triangles
Rifle.low()                            # 4,200 triangles and one picture pair, same origin
Rifle.spent()                          # an empty case; also the prop case_300
```

The model is `awakov_dawid`'s, dressed by Atum World; **the game must show the
credit in docs/SOURCES_nature.md**. Its bolt,
magazine and trigger move by the engine's `weapons/moves.gd`. Made again by

```
v/bin/python props/make/rifle.py ~/.local/share/atum-world/weapons/chassis_rifle   # then bake.gd, --import
```

which packs the pictures as WebP (12.6 to 5.1 MB), marks them for compression
with mipmaps, and cuts the light rifle: simplified, unwrapped, its pictures
baked by looking back at the full one. Tools: xatlas, fast-simplification (MIT).
