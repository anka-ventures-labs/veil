"""Bring in the recordings the recipe names, one at a time, never a whole set.

Usage: python3 -I sound/fetch.py STORE [RAW]
Writes STORE/<key>.wav, mono and 24 bit, for tools/sound_bank.py. Downloads
are data: they are checked against the recipe's digest, decoded by ffmpeg and
never run. RAW is a folder with files already fetched, named by key.

Where a recording comes from ("origin" in the recipe):
  {"url"}                          a file of its own
  {"url", "bytes", "cut"}          a clip inside a hosted parquet file: a run
                                   of snappy blocks and the clip's place in it
  {"dataset", "split", "row"}      one row of a hosted Common Voice copy
"""
import hashlib
import json
import os
import subprocess
import sys
import tempfile
import time
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
BLOCK = 65536


def get(url, span=None):
    head = {"User-Agent": "asset-fetch/1.0"}
    if span:
        head["Range"] = f"bytes={span[0]}-{span[0] + span[1] - 1}"
    for wait in (3, 20, 60, 0):
        try:
            return urllib.request.urlopen(urllib.request.Request(url, headers=head), timeout=90).read()
        except OSError:
            if not wait:
                raise
            time.sleep(wait)


def unsnap(b):
    """Raw snappy, starting at a block. Copies never reach outside a block."""
    out, p = bytearray(), 0
    while p < len(b):
        tag, p = b[p], p + 1
        if tag & 3 == 0:
            n = tag >> 2
            if n > 59:
                n, p = int.from_bytes(b[p:p + n - 59], "little"), p + n - 59
            out += b[p:p + n + 1]
            p += n + 1
            continue
        if tag & 3 == 1:
            n, back, p = (tag >> 2 & 7) + 4, tag >> 5 << 8 | b[p], p + 1
        else:
            size = 2 if tag & 3 == 2 else 4
            n, back, p = (tag >> 2) + 1, int.from_bytes(b[p:p + size], "little"), p + size
        for _ in range(n):
            out.append(out[-back])
    return bytes(out)


def bring(origin):
    if "dataset" in origin:
        ask = urllib.parse.urlencode({"dataset": origin["dataset"], "config": "default", "split": origin["split"],
                                      "offset": origin["row"], "length": 1})
        row = json.loads(get("https://datasets-server.huggingface.co/rows?" + ask))["rows"][0]["row"]
        return get(row["audio"][0]["src"])
    if "cut" in origin:
        a, n = origin["cut"]
        return unsnap(get(origin["url"], origin["bytes"]))[a:a + n]
    return get(origin["url"])


def store(key, source, folder, raw):
    path = folder / f"{key}.wav"
    if path.exists():
        return
    had = list(raw.glob(f"{key}.*")) if raw else []
    data = had[0].read_bytes() if had else bring(source["origin"])
    digest = hashlib.sha256(data).hexdigest()
    if source.get("digest", digest) != digest:
        raise SystemExit(f"{key} is not the recording in the recipe: {digest}")
    with tempfile.TemporaryDirectory() as work:
        file = Path(work, "in")
        file.write_bytes(data)
        a, b = source.get("keep", [0, 36000])
        # One microphone, not the sum of two: a sum of a spaced pair is hollow.
        side = source.get("side", 0)
        done = Path(work, "out.wav")
        subprocess.run(["ffmpeg", "-v", "error", "-ss", str(a), "-t", str(b - a), "-i", str(file), "-map", "0:a:0", "-af", f"pan=mono|c0=c{side}",
                        "-c:a", "pcm_s24le", "-rf64", "never", "-map_metadata", "-1", str(done)], check=True)
        plain(done)
        os.replace(done, path) if done.stat().st_dev == folder.stat().st_dev else path.write_bytes(done.read_bytes())


def plain(path):
    """ffmpeg marks 24 bit as "extensible", which Python's wave refused before 3.12."""
    b = bytearray(path.read_bytes())
    if b[20:22] == b"\xfe\xff":
        b[20:22] = b"\x01\x00"
        path.write_bytes(b)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    recipe = json.loads((HERE / "recipe.json").read_text())
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    raw = Path(sys.argv[2]) if len(sys.argv) > 2 else None
    with ThreadPoolExecutor(6) as pool:
        list(pool.map(lambda item: store(item[0], item[1], folder, raw), recipe["sources"].items()))
    print(len(recipe["sources"]), "recordings in", folder)
