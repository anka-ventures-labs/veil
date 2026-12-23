#!/usr/bin/env python3
"""The atlas of ink: hanging scrolls and a screen from the Metropolitan
Museum's open access pictures (CC0), written sheets, notices and shop cloths.

    props/make/prints.py     writes art/props/prints_albedo.webp and make/prints.json
"""
import json, sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, str(Path(__file__).parent))
import mesh
import scans
import sources

Image.MAX_IMAGE_PIXELS = None
MET = "https://images.metmuseum.org/CRDImages/as/original/"
# name: (file, crop as shares of the picture, height of the real thing in metres)
PICTURES = {
    "landscape": ("DP-36818-002.jpg", (.187, .032, .819, .961), .92),   # 41185 Zhang Yu, 1366
    "old_tree": ("DP235590.jpg", (.035, .035, .975, .955), 1.67),        # 39547 Wu Zhen, 1338
    "bamboo": ("DP154126.jpg", (.277, .02, .686, .985), 2.03),           # 44590 Xia Chang, about 1460
    "peonies": ("13_220_88.jpg", (.038, .018, .985, .98), 1.96),         # 40424 unidentified
    "plum": ("DP235486.jpg", (.162, .06, .835, .945), 1.07),             # 41191 Ni Jing, 14th century
    "cranes": ("DP277568.jpg", (.112, .025, .885, .982), 1.99),          # 36105 Shen Quan
}
HILLS = "DP144257_crd.jpg"      # 40056 unidentified, 12th century
BOLD = "DT6277_CRD.jpg"         # 40105 Yelu Chucai, 1240
WILD = "DP153769.jpg"           # 39918 Huang Tingjian, about 1095
FONT = "https://github.com/google/fonts/raw/main/ofl/lxgwwenkaitc/LXGWWenKaiTC-Bold.ttf"   # regular script, OFL 1.1
SIDE = 2048
rng = np.random.default_rng(4)


def met(file):
    return Image.open(sources.plain("met_" + file, MET + file)).convert("RGB")


def crop(im, box):
    w, h = im.size
    return im.crop((int(box[0] * w), int(box[1] * h), int(box[2] * w), int(box[3] * h)))


