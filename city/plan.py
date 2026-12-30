#!/usr/bin/env python3
"""Lays out Lingzhou and writes city/plan.json, art/ground/cover.png and, with
--picture PATH, a map to look at.

The plan is a northern walled county town, after Pingyao: a market street and
an avenue that cross under a tower, a yamen on the west of the avenue, walls
with a ramp by each gate. The temple faces east with its pagoda in front of
the hall, as Liao foundations at Datong and Yingxian do. The palace is the
part that is not Pingyao. Everything else in the game reads the plan.

x east, z south, metres. A front faces local +Z, so yaw 0 looks south.
"""
import json
import math
import random
import sys
from pathlib import Path

import country
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
LAND = country.Height()
S, N, E, W = 0.0, math.pi, math.pi / 2, -math.pi / 2
# Footprints, frontage by depth, as in docs/ARCHITECTURE.md.
SIZE = dict(shop_a=(10.5, 8), shop_b=(10.5, 9), shop_c=(17, 10), shop_d=(5, 9), house_main=(11, 7.5), house_wing=(9, 5),
            house_gate=(4, 4), house_poor=(8, 5), hall_yamen=(20, 12), hall_temple=(22, 15), bell_pavilion=(8, 8), pagoda=(16, 16),
            hall_throne=(56, 40), palace_side=(24, 10), palace_gate=(26, 12), library=(19, 11), barracks=(26, 8), mansion=(19, 11),
            warehouse=(18, 10), market_tower=(14, 14), lookout=(6.6, 6.6), watchtower=(6.6, 6.6), stall_a=(4, 2), stall_b=(4, 2), stall_c=(4, 2), well=(2, 2),
            stele=(1.6, 1), city_wall=(10, 6), city_bastion=(12, 6), city_corner=(14, 14), city_gate=(30, 14), city_ramp=(24, 4),
            water_gate=(30, 6), city_wall_open=(10, 6), shelter_1=(5.2, 4.2), shelter_2=(9.9, 7.5), arch_wood=(18, 3), arch_stone=(10, 2), bridge_arch=(14, 24), bridge_flat=(4, 16), quay=(8, 1), quay_steps=(8, 3),
            yard_wall=(4, .5), palace_wall=(8, 1.2), palace_corner=(1.4, 1.4), yard_corner=(.6, .6), yard_wall_end=(.6, .6),
            farmhouse=(10.2, 6.2), mud_wall=(4, .5), mud_corner=(.7, .7), farm_gate=(4, 1.2), field_shrine=(1.9, 1.6), levy_bar=(6, 1), haystack=(3, 3), corn_rack=(3.6, .8), grave=(3.1, 3.6), grave_posts=(4, .3), ruin=(8.2, 6.2), kiln=(8, 5), landing=(3, 7), cave=(10.5, 8))
LINEAR = {"grave_posts", "mud_wall", "mud_corner", "levy_bar", "yard_wall", "yard_corner", "yard_wall_end", "palace_wall", "palace_corner", "quay", "quay_steps", "city_wall", "city_wall_open", "city_bastion", "city_ramp"}
# How many trees of a species were grown, art/nature/trees.json.
FORMS = dict(pine=3, scholar=3, elm=2, willow=3, ginkgo=2, persimmon=2, juniper=2, bamboo=3, plum=2)
STREET = 8.0      # half width of the market street
AVENUE = 9.0
LANE = 3.5
CANAL = 90.0
rng = random.Random(1820)
items, trees, props, marks, routes, areas = [], [], [], [], [], []
count = {}


def put(kind, x, z, yaw=0.0, y=0.0, tag="", stretch=1.0, id=None):
    count[kind] = count.get(kind, 0) + 1
    items.append(dict(id=id or f"{kind}_{count[kind]:03d}", type=kind, at=[round(x, 3), round(y, 3), round(z, 3)],
                      yaw=round(yaw, 5), stretch=round(stretch, 4), tag=tag, seed=rng.randrange(1 << 16)))
    return items[-1]


def front(kind, face, line, along, side, tag=""):
    """A building whose front stands on a street line."""
    w, d = SIZE[kind.rsplit("_", 1)[0] if kind[-1].isdigit() else kind]
    k = line + (d / 2 if side > 0 else -d / 2)
    return put(kind, along, k, face, tag=tag) if face in (S, N) else put(kind, k, along, face, tag=tag)


def shop():
    return rng.choice(["shop_a", "shop_a_2", "shop_a_3", "shop_b", "shop_b", "shop_b_2", "shop_b_3"])


def house():
    return rng.choice(["house_main", "house_main_2", "house_main_3"])


def row(a, b, line, side, face, tag, skip=(), pick=shop):
    """Fills a frontage from a to b, leaving a passage now and then."""
    at, since = a, 0
    while at < b - 5:
        kind = pick()
        w = SIZE[kind.rsplit("_", 1)[0] if kind[-1].isdigit() else kind][0]
        if at + w > b:
            if at + 5 <= b: kind, w = "shop_d", 5
            else: break
        mid = at + w / 2
        if any(p - w / 2 - 1.5 < mid < q + w / 2 + 1.5 for p, q in skip):
            at += .5
            continue
        front(kind, face, line, mid, side, tag)
        since += 1
        at += w + (2.6 if since % 3 == 0 else .15)


def wall(x0, z0, x1, z1, kind="yard_wall", tag="", gaps=()):
    """A run of modules between two points, each stretched a little to fit."""
    unit = SIZE[kind][0]
    length = math.hypot(x1 - x0, z1 - z0)
    dx, dz = (x1 - x0) / length, (z1 - z0) / length
    yaw = math.atan2(-dz, dx)
    cuts, at = [], 0.0
    for a, b in sorted(gaps):
        if a > at: cuts.append((at, a))
        at = b
    if at < length: cuts.append((at, length))
    for a, b in cuts:
        n = max(1, round((b - a) / unit))
        for i in range(n):
            m = a + (b - a) * (i + .5) / n
            put(kind, x0 + dx * m, z0 + dz * m, yaw, tag=tag, stretch=(b - a) / n / unit)


def compound(x0, z0, x1, z1, gate, tag, kind="yard_wall", gate_kind="house_gate", gate_yaw=None):
    """Walls round a rectangle with one gate, given as a side and a place on it."""
    side, at = gate
    half = SIZE[gate_kind][0] / 2
    runs = dict(s=(x0, z1, x1, z1), n=(x0, z0, x1, z0), w=(x0, z0, x0, z1), e=(x1, z0, x1, z1))
    face = dict(s=S, n=N, w=W, e=E)[side]
    for key, (a, b, c, d) in runs.items():
        gaps = []
        if key == side:
            m = at - (a if key in "ns" else b)
            gaps = [(m - half, m + half)]
        wall(a, b, c, d, kind, tag, gaps)
    corner = dict(palace_wall="palace_corner", mud_wall="mud_corner").get(kind, "yard_corner")
    for x, z in ((x0, z0), (x1, z0), (x0, z1), (x1, z1)): put(corner, x, z, tag=tag)
    x, z = (at, z1 if side == "s" else z0) if side in "ns" else (x0 if side == "w" else x1, at)
    put(gate_kind, x, z, face if gate_yaw is None else gate_yaw, tag=tag, id=tag + "_gate")


def courtyard(x, z, tag, poor=False):
    """A siheyuan 17 by 21 m, main hall north, gate at the south-east."""
    x0, x1, z0, z1 = x - 8.5, x + 8.5, z - 10.5, z + 10.5
    put("house_poor" if poor else house(), x, z0 + 4, S, tag=tag)
    if poor:
        if rng.random() < .6: put("house_poor", x0 + 2.8, z + 3.4, E, tag=tag)
    else:
        put("house_wing", x0 + 2.8, z + 1.9, E, tag=tag)
        if rng.random() < .75: put("house_wing", x1 - 2.8, z + 1.9, W, tag=tag)
    gate = x1 - 2.6
    wall(x0, z1, x1, z1, tag=tag, gaps=[(gate - x0 - 2, gate - x0 + 2)])
    put("house_gate", gate, z1 - .4, S, tag=tag)   # leaves 1.7 m between it and the wing
    for a in (x0, x1): wall(a, z0, a, z1, tag=tag)
    wall(x0, z0, x1, z0, tag=tag)
    if rng.random() < .6: tree(rng.choice(["persimmon", "scholar", "plum", "elm"]), x + rng.uniform(-1.5, 1.5), z + 2.5, .8)
    for _ in range(rng.randint(2, 4)):
        thing(rng.choice(["jar_large", "firewood", "wicker_basket_01", "wooden_bucket_01", "clothes_line", "jar_small", "wooden_barrel"]),
              x + rng.uniform(-3, 3), z + rng.uniform(5.5, 8), rng.uniform(0, 6.28))
    areas.append(dict(kind="yard", box=[x0, z0, x1, z1], tag=tag))
    if rng.random() < .34: mark("chest", x + rng.uniform(-2, 2), z - .9, rng.uniform(0, 6.28))


def tree(species, x, z, size=1.0):
    trees.append(dict(species=species, at=[round(x, 2), 0, round(z, 2)], yaw=round(rng.uniform(0, 6.283), 3),
                      size=round(size * rng.uniform(.88, 1.14), 3), variant=1 + rng.randrange(3) % FORMS[species]))


