#!/usr/bin/env python3
"""Fetch the pinned CC0 sources in tools/sources.json into art/.src.

    tools/fetch.py            fetch what is missing and check every digest
    tools/fetch.py --pin      also record digests for new entries

art/.src is never committed and Godot does not import it. Every file can be
fetched again, so the folder may be deleted once art/ is built.
"""
import hashlib, json, sys, urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STORE = ROOT / "art/.src"
LIST = ROOT / "tools/sources.json"
AGENT = {"User-Agent": "asset-fetch/1.0"}
MAPS = {"diff": "Diffuse", "nor": "nor_gl", "arm": "arm"}


def read(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=120) as r:
        return r.read()


def wanted(sources):
    """Yields (path, url or a function that finds it)."""
    for name, size in sources["textures"].items():
        for short in MAPS:
            yield f"textures/{name}_{short}.jpg", ("poly", name, short, size)
    for name, size in sources["models"].items():
        yield f"models/{name}/{name}.gltf", ("model", name, None, size)
    for name, url in sources["files"].items():
        yield f"files/{name}", url


def main():
    sources = json.loads(LIST.read_text())
    pins = sources.setdefault("sha256", {})
    pin = "--pin" in sys.argv
    index = {}

    def poly(name):
        if name not in index:
            index[name] = json.loads(read(f"https://api.polyhaven.com/files/{name}"))
        return index[name]

    def keep(path, data):
        digest = hashlib.sha256(data).hexdigest()
        if path in pins and pins[path] != digest:
            sys.exit(f"{path}: digest differs from the pin")
        if path not in pins:
            if not pin: sys.exit(f"{path}: not pinned, run with --pin after checking its licence")
            pins[path] = digest
        out = STORE / path
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_bytes(data)

    def get(item):
        path, where = item
        if (STORE / path).exists():
            return
        if isinstance(where, str):
            return keep(path, read(where))
        kind, name, short, size = where
        if kind == "poly":
            return keep(path, read(poly(name)[MAPS[short]][size]["jpg"]["url"]))
        entry = poly(name)["gltf"][size]["gltf"]
        for rel, inc in entry["include"].items():
            keep(f"models/{name}/{rel}", read(inc["url"]))
        keep(path, read(entry["url"]))

    with ThreadPoolExecutor(8) as pool:
        list(pool.map(get, wanted(sources)))
    if pin:
        sources["sha256"] = dict(sorted(pins.items()))
        LIST.write_text(json.dumps(sources, indent=1) + "\n")
    print("sources ready:", sum(1 for _ in STORE.rglob("*") if _.is_file()), "files")


main()
