#!/usr/bin/env python3
"""Takes one watched scene out of its file to edit it, and puts it back.

    python3 tools/scene.py out reunion > reunion.json     readable, one shot to a line
    python3 tools/scene.py in reunion reunion.json        back into the file it is from
    python3 tools/scene.py from ../other reunion ...      the scenes as they are in another checkout

Every scene is one line of its file, so two people can work on two scenes.
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FILES = ("game/story/cutscenes.json", "game/story/endings.json", "places/border/story/cutscenes.json",
         "places/capital/story/cutscenes.json")


def text(v) -> str:
    return json.dumps(v, ensure_ascii=False, separators=(",", ":"))


def find(root: Path, scene: str) -> tuple[str, dict]:
    for f in FILES:
        book = json.loads((root / f).read_text(encoding="utf-8"))
        if scene in book:
            return f, book[scene]
    raise SystemExit(f"No scene called {scene}")


def put(scene: str, row: dict, file: str = "") -> None:
    """Changes that one line and nothing else of the file."""
    path = ROOT / (file or find(ROOT, scene)[0])
    raw = path.read_text(encoding="utf-8")
    book = json.loads(raw)
    if scene in book:
        start = raw.index(f'"{scene}"')
        while True:
            after = raw[start + len(scene) + 2:].lstrip()
            if after.startswith(":"):
                body = raw.index("{", start)
                old, end = json.JSONDecoder().raw_decode(raw, body)
                if old == book[scene]:
                    break
            start = raw.index(f'"{scene}"', start + 1)
        new = raw[:body] + text(row) + raw[end:]
    else:
        end = raw.rstrip().rindex("}")
        new = raw[:end].rstrip() + ",\n" + text(scene) + ":" + text(row) + "\n}\n"
    assert json.loads(new) == book | {scene: row}
    path.write_text(new, encoding="utf-8")


def main() -> None:
    what, *rest = sys.argv[1:] or ["help"]
    if what == "out" and len(rest) == 1:
        _, row = find(ROOT, rest[0])
        head = {k: v for k, v in row.items() if k != "shots"}
        print("{" + ",\n".join(f"{text(k)}:{text(v)}" for k, v in head.items()) + ',\n"shots":[\n'
              + ",\n".join(text(s) for s in row["shots"]) + "\n]}")
    elif what == "in" and len(rest) == 2:
        put(rest[0], json.loads(Path(rest[1]).read_text(encoding="utf-8")))
    elif what == "from" and len(rest) > 1:
        for scene in rest[1:]:
            put(scene, find(Path(rest[0]), scene)[1], find(Path(rest[0]), scene)[0])
    else:
        raise SystemExit(__doc__)


if __name__ == "__main__":
    main()