def thing(name, x, z, yaw=0.0, y=0.0):
    props.append(dict(name=name, at=[round(x, 3), round(y, 3), round(z, 3)], yaw=round(yaw, 4)))


def mark(kind, x, z, yaw=0.0, y=0.0, **more):
    marks.append(dict(kind=kind, at=[round(x, 3), round(y, 3), round(z, 3)], yaw=round(yaw, 4), **more))


# ---------------------------------------------------------------- city wall
def fortify():
    x, z = 150.0, 170.0
    ends, sides = (-100, -50, 50, 100), (-120, -70, -20, 50, 130)   # bastions
    for sign in (-1, 1):
        for k in range(-14, 15):
            along = k * 10.0
            if sign > 0 and abs(along) < 15.1: continue
            if abs(along) > 140: continue
            put("city_wall_open" if along in ends else "city_wall", along, sign * z, S if sign > 0 else N, tag="wall")
        for k in range(-16, 17):
            along = k * 10.0
            if sign > 0 and abs(along) < 15.1: continue
            if abs(along - CANAL) < 10.1: continue
            if abs(along) > 160: continue
            put("city_wall_open" if along in sides else "city_wall", sign * x, along, E if sign > 0 else W, tag="wall")
        put("water_gate", sign * x, CANAL, E if sign > 0 else W, tag="wall")
        for k in ends: put("city_bastion", k, sign * (z + 6), S if sign > 0 else N, tag="wall")
        for k in sides:
            put("city_bastion", sign * (x + 6), k, E if sign > 0 else W, tag="wall")
    for a, b, yaw in ((1, 1, S), (1, -1, E), (-1, -1, N), (-1, 1, W)): put("city_corner", a * x, b * z, yaw, tag="wall")
    put("city_gate", 0, z, S, tag="wall", id="south_gate")
    put("city_gate", x, 0, E, tag="wall", id="east_gate")
    put("city_ramp", 30, z - 5, N, tag="wall")
    put("city_ramp", x - 5, 32, W, tag="wall")
    put("city_ramp", -x + 5, -40, E, tag="wall")
    put("city_ramp", -30, -z + 5, S, tag="wall")


# ------------------------------------------------------------------ palace
def palace():
    t = "palace"
    x, north, south = 58.0, -160.0, -62.0
    compound(-x, north, x, south, ("s", 0.0), t, "palace_wall", "palace_gate")
    put("hall_throne", 0, -114, S, tag=t, id="throne")
    for s in (-1, 1):
        put("palace_side", s * 44, -86, -s * E, tag=t)
        tree("pine", s * 20, -78, 1.05)
        tree("pine", s * 50, -108, .95)
        tree("ginkgo", s * 38, -146, 1.0)
        thing("stone_lion_l" if s < 0 else "stone_lion_r", s * 9, -50.5)
        thing("bronze_vat", s * 15, -88)
        thing("incense_burner", s * 6, -86)
        for k in range(3): thing("stone_lantern", s * 11, -72 - 7 * k)
    put("hall_yamen", 0, -147, S, tag=t, id="residence")
    put("house_wing", -26, -146, E, tag=t)
    put("house_wing", 26, -146, W, tag=t)
    mark("chest", 51, -152)
    mark("chest", -51, -100)
    areas.append(dict(kind="court", box=[-x, north, x, south], tag=t))


# ------------------------------------------------------------------ temple
def temple():
    t = "temple"
    compound(-142, -36, -66, 40, ("e", 0.0), t)
    put("pagoda", -94, 0, E, tag=t, id="pagoda")
    put("hall_temple", -126, 0, E, tag=t, id="temple_hall")
    put("bell_pavilion", -78, -20, E, tag=t, id="bell")
    put("bell_pavilion", -78, 20, E, tag=t, id="drum")
    for i, x in enumerate((-124, -110, -96)): put(house(), x, 33.5, N, tag=t, id=f"hospice_{i + 1}")
    for x in (-128, -114): put(house(), x, -30, S, tag=t)
    for x, z in ((-108, -12), (-108, 12), (-84, -10), (-84, 10), (-136, -20), (-136, 20)): tree("juniper", x, z)
    tree("ginkgo", -92, -26, 1.25)
    tree("pine", -100, 21, 1.0)
    thing("incense_burner", -111, 0, E)
    thing("bronze_bell", -78, -20, 0, .5)
    thing("war_drum", -78, 20, 0, .5)
    for z in (-6, 6): put("stele", -72.5, z, E, tag=t)
    mark("chest", -138, -31)
    mark("chest", -86, 34)
    areas.append(dict(kind="court", box=[-142, -36, -66, 40], tag=t))


# ----------------------------------------------------------------- archive
def archive():
    t = "archive"
    compound(-142, -154, -76, -48, ("e", -78.0), t)
    put("library", -110, -112, S, tag=t, id="library")
    put(house(), -110, -146, S, tag=t, id="censor_house")
    put("house_wing", -128, -138, E, tag=t)
    put("house_wing", -92, -138, W, tag=t)
    put(house(), -132, -100, E, tag=t)
    put("bell_pavilion", -124, -74, E, tag=t, id="pond_pavilion")
    for x, z in ((-98, -58), (-90, -96), (-136, -58), (-134, -120)): tree("pine", x, z, rng.uniform(.75, 1))
    for x, z in ((-140, -84), (-139, -88), (-139, -92), (-82, -142), (-84, -146), (-82, -150)): tree("bamboo", x, z)
    tree("plum", -100, -92)
    for x, z in ((-88, -64), (-118, -58), (-94, -120), (-138, -130), (-86, -108)): tree(rng.choice(("plum", "scholar", "ginkgo")), x, z, .85)
    for x, z in ((-130, -56), (-131, -53), (-128, -53), (-100, -54), (-97.5, -52)): tree("bamboo", x, z)
    tree("willow", -112, -62, .9)
    for x, z in ((-106, -68), (-116, -82), (-102, -80)): thing("garden_rock", x, z, rng.uniform(0, 6))
    areas.append(dict(kind="pond", box=[-120, -80, -104, -66], tag=t))
    areas.append(dict(kind="garden", box=[-142, -154, -76, -48], tag=t))
    mark("chest", -138, -150)
    mark("chest", -82, -54)


# ---------------------------------------------------------------- barracks
def barracks():
    t = "barracks"
    compound(76, -154, 142, -48, ("w", -96.0), t)
    put("barracks", 110, -146, S, tag=t)
    put("barracks", 134, -118, W, tag=t)
    put("hall_yamen", 130, -84, W, tag=t, id="command_hall")
    put("barracks", 110, -56, N, tag=t)
    put("warehouse", 87, -132, E, tag=t, id="armoury")
    for k in range(5): thing("weapon_rack", 92 + 6 * k, -66.5, N)
    for k in range(3): thing("target_butt", 100 + 5 * k, -136, 0)
    thing("war_drum", 116, -96, W)
    for k in range(4): thing("banner", 84, -108 + 8 * k, E)
    for k in range(4): thing("banner", 122, -124 + 14 * k, W)
    for x, z in ((80, -101), (80, -91), (96, -70), (120, -70), (97, -140.5), (123, -140.5)): thing("brazier_watch", x, z)
    for k in range(3): thing("weapon_rack", 121.5, -92 + 8 * k, W)
    for x, z, y in ((82, -118, .3), (84, -75, 1.9), (104, -64, .2)): thing("cart_hand", x, z, y)
    for x, z in ((79, -124), (79, -122.8), (79.2, -121), (88, -63), (89.2, -62.6), (127, -141), (128.2, -141.2)): thing("sacks" if x < 79.1 else "barrel", x, z, rng.uniform(0, 6))
    thing("trough", 80, -70, E)
    thing("vat_water", 96, -62)
    tree("elm", 84, -60, 1.1)
    tree("elm", 80, -138, .9)
    tree("scholar", 118, -128, .95)
    mark("chest", 138, -150)
    mark("chest", 80, -146)
    areas.append(dict(kind="drill", box=[76, -154, 142, -48], tag=t))


# ------------------------------------------------------------------- yamen
def yamen():
    t = "yamen"
    compound(-62, 20, -22, 47, ("s", -42.0), t)
    put("hall_yamen", -42, 28, S, tag=t, id="yamen_hall")
    put("house_wing", -58, 39, E, tag=t)
    put("house_wing", -26, 39, W, tag=t)
    thing("war_drum", -37, 45, S)
    thing("stone_lion_l", -46, 49.2)
    thing("stone_lion_r", -38, 49.2)
    thing("notice_board", -30, 49, S)
    tree("scholar", -51, 40, .9)
    mark("chest", -59, 24)
    areas.append(dict(kind="court", box=[-62, 20, -22, 47], tag=t))


# -------------------------------------------------------- the salt merchant
def exchange():
    t = "exchange"
    compound(78, 19, 141, 47, ("s", 108.0), t)
    put("mansion", 108, 26.5, S, tag=t, id="mansion")
    put("house_wing", 90, 36, E, tag=t)
    put("house_wing", 126, 36, W, tag=t)
    put(house(), 134, 25, S, tag=t)
    tree("plum", 99, 40)
    tree("persimmon", 118, 41, .9)
    for k in range(4): thing("jar_large", 86 + 1.3 * k, 23)
    mark("chest", 138, 43)
    mark("chest", 82, 30)
    areas.append(dict(kind="court", box=[78, 19, 141, 47], tag=t))
    for x in (90, 111, 132): put("warehouse", x, 73, S, tag=t, id=f"salt_store_{x}")
    for x in (80, 101, 122):
        thing("sacks", x, 79.5)
        thing("hand_cart", x + 2.8, 80.5, .5)
    mark("chest", 121.5, 66)


