#!/usr/bin/env python3
"""Writes game/story/credits.json, what the credits page shows: every work whose
licence asks for its maker's name, then who else is owed thanks."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FIXED = [
    ("The rifle", [("Sniper Rifle (modified)", "awakov_dawid", "CC BY 4.0", "https://sketchfab.com/3d-models/sniper-rifle-e5930a4ddbec4cae9909706e29c8d55a")]),
    ("Attribution licences", [(f"Creative Commons Attribution {v}", "Creative Commons", f"CC BY {v}", f"https://creativecommons.org/licenses/by/{v}/") for v in ("4.0", "3.0")]),
    ("People", [("Rocketbox avatars and motion", "Microsoft", "MIT", "https://github.com/microsoft/Microsoft-Rocketbox"),
                ("Five motions from the Graphics Lab Motion Capture Database", "Carnegie Mellon University", "", "http://mocap.cs.cmu.edu")]),
    ("Surfaces, furniture and skies", [("Scans", "Poly Haven", "CC0", "https://polyhaven.com")]),
    ("Paintings and arms", [("Open Access collection", "The Metropolitan Museum of Art", "CC0", "https://www.metmuseum.org/art/collection")]),
    ("Engines", [("Atum World", "Anka Ventures", "", ""), ("Godot Engine", "Its contributors", "MIT", "https://godotengine.org/license/")]),
    ("Letters", [("LXGW WenKai TC", "LXGW", "OFL 1.1", "https://openfontlicense.org"), ("Noto fonts", "The Noto project", "OFL 1.1", "https://openfontlicense.org")]),
]

sounds = json.loads((ROOT / "sound/recipe.json").read_text())["sources"].values()
named = sorted({(s["title"].rsplit(".", 1)[0] if s["title"][-4:].lower() in (".wav", ".mp3", ".ogg", "flac") else s["title"], s["by"], s["license"].replace("CC-BY-", "CC BY "), s["page"])
                for s in sounds if s["license"].startswith("CC-BY")}, key=lambda s: (s[1].lower(), s[0], s[3]))
free = sorted({s["by"] for s in sounds if s["license"].startswith("CC0")}, key=str.lower)
out = [dict(head=h, rows=[dict(zip(("what", "by", "licence", "page"), r)) for r in rows]) for h, rows in FIXED]
out.insert(1, dict(head="Recordings, cut and mixed for the game", rows=[dict(zip(("what", "by", "licence", "page"), r)) for r in named]))
out.append(dict(head="Recordings given to everyone (CC0)", rows=[dict(what=", ".join(free[i:i + 3]), by="", licence="CC0", page="https://freesound.org") for i in range(0, len(free), 3)]))
(ROOT / "game/story/credits.json").write_text(json.dumps(out, indent=1, ensure_ascii=False) + "\n")
print(len(named), "to name,", len(free), "to thank")
