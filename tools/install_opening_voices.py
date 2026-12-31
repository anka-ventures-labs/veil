#!/usr/bin/env python3
"""Convert and install real voice recordings for the opening cutscenes.

Reads spoken line IDs from game/story/cutscenes.json (storm, found, wake),
converts matching .wav/.mp3/.m4a files from an input folder into 32 kHz mono
Ogg Vorbis (-18 LUFS) inside game/sets/lines/, updates shot durations in
game/story/cutscenes.json and 30 fps lip-sync tracks in
game/story/performances.json, and reports what is installed or missing.

Usage:
    python3 tools/install_opening_voices.py --check [recordings_dir]
    python3 tools/install_opening_voices.py recordings_dir
"""
import argparse
import json
import math
import shutil
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CUTSCENES_PATH = ROOT / "game/story/cutscenes.json"
PERFORMANCES_PATH = ROOT / "game/story/performances.json"
LINES_DIR = ROOT / "game/sets/lines"
OPENING_SCENES = ("storm", "found", "wake")
AUDIO_EXTS = (".wav", ".mp3", ".m4a")
TARGET_LUFS = -18.0
DEFAULT_TAIL = 0.35
MIN_SPEECH_SEC = 1.60


def load_opening_lines(cutscenes: dict) -> list[dict]:
    rows = []
    for scene in OPENING_SCENES:
        for idx, shot in enumerate(cutscenes[scene]["shots"]):
            vid = shot.get("voice")
            if not vid:
                continue
            speaker, text = shot["says"][0]
            rows.append({
                "scene": scene,
                "shot_index": idx,
                "beat": shot.get("beat", vid),
                "id": vid,
                "speaker": speaker,
                "text": text,
                "lead": float(shot.get("lead", 0.14)),
                "time": float(shot["time"]),
                "shot": shot,
            })
    return rows


def find_recordings(folder: Path) -> dict[str, Path]:
    found = {}
    for p in sorted(folder.iterdir()):
        if not p.is_file():
            continue
        ext = p.suffix.lower()
        if ext in AUDIO_EXTS:
            stem = p.stem
            if stem not in found:
                found[stem] = p
    return found


def probe_duration(path: Path) -> float:
    out = subprocess.check_output(
        [
            "ffprobe", "-v", "error",
            "-show_entries", "format=duration",
            "-of", "default=noprint_wrappers=1:nokey=1",
            str(path),
        ],
        text=True,
    ).strip()
    return float(out)


def _vorbis_codec_args() -> list[str]:
    out = subprocess.check_output(
        ["ffmpeg", "-hide_banner", "-encoders"],
        text=True,
        stderr=subprocess.DEVNULL,
    )
    if "libvorbis" in out:
        return ["-ac", "1", "-ar", "32000", "-c:a", "libvorbis", "-q:a", "4"]
    return ["-ac", "2", "-ar", "32000", "-c:a", "vorbis", "-strict", "-2", "-b:a", "96k"]


def convert_to_ogg(src: Path, dst: Path) -> float:
    dst.parent.mkdir(parents=True, exist_ok=True)
    cmd = [
        "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
        "-i", str(src),
        "-af", f"loudnorm=I={TARGET_LUFS}:TP=-1.5:LRA=7",
        *_vorbis_codec_args(),
        str(dst),
    ]
    subprocess.run(cmd, check=True)
    return probe_duration(dst)


def extract_lipsync(ogg_path: Path, dur: float) -> list:
    """Compute a 30 fps [duration, jaw, round] envelope from real voice audio."""
    rate = 3000
    raw = subprocess.check_output(
        [
            "ffmpeg", "-v", "error", "-i", str(ogg_path),
            "-ac", "1", "-ar", str(rate), "-f", "s16le", "-",
        ]
    )
    samples = struct.unpack(f"<{len(raw) // 2}h", raw) if raw else ()
    frames = max(6, round(dur * 30.0))
    step = rate // 30
    rms = []
    for i in range(frames):
        chunk = samples[i * step:(i + 1) * step]
        if not chunk:
            rms.append(0.0)
        else:
            rms.append(math.sqrt(sum(s * s for s in chunk) / len(chunk)) / 32768.0)
    peak = max(rms) if rms else 0.0
    if peak < 1e-5:
        return [round(dur, 3), [0] * frames, [0] * frames]
    jaw = [min(96, int(round((v / peak) ** 0.7 * 92.0))) for v in rms]
    rnd = [min(70, int(round(j * 0.45))) for j in jaw]
    return [round(dur, 3), jaw, rnd]