# ---------------------------------------------------------------- streets
def streets():
    # Market street, both sides, broken at the crossing and the cross lanes.
    lanes = [(-70 - LANE, -70 + LANE), (70 - LANE, 70 + LANE)]
    for a, b in ((-60, -14), (14, 66), (75, 132)):
        row(a, b, -STREET, -1, S, "market", lanes)
        row(a, b, STREET, 1, N, "market", lanes)
    # The avenue south of the crossing and north of it.
    for a, b in ((21, 47.5), (56, 77), (111, 154)):
        row(a, b, -AVENUE, -1, E, "avenue", [(129.5, 135.5)])
        row(a, b, AVENUE, 1, W, "avenue", [(129.5, 135.5)])
    row(-46, -21, -AVENUE, -1, E, "avenue")
    row(-46, -21, AVENUE, 1, W, "avenue")
    put("market_tower", 0, 0, S, tag="market", id="market_tower")
    put("arch_wood", -59, 0, E, tag="market")
    put("arch_wood", 0, 60, S, tag="avenue")
    put("arch_stone", 0, -40, S, tag="avenue", id="palace_arch")
    # Stalls stand out from the shop fronts, goods to the middle.
    for k, x in enumerate(range(-50, 66, 9)):
        if abs(x) < 14: continue
        for s in (-1, 1):
            if rng.random() < .82: put(rng.choice(["stall_a", "stall_b", "stall_c"]), x + rng.uniform(-1.5, 1.5), s * 5.3, N if s > 0 else S, tag="market")
    for k in range(-56, 66, 12):
        if abs(k) < 12: continue
        props.append(dict(name="lantern_string", at=[k, 5.6, -STREET + .4], to=[k + rng.uniform(-1.5, 1.5), 5.6, STREET - .4], yaw=0))
    for z in range(-44, 160, 13):
        if abs(z) < 14 or 76 < z < 106: continue
        for s in (-1, 1): thing("lantern_post", s * (AVENUE - 1.4), z, -s * E)
    for x in range(80, 134, 13):
        for s in (-1, 1): thing("lantern_post", x, s * (STREET - 1.4), N if s > 0 else S)
    for x, z in ((-46, 6.9), (24, -6.9), (49, 6.9), (-28, -6.9), (90, 5.6), (112, -5.8)): tree("scholar", x, z, .85)
    for z in (28, 44, 70, 116, 142):
        for s in (-1, 1):
            if rng.random() < .7: tree(rng.choice(["scholar", "elm"]), s * 6.6, z + rng.uniform(-2, 2), .9)


def blocks():
    # North of the market, between it and the palace street.
    for s in (-1, 1):
        for x in (31, 50): courtyard(s * x, -31.5, "residential")
    for x in (88, 109, 130): courtyard(x, -31.5, "residential")
    # South of the market, east of the avenue.
    for x in (31, 50): courtyard(x, 32, "residential")
    # Between the lane and the canal.
    for s in (-1, 1):
        for x in (31, 50): courtyard(s * x, 66.5, "residential")
    # South ward.
    for z in (120.7, 146.2):
        for x in (31, 50): courtyard(x, z, "south", rng.random() < .35)
        for x in (-31, -50): courtyard(x, z, "south", rng.random() < .35)
    for x in (87, 133): courtyard(x, 120.7, "south", True)
    for x in (87, 110, 133): courtyard(x, 146.2, "south", True)
    for x in (-87, -133): courtyard(x, 120.7, "south", True)
    for x in (-87, -110, -133): courtyard(x, 146.2, "south", True)
    put("shop_c", 19.5, 105, N, tag="quay", id="teahouse")
    put("shop_c", -19.5, 105, N, tag="quay", id="inn")


def garden():
    t = "gardens"
    put("bell_pavilion", -108, 62, S, tag=t, id="garden_pavilion")
    put(house(), -86, 62, S, tag=t, id="gardener")
    for x, z in ((-120, 56), (-98, 74), (-122, 74), (-136, 62)): tree("ginkgo", x, z, 1.1)
    for x, z in ((-114, 50), (-78, 74), (-138, 76)): tree("pine", x, z, .85)
    for x, z in ((-130, 48), (-100, 52)): tree("plum", x, z)
    for x, z in ((-116, 66), (-96, 60), (-128, 68)): thing("garden_rock", x, z, rng.uniform(0, 6))
    areas.append(dict(kind="garden", box=[-144, 44, -76, 80], tag=t))
    mark("chest", -140, 48)


def canal():
    put("bridge_arch", 0, CANAL, S, tag="canal", id="great_bridge")
    for s in (-1, 1): put("bridge_flat", s * 70, CANAL, S, tag="canal")
    steps = {-44, 44, -108, 108}
    for s in (-1, 1):
        face = S if s < 0 else N
        for k in range(-17, 18):
            x = k * 8 + 4 * 0
            if abs(x) > 140: continue
            put("quay_steps" if x in steps or -x in steps else "quay", x, CANAL + s * 6, face, tag="canal")
        for x in range(-138, 140, 15):
            if abs(x) < 14 or abs(abs(x) - 70) < 7: continue
            if rng.random() < .78: tree("willow", x + rng.uniform(-2, 2), CANAL + s * 9.3, 1.0)
    for x, yaw in ((-40, .05), (28, -.04), (52, .03), (104, 3.1), (-100, .08), (-20, 3.2)):
        props.append(dict(name="sampan", at=[x, -1.1, CANAL + (3.6 if x % 8 else -3.6)], yaw=round(yaw + E, 3), float=True))
    areas.append(dict(kind="water", box=[-153, CANAL - 6, 153, CANAL + 6], tag="canal"))


def goods():
    """What stands about: stock before the shops, fuel and lumber by the walls."""
    stock = ["jar_large", "jar_small", "sacks", "sack", "wooden_barrel", "wicker_basket_01", "barrel_wine", "wine_jars", "steamers", "vat_lidded", "basket_flat", "bench", "stool_rough", "silk", "tub", "chest_plain"]
    yard = ["firewood", "wooden_barrel", "barrel_old", "wooden_bucket_01", "jar_large", "vat_water", "broom", "ladder", "barrel_broken", "log", "cart_hand", "trough"]
    for it in list(items):
        kind = it["type"].rsplit("_", 1)[0] if it["type"][-1].isdigit() else it["type"]
        x, _, z = it["at"]
        c, s = math.cos(it["yaw"]), math.sin(it["yaw"])
        def beside(a, b, name, turn=0.0): thing(name, x + a * c + b * s, z - a * s + b * c, it["yaw"] + turn)
        if kind.startswith("shop_") and it["tag"] in ("market", "avenue"):
            w, d = SIZE[kind]
            for side in (-1, 1):
                if rng.random() < .72:
                    at = side * (w / 2 - rng.uniform(.8, 1.5))
                    for k in range(rng.randint(1, 3)): beside(at - side * k * .95, d / 2 + rng.uniform(.55, .85), rng.choice(stock), rng.uniform(-.5, .5))
        elif kind.startswith("house_") and kind != "house_gate" and rng.random() < .55:
            w, d = SIZE[kind]
            beside(rng.choice((-1, 1)) * (w / 2 - 1.3), d / 2 + .6, rng.choice(yard[:9]), rng.uniform(-.3, .3))
        elif kind == "warehouse":
            for a in (-7, -5.4, 5.2, 6.9): beside(a, SIZE[kind][1] / 2 + .9, rng.choice(["sacks", "wooden_barrel", "barrel_wine", "sack", "chest_plain"]), rng.uniform(-.4, .4))
    # A thing dropped on a route, a mark or another thing is taken away again.
    keep = []
    for p in props:
        x, _, z = p["at"]
        near = any(math.hypot(x - q["at"][0], z - q["at"][2]) < .8 for q in keep if "to" not in q and q["at"][1] == p["at"][1])
        near = near or any(m["kind"] in ("chest", "post", "trader") and math.hypot(x - m["at"][0], z - m["at"][2]) < .9 for m in marks)
        if not near or p["name"] in ("war_drum", "bronze_bell", "hay_cart", "lantern_string", "sampan"): keep.append(p)
    props[:] = keep


