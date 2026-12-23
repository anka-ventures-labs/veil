"""Tells the engine how to import the pictures: compressed for the graphics
card, with smaller copies for distance. Run after new pictures appear.
  python3 people/make/imports.py art/people"""
import re
import sys
from pathlib import Path

LAYERS = """[remap]

importer="2d_array_texture"
type="CompressedTexture2DArray"

[deps]

source_file="res://%s"

[params]

compress/mode=2
compress/high_quality=true
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/channel_pack=1
mipmaps/generate=true
mipmaps/limit=-1
slices/horizontal=4
slices/vertical=5
"""
PLAIN = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://%s"

[params]

compress/mode=2
compress/high_quality=true
compress/normal_map=2
mipmaps/generate=true
mipmaps/limit=-1
process/fix_alpha_border=false
detect_3d/compress_to=0
"""
for p in sorted(Path(sys.argv[1]).rglob("*.webp")):
    f = Path(str(p) + ".import")
    text = (LAYERS if p.stem == "weave" else PLAIN) % p.as_posix()
    old = f.read_text() if f.exists() else ""
    uid = re.search(r'uid="[^"]+"', old)
    want = "2d_array" if p.stem == "weave" else "compress/mode=2"
    if want in old and "generate=true" in old:
        continue
    if uid and p.stem != "weave":
        text = text.replace('type="CompressedTexture2D"\n', 'type="CompressedTexture2D"\n%s\n' % uid[0])
    f.write_text(text)
    print(p)