def save_cutscenes(cutscenes: dict) -> None:
    lines = ["{"]
    keys = list(cutscenes.keys())
    for i, k in enumerate(keys):
        comma = "," if i < len(keys) - 1 else ""
        lines.append(
            f'{json.dumps(k, ensure_ascii=False)}:'
            f'{json.dumps(cutscenes[k], ensure_ascii=False, separators=(",", ":"))}{comma}'
        )
    lines.append("}")
    CUTSCENES_PATH.write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Install or check real opening voice recordings for Veil of the Mandate."
    )
    parser.add_argument(
        "folder", nargs="?", type=Path,
        help="Folder containing <line_id>.wav/.mp3/.m4a recordings.",
    )
    parser.add_argument(
        "--check", action="store_true",
        help="Check installed and available recordings without modifying files.",
    )
    args = parser.parse_args()

    if not args.check and args.folder is None:
        parser.error("provide a recordings folder, or use --check")
    if args.folder is not None and not args.folder.is_dir():
        print(f"ERROR: folder not found: {args.folder}", file=sys.stderr)
        return 2

    cutscenes = json.loads(CUTSCENES_PATH.read_text(encoding="utf-8"))
    rows = load_opening_lines(cutscenes)
    expected_ids = {r["id"] for r in rows}
    sources = find_recordings(args.folder) if args.folder else {}
    unmatched = sorted(set(sources) - expected_ids)

    if args.check:
        installed = [r for r in rows if (LINES_DIR / f"{r['id']}.ogg").is_file()]
        ready = [r for r in rows if r["id"] in sources]
        missing = [
            r for r in rows
            if not (LINES_DIR / f"{r['id']}.ogg").is_file() and r["id"] not in sources
        ]
        print(f"Opening voice lines: {len(rows)} total")
        print(f"  Installed in game/sets/lines/: {len(installed)}/{len(rows)}")
        if args.folder:
            print(f"  Ready in {args.folder}: {len(ready)}/{len(rows)}")
        if missing:
            print(f"  Missing ({len(missing)}):")
            for scene in OPENING_SCENES:
                ids = [r["id"] for r in missing if r["scene"] == scene]
                if ids:
                    print(f"    {scene} ({len(ids)}): {', '.join(ids)}")
        else:
            print("  Missing: 0 (complete!)")
        if unmatched:
            print(f"  Unmatched files in {args.folder}: {', '.join(unmatched)}")
        return 0

    for tool in ("ffmpeg", "ffprobe"):
        if shutil.which(tool) is None:
            print(f"ERROR: {tool} not found on PATH", file=sys.stderr)
            return 2

    performances = json.loads(PERFORMANCES_PATH.read_text(encoding="utf-8"))
    installed_now = []
    for r in rows:
        src = sources.get(r["id"])
        if not src:
            continue
        dst = LINES_DIR / f"{r['id']}.ogg"
        dur = convert_to_ogg(src, dst)
        performances[r["id"]] = extract_lipsync(dst, dur)
        shot = r["shot"]
        lead = float(shot.get("lead", 0.14))
        new_time = round(max(lead + dur + DEFAULT_TAIL, lead + MIN_SPEECH_SEC + 0.2), 3)
        # Preserve sound cues and visor reveal thresholds.
        for sfx in shot.get("sound", []):
            new_time = max(new_time, round(float(sfx[0]) + 0.25, 3))
        if r["beat"] == "cake":
            new_time = max(new_time, 2.60)
        if "insert" in shot and r["beat"] != "cake":
            ins = float(shot["insert"]["at"])
            if ins >= new_time - 0.25:
                shot["insert"]["at"] = round(max(0.25, new_time * 0.52), 3)
        shot["time"] = new_time
        installed_now.append((r["id"], dur, new_time))

    if installed_now:
        save_cutscenes(cutscenes)
        PERFORMANCES_PATH.write_text(
            json.dumps(performances, separators=(",", ":")), encoding="utf-8"
        )

    missing = [r["id"] for r in rows if not (LINES_DIR / f"{r['id']}.ogg").is_file()]
    print(f"Installed {len(installed_now)} recording(s) into game/sets/lines/.")
    for vid, dur, new_time in installed_now:
        print(f"  {vid}: {dur:.2f}s audio -> shot {new_time:.2f}s")
    print(f"Still missing: {len(missing)}/{len(rows)}")
    if missing:
        print("  " + ", ".join(missing))
    if unmatched:
        print("Unmatched files ignored: " + ", ".join(unmatched))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