def lookouts():
    """Fire-watch towers: the Yingzao Fashi of 1103 specifies such a wang huo lou."""
    for i, (x, z) in enumerate(((76, 0), (0, 118), (-70, -52), (70, -52), (-70, 104.5), (124, 104.5))):
        put("lookout", x, z, {0: N}.get(i, S), tag="lookout", id=f"lookout_{i + 1}")
        thing("jar_large", x + 1.8, z - 1.6)
    mark("start", 74.9, 0, E, 8.05)
    mark("chest", 78.3, -.4, W, 8.0)
    for i, (x, z) in enumerate(((-110, 120.7), (110, 120.7), (-122, 86 - 14))):
        mark("hideout", x, z, 0, id=i)
        put("shelter_1" if i == 2 else "shelter_2", x, z, S, tag="shelter", id=f"shelter_{i + 1}")
        thing("green_flag", x + 3.6, z + 3)
        thing("sacks", x - 2.4, z + 2.8)
    for x, z in ((40.5, -30), (-31, 53), (-70, 60), (70, 60), (12, 82), (-13, 99), (68, 130), (-68, 138), (64, -20), (98.4, -19.4), (54, 53),
                 (-64, 82), (86, 99), (-90, 99), (20.5, 134), (-64, -30), (30, 82), (125, 60), (142, 62), (-10.5, 52)):
        mark("chest", x, z, rng.uniform(0, 6.28))
    for x, z, y in ((-20, 53.5, .3), (62, 54, 1.8), (-66.5, 14, 0), (66.5, -34, 1.6), (12, 96.8, .2), (-12, 82.5, 2.9), (82, 54.5, .1), (74, 100, 0),
                    (-74, 120, 1.5), (-36, 98.5, .3), (72.5, -100, 1.57), (-73, -110, 1.57)):
        thing("hay_cart", x, z, y)
        mark("hide", x, z, y, what="hay_cart")
    for x, z in ((-34, 53.2), (40, 82.6), (-52, 82), (52, 99.5), (11.6, 12.4), (-11.6, -12.4)): put("well", x, z, tag="street")
    mark("trader", 60, 2.5, W)
    thing("hand_cart", 62.5, 4.2, 2.2)


def watchtowers():
    """Four tall ones that nobody mans, each in the notch between a corner
    bastion and the wall, over the lane behind the last yards. The ladder faces
    along the lane, toward the middle of the town. They come last, after
    every other throw of the dice, so that the rest of the town stays as it was."""
    for s in (-1, 1):
        for e in (-1, 1):
            x, z = e * 139.0, s * 163.0
            it = put("watchtower", x, z, W if e > 0 else E, tag="lookout", id="watchtower_" + ("n" if s < 0 else "s") + ("e" if e > 0 else "w"))
            for other in items[:-1]: assert not overlap(corners(it, .35), corners(other)), (it["id"], "stands in", other["id"])


def watch():
    """Beats. A loop comes back to its first point. `when` is the hours it is walked."""
    def beat(id, points, men=2, when=(0, 24), loop=True, tag="city"):
        routes.append(dict(id=id, points=[[x, y, z] for x, y, z in points], men=men, when=list(when), loop=loop, tag=tag))
    beat("market_west", [(-54, 0, 1.5), (-9.5, 0, 2), (-9.5, 0, -2), (-54, 0, -1.5)])
    beat("market_east", [(66, 0, -2.4), (10, 0, -2.2), (10, 0, 2.2), (66, 0, 2.4)])
    beat("avenue_north", [(4, 0, -12), (4, 0, -52), (-4, 0, -52), (-4, 0, -12)])
    beat("avenue_south", [(4, 0, 12), (4, 0, 76), (-4, 0, 76), (-4, 0, 12)])
    beat("ring_east", [(70, 0, -48), (70, 0, 52), (70, 0, 80), (70, 0, 52)])
    beat("ring_west", [(-70, 0, -52), (-63.5, 0, -46), (-63.5, 0, 50), (-70, 0, 54), (-70, 0, 80), (-70, 0, 54), (-63.5, 0, 50), (-63.5, 0, -46)])
    beat("palace_front", [(-54, 0, -54), (54, 0, -54)], 3, loop=False)
    beat("palace_court", [(-24, 0, -72), (24, 0, -72), (32, 0, -92), (-32, 0, -92)], 3, tag="palace")
    beat("palace_rear", [(-50, 0, -137.5), (50, 0, -137.5), (50, 0, -156.5), (-50, 0, -156.5)], 2, tag="palace")
    beat("quay_north", [(-60, 0, 80), (60, 0, 80)], 2, loop=False)
    beat("quay_south", [(-60, 0, 97.4), (60, 0, 97.4)], 1, loop=False)
    beat("south_lane", [(-140, 0, 132.5), (140, 0, 132.5)], 2, (19, 30), loop=False)
    beat("salt", [(79, 0, 80), (142.8, 0, 80), (142.8, 0, 62), (79, 0, 62)], 2, tag="exchange")
    beat("drill", [(94, 0, -76), (118, 0, -76), (118, 0, -126), (98, 0, -126)], 4, tag="barracks")
    beat("archive", [(-84, 0, -78), (-98, 0, -98), (-126, 0, -98), (-126, 0, -124), (-92, 0, -124), (-86, 0, -98)], 2, tag="archive")
    beat("wall_east", [(150, 10, 20), (150, 10, 78)], 2, loop=False, tag="wall")
    beat("wall_south", [(-130, 10, 170), (-20, 10, 170)], 2, loop=False, tag="wall")
    for x, z, yaw, tag in ((-5.5, -53.5, S, "palace"), (5.5, -53.5, S, "palace"), (-8, -88, S, "palace"), (8, -88, S, "palace"), (-4, 158, N, "wall"), (4, 158, N, "wall"),
                           (138, -4, W, "wall"), (138, 4, W, "wall"), (73, -99, W, "barracks"), (73, -93, W, "barracks"), (-45, 50, S, "yamen"), (-39, 50, S, "yamen"),
                           (105, 50, S, "exchange"), (111, 50, S, "exchange"), (-73, -81, E, "archive"), (-73, -75, E, "archive")):
        mark("post", x, z, yaw, tag=tag)


def crowd():
    """Where people gather, how many at the fullest hour."""
    def field(id, box, most, what): areas.append(dict(kind="crowd", id=id, box=box, most=most, what=what))
    field("market_w", [-54, -4, -10, 4], 14, "market")
    field("market_e", [10, -4, 66, 4], 18, "market")
    field("avenue_s", [-6, 14, 6, 76], 8, "walk")
    field("avenue_n", [-6, -46, 6, -14], 4, "walk")
    field("quay", [-60, 79, 60, 83], 6, "work")
    field("quay_s", [-60, 97, 60, 101], 6, "work")
    field("south", [-60, 130, 60, 135], 6, "walk")
    field("temple", [-88, -14, -70, 14], 6, "pray")
    field("east", [80, -5, 130, 5], 6, "walk")


# ----------------------------------------------------------- outside the walls
spots = []


def spot(id, x, z, yaw=0.0, tag="country", size=(4, 3, 4)):
    """A place that is no building: the game finds it as world.place(id)."""
    spots.append(dict(id=id, at=[round(x, 2), round(LAND(x, z), 2), round(z, 2)], yaw=round(yaw, 4), tag=tag, size=list(size)))


# Where a lantern_small hangs from the front of a country house: x, foot, z.
EAVES = dict(house_poor=(.75, 1.90, 2.35), farmhouse=(1.15, 1.93, 2.95), farm_gate=(1.5, 1.58, .6))


