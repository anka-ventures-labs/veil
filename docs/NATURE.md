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
