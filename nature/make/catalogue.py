"""art/nature/trees.json from what trees.py grew."""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
LATIN = dict(pine="Pinus tabuliformis", scholar="Styphnolobium japonicum", elm="Ulmus pumila", willow="Salix babylonica", ginkgo="Ginkgo biloba",
             persimmon="Diospyros kaki", juniper="Juniperus chinensis", bamboo="Phyllostachys", plum="Prunus mume")
grown = json.loads((HERE / "grown.json").read_text())
order = {n: i for i, n in enumerate(sorted(grown))}
out = {n: dict(r, species=LATIN[n.split("_")[0]], layer=order[n]) for n, r in sorted(grown.items())}
# The far cards' frame sizes are far.py's.
made = ROOT / "art/nature/trees.json"
old = json.loads(made.read_text()) if made.exists() else {}
for n, r in out.items():
    r["frame"] = old.get(n, {}).get("frame", max(r["height"] * 1.02, r["spread"] * 1.04))
(ROOT / "art/nature/trees.json").write_text(json.dumps(out, indent=1) + "\n")
print(len(out), "trees")
