#!/usr/bin/env python3
"""Draws watched scenes as they stand in this checkout, in seconds, on a bench that stays open.

    python3 tools/look.py OUT scene[#shot+shot...] ... [at=.1,.5,.9] [hour=10] [hands] [list]

OUT gets a picture for every camera of every shot (or at the given shares of it)
and sheet.jpg with all of them. `hands` adds every hand close up, `list` prints
what each shot is and how long. `fact=name` sets a fact of the story first.

The bench is tests/stage_bench.gd, in BENCH (HOST:FOLDER, or a folder here). It
takes the scene's row, its script in game/sets/staged/ and the recorded mouths from
here; the rest of the game is as it was when the bench was started.
"""
import io
import json
import os
import subprocess
import sys
import tarfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import scene as scenes  # noqa: E402

BENCH = os.environ.get("BENCH", "acer-aspire:.cache/veil/bench")
LANDS = {"places/border": "border", "places/capital": "capital"}


def main() -> int:
    args = sys.argv[1:]
    if len(args) < 2:
        print(__doc__)
        return 2
    out = Path(args[0])
    ask, facts = {"scenes": []}, {}
    for a in args[1:]:
        if a in ("hands", "list"): ask[a] = True
        elif a.startswith("at="): ask["at"] = [float(x) for x in a[3:].split(",")]
        elif a.startswith("hour="): ask["hour"] = float(a[5:])
        elif a.startswith("fact="): facts[a[5:]] = True
        else:
            name, _, only = a.partition("#")
            file, row = scenes.find(ROOT, name)
            land = next((v for k, v in LANDS.items() if file.startswith(k)), "")
            ask["scenes"].append({"id": name, "row": row, "land": row.get("land", land), "only": [int(x) for x in only.split("+")] if only else []})
    for s in ask["scenes"]: s["facts"] = facts
    name = f"{time.time():.3f}-{os.getpid()}"
    pack = io.BytesIO()
    with tarfile.open(fileobj=pack, mode="w:gz") as t:
        def add(path: str, data: bytes) -> None:
            info = tarfile.TarInfo(f"{name}/{path}")
            info.size = len(data)
            t.addfile(info, io.BytesIO(data))
        add("ask.json", json.dumps(ask, ensure_ascii=False).encode())
        for f in sorted((ROOT / "game/sets/staged").glob("*.gd")): add(f.name, f.read_bytes())
    host, _, folder = BENCH.rpartition(":")
    there = f"""set -e; cd {folder}; mkdir -p in out .new; tar xzf - -C .new; from=$(wc -c < log); touch .new/{name}/here; mkdir -p out/{name}; mv .new/{name} in/{name}
      trap 'rm -rf in/{name} out/{name}' EXIT; trap 'exit 1' HUP TERM INT PIPE
      for i in $(seq 9000); do [ -e out/{name}/done ] && break; [ $((i % 10)) = 0 ] && {{ touch -c in/{name}/here; printf '\n' >&2; }}; sleep .1; done
      [ -e out/{name}/done ] || echo "no answer in 15 minutes: is the bench open?" >&2
      tail -c +$((from+1)) log | sed -n '/ASKED {name}/,/ANSWERED {name}/p' | grep -vE '^\\s*$|ASKED' > out/{name}/log || true
      cd out/{name}; ls *.jpg >/dev/null 2>&1 && montage -label '%t' *.jpg -tile 3x -geometry 640x360+3+3 -pointsize 12 sheet.jpg; tar cf - .; cd ../.."""
    got = subprocess.run(["ssh", host, there] if host else ["bash", "-c", there], input=pack.getvalue(), stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if words := got.stderr.decode().strip(): print(words, file=sys.stderr)
    out.mkdir(parents=True, exist_ok=True)
    for old in out.glob("*.jpg"): old.unlink()
    with tarfile.open(fileobj=io.BytesIO(got.stdout)) as t: t.extractall(out, filter="data")
    print((out / "log").read_text())
    print(f"{len(list(out.glob('*.jpg')))} pictures in {out}")
    return 0 if (out / "done").exists() else 1


if __name__ == "__main__":
    raise SystemExit(main())
