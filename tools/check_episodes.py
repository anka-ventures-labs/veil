#!/usr/bin/env python3
"""Verify game/story/episodes.json against Veil's real missions, cutscenes, endings, and audio files."""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def main() -> int:
    episodes = json.loads((ROOT / "game/story/episodes.json").read_text(encoding="utf-8"))
    missions = {m["id"]: m for m in json.loads((ROOT / "game/story/missions.json").read_text(encoding="utf-8"))["missions"]}
    cutscenes = json.loads((ROOT / "game/story/cutscenes.json").read_text(encoding="utf-8"))
    endings = json.loads((ROOT / "game/story/endings.json").read_text(encoding="utf-8"))
    for region in ("border", "capital"):
        reg_path = ROOT / f"places/{region}/story/cutscenes.json"
        if reg_path.is_file():
            reg_scenes = json.loads(reg_path.read_text(encoding="utf-8"))
            cutscenes.update(reg_scenes)
            endings.update(reg_scenes)
    lines_dir = ROOT / "game/sets/lines"

    errors = []
    seen_episodes = set()

    for ep in episodes.get("episodes", []):
        eid = ep["id"]
        if ep["episode"] in seen_episodes:
            errors.append(f"duplicate episode number: {ep['episode']}")
        seen_episodes.add(ep["episode"])

        for mid in ep.get("missions", []):
            if mid not in missions:
                errors.append(f"{eid}: unknown mission '{mid}'")
            elif missions[mid].get("act") not in ep.get("acts", []):
                errors.append(f"{eid}: mission '{mid}' is act {missions[mid].get('act')}, expected {ep.get('acts')}")

        for cid in ep.get("cutscenes", []):
            if cid not in cutscenes:
                errors.append(f"{eid}: unknown cutscene '{cid}'")

        for end_id in ep.get("endings", []):
            if end_id not in endings:
                errors.append(f"{eid}: unknown ending '{end_id}'")

        for ji in ep.get("jump_ins", []):
            if ji["mission"] not in missions:
                errors.append(f"{eid}: jump-in references unknown mission '{ji['mission']}'")

        for wav in ep.get("voiced_audio_refs", []):
            if not (lines_dir / wav).is_file():
                errors.append(f"{eid}: missing voiced audio '{wav}'")

    if errors:
        for e in errors:
            print("FAIL:", e, file=sys.stderr)
        return 1

    print(f"OK: verified {len(episodes['episodes'])} Hero's Journey episodes against Veil story data.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
