#!/usr/bin/env python3
"""Writes art/props/props.json from the scans, the modelled props and what
props/make/bake.gd reported (art/.src/baked.json, merged into baked.json here)."""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import mesh
from scans import S

HERE = Path(__file__).parent
KIND = {"furniture": "armchair cabinet sideboard console_table screen_lacquer daybed stool tea_table stool_rough stool_folding bench",
        "lantern": "lantern_palace lantern_hand", "table": "candlestick bowl_root bowl_wood plate_carved cutting_board ladle vase_brass vase_bronze vase_blue vase_white_bottle vase_white_jar vase_white_square vase_white_ewer casserole pan_brass pot_brass",
        "food": "pears pomegranate ginger sweet_potato onion lychee", "goods": "barrel barrel_old barrel_wine chest_plain basket_flat basket_lidded chest_iron pot_clay",
        "carry": "bucket tub stepladder axe spade", "nature": "stump rock_a rock_b rock_c boulder branches log", "yard": "spinning_wheel hearth barrel_broken"}
SOLID = {"box": "cabinet sideboard console_table screen_lacquer daybed tea_table bench chest_plain chest_iron spinning_wheel barrel_broken stool",
         "cylinder": "barrel barrel_old barrel_wine tub", "hull": "armchair stump rock_a rock_b rock_c boulder log"}
MORE = {"chest_iron": {"hides": True}, "lantern_palace": {"lit": 1.6, "light": [0, .3, 0]}, "lantern_hand": {"lit": 1.0, "light": [0, .185, 0], "wick": .185, "hook": .53, "girth": .1, "swing": 0.0},
        "vase_white_bottle": {"tint": [.62, .74, .66], "gloss": .5}, "vase_white_jar": {"tint": [.30, .18, .12], "gloss": .5}, "vase_white_ewer": {"tint": [.86, .88, .86]},
        "candlestick": {"light": [0, .21, 0]}, "barrel_wine": {}}


def of(table, name, other):
    for k, v in table.items():
        if name in v.split(): return k
    return other


def main():
    kept = HERE / "baked.json"
    baked = json.loads(kept.read_text()) if kept.exists() else {}
    fresh = mesh.ROOT / "art/.src/baked.json"
    if fresh.exists(): baked.update(json.loads(fresh.read_text()))
    kept.write_text(json.dumps(baked, indent=0, sort_keys=True) + "\n")
    made = json.loads((HERE / "modelled.json").read_text())
    out = {}
    def row(name, r):
        b = baked[name]
        out[name] = dict(size=[round(x, 3) for x in b["size"]], triangles=int(b["triangles"]), **r)
    for name, (asset, side, _, _) in S.items():
        if name in baked:
            row(name, dict(kind=of(KIND, name, "goods"), solid=of(SOLID, name, "none"), source=f"Poly Haven {asset}, CC0, https://polyhaven.com/a/{asset}", **MORE.get(name, {})))
    for name, r in made.items():
        if name not in baked: continue
        r = dict(r)
        if r["kind"] == "lantern" and name.startswith("lantern_") and "wick" in r: r["lit"] = 1.0
        row(name, r)
    for name in [n for n in out if out[n]["kind"] == "lantern"]:
        out[name + "_dark"] = dict(out[name], mesh=name, lit=0.0)
    (mesh.ROOT / "art/props/props.json").write_text("{\n" + ",\n".join(f" {json.dumps(k)}: {json.dumps(v)}" for k, v in sorted(out.items())) + "\n}\n")
    print(len(out), "props,", sum(v["triangles"] for v in out.values() if "mesh" not in v), "triangles")


if __name__ == "__main__": main()
