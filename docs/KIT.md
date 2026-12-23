# The building kit

`city/kit` makes every building of Lingzhou from numbers and writes one GLB and
one JSON a type into `art/city`, to the contract in
[ARCHITECTURE.md](ARCHITECTURE.md) ("Building files").

    uv venv kitenv && uv pip install --python kitenv/bin/python numpy embreex
    kitenv/bin/python city/kit/build.py                  # everything
    kitenv/bin/python city/kit/build.py shop_a pagoda    # some of it
    tools/godot.sh --headless --import

    # look at types without importing them
    kitenv/bin/python city/kit/build.py shop_a --out /tmp/kit
    tools/godot.sh --script res://tests/kit_views.gd -- /tmp/kit from=/tmp/kit shop_a:eye:sun shop_a:near:blue

## Files

| file | holds |
| --- | --- |
| `mesh.py` | shapes in metres: beam, tube, lathe, sweep, plate, stamp. UVs in metres, grain or course along the scan's axis |
| `looks.py` | the palette: slice of `art/materials`, tint, finish |
| `roof.py` | tiled roofs of every kind from one rule |
| `parts.py` | columns, walls, lattice, doors, railings, brackets, beam painting, lanterns |
| `goods.py` | jars, sacks, cloth, shelves, tables |
| `glyphs.py` | the characters on signs, drawn by hand here, so no font licence applies |
| `houses.py`, `halls.py`, `towers.py`, `walls.py` … | the types |
| `bake.py` | share of sky each vertex sees, into COLOR_0 alpha |
| `glb.py`, `build.py` | writing |

A new type is a function `def name(k)` in one of the modules, listed in that
module's `TYPES`.