def outside():
    """The farm, the hamlet, the roads and the ledges. Everything stands on
    city/country.py's ground, and draws on dice of its own, so that the town
    inside the walls stays as it was."""
    global rng
    was, rng = rng, random.Random(4242)
    y = LAND
    def house_(kind, x, z, yaw=0.0, tag="hamlet", id=None): return put(kind, x, z, yaw, y(x, z), tag, id=id)
    def lay(name, x, z, yaw=0.0, up=0.0): thing(name, x, z, yaw, y(x, z) + up)
    first = len(items)

    # The He family's farm. The yard is swept earth, the gate looks south to the road.
    t = "farm"
    level = y(431, 60)
    compound(417, 47, 445, 73, ("s", 437.0), t, "mud_wall", "farm_gate")
    put("farmhouse", 427, 51.2, S, level, t, id="farm_house")
    put("house_poor", 420.4, 60, E, level, t, id="farm_store")
    put("well", 440, 63, S, level, t, id="farm_well")
    for it in items[first:]: it["at"][1] = round(level, 3)
    for it in items[first:]: it["at"][1] = round(level, 3)
    spot("farm_yard", 431, 59.5, S, t, (28, 3, 26)); spot("farm_field", 452, 104, S, t, (38, 1, 18))
    for name, x, z, yaw in (("firewood", 443.9, 51, 0), ("firewood", 443.9, 58.6, .06), ("log", 438.4, 50.2, .4), ("axe", 437.8, 51, 0), ("vat", 433.6, 52.3, 0), ("vat_lidded", 433.7, 51.2, 1), ("vat_water", 422.9, 54.6, 0),
                            ("clothes_line", 422.8, 66, E), ("cart_hand", 442.5, 70, 2.8), ("basket_lidded", 430.9, 54.9, 0), ("basket_flat", 431.6, 55.1, 0), ("broom", 425.0, 54.5, 0),
                            ("stool_rough", 429.6, 54.9, 0), ("bench", 425.4, 55.0, 0), ("sacks", 424.6, 61.4, .2), ("ladder", 444.2, 66, W), ("trough", 443.4, 60.5, E), ("yoke", 423.6, 56.6, E), ("spade", 423.9, 60, 0),
                            ("bucket", 441.3, 64.4, 0), ("jar_small", 433.4, 53.2, 0)): lay(name, x, z, yaw)
    for x, z, s in ((424.6, 71, .9), (440, 77.5, .95), (415, 70, .9), (449, 52, 1.0), (411, 58, .9)): tree("persimmon", x, z, s)
    put("haystack", 420.4, 69.2, 0, level, t); put("corn_rack", 441.6, 55.2, E, level, t)
    tree("scholar", 443, 79.5, .9); tree("elm", 413, 78, .9); tree("elm", 420, 44, .85)
    mark("chest", 424.4, 54.6, E, level)

    # Stone Ford: six houses, a well under a tree, a god of the soil.
    for key, turn in (("a", S), ("b", S), ("c", -2.6), ("d", N), ("e", N), ("f", -2.6)):
        x, z = country.PADS["cottage_" + key][:2]; house_("house_poor", x, z, turn)
        lay(rng.choice(["firewood", "jar_large", "wooden_barrel"]), x + 5.0 * math.cos(turn), z - 5.0 * math.sin(turn), turn)
        lay(rng.choice(["clothes_line", "basket_lidded", "trough"]), x + math.sin(turn) * 5 - math.cos(turn) * 2.5, z + math.cos(turn) * 5 + math.sin(turn) * 2.5, turn)
    house_("well", 336, 29.5, S, id="hamlet_well")
    spot("hamlet", 330, 24.5, S, "hamlet", (56, 3, 44))
    tree("scholar", 339, 32, 1.05); tree("elm", 318, 13.5, .95); tree("persimmon", 344, 6, .9); tree("persimmon", 320, 41, .9); tree("elm", 362, 30, .9)
    house_("field_shrine", 326, 28.6, S); house_("haystack", 352, 45, 0); house_("haystack", 306, 41, 0); house_("corn_rack", 338.5, 44.5, 0); house_("corn_rack", 318.5, 2.5, .1)
    lay("bench", 334, 33, .4)

    # A pole across the east road, and those who sit by it.
    spot("levy_post", 215, 0, W, "levy", (8, 3, 10))
    for name, x, z, yaw in (("bench", 214, -5.4, .1), ("tea_table", 215.6, -5.2, 0), ("brazier_watch", 213.2, -3.9, 0), ("sacks", 212.4, -6.4, .3), ("sacks", 211, -5.2, 1.4), ("banner", 218.4, -5.6, W), ("weapon_rack", 216, -7.4, 0), ("lantern_post", 214.2, 6.4, N), ("cart_hand", 220.5, 7.6, 1.2)): lay(name, x, z, yaw)
    house_("levy_bar", 216.4, -1.2, E, "levy")      # and room to lead a cart past its end
    x, z = country.PADS["shrine"][:2]
    put("field_shrine", x, z, S, y(x, z), "country", id="roadside_shrine")
    spot("south_road", -3, 250, S, "country", (6, 3, 40))
    put("landing", 183.6, 90, W, 0, "country", id="ferry_landing"); x, z = country.PADS["kiln"][:2]; put("kiln", x, z, E, y(x, z), "country", id="kiln")
    spot("ferry", 188, 90, W, "country", (6, 2, 12))
    props.append(dict(name="sampan", at=[178.6, -1.1, 87.4], yaw=.06, float=True)); props.append(dict(name="sampan", at=[179.4, -1.1, 97.5], yaw=3.0, float=True))
    spot("storm_field", 544, 141, 2.2, "country", (9, 5, 30))
    x, z = country.PADS["hermitage"][:2]
    spot("hermitage", x, z + 4, E, "mountain", (16, 4, 9))
    put("cave", country.CAVE[0], country.CAVE[1], E, y(x, z), "mountain", id="hermitage_cave"); put("ruin", x + 2, z - 5.4, S, y(x, z), "mountain", id="hermitage_ruin")
    mark("hideout", x - 6.6, z + 4.4, E, y(x, z), id=3, name="hermitage", place="hermitage")
    # The dead of Stone Ford lie past the farm, on the way to the gully.
    x, z = country.PADS["graves"][:2]
    spot("graves", x, z, S, "country", (16, 2, 15)); put("grave_posts", x, z - .4, S, y(x, z), "country", id="grave_posts")
    for dx, dz, turn in ((-5.2, -2.4, .1), (-2.0, -4.6, -.08), (1.9, -4.2, .05), (5.4, -2.6, -.12)): house_("grave", x + dx, z + dz, turn, "country")
    for dx, dz, s in ((-7, -6, .95), (.2, -7.2, 1.05), (7.2, -5.6, .9)): tree("juniper", x + dx, z + dz, s)
    # Older ones, whom nobody remembers, on the hill by the south road.
    x, z = country.PADS["old_graves"][:2]
    for dx, dz in ((-8, -6), (-3, -8), (4, -8), (9, -5), (-9, -2), (11, -1)): tree("juniper", x + dx, z + dz, .95)
    for dx, dz, turn in ((-6, -4, .1), (-1.5, -5, -.05), (3.5, -4.6, .05), (8, -3.6, -.1), (-3.6, .2, .12)): house_("grave", x + dx, z + dz, turn, "country")
    for id, name in PERCH.items():
        x, z, _, _, yaw, _ = country.PADS[id]; x, z = x + math.sin(yaw) * .6, z + math.cos(yaw) * .6
        mark("perch", x, z, yaw, y(x, z), id=id, name=name); spot(id, x, z, yaw, "perch", (2.6, 2, 2.6))

    for t in trees[TOWN_TREES:]: t["at"][1] = round(y(t["at"][0], t["at"][2]) - .06, 2)
    def field(id, box, most, what): areas.append(dict(kind="crowd", id=id, box=box, most=most, what=what))
    field("hamlet", [318, 17, 345, 32], 3, "walk")
    field("east_road", [226, -1, 296, 11], 4, "walk")
    field("farm_field", [436, 97, 468, 111], 2, "work")
    # A small lantern under the eaves by each door, and one at the farm's gate. Last of
    # all things: a save knows the lamps that are out by their numbers.
    for it in items[first:]:
        if it["type"] not in EAVES: continue
        dx, up, dz = EAVES[it["type"]]; (x, high, z), yaw = it["at"], it["yaw"]
        thing("lantern_small", round(x + dx * math.cos(yaw) + dz * math.sin(yaw), 3), round(z - dx * math.sin(yaw) + dz * math.cos(yaw), 3), yaw, round(high + up, 3))
    rng = was


