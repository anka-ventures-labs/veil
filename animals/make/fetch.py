"""Fetches the two meshes that the animals are made from into art/.src, and
checks that they are the very files in sources.json.
  python3 animals/make/fetch.py"""
import hashlib
import json
import urllib.request
from pathlib import Path

HERE = Path(__file__).parent
WORK = HERE.parent.parent / "art" / ".src" / "animals"


def get(name):
	recipe = json.loads((HERE / "sources.json").read_text())
	of, out = recipe["files"][name], WORK / (name + ".glb")
	if not out.exists():
		WORK.mkdir(parents=True, exist_ok=True)
		out.write_bytes(urllib.request.urlopen(recipe["mirror"] + of["path"], timeout=300).read())
	if hashlib.sha256(out.read_bytes()).hexdigest() != of["sha256"]:
		raise SystemExit(f"{out} is not the file that was checked")
	return out


if __name__ == "__main__":
	for n in ("horse", "ox"): print(get(n))