def noise(h, w, scale):
    small = rng.random((max(2, int(h / scale)), max(2, int(w / scale))))
    return np.asarray(Image.fromarray((small * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), np.float32) / 255


def sheet(w, h, colour, age=.25):
    """Paper or cloth of one colour with stains, fibres and darker edges."""
    n = noise(h, w, 90) * .6 + noise(h, w, 24) * .3 + noise(h, w, 5) * .1
    y, x = np.mgrid[0:h, 0:w]
    edge = np.minimum(np.minimum(x, w - x) / w, np.minimum(y, h - y) / h)
    tone = 1 + age * (n - .55) - age * .9 * np.exp(-edge * 28)
    return Image.fromarray(np.clip(np.array(colour)[None, None] * tone[..., None] + rng.normal(0, 2.0, (h, w, 1)), 0, 255).astype(np.uint8))


def write(im, text, size, ink=(28, 24, 22), at=(0, 0), step=1.12, column=1.35, fade=.12):
    """Columns from right to left, brush characters a little uneven."""
    font = ImageFont.truetype(str(FACE), size)
    layer = Image.new("L", im.size)
    d = ImageDraw.Draw(layer)
    x = im.size[0] - at[0] - size
    for line in text:
        y = at[1]
        for c in line:
            d.text((x + rng.normal(0, size * .025), y + rng.normal(0, size * .02)), c, font=font, fill=int(255 * (1 - fade * rng.random() * 2)))
            y += size * step
        x -= size * column
    dry = noise(im.size[1], im.size[0], max(2, size / 26))
    mask = np.asarray(layer.filter(ImageFilter.GaussianBlur(size * .008)), np.float32) / 255 * np.clip(.82 + (dry - .3) * .5, 0, 1)
    base = np.asarray(im, np.float32)
    im.paste(Image.fromarray((base * (1 - mask[..., None]) + np.array(ink) * mask[..., None]).astype(np.uint8)))
    return im


def seal(im, at, size):
    d = Image.new("L", (size, size), 0)
    p = ImageDraw.Draw(d)
    p.rectangle((0, 0, size - 1, size - 1), fill=230)
    f = ImageFont.truetype(str(FACE), size // 2)
    for i, c in enumerate("靈州之印"): p.text(((1 - i // 2) * size // 2, i % 2 * size // 2 - 2), c, font=f, fill=0)
    m = np.asarray(d, np.float32) / 255 * (.55 + .45 * noise(size, size, 4))
    im.paste(Image.new("RGB", (size, size), (158, 34, 22)), at, Image.fromarray((m * 215).astype(np.uint8)))
    return im


atlas = Image.new("RGB", (SIDE, SIDE), (120, 105, 80))
places, cursor = {}, [0, 0, 0]


def put(name, im):
    """Left to right in rows, with a border of its own colour for mipmaps."""
    w, h = im.size
    if cursor[0] + w + 8 > SIDE: cursor[0], cursor[1], cursor[2] = 0, cursor[1] + cursor[2], 0
    x, y = cursor[0] + 4, cursor[1] + 4
    if y + h + 4 > SIDE: raise SystemExit(f"atlas full at {name}")
    atlas.paste(im.resize((w + 8, h + 8)), (x - 4, y - 4))
    atlas.paste(im, (x, y))
    cursor[0] += w + 8
    cursor[2] = max(cursor[2], h + 8)
    places[name] = [x / SIDE, y / SIDE, (x + w) / SIDE, (y + h) / SIDE, w / h]


FACE = sources.plain("kai.ttf", FONT)
if __name__ == "__main__":
    for name, (file, box, _) in PICTURES.items():
        im = crop(met(file), box)
        im = im.resize((int(im.size[0] * 690 / im.size[1]), 690), Image.LANCZOS)
        put(name, im)
    hills = crop(met(HILLS), (0, .09, 1, .95))
    w, h = hills.size
    for k in range(4):
        put(f"hills_{k}", hills.crop((w * k // 4, 0, w * (k + 1) // 4, h)).resize((300, 480), Image.LANCZOS))
    put("letter_bold", crop(met(BOLD), (.02, .03, .66, .97)).resize((520, 330), Image.LANCZOS))
    put("letter_wild", crop(met(WILD), (.01, .04, .86, .96)).resize((520, 265), Image.LANCZOS))
    figures = "一二三四五六七八九十百兩錢分石斗匹疋鹽米布銀收付入出正月初廿"
    for k in range(2):
        page = sheet(300, 400, (222, 206, 172), .2)
        d = ImageDraw.Draw(page)
        for x in range(12, 300, 28): d.line((x, 26, x, 382), fill=(150, 62, 48), width=1)
        d.rectangle((10, 24, 291, 383), outline=(150, 62, 48), width=2)
        put(f"ledger_{k}", write(page, ["".join(rng.choice(list(figures), rng.integers(6, 16))) for _ in range(10)], 20, at=(14, 32), column=1.4))
    notice = sheet(330, 440, (214, 196, 158), .35)
    write(notice, ["告示"], 74, at=(8, 26))
    write(notice, ["靈州府為曉諭事照得", "鹽課正銀每石二錢", "一更三點閉門凡無燈", "牌者不得夜行違者杖", "舉報者賞銀五兩各宜", "知悉特示"], 27, at=(96, 34), column=1.3)
    put("notice", seal(notice, (24, 330), 74))
    small = sheet(230, 330, (226, 212, 180), .3)
    write(small, ["招工", "北門外磚窯", "日給米一升"], 40, at=(16, 20), column=1.5)
    put("bill", small)
    for name, c, ground, ink in (("tea", "茶", (74, 82, 68), (226, 214, 184)), ("wine", "酒", (178, 162, 130), (120, 26, 18)), ("pawn", "當", (50, 51, 58), (222, 208, 176)),
                                 ("medicine", "藥", (180, 168, 140), (24, 22, 22)), ("rice", "米", (118, 46, 36), (226, 210, 176)), ("cloth", "布", (62, 74, 92), (228, 216, 186))):
        s = sheet(210, 400, ground, .6)
        d = ImageDraw.Draw(s)
        write(s, [c], 168, ink, at=(21, 108), fade=.05)
        d.rectangle((9, 9, 200, 390), outline=tuple(int(g * .72 + i * .28) for g, i in zip(ground, ink)), width=4)
        put("sign_" + name, s)
    print("rows end at", cursor[1] + cursor[2])
    atlas.save(scans.OUT / "prints_albedo.webp", quality=84, method=6)
    scans.importer(scans.OUT / "prints_albedo.webp")
    (Path(__file__).parent / "prints.json").write_text(json.dumps(places, indent=1) + "\n")
    sources.forget("files")