def wild():
    """What grows and lies outside: a wood of pine and arborvitae on the hill,
    rows and single trees in the fields, low plants by the ways, and stones
    under the cliffs. Nothing stands on a way or between a ledge and what is
    watched from it."""
    dice = random.Random(77)
    y = LAND
    ways = json.loads((country.OUT / "ways.json").read_text())
    cover = np.asarray(Image.open(country.OUT / "cover.webp").convert("RGBA"), np.float32) / 255
    ground = np.asarray(Image.open(country.OUT / "land.webp").convert("RGBA"), np.float32) / 255
    def at(a, x, z): return a[min(max(int(round(z)) - country.Z0, 0), a.shape[0] - 1), min(max(int(round(x)) - country.X0, 0), a.shape[1] - 1)]
    near = np.full(cover.shape[:2], 99.0, np.float32)          # metres to a way's edge
    from scipy.spatial import cKDTree
    P = np.array([(p[0], p[2]) for w in ways.values() for p in w["points"]]); R = np.array([w["half"] for w in ways.values() for _ in w["points"]])
    gz, gx = np.mgrid[0:near.shape[0], 0:near.shape[1]]
    d, i = cKDTree(P).query(np.stack([gx.ravel() + country.X0, gz.ravel() + country.Z0], 1), distance_upper_bound=60); near = np.where(np.isfinite(d), d - R[np.minimum(i, len(R) - 1)], 99).reshape(near.shape)
    pads = [(px, pz, a, b, math.cos(t), math.sin(t)) for px, pz, a, b, t, _ in country.PADS.values()]
    def off_pads(x, z): return min(math.hypot(max(abs((x - px) * c - (z - pz) * s) - a, 0), max(abs((x - px) * s + (z - pz) * c) - b, 0)) for px, pz, a, b, c, s in pads)
    houses = [(it, corners(it, .8)) for it in items[TOWN_ITEMS:]]
    def free(x, z, r):
        if abs(x) < 192 + r and abs(z) < 212 + r or not (country.X0 + 4 < x < country.X1 - 4 and country.Z0 + 4 < z < country.Z1 - 4): return False
        return not any(abs(it["at"][0] - x) < 9 + r and abs(it["at"][2] - z) < 9 + r and overlap([(x - r, z - r), (x + r, z - r), (x + r, z + r), (x - r, z + r)], q) for it, q in houses)
    # Lines of sight: from a ledge to what it is there for, and a wedge about it.
    by = {it["id"]: it for it in items}; by.update({s["id"]: s for s in spots})
    def frame(id, off):
        p = by[id]; c, s = math.cos(p["yaw"]), math.sin(p["yaw"]); return (p["at"][0] + off[0] * c + off[2] * s, p["at"][1] + off[1], p["at"][2] - off[0] * s + off[2] * c)
    views = dict(thunder_rock=[frame("throne", (0, 1, 28)), (161, 1, 0), (0, 1, 0), (120, 1, -95), (0, 1, 60)], eagle_ledge=[frame("command_hall", (0, 1, 15)), (150, 11, 20), (150, 11, 60), (100, 1, -120), (107, 1, -70)],
                 farm_ledge=[frame("farm_yard", (0, 1, 0)), frame("farm_yard", (-10, 1, 8)), frame("farm_yard", (10, 1, 8)), frame("farm_gate", (0, 1, 6)), frame("farm_gate", (-12, 1, 14)), frame("farm_gate", (14, 1, 14))],
                 kiln_knoll=[frame("salt_store_111", (0, 1, 7.5)), (215, 1, 0), (161, 1, 0), (240, 1, 3), (190, 1, 0)], west_wood=[frame("pond_pavilion", (0, 1, 0)), frame("temple_gate", (0, 1, 3.5)), (-100, 1, -90)],
                 grave_hill=[(0, 1, 181), (0, 1, 112), (0, 1, 215), (-30, 1, 200)])
    lines = []
    for id, all_ in views.items():
        m = by[id]["at"]
        for t in all_: lines.append((m[0], m[1] + .8, m[2], *t))
    def seen(x, z, tall, wide):
        """Would this crown stand in a line of sight?"""
        for ax, ay, az, bx, by_, bz in lines:
            dx, dz = bx - ax, bz - az; t = ((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz)
            if 0 < t < 1 and math.hypot(x - ax - dx * t, z - az - dz * t) < wide + 1.2 + 6 * t and y(x, z) + tall > ay + (by_ - ay) * t - 1.5: return True
        return False
    HIGH = {k: (v["height"], v["spread"]) for k, v in json.loads((ROOT / "art/nature/trees.json").read_text()).items()}

    # The wood, by a loose grid.
    wood = {}; step = 4.7; n = 0
    for j in range(int((country.Z1 - country.Z0) / step)):
        for i in range(int((country.X1 - country.X0) / step)):
            x, z = country.X0 + (i + dice.random()) * step, country.Z0 + (j + dice.random()) * step
            much = float(at(cover, x, z)[0]); rock = float(at(ground, x, z)[3])
            if dice.random() > max(much * .95, .10 if rock > .5 and y(x, z) > 25 else 0) or at(near, x, z) < 1.9 or off_pads(x, z) < 3 or not free(x, z, .6): continue
            lean = y.slope(x, z)
            if lean > 1.25: continue
            h = y(x, z); shade = y(x, z - 2) < y(x, z + 2)            # falls to the north
            pine = dice.random() < (.62 if h > 45 or shade else .34) and rock < .5
            kind = "pine" if pine else "juniper"; v = dice.choice((2, 2, 1, 1, 1, 3) if pine else (1, 2, 2))
            size = dice.uniform(.52, .92) * (.8 if rock > .3 or lean > .8 else 1); tall, wide = HIGH[f"{kind}_{v}"]
            if seen(x, z, tall * size, wide * size * .5): continue
            wood.setdefault(kind, []).append([round(x, 1), round(h - .08 - .22 * lean, 2), round(z, 1), round(dice.uniform(0, 6.283), 2), round(size, 2), v]); n += 1

    # In the fields: what nature/make/hills.py planted there, on this ground; elms and willows by the ways.
    book = json.loads((ROOT / "art/hills/hills.json").read_text())
    def single(kind, x, z, size):
        if at(near, x, z) < 1.2 or off_pads(x, z) < 2.5 or not free(x, z, 1.5) or at(cover, x, z)[0] > .3 or y.slope(x, z) > .5: return
        if any(math.hypot(x - t["at"][0], z - t["at"][2]) < 4.5 for t in trees[TOWN_TREES:]): return
        v = 1 + dice.randrange(3) % FORMS[kind]; tall, wide = HIGH[f"{kind}_{v}"]
        if seen(x, z, tall * size, wide * size * .5): return
        trees.append(dict(species=kind, at=[round(x, 2), round(y(x, z) - .08, 2), round(z, 2)], yaw=round(dice.uniform(0, 6.283), 3), size=round(size, 3), variant=v))
    for k, v, x, _, z, s in book["trees"]:
        if country.X0 < x < country.X1 and country.Z0 < z < country.Z1: single(book["kinds"][k], x, z, s * .95)
    for name, kinds, gap, side in (("moat_track", ("willow", "willow", "elm"), 17, 1), ("east_road", ("elm", "scholar", "persimmon"), 23, 0), ("south_road", ("willow", "elm", "elm"), 19, 0), ("west_lane", ("elm", "persimmon"), 34, 0)):
        p = ways[name]["points"]; half = ways[name]["half"]; k = 3.0
        while k < len(p) - 3:
            (ax, _, az), (bx, _, bz) = p[int(k) - 1], p[int(k) + 1]; l = math.hypot(bx - ax, bz - az) + 1e-6; s = dice.choice((-1, 1)) if not side else (1 if (ax * (bz - az) - az * (bx - ax)) > 0 else -1)
            o = half + dice.uniform(1.6, 2.6); x, z = p[int(k)][0] + s * (bz - az) / l * o, p[int(k)][2] - s * (bx - ax) / l * o
            if dice.random() < .72: single(dice.choice(kinds), x, z, dice.uniform(.7, 1.05))
            k += gap / 2 * dice.uniform(.7, 1.3)

    # Low plants where one walks.
    low = 0
    for _ in range(160000):
        k = dice.randrange(len(P)); a = dice.uniform(0, 6.283); r = R[k] + abs(dice.gauss(0, 9)) + .25; x, z = P[k][0] + math.cos(a) * r, P[k][1] + math.sin(a) * r
        if not (country.X0 + 2 < x < country.X1 - 2 and country.Z0 + 2 < z < country.Z1 - 2) or abs(x) < 191 and abs(z) < 211: continue
        w, f, t, _ = at(cover, x, z); g = float(at(near, x, z))
        if g < .2 or t > .55 or f > .5 and g > 2.2 and dice.random() > .10: continue
        if math.sin(x * .41 + 1.7) + math.sin(z * .47) + math.sin((x + z) * .19) < dice.uniform(-1.6, 1.8) or not free(x, z, .1): continue
        lean = y.slope(x, z)
        if lean > 1.1: continue
        scrub = f < .4 and dice.random() < .30; kind = "weed" if scrub else dice.choices(("grass", "grass_low", "weed", "rosette"), (5, 5, 1.2, .5 if lean < .15 else 0))[0]
        PLANTS[kind].append([round(x, 2), round(y(x, z) - .02 - .05 * lean, 2), round(z, 2), round(dice.uniform(0, 6.283), 2), round(dice.uniform(1.5, 2.6) if scrub else dice.uniform(.8, 1.35), 2)]); low += 1
        if low > 24000: break

    # Stones: [x, z, length, breadth, height out of the ground, turn], as addons/anka_world/stones takes them.
    stones = []
    def stone(x, z, length, turn=None, flat=None): stones.append([round(x, 2), round(z, 2), round(length, 2), round(length * dice.uniform(.55, .85), 2), round(length * (dice.uniform(.32, .62) if flat is None else flat), 2), round(dice.uniform(0, 6.283) if turn is None else turn, 2)])
    for _ in range(60000):
        x, z = dice.uniform(country.X0 + 6, country.X1 - 6), dice.uniform(country.Z0 + 6, country.Z1 - 6); g = float(at(near, x, z)); c = at(cover, x, z)
        much = float(c[3]) * (.9 if g < 30 else .30) + float(c[0]) * (.10 if g < 30 else .03)
        if dice.random() > much or off_pads(x, z) < 1.5: continue
        length = min(.45 + dice.expovariate(1 / (.75 if g < 14 else 1.5)), 4.6)
        if g < length * .6 + .9 or not free(x, z, length * .5) or y.slope(x, z) > 1.3 or seen(x, z, length * .7, length * .5): continue
        if any(math.hypot(x - q[0], z - q[1]) < (length + q[2]) * .42 for q in stones): continue
        stone(x, z, length)
        if len(stones) >= 1150: break
    for id in PERCH:                                          # a flat one to rest a rifle on, and cover at the sides
        x, _, z = by[id]["at"]; t = by[id]["yaw"]; fx, fz = math.sin(t), math.cos(t); rx, rz = fz, -fx
        stone(x + fx * .80 + rx * .30, z + fz * .80 + rz * .30, 1.05, math.atan2(rz, rx), .30)
        for s, l, o, b in ((-1, 1.9, 1.95, .25), (1, 1.5, 1.95, .25), (1, 1.2, 2.7, -.9), (-1, 1.3, 2.6, -1.2)):
            u, v = x + rx * s * o + fx * b, z + rz * s * o + fz * b
            if float(at(near, u, v)) > l * .5 + .7: stone(u, v, l, None, .62)      # but the path stays open
    h = by["hermitage_cave"]["at"]
    for dx, dz, l in ((4.3, -3.7, 1.9), (4.1, 3.9, 2.2), (5.6, -4.3, 1.1), (5.4, 4.0, .9)): stone(h[0] + dx, h[2] + dz, l)
    print("outside:", n, "trees in the wood,", len(trees) - TOWN_TREES, "in the fields,", low, "low plants,", len(stones), "stones")
    return wood, stones


PLANTS = {}
TOWN_ITEMS = 0
PERCH = dict(thunder_rock="Thunder Rock", eagle_ledge="Eagle Ledge", farm_ledge="The ledge over the farm", kiln_knoll="Kiln Knoll", west_wood="The west wood", grave_hill="Grave Hill")
TOWN_TREES = 0


# ------------------------------------------------------------------ checks
def corners(it, grow=0.0):
    kind = it["type"].rsplit("_", 1)[0] if it["type"][-1].isdigit() and it["type"].rsplit("_", 1)[0] in SIZE else it["type"]
    w, d = SIZE[kind]
    w = w * it["stretch"] / 2 + grow
    d = d / 2 + grow
    c, s = math.cos(it["yaw"]), math.sin(it["yaw"])
    x, _, z = it["at"]
    return [(x + a * c + b * s, z - a * s + b * c) for a, b in ((-w, -d), (w, -d), (w, d), (-w, d))]


def overlap(p, q):
    for poly in (p, q):
        for i in range(4):
            ax, az = poly[i][0] - poly[i - 1][0], poly[i][1] - poly[i - 1][1]
            n = math.hypot(ax, az)
            nx, nz = -az / n, ax / n
            a = [nx * x + nz * z for x, z in p]
            b = [nx * x + nz * z for x, z in q]
            if max(a) <= min(b) + .02 or max(b) <= min(a) + .02: return False
    return True


def check(some=None):
    solid = [(it, corners(it, -.12)) for it in (some or items) if it["type"] not in LINEAR]
    bad = 0
    for i, (a, p) in enumerate(solid):
        for b, q in solid[i + 1:]:
            if {a["type"], b["type"]} & {"lookout", "watchtower", "arch_wood", "arch_stone", "bridge_arch", "bridge_flat"}: continue
            if overlap(p, q):
                bad += 1
                print("overlap", a["id"], b["id"], a["at"], b["at"])
    boxes = [(it, corners(it)) for it in (some or items) if it["type"] not in LINEAR and it["type"] not in ("arch_wood", "arch_stone", "lookout", "watchtower", "market_tower", "bridge_arch", "bridge_flat")]
    for t in list(trees):
        x, _, z = t["at"]
        r = 1.1
        if any(overlap([(x - r, z - r), (x + r, z - r), (x + r, z + r), (x - r, z + r)], q) for _, q in boxes): trees.remove(t)
    for m in marks:
        if m["kind"] in ("chest", "hide", "post", "trader") and m["at"][1] < 1:
            x, _, z = m["at"]
            for it, q in boxes:
                if overlap([(x - .4, z - .4), (x + .4, z - .4), (x + .4, z + .4), (x - .4, z + .4)], q):
                    bad += 1
                    print("inside", m["kind"], m["at"], it["id"])
    if some: return bad
    # A beat must not walk through a wall, except by a gate, an arch or a bridge.
    passable = {"lookout", "watchtower", "arch_wood", "arch_stone", "market_tower", "bridge_arch", "bridge_flat", "house_gate", "palace_gate", "city_gate", "stall_a", "stall_b", "stall_c", "quay", "quay_steps"}
    stands = [(it, corners(it, .35)) for it in items if it["type"] not in passable]
    for r in routes:
        if r["points"][0][1] > 5: continue
        legs = list(zip(r["points"], r["points"][1:] + (r["points"][:1] if r["loop"] else [])))
        for a, b in legs:
            n = max(1, int(math.dist(a, b)))
            for k in range(n + 1):
                x, z = (a[0] + (b[0] - a[0]) * k / n, a[2] + (b[2] - a[2]) * k / n)
                hit = [it["id"] for it, q in stands if overlap([(x - .1, z - .1), (x + .1, z - .1), (x + .1, z + .1), (x - .1, z + .1)], q)]
                if hit:
                    bad += 1
                    print("beat", r["id"], "meets", hit[0], "at", round(x, 1), round(z, 1))
                    break
    return bad


def grow():
    """Low plants: [x, y, z, yaw, scale] by kind. Weeds keep to the foot of walls
    and to gardens, reeds to water, leaves to the trees that dropped them."""
    out = {k: [] for k in ("grass", "grass_low", "weed", "rosette", "reed", "creeper", "creeper_red", "carpet_ginkgo", "carpet_brown", "carpet_thin")}
    dice = random.Random(7)
    px, off = 4, 200
    built = Image.new("L", (400 * px, 420 * px))
    d = ImageDraw.Draw(built)
    for it in items:
        if it["type"] not in ("arch_wood", "arch_stone", "lookout", "watchtower", "market_tower"):
            d.polygon([((x + off) * px, (z + 210) * px) for x, z in corners(it, .12)], fill=255)
    for a in areas:
        if a["kind"] in ("water", "pond"): d.rectangle([(a["box"][0] + off) * px, (a["box"][1] + 210) * px, (a["box"][2] + off) * px, (a["box"][3] + 210) * px], fill=255)
    built = built.load()
    paved = Image.open(ROOT / "art/ground/cover.png").convert("RGB")
    paved = paved.load()
    def put_(kind, x, z, scale=1.0, y=0.0, yaw=None):
        out[kind].append([round(x, 2), round(y, 2), round(z, 2), round(dice.uniform(0, 6.283) if yaw is None else yaw, 2), round(scale * dice.uniform(.75, 1.25), 2)])
    def free(x, z): return abs(x) < 199 and abs(z) < 209 and not built[int((x + off) * px), int((z + 210) * px)]
    def bare(x, z):
        """0 where feet or stone keep the ground clear, 1 on open earth."""
        if abs(x) > 199 or abs(z) > 199: return 1.0
        r, g, b = paved[int((x + 200) * 4), int((z + 200) * 4)]
        return 1 - max(r, g * .6, b * .75) / 255
    low = lambda: dice.choices(("grass", "grass_low", "weed", "rosette"), (4, 5, 1.5, 2))[0]
    for it in items:
        w, dd = SIZE[it["type"]] if it["type"] in SIZE else SIZE[it["type"].rsplit("_", 1)[0]]
        c, s = math.cos(it["yaw"]), math.sin(it["yaw"])
        x, _, z = it["at"]
        w = w * it["stretch"]
        if it["type"] in ("yard_wall", "palace_wall", "city_wall", "city_wall_open", "city_ramp"):
            for side in (-1, 1):
                for _ in range(round(w / 1.3)):
                    a, b = dice.uniform(-w / 2, w / 2), side * (dd / 2 + dice.uniform(.16, .5) + (.4 if it["tag"] == "wall" else 0))
                    u, v = x + a * c + b * s, z - a * s + b * c
                    if free(u, v) and dice.random() < .15 + .75 * bare(u, v): put_(low(), u, v, .8)
            if it["type"] == "yard_wall" and it["tag"] != "yamen" and dice.random() < .035:
                side = dice.choice((-1, 1))
                b = side * dd / 2
                kind = dice.choice(("creeper", "creeper", "creeper_red"))
                for k in range(dice.randint(3, 6)): put_(kind, x + (a := dice.uniform(-w / 2 + .3, w / 2 - .3)) * c + b * s, z - a * s + b * c, 1.0, dice.uniform(.5, 1.9), it["yaw"] + (0 if side > 0 else math.pi))
        elif it["type"].startswith(("house_", "warehouse", "barracks", "library")):
            for _ in range(5):
                a, b = dice.uniform(-w / 2, w / 2), -dd / 2 - dice.uniform(.2, .6)
                u, v = x + a * c + b * s, z - a * s + b * c
                if free(u, v) and dice.random() < .3 + .6 * bare(u, v): put_(low(), u, v, .8)
    for a in areas:
        if a["kind"] == "garden":
            x0, z0, x1, z1 = a["box"]
            for _ in range(int((x1 - x0) * (z1 - z0) * .42)):
                # Tufts stand in company, not evenly.
                u, v = dice.uniform(x0, x1), dice.uniform(z0, z1)
                if math.sin(u * .45 + 1.7) + math.sin(v * .52) + math.sin((u + v) * .21) < dice.uniform(-1.2, 1.6): continue
                for _ in range(3):
                    p, q = u + dice.gauss(0, .5), v + dice.gauss(0, .5)
                    if free(p, q) and bare(p, q) > .4: put_(low(), p, q)
        if a["kind"] == "pond":
            x0, z0, x1, z1 = a["box"]
            for _ in range(70):
                t = dice.random()
                side = dice.randrange(4)
                u, v = ((x0 + t * (x1 - x0), z0 + .7) if side == 0 else (x0 + t * (x1 - x0), z1 - .7) if side == 1 else (x0 + .7, z0 + t * (z1 - z0)) if side == 2 else (x1 - .7, z0 + t * (z1 - z0)))
                if math.sin(u * .9) + math.sin(v * .8 + 1) > -.3: put_("reed", u, v, 1.0, -1.15)
    # The strip under the wall outside, and the banks of the moat.
    for _ in range(1500):
        t, side = dice.uniform(-200, 200), dice.choice(("e", "w", "s", "n"))
        far = dice.uniform(155, 169.5)
        u, v = dict(e=(far, t), w=(-far, t), s=(t, far + 20), n=(t, -far - 20))[side]
        if free(u, v) and abs(u if side in "ns" else v) > 5: put_(low(), u, v, 1.1)
    for _ in range(700):
        t, side = dice.uniform(-185, 185), dice.choice(("e", "w", "s", "n"))
        near = dice.choice((171.8, 172.4, 181.6))
        u, v = dict(e=(near, t), w=(-near, t), s=(t, near + 19), n=(t, -near - 19))[side]
        if side in "ew" and abs(v - CANAL) < 8 or abs(u if side in "ns" else v) < 7: continue
        if math.sin(t * .23) + math.sin(t * .11 + 2) > -.2: put_("reed", u, v, 1.0, -1.15)
    for t in trees:
        x, _, z = t["at"]
        kind = dict(ginkgo="carpet_ginkgo", pine=None, juniper=None, bamboo="carpet_thin").get(t["species"], "carpet_brown")
        if not kind: continue
        for _ in range(16 if t["species"] == "ginkgo" else 5):
            u, v = x + dice.gauss(0, 2.3), z + dice.gauss(0, 2.3)
            if free(u, v) and all(free(u + p, v + q) for p in (-.6, .6) for q in (-.6, .6)): put_(kind if dice.random() < .8 else "carpet_thin", u, v, 1.0)
    return out


def cover(path):
    """Weights of the ground's surfaces, 4 px a metre over 400 m: r stone,
    g courtyard brick, b alley brick, a leaf litter. The rest is earth."""
    px, side = 4, 400
    big = side * px
    at = lambda v: (v + side / 2) * px
    def layer(shapes, blur):
        im = Image.new("L", (big, big))
        d = ImageDraw.Draw(im)
        for (x0, z0, x1, z1), v in shapes: d.rectangle([at(x0), at(z0), at(x1), at(z1)], fill=v)
        return np.asarray(im.filter(ImageFilter.GaussianBlur(blur)), np.float32) / 255
    stone = layer([((-66, -8, 150, 8), 255), ((-9, -62, 9, 178), 255), ((-58, -62, 58, -46), 255), ((-12, -100, 12, -62), 255), ((-140, 79, 140, 84), 255), ((-140, 96, 140, 101), 255),
                   ((140, -9, 158, 9), 255), ((-66, -3, -78, 3) if False else (-78, -3, -66, 3), 255)], .7)
    court = layer([(a["box"], 255) for a in areas if a["kind"] in ("court", "yard")], .7)
    alley = layer([((-150, 48.5, 150, 55.5), 255), ((-73.5, -160, -66.5, 160), 255), ((66.5, -160, 73.5, 160), 255), ((-150, 130, 150, 135.5), 230),
                   ((-41.5, 104, -39.5, 158), 220), ((39.5, 104, 41.5, 158), 220),
                   # Garden walks: from the archive's gate past the pond to the library, and to the pavilion in the west.
                   ((-101.5, -79.2, -76, -76.8), 235), ((-101.5, -141, -99.1, -76.8), 235), ((-112, -103.6, -99.1, -101.2), 235), ((-124, -140.2, -96, -138.2), 235),
                   ((-109.2, 67, -73, 69.2), 235), ((-99, 48, -97, 69.2), 220)], .8)
    rs = np.random.default_rng(7)
    noise = np.zeros((big, big), np.float32)
    for k, amp in ((40, .5), (160, .3), (640, .2)):
        im = Image.fromarray((rs.random((k, k)) * 255).astype(np.uint8)).resize((big, big), Image.BICUBIC)
        noise += np.asarray(im, np.float32) / 255 * amp
    leaf = np.zeros((big, big), np.float32)
    gz, gx = np.mgrid[0:big, 0:big] / px - side / 2
    for t in trees:
        x, _, z = t["at"]
        much = dict(ginkgo=1.5, willow=.7, scholar=.7, elm=.6, persimmon=.7, plum=.5).get(t["species"], .2)
        r = 5.5 * t["size"]
        x0, x1 = int(at(x - 3 * r)), int(at(x + 3 * r))
        z0, z1 = int(at(z - 3 * r)), int(at(z + 3 * r))
        cut = np.s_[max(z0, 0):z1, max(x0, 0):x1]
        leaf[cut] += much * np.exp(-((gx[cut] - x) ** 2 + (gz[cut] - z) ** 2) / (r * r))
    # Nobody sweeps under garden trees: last year's leaves are the soil.
    for a in areas:
        if a["kind"] == "garden":
            x0, z0, x1, z1 = (int(at(v)) for v in a["box"])
            leaf[z0:z1, x0:x1] += .5
    # Wind packs leaves along walls and kerbs, feet clear the middle of a street.
    solid = Image.new("L", (big, big))
    d = ImageDraw.Draw(solid)
    for it in items:
        if it["type"] not in ("lookout", "watchtower", "arch_wood", "arch_stone", "market_tower", "bridge_arch", "bridge_flat"):
            d.polygon([(at(x), at(z)) for x, z in corners(it)], fill=255)
    near = np.asarray(solid.filter(ImageFilter.GaussianBlur(5)), np.float32) / 255
    leaf = np.clip(leaf * (.45 + near * 1.3) + near * .22, 0, 1)
    leaf = np.clip((leaf + noise - .92) * 2.6, 0, 1) * (1 - .55 * stone)
    # Wear breaks the edge of every paving into the earth beside it.
    def worn(a): return np.clip((a + (noise - .5) * .5 - .32) * 3, 0, 1) * (a > .02)
    out = np.dstack([worn(stone), worn(court) * (1 - worn(stone)), worn(alley) * (1 - worn(stone)), leaf])
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray((out * 255 + .5).astype(np.uint8), "RGBA").save(path)


def picture(path):
    k = 4
    im = Image.new("RGB", (340 * k, 380 * k), "#cbbf9f")
    d = ImageDraw.Draw(im)
    at = lambda x, z: ((x + 170) * k, (z + 190) * k)
    for a in areas:
        c = dict(water="#7fa3b5", pond="#7fa3b5", garden="#b5c08f", court="#d8d2c4", yard="#d4c7a8", drill="#c9ad84", crowd=None)[a["kind"]]
        if c: d.rectangle([at(a["box"][0], a["box"][1]), at(a["box"][2], a["box"][3])], fill=c)
    hue = dict(shop="#8c4a32", house="#6d6f73", hall="#a8321f", palac="#c98a1c", city="#4b4b4b", yard="#8f8f8f", marke="#a8321f", stall="#c77", looko="#222", pagod="#a8321f")
    for it in items:
        d.polygon([at(x, z) for x, z in corners(it)], fill=hue.get(it["type"].split("_")[0][:5], "#777"), outline="#222")
        if it["type"] not in LINEAR:
            x, _, z = it["at"]
            w, dd = 0, 3
            d.line([at(x, z), at(x + math.sin(it["yaw"]) * 3, z + math.cos(it["yaw"]) * 3)], fill="white", width=2)
    for t in trees:
        x, z = at(t["at"][0], t["at"][2])
        r = 7
        d.ellipse([x - r, z - r, x + r, z + r], outline="#2c6e2c", width=3)
    for m in marks:
        x, z = at(m["at"][0], m["at"][2])
        d.ellipse([x - 4, z - 4, x + 4, z + 4], fill=dict(chest="gold", hide="#0a0", post="red", hideout="cyan", start="magenta", trader="blue").get(m["kind"], "white"))
    for r in routes: d.line([at(p[0], p[2]) for p in r["points"]] + ([at(r["points"][0][0], r["points"][0][2])] if r["loop"] else []), fill="red", width=2)
    im.save(path)


def main():
    for step in (fortify, palace, temple, archive, barracks, yamen, exchange, streets, blocks, garden, canal, lookouts, watch, crowd, goods, watchtowers): step()
    bad = check()
    cover(ROOT / "art/ground/cover.png")
    plants = grow()
    global TOWN_TREES, TOWN_ITEMS, PLANTS
    TOWN_TREES, TOWN_ITEMS, PLANTS = len(trees), len(items), plants
    outside()
    wood, stones = wild()
    bad += check(items[TOWN_ITEMS:])
    plan = dict(name="Lingzhou", latitude=37.2, declination=-21.8, bounds=[-150, -170, 150, 170], buildings=items, trees=trees, props=props, plants=plants,
                marks=marks, spots=spots, wood=wood, stones=stones, routes=routes, areas=areas,
                districts=[dict(name=n, box=b) for n, b in (("Jade Palace", [-60, -165, 60, -58]), ("Archive Ward", [-150, -165, -73, -44]), ("Red Barracks", [73, -165, 150, -44]),
                           ("Bell Temple", [-150, -44, -63, 44]), ("West Gardens", [-150, 44, -73, 82]), ("The Yamen", [-64, 18, -20, 50]), ("East Exchange", [74, 14, 150, 84]),
                           ("Grand Canal", [-150, 82, 150, 101]), ("Silk Market", [-63, -18, 150, 18]), ("South Ward", [-150, 101, 150, 175]), ("Old Quarter", [-150, -165, 150, 175]),
                           ("Stone Ford", [206, -14, 474, 74]), ("Stone Ford", [300, 74, 640, 180]), ("Cloud Mountain", [204, -420, 640, -14]), ("Cloud Mountain", [474, -14, 640, 74]), ("Cloud Mountain", [-250, -420, 204, -228]))])
    (ROOT / "city/plan.json").write_text(json.dumps(plan, separators=(",", ":")).replace('},{"id"', '},\n{"id"') + "\n")
    if "--picture" in sys.argv: picture(sys.argv[sys.argv.index("--picture") + 1])
    print(len(items), "buildings and pieces,", len(trees), "trees,", len(props), "props,", sum(map(len, plants.values())), "plants,", len(marks), "marks,", bad, "faults")


main()
