"""Downloads for props, planting, hills and the rifle, a few at a time.

Same files, paths and digests as tools/fetch.py, which fetches everything at
once. This one takes only what a build step names, because the scans together
are larger than the disk they were first built on.

    from sources import model, texture, plain, forget
"""
import hashlib, json, shutil, urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
STORE = ROOT / "art/.src"
PINS = ROOT / "props/make/pins.json"
MAPS = {"diff": "Diffuse", "nor": "nor_gl", "arm": "arm"}
_index = {}


def read(url):
    for turn in range(4):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=120) as r:
                return r.read()
        except OSError:
            if turn == 3: raise


def pins():
    return json.loads(PINS.read_text()) if PINS.exists() else {"textures": {}, "models": {}, "files": {}, "sha256": {}}


def _poly(name):
    if name not in _index:
        _index[name] = json.loads(read(f"https://api.polyhaven.com/files/{name}"))
    return _index[name]


def _keep(jobs, group, name, value):
    """jobs: {path below art/.src: url}. Checks or records each digest."""
    book = pins()
    book[group][name] = value

    def one(job):
        path, url = job
        out = STORE / path
        data = out.read_bytes() if out.exists() else read(url)
        digest = hashlib.sha256(data).hexdigest()
        if book["sha256"].setdefault(path, digest) != digest:
            raise SystemExit(f"{path}: digest differs from the pin")
        if not out.exists():
            out.parent.mkdir(parents=True, exist_ok=True)
            out.write_bytes(data)
    with ThreadPoolExecutor(8) as pool:
        list(pool.map(one, jobs.items()))
    book = {k: dict(sorted(v.items())) for k, v in book.items()}
    PINS.write_text(json.dumps(book, indent=1) + "\n")


def model(name, size="1k"):
    entry = _poly(name)["gltf"][size]["gltf"]
    jobs = {f"models/{name}/{rel}": inc["url"] for rel, inc in entry["include"].items()}
    jobs[f"models/{name}/{name}.gltf"] = entry["url"]
    _keep(jobs, "models", name, size)
    return STORE / f"models/{name}/{name}.gltf"


def model_maps(name, size, *want):
    """Single texture files of a model too big to fetch whole."""
    entry = _poly(name)["gltf"][size]["gltf"]["include"]
    out = []
    for rel, inc in entry.items():
        if rel.startswith("textures/") and any(w in rel for w in want):
            key = f"{name}_{rel.split('/')[-1]}"
            plain(key, inc["url"])
            out.append(STORE / "files" / key)
    return out


def texture(name, size="2k"):
    _keep({f"textures/{name}_{s}.jpg": _poly(name)[MAPS[s]][size]["jpg"]["url"] for s in MAPS}, "textures", name, size)
    return {s: STORE / f"textures/{name}_{s}.jpg" for s in MAPS}


def plain(name, url):
    _keep({f"files/{name}": url}, "files", name, url)
    return STORE / "files" / name


def forget(*paths):
    for p in paths:
        p = STORE / p
        if p.is_dir(): shutil.rmtree(p)
        elif p.exists(): p.unlink()
