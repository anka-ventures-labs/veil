#!/usr/bin/env python3
"""Lays out Last Well, the garrison town at the edge of the desert, and writes
places/border/plan.json and, with --picture PATH, a map to look at.

    python places/border/land.py ; python places/border/plan.py

The name is invented, and so is the town. What it follows (sources with the
numbers in city/kit/fort.py):
  the fort: 136 by 156 m between the middles of its walls. Jiayuguan's inner
    fort is some 160 by 160 m, 640 m round; one gate east and one west, a
    barbican before the west one whose own gate faces south, bastions, a ramp
    for horses inside, the general's office in the north half;
  the town: a street from the fort's east gate, as the caravan quarter lay
    before Jiayuguan's, inside a wall of 4.4 m of plain earth;
  the inn: rooms and stalls round a yard one can drive into, with a single gate;
  the old wall and its towers across the plain in the west, as the Han line
    runs by Yumen; its small ruined fort is Xiaofangpan's size, 24 by 26 m.
    Towers stood kilometres apart. Here it is two hundred metres.

x east, z south, metres. A front faces local +Z, so yaw 0 looks south.
"""
import json
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import land

ROOT = Path(__file__).resolve().parents[2]
LAND = land.Height()
S, N, E, W = 0.0, math.pi, math.pi / 2, -math.pi / 2
SIZE = dict(fort_wall=(10, 6.4), fort_wall_open=(10, 6.4), fort_bastion=(10, 8.4), fort_corner=(12, 12), fort_ramp=(26, 4.8), fort_gate=(30, 14), earth_wall=(8, 2), earth_corner=(3, 3), earth_gate=(16, 6),
            flat_house=(9, 6.4), flat_house_2=(7.6, 6), flat_house_3=(11, 6.6), flat_shop=(8, 7), flat_shop_2=(8, 7), flat_shop_3=(8, 7), flat_shop_4=(8, 7), flat_tall=(10, 6.8), flat_row=(18, 6.2), stable_row=(18, 5.6), smithy=(9, 6.4), cells=(17, 8),
            beacon=(8.2, 8.2), long_wall=(8, 2.3), tent=(4.6, 5.6), tent_big=(8.4, 8.4), reed_shade=(6, 4),
            hall_yamen=(20, 12), house_main=(11, 7.5), house_wing=(9, 5), house_gate=(4, 4), warehouse=(18, 10), hall_temple=(22, 15), bell_pavilion=(8, 8), shop_c=(17, 10), well=(2, 2), stele=(1.6, 1),
            arch_wood=(18, 3), stall_a=(4, 2), stall_b=(4, 2), stall_c=(4, 2), yard_wall=(4, .5), yard_corner=(.6, .6), mud_wall=(4, .5), mud_corner=(.7, .7), farm_gate=(4, 1.2), field_shrine=(1.9, 1.6), levy_bar=(6, 1),
            haystack=(3, 3), corn_rack=(3.6, .8), grave=(3.1, 3.6), grave_posts=(4, .3), ruin=(8.2, 6.2), cave=(10.5, 8), kiln=(8, 5))
LINEAR = {"fort_wall", "fort_wall_open", "fort_bastion", "fort_corner", "fort_ramp", "fort_gate", "earth_wall", "earth_corner", "earth_gate", "long_wall", "yard_wall", "yard_corner", "mud_wall", "mud_corner", "levy_bar", "grave_posts", "arch_wood"}
FORMS = dict(pine=3, scholar=3, elm=2, willow=3, juniper=2)
rng = random.Random(1372)
items, trees, props, marks, routes, areas, spots, stones = [], [], [], [], [], [], [], []
count = {}
FW, FE, FN, FS = -150., -14., -78., 78.                    # middles of the fort's walls
TN, TE, TS, TW = -100., 150., 108., -14.                   # and of the town's
STREET = 6.2


def base(kind): return kind.rsplit("_", 1)[0] if kind[-1].isdigit() and kind not in SIZE else kind


def ground(x, z): return LAND(x, z)


def put(kind, x, z, yaw=0.0, tag="", stretch=1.0, id=None, y=None):
    count[kind] = count.get(kind, 0) + 1
    items.append(dict(id=id or f"{kind}_{count[kind]:03d}", type=kind, at=[round(x, 3), round(ground(x, z) if y is None else y, 3), round(z, 3)], yaw=round(yaw, 5), stretch=round(stretch, 4), tag=tag, seed=rng.randrange(1 << 16)))
    return items[-1]


def thing(name, x, z, yaw=0.0, up=0.0, y=None): props.append(dict(name=name, at=[round(x, 3), round((ground(x, z) if y is None else y) + up, 3), round(z, 3)], yaw=round(yaw, 4)))
def mark(kind, x, z, yaw=0.0, y=None, **more): marks.append(dict(kind=kind, at=[round(x, 3), round(ground(x, z) if y is None else y, 3), round(z, 3)], yaw=round(yaw, 4), **more))
def tree(species, x, z, size=1.0): trees.append(dict(species=species, at=[round(x, 2), round(ground(x, z) - .06, 2), round(z, 2)], yaw=round(rng.uniform(0, 6.283), 3), size=round(size * rng.uniform(.9, 1.1), 3), variant=1 + rng.randrange(3) % FORMS[species]))
def spot(id, x, z, yaw=0.0, tag="country", size=(4, 3, 4), y=None): spots.append(dict(id=id, at=[round(x, 2), round(ground(x, z) if y is None else y, 2), round(z, 2)], yaw=round(yaw, 4), tag=tag, size=list(size)))
def area(kind, box, tag, **more): areas.append(dict(kind=kind, box=box, tag=tag, **more))


def of(it, a, b):
    """A point of a building's own frame on the map."""
    c, s = math.cos(it["yaw"]), math.sin(it["yaw"]); return it["at"][0] + a * c + b * s, it["at"][2] - a * s + b * c


def beside(it, a, b, name, turn=0.0, up=0.0): x, z = of(it, a, b); thing(name, x, z, it["yaw"] + turn, up)


def wall(x0, z0, x1, z1, kind, tag="", gaps=(), bastions=(), flip=False):
    """Modules between two points, stretched a little to fit. Outer face to the left of the way, or to the right with flip."""
    unit = SIZE[kind][0]; length = math.hypot(x1 - x0, z1 - z0); dx, dz = (x1 - x0) / length, (z1 - z0) / length; yaw = math.atan2(-dz, dx) + (math.pi if flip else 0)
    cuts, at = [], 0.0
    for a, b in sorted(gaps):
        if a > at: cuts.append((at, a))
        at = b
    if at < length: cuts.append((at, length))
    k = 0
    for a, b in cuts:
        n = max(1, round((b - a) / unit))
        for i in range(n):
            m = a + (b - a) * (i + .5) / n; x, z = x0 + dx * m, z0 + dz * m
            if k in bastions:
                put(kind + "_open", x, z, yaw, tag, (b - a) / n / unit); put("fort_bastion", x, z, yaw, tag)
            else: put(kind, x, z, yaw, tag, (b - a) / n / unit)
            k += 1


def compound(x0, z0, x1, z1, gate, tag, kind="mud_wall", gate_kind="farm_gate", more=(), id=None):
    """Walls round a rectangle with a gate on a side, and maybe more of them: (side, place, kind, id)."""
    runs = dict(s=(x0, z1, x1, z1), n=(x0, z0, x1, z0), w=(x0, z0, x0, z1), e=(x1, z0, x1, z1)); face = dict(s=S, n=N, w=W, e=E); all_ = [(gate[0], gate[1], gate_kind, id or tag + "_gate")] + list(more)
    for key, (a, b, c, d) in runs.items():
        gaps = []
        for side, at, g, _ in all_:
            if side == key: m = at - (a if key in "ns" else b); h = SIZE[g][0] / 2; gaps.append((m - h, m + h))
        wall(a, b, c, d, kind, tag, gaps)
    for x, z in ((x0, z0), (x1, z0), (x0, z1), (x1, z1)): put(kind.replace("wall", "corner"), x, z, tag=tag)
    for side, at, g, name in all_:
        x, z = (at, z1 if side == "s" else z0) if side in "ns" else (x0 if side == "w" else x1, at); put(g, x, z, face[side], tag, id=name)


# ------------------------------------------------------------------ the fort
def fort():
    t = "wall"; c = 4.9
    wall(FW + c, FN, FE - c, FN, "fort_wall", t, bastions=(3, 9), flip=True)
    wall(FW + c, FS, FE - c, FS, "fort_wall", t, bastions=(3, 9))
    wall(FE, FN + c, FE, FS - c, "fort_wall", t, gaps=[(-FN - c - 15, -FN - c + 15)], bastions=(2, 9), flip=False) if False else None
    # Going south with the outer face to the east, and to the west.
    for x, flip in ((FE, False), (FW, True)):
        for a, b in ((FS - c, 15.), (-15., FN + c)): wall(x, a, x, b, "fort_wall", t, bastions=(3,) if a > 0 else (2,), flip=flip)
    for x, z, yaw in ((FE, FS, S), (FE, FN, E), (FW, FN, N), (FW, FS, W)): put("fort_corner", x, z, yaw, t)
    put("fort_gate", FE, 0, E, t, id="fort_east_gate"); put("fort_gate", FW, 0, W, t, id="fort_west_gate")
    for x, z, yaw in ((-66, FN + 5, 0), (-104, FS - 5, N), (FE - 5, 45, W), (FW + 5, 45, E)): put("fort_ramp", x, z, yaw, t)
    # The barbican before the west gate: a yard a man who has got in is shot at from all sides.
    b = -184.
    wall(b + c, -20, FW - 3.1, -20, "fort_wall", t, flip=True); wall(b, 20 - c, b, -20 + c, "fort_wall", t, flip=True)
    wall(b + c, 20, -179.2, 20, "fort_wall", t) if False else None
    for x, z, yaw in ((b, -20, N), (b, 20, W)): put("fort_corner", x, z, yaw, t)
    put("earth_gate", -168.5, 20, S, t, id="barbican_gate"); wall(b + c, 20, -176.4, 20, "earth_wall", t); wall(-160.6, 20, FW - 3, 20, "earth_wall", t)
    for z in (-3.4, 3.4): thing("lantern_post", -8 + .5, z * 1.9, E)

    # The general's headquarters, north of the street: by its gate, by the side door of the kitchens, or over a wall from the rampart.
    t = "headquarters"
    compound(-116, -67, -52, -11, ("s", -84), t, "yard_wall", "house_gate", more=[("e", -55, "house_gate", "headquarters_side_gate")])
    hall = put("hall_yamen", -84, -43, S, t, id="command_hall")
    put("house_main", -102, -60.6, S, t, id="general_house"); put("house_main_3", -68, -60.6, S, t, id="officers_house")
    put("house_wing", -110.6, -33, E, t, id="scribes_room"); put("house_wing", -57.4, -33, W, t, id="kitchen")
    for s in (-1, 1): thing("stone_lion_l" if s < 0 else "stone_lion_r", -84 + s * 4.4, -8.4); thing("banner", -84 + s * 7, -9.2); tree("juniper", -84 + s * 15, -27, .9); thing("stone_lantern", -84 + s * 6, -26); thing("banner", -84 + s * 9, -18, S)
    thing("war_drum", -73, -20, W); thing("bronze_vat", -96, -22); thing("weapon_rack", -92, -35.8, S); thing("weapon_rack", -76, -35.8, S)
    for x, z, n in ((-55, -44, "firewood"), (-54.6, -48, "jar_large"), (-55.6, -46.2, "jar_large"), (-61, -46, "wooden_barrel"), (-114, -44, "wooden_barrel"), (-114.4, -46, "vat_water"), (-59.5, -52, "wicker_basket_01")): thing(n, x, z, rng.uniform(0, 6))
    mark("chest", -112.6, -63.5, E); mark("chest", -55.4, -63.8, W); area("court", [-116, -67, -52, -11], "barracks", rank=3); spot("headquarters", -84, -22, S, "barracks", (40, 3, 18))
    thing("hay_cart", -48.6, -34, 0); mark("hide", -48.6, -34, 0, what="hay_cart")

    # The prison, in the corner by the west gate.
    t = "prison"; compound(-143, -62, -121, -13, ("s", -130), t); put("cells", -132, -52, S, t, id="prison")
    for x, z, n in ((-141, -44, "wooden_barrel"), (-124, -58, "firewood"), (-123, -44.6, "bench"), (-126.6, -20, "vat_water"), (-140.6, -20.5, "firewood")): thing(n, x, z, rng.uniform(0, 6))
    put("reed_shade", -137.4, -27, E, t); thing("brazier_watch", -132, -33); thing("stool_rough", -133.6, -33.4); mark("post", -127.4, -14.6 + 3.2, S, tag="barracks"); mark("post", -131, -45, S, tag="barracks"); area("court", [-143, -62, -121, -13], "barracks", rank=3); spot("prison_yard", -131, -30, S, "barracks", (18, 3, 26))

    # Stores and the armoury in the other corner.
    t = "barracks"; a = put("warehouse", -35, -57, S, t, id="armoury"); g = put("warehouse", -29, -30, W, t, id="granary")
    for q in (-7, -5.2, 5.4, 7.2): beside(a, q, 6.2, rng.choice(["wooden_barrel", "chest_plain", "sacks"]), rng.uniform(-.3, .3)); beside(g, q, 6.2, rng.choice(["sacks", "sack", "wooden_barrel"]), rng.uniform(-.3, .3))
    thing("weapon_rack", -45, -50.6, S); thing("weapon_rack", -24.6, -50.4, S); mark("chest", -46.6, -61, E); mark("post", -40, -48.6, S, tag="barracks"); area("court", [-49, -68, -20, -18], "barracks", rank=3); put("haystack", -45, -24, 0, t)

    # South of the street: drill ground, rooms for two hundred, a well.
    for z in (24, 47):
        put("flat_row", -132.6, z, E, t); put("flat_row", -37.4, z, W, t)
    put("flat_row", -58, 65.5, N, t); p = put("bell_pavilion", -84, 60, N, t, id="reviewing_stand"); thing("war_drum", -84, 60, N, .5)
    for k in range(5): thing("target_butt", -118.4, 18 + 7 * k, E)
    for k in range(5): thing("weapon_rack", -72 + 5 * k, 53.8, N)
    for k in range(4): thing("banner", -112 + 18 * k, 10.4, S); thing("banner", -54, 18 + 10 * k, W)
    # What an army practises on: straw men, bars to leap, a ring of posts for riders.
    for k in range(6): thing("target_butt", -70 + 3.2 * k, 20.4, N); thing("log", -96 + 4 * k, 49, 0)
    for a in range(10): put("grave_posts", -88 + 9 * math.cos(a * math.tau / 10), 34 + 9 * math.sin(a * math.tau / 10), -a * math.tau / 10 + E, t, .5) if False else None
    for x, z, n in ((-60, 14, "cart_hand"), (-63, 47, "sacks"), (-61.6, 48, "sacks"), (-108, 52, "chest_plain"), (-106.6, 52.6, "chest_plain"), (-114, 12.6, "wooden_barrel"), (-113, 13.4, "wooden_barrel"), (-52, 28, "bench"), (-52, 36, "bench")): thing(n, x, z, rng.uniform(-.3, .3))
    for x, z in ((-100, 24), (-100, 36), (-94, 30), (-94, 42)): thing("log", x, z, rng.uniform(0, 3), .0)
    put("well", -47, 13, tag=t); put("reed_shade", -124, 64.5, S, t); thing("brazier_kettle", -122, 64); thing("jar_large", -126, 65); thing("jar_large", -126.2, 63.6); thing("bench", -124, 61.8); thing("trough", -45, 16.4, 0)
    put("stable_row", -92, 47.5 + 24.4, N, t) if False else None
    area("drill", [-122, 10, -48, 56], "barracks", rank=2); spot("drill_yard", -84, 34, S, "barracks", (60, 3, 40)); thing("hay_cart", -121, 9.4, .3); mark("hide", -121, 9.4, .3, what="hay_cart"); mark("chest", -52, 60.8, W); mark("chest", -139.6, 64, E)
    for x in (-130, -106, -62, -38):
        for s in (-1, 1): thing("lantern_post", x, s * 6.4, S if s < 0 else N)


# ------------------------------------------------------------------ the town
def yard(x0, z0, x1, z1, gate, kinds, tag="residential", id=None):
    compound(x0, z0, x1, z1, gate, tag, id=id or f"yard_{count.get('farm_gate', 0) + 1}_gate"); area("yard", [x0, z0, x1, z1], tag)
    out = [put(k, x, z, yaw, tag, id=i) for k, x, z, yaw, i in [tuple(q) + (None,) * (5 - len(q)) for q in kinds]]
    for h in out:
        w, d = SIZE[h["type"]]
        for name in rng.sample(["firewood", "jar_large", "wooden_barrel", "wicker_basket_01", "wooden_bucket_01", "sacks", "trough", "barrel_old", "vat_water"], 3): beside(h, rng.choice((-1, 1)) * (w / 2 - rng.uniform(.4, 1.0)), d / 2 + rng.uniform(.5, .8) + (2.2 if h["type"] == "flat_house_3" else 0), name, rng.uniform(-.4, .4))
    return out


def town():
    t = "wall"; c = 1.1
    wall(TW, TN, TE, TN, "earth_wall", t, flip=True); wall(TE, TS, TE, 8, "earth_wall", t); wall(TE, -8, TE, TN, "earth_wall", t)
    wall(TW, TS, 52, TS, "earth_wall", t); wall(68, TS, TE, TS, "earth_wall", t); wall(TW, TN, TW, FN - 5.6, "earth_wall", t); wall(TW, FS + 5.6, TW, TS, "earth_wall", t)
    for x, z in ((TW, TN), (TE, TN), (TE, TS), (TW, TS)): put("earth_corner", x, z, tag=t)
    put("earth_gate", TE, 0, E, t, id="east_gate"); put("earth_gate", 60, TS, S, t, id="south_gate")

    # The street. Shops have an awning of 1.7 m before them, so that they stand back.
    t = "market"; line = STREET + 1.75
    put("arch_wood", 19, 0, E, t); thing("notice_board", 12.5, -6.6, S)
    shops = ["flat_shop", "flat_shop_2", "flat_shop_3"]
    def row(side, seq):
        for kind, x, *id_ in seq:
            d = SIZE[base(kind)][1]; it = put(kind, x, side * (line + d / 2), S if side < 0 else N, t, id=id_[0] if id_ else None)
            w = SIZE[base(kind)][0]
            if kind.startswith("flat_shop"):
                for _ in range(rng.randint(2, 5)): beside(it, rng.uniform(-w / 2 + 2.2, w / 2 - .6), d / 2 + rng.uniform(.6, 1.2), rng.choice(["sacks", "sack", "jar_large", "wooden_barrel", "wicker_basket_01", "jar_small", "barrel_wine", "basket_flat"]), rng.uniform(-.4, .4))
    row(-1, [("shop_c", 35.2, "teahouse"), ("flat_shop_4", 48.6), ("flat_shop", 70.5), ("flat_shop_2", 79.2), ("flat_tall", 89.0), ("flat_shop_3", 100.6), ("flat_shop_4", 121.2), ("flat_shop_2", 130)])
    row(1, [("flat_shop_2", 26), ("flat_shop_4", 34.8), ("flat_tall", 44.8), ("flat_shop_2", 72.4), ("flat_shop_3", 81.2), ("flat_shop_4", 90), ("flat_shop_3", 99), ("flat_shop_2", 128), ("flat_shop", 137)])
    for x, s, k in ((24, -1, "stall_c"), (29, 1, "stall_a"), (37, -1, "stall_b"), (41, 1, "stall_c"), (47, -1, "stall_a"), (53, -1, "stall_b"), (52, 1, "stall_a"), (84, -1, "stall_b"), (95, 1, "stall_c"), (104, -1, "stall_c"), (69, 1, "stall_a"), (77, -1, "stall_c"), (88, 1, "stall_b"), (97, -1, "stall_a"), (127, 1, "stall_b"), (128, -1, "stall_c")): put(k, x, s * 3.9, N if s > 0 else S, t)
    for x in range(30, 140, 17):
        for s in (-1, 1): thing("lantern_post", x + 2, s * 5.6, N if s > 0 else S)
    for k in (44, 66, 92, 116): props.append(dict(name="lantern_string", at=[k, 4.6, -line + .3], to=[k + rng.uniform(-1.5, 1.5), 4.6, line - .3], yaw=0))
    put("well", 6, -9.5, tag="street", id="last_well"); put("reed_shade", 6, 11, N, "street"); thing("trough", 3.2, -11.6, .2); thing("bench", 6, 9.6, 0); thing("bench", 6.2, 12.4, 0); put("stele", 9.8, -13.4, S, "street"); spot("well_square", 4, 0, E, "street", (18, 3, 30))
    area("crowd", [22, -3.2, 58, 3.2], "", id="market_w", most=13, what="market"); area("crowd", [66, -3.2, 138, 3.2], "", id="market_e", most=16, what="market"); area("crowd", [-4, -13, 14, 13], "", id="well", most=8, what="walk")
    mark("trader", 104, 3.4, W); thing("cart_hand", 107.0, 4.4, 2.2); thing("cart_hand", 64.4, -4.4, .4); thing("cart_hand", 116, 3.8, 1.9)

    # North: houses in yards of earth, two lanes, a well under elms.
    yard(-9, -52, 19, -27, ("s", 5), [("flat_house", 4, -46.4, S), ("flat_house_2", -4.2, -36, E)])
    yard(24, -52, 57, -27, ("s", 41), [("flat_tall", 33, -46.2, S), ("flat_house", 50.6, -38, W)])
    yard(-9, -96, 20, -65, ("s", 6), [("flat_house_3", 3, -90, S), ("flat_house_2", 13.6, -76, W), ("flat_house_2", -4, -76, E)])
    yard(25, -96, 57, -65, ("s", 41), [("flat_house", 34, -90, S), ("flat_house_2", 48.6, -89.6, S), ("flat_house", 29.6, -76, E)])
    yard(67, -96, 81, -70, ("w", -80), [("flat_house_2", 73.4, -91.6, S)])
    put("well", 74, -34, tag="street"); tree("elm", 70.6, -31, .9); tree("elm", 78.6, -38.6, .8); thing("bench", 76.6, -32.4, .5); put("flat_house", 74.6, -58, W, "market", id="healer"); thing("sign_medicine", 69.8, -55.4, W) if False else None
    area("crowd", [59, -60, 66, -20], "", id="north_lane", most=5, what="walk")

    # The shrine of the god of war, whom every garrison keeps, and those who tend it.
    t = "temple"; compound(86, -96, 140, -30, ("s", 113), t, "yard_wall", "house_gate"); put("hall_temple", 113, -72, S, t, id="temple_hall"); put("house_main_2", 95, -46, E, t, id="monks_house"); put("house_main_2", 131, -46, W, t, id="guest_house")
    thing("incense_burner", 113, -57, S); thing("stone_lion_l", 108.6, -27.4); thing("stone_lion_r", 117.4, -27.4)
    for s in (-1, 1): tree("juniper", 113 + s * 12, -56, .95); tree("juniper", 113 + s * 21, -88, .9); thing("stone_lantern", 113 + s * 6, -48); put("stele", 113 + s * 9, -38, S, t)
    tree("scholar", 126, -86, .8); mark("chest", 137, -92, W); mark("chest", 89, -91, E); thing("jar_large", 91, -56); thing("broom", 100, -40); area("court", [86, -96, 140, -30], t, rank=2); area("crowd", [106, -56, 120, -36], "", id="temple", most=6, what="pray")

    # South: the stables, the smith, more houses, and the lane to the south gate.
    t = "stables"; put("stable_row", 34, 30.4, S, t, id="stables"); put("stable_row", 34, 56, N, t, id="stables_back"); put("flat_house", 49.6, 43, W, t, id="stable_master"); put("smithy", 6, 32, N, t, id="smithy"); put("flat_house_2", -4.6, 47, E, "residential", id="smith_house")
    for x, z in ((26, 43), (43, 38.6)): thing("trough", x, z, rng.uniform(-.2, .2))
    put("haystack", 22.4, 47, 0, t); put("haystack", 22.8, 38.6, 0, t); thing("hay_cart", 44, 50, .8); mark("hide", 44, 50, .8, what="hay_cart"); mark("chest", 47.4, 50.4, W); thing("yoke", 28, 37.6); thing("cart_hand", 38.6, 46, 2.); put("well", 34, 43.4, tag=t); spot("horse_yard", 34, 43, S, t, (26, 3, 16)); area("crowd", [22, 36, 46, 50], "", id="stables", most=4, what="work")
    for x, z, n in ((11.4, 29.4, "firewood"), (1.6, 27.6, "wooden_barrel"), (11.8, 33.4, "log"), (12.6, 31.4, "sacks"), (9.6, 26.8, "bench")): thing(n, x, z, rng.uniform(0, 6))
    yard(-9, 66, 18, 104, ("n", 5), [("flat_tall", 4, 98.8, N), ("flat_house_2", 13, 86, W), ("flat_house_2", -4, 86, E)])
    yard(24, 72, 53, 104, ("e", 84), [("flat_house", 32, 98.8, N), ("flat_house_2", 44.6, 98.6, N), ("flat_house_2", 28.6, 80, E, "empty_house")])
    mark("hideout", 28.4, 80, E, y=.0, id=0, name="empty house", place="empty_house"); area("crowd", [57, 20, 65, 100], "", id="south_lane", most=5, what="walk")

    # The caravan inn: a yard for forty beasts, one gate, rooms on one side, stalls on the other, the hall across it.
    t = "inn"; x0, z0, x1, z1 = 92, 28, 142, 84
    wall(x0, z0, 109, z0, "earth_wall", t, flip=True); wall(125, z0, x1, z0, "earth_wall", t, flip=True); wall(x0, z1, x1, z1, "earth_wall", t); wall(x1, z1, x1, z0, "earth_wall", t); wall(x0, z1, x0, z0, "earth_wall", t, flip=True)
    for x, z in ((x0, z0), (x1, z0), (x0, z1), (x1, z1)): put("earth_corner", x, z, tag=t)
    put("earth_gate", 117, z0, N, t, id="inn_gate"); put("shop_c", 117, 77, N, t, id="inn")
    a = put("flat_row", 97.6, 47, E, t, id="inn_rooms"); put("flat_row", 97.6, 66, E, t, id="inn_rooms_back"); put("stable_row", 136, 47, W, t); put("stable_row", 136, 66, W, t); put("flat_house", 100.4, 33.6, S, t, id="innkeeper")
    put("well", 118, 51, tag=t, id="inn_well"); put("reed_shade", 108.6, 66, E, t); put("haystack", 131.6, 33, 0, t); put("haystack", 135.4, 33.4, 0, t); put("reed_shade", 127.4, 38.6, S, t)
    for x, z, y in ((127, 66, .4), (109, 40.6, 2.7)): thing("hay_cart", x, z, y); mark("hide", x, z, y, what="hay_cart")
    # A caravan that came in last night, its loads in rows as they were lifted off.
    for i, (x, z) in enumerate(((113, 58), (115.4, 58.4), (117.8, 58), (120.2, 58.5), (113.2, 61.2), (115.6, 61), (120, 61.4), (122.4, 58.2), (122.6, 61), (110.6, 47), (112.6, 46.8), (110.8, 49.2), (124.6, 47.4), (126.6, 47.8), (125, 50))): thing(("sacks", "chest_plain", "sacks", "wicker_basket_01", "sacks", "jar_large")[i % 6], x, z, rng.uniform(-.5, .5))
    for x, z, n in ((108, 65, "bench"), (109.4, 66.4, "tea_table"), (109, 68.2, "stool_rough"), (122.4, 52, "trough"), (114, 52, "trough"), (106, 73.6, "wooden_barrel"), (105.6, 75, "wooden_barrel"), (128.4, 74, "barrel_wine"), (129.6, 74.6, "barrel_wine"), (104.6, 57, "clothes_line"), (127.6, 56, "cart_hand"), (121, 42.6, "cart_hand"), (113.4, 43, "cart_hand"), (111, 71.4, "firewood"), (126.4, 38.4, "sacks"), (128.6, 39, "barrel_old"), (118, 63.6, "log"), (116.4, 64.6, "brazier_kettle"), (130, 52, "trough")): thing(n, x, z, rng.uniform(-.4, .4))
    x, z = of(a, .6, .7); mark("start", x, z, E, y=.14); mark("chest", 139.6, 81, W); mark("chest", 94.6, 81.2, E); mark("chest", 103.2, 76.6, E); spot("inn_yard", 117, 55, N, t, (34, 3, 30)); area("crowd", [106, 42, 128, 68], "", id="inn_yard", most=9, what="work")
    for x, z in ((110.6, 33.4), (123.4, 33.4), (106, 58), (129, 60), (111, 71), (123, 71)): thing("lantern_post", x, z, S)
    yard(70, 27, 89, 53, ("w", 40), [("flat_house", 82, 34, W), ("flat_house_2", 82.6, 46, W)])
    yard(70, 57, 89, 83, ("w", 70), [("flat_house_2", 80, 61.8, S), ("flat_house", 82, 74, W)])
    yard(72, 88, 104, 105, ("w", 96), [("flat_house_3", 92, 99.6, N), ("flat_house_2", 81, 100.4, N)])
    yard(110, 88, 146, 105, ("n", 122), [("flat_tall", 133, 99.6, N), ("flat_house_2", 118, 100.4, N)])
    for x, z in ((66, -34), (57.4, 24.4), (16.4, 21.6), (68, 24), (145, -20), (144.6, 24), (-8.4, 60), (20.6, -60), (82, -64), (68, 85.4), (107, 95)): mark("chest", x, z, rng.uniform(0, 6))
    for x, z, y in ((144, -14.6, 1.5), (62.6, -58, 0), (20, 62.6, 1.5), (66.6, 88, .1), (-6.4, -60, 1.57)): thing("hay_cart", x, z, y); mark("hide", x, z, y, what="hay_cart")
    for x, z in ((60.4, 46), (-8, 21), (63.8, 66), (22, -21.4), (84, -21), (145.4, 60), (144.4, -58)): thing(rng.choice(["wooden_barrel", "barrel_wine"]), x, z)
    thing("war_drum", 146, -9.6 - 2.6, W); mark("post", 143.6, -6.4, W, tag="wall"); mark("post", 143.6, 6.4, W, tag="wall"); mark("post", -3.6, -4.6, E, tag="wall"); mark("post", -3.6, 4.6, E, tag="wall"); mark("post", 57, 101, N, tag="wall")
    for x, z, s in ((-3, -20, .9), (16, 20.4, .85), (60, -62.4, .95), (-8, 62, .8), (90.6, 86, .9), (104.4, 53, .8)): tree("elm", x, z, s)


# ------------------------------------------------------------ outside the walls
def outside():
    # The camp of the field army: tents by tens, a commander's in the middle, cooking places.
    t = "camp"
    for k, x in enumerate((-136, -126, -116, -106, -96, -60, -50, -40, -30, -20)):
        for z, yaw in ((153, S), (171, N)): put("tent", x + rng.uniform(-.5, .5), z + rng.uniform(-.4, .4), yaw + rng.uniform(-.05, .05), t)
    for x in (-128, -114, -42, -28): put("tent", x, 190, S + rng.uniform(-.05, .05), t)
    put("tent_big", -78, 194, N, t, id="field_tent"); put("tent_big", -78, 158, S, t, id="officers_tent"); put("reed_shade", -100, 192, S, t); put("reed_shade", -56, 192, S, t)
    for x, z, n in ((-98, 191, "brazier_kettle"), (-101, 192.6, "jar_large"), (-102.2, 191.4, "sacks"), (-54, 191.4, "brazier_kettle"), (-57.4, 192.4, "sacks"), (-121, 162, "brazier_watch"), (-101, 162, "brazier_watch"), (-55, 162, "brazier_watch"), (-35, 162, "brazier_watch"),
                    (-131, 161.4, "weapon_rack"), (-111, 162.4, "weapon_rack"), (-45, 161.6, "weapon_rack"), (-25, 162.6, "weapon_rack"), (-84, 188, "banner"), (-72, 188, "banner"), (-84, 144, "banner"), (-72, 144, "banner"), (-119, 163.6, "log"), (-53, 160.2, "log"), (-103, 160, "stool_rough"),
                    (-90, 178, "trough"), (-66, 178, "trough"), (-140, 180, "cart_hand"), (-138, 184, "sacks"), (-14, 180, "cart_hand"), (-16, 186, "firewood"), (-16.4, 188, "firewood"), (-144, 160, "wooden_barrel"), (-12, 160, "wooden_barrel")): thing(n, x, z, rng.uniform(-.5, .5))
    put("haystack", -142, 190, 0, t); put("haystack", -10, 194, 0, t); thing("war_drum", -86, 150.6, S); thing("hay_cart", -146, 172, .3); mark("hide", -146, 172, .3, what="hay_cart"); mark("chest", -132, 196, N); mark("chest", -24, 197, N)
    area("drill", [-152, 140, -4, 214], "barracks", rank=2); spot("camp", -78, 176, N, "barracks", (140, 3, 70))
    for x, yaw in ((-82, N), (-74, N)): mark("post", x, 139, yaw, tag="barracks")
    for x, z in ((-150, 142), (-5, 142), (-150, 212), (-5, 212)): thing("banner", x, z, N)

    # Where the road comes in: a pole, a shade, men who count the bales.
    t = "toll"; put("levy_bar", 172, -9, E, t); put("reed_shade", 172, 13.6, N, t); thing("tea_table", 172, 13.4); thing("bench", 170.4, 14); thing("sacks", 174.4, 12.4); thing("chest_plain", 170, 12); thing("banner", 166, 8.6, E); thing("weapon_rack", 176.4, 12, E); thing("lantern_post", 164, -8.6, E); thing("lantern_post", 164, 8, E)
    spot("toll", 172, 0, E, t, (10, 3, 18)); mark("post", 173.6, -5, E, tag="wall"); mark("post", 173.6, 9, E, tag="wall"); thing("cart_hand", 183, 9.4, .3); thing("jar_large", 184.6, 10.4)
    x, z = land.PADS["roadside"][:2]; put("field_shrine", x, z, S, "country", id="roadside_shrine")
    x, z = land.PADS["arrive"][:2]; put("stele", x + 2, z - 9.4, S, "country", id="milestone"); put("reed_shade", x - 6, z + 10.6, N, "country"); thing("bench", x - 7, z + 10.6); thing("jar_large", x - 4, z + 11.4); thing("cart_hand", x + 4.6, z + 9.4, .4); thing("sacks", x + 6.4, z + 10.4, .3); spot("caravan_stop", x, z, W, "country", (16, 3, 12))
    # The dead of the garrison.
    x, z = land.PADS["graves"][:2]; spot("graves", x, z, S, "country", (22, 2, 16)); put("grave_posts", x, z + 8.4, S, "country")
    for i in range(8): put("grave", x - 10 + (i % 4) * 6.4, z - 4.6 + (i // 4) * 6.8, rng.uniform(-.12, .12), "country")
    # The old wall, and its towers with their fuel laid by.
    for name, yaw, id in (("west_beacon", E, "west_beacon"), ("north_beacon", 1.2, "north_beacon"), ("south_beacon", E, "south_beacon"), ("far_beacon", 1.8, "far_beacon")):
        x, z = land.PADS[name][:2]; b = put("beacon", x, z, yaw, "beacon", id=id); beside(b, 4.6, 5.4, "firewood"); beside(b, -3.2, 6.2, "jar_large"); beside(b, 5.4, 3.6, "log", .4)
    line = [(-226, -440), (-206, -330), (-216, -262), (-236, -160), (-243, -34), (-254, 60), (-268, 208), (-254, 330), (-251, 398), (-244, 444)]
    ways = land.json.loads((land.OUT / "ways.json").read_text()); P = [(p[0], p[2], w["half"]) for w in ways.values() for p in w["points"]]
    for (ax, az), (bx, bz) in zip(line[:-1], line[1:]):
        L = math.hypot(bx - ax, bz - az); n = round(L / 8); yaw = math.atan2(-(bz - az), bx - ax)
        for i in range(n):
            f = (i + .5) / n; x, z = ax + (bx - ax) * f, az + (bz - az) * f
            if any(math.hypot(x - q[0], z - q[1]) < q[2] + 6 for q in P) or any(math.hypot(x - land.PADS[b][0], z - land.PADS[b][1]) < 9.5 for b in ("west_beacon", "north_beacon", "south_beacon", "far_beacon")) or math.sin(i * 2.1 + ax) > .45: continue
            if LAND.slope(x, z, 4) > .5: continue
            put("long_wall", x, z, yaw, "country", L / n / 8, y=min(ground(x + u * (bx - ax) / L, z + u * (bz - az) / L) for u in (-4, 0, 4)) - .12)
    # A ruined fort of the older line, half full of sand.
    x, z, _, _, yaw = land.PADS["old_fort"][:5]; c, s = math.cos(yaw), math.sin(yaw); at = lambda a, b: (x + a * c + b * s, z - a * s + b * c)
    for a, b, d, e, skip in ((-12, -13, 12, -13, ()), (12, -13, 12, 13, (1,)), (12, 13, -12, 13, (0,)), (-12, 13, -12, -13, (2,))):
        p, q = at(a, b), at(d, e); L = math.hypot(q[0] - p[0], q[1] - p[1])
        for i in range(3):
            if i in skip: continue
            f = (i + .5) / 3; put("earth_wall", p[0] + (q[0] - p[0]) * f, p[1] + (q[1] - p[1]) * f, math.atan2(-(q[1] - p[1]), q[0] - p[0]), "country", L / 24, y=ground(x, z) - .5 * (i % 2))
    for a, b in ((-12, -13), (12, -13), (-12, 13)): p = at(a, b); put("earth_corner", *p, yaw, "country", y=ground(x, z))
    p = at(-3, -6); put("ruin", *p, yaw, "country", id="old_fort_ruin", y=ground(x, z)); p = at(5, 5); mark("hideout", *p, yaw, id=1, name="old fort", place="old_fort"); spot("old_fort", x, z, yaw, "country", (24, 5, 26)); p = at(-8, 8); mark("chest", *p, yaw + 1)
    # On the red knoll over the river: a tower that fell, and a hole under it that somebody lived in.
    x, z, _, _, yaw = land.PADS["broken_tower"][:5]; put("earth_corner", x + 3.4, z - 2.6, .3, "country"); put("long_wall", x + 3.2, z + 2.8, 1.2, "country", .7, y=ground(x, z) - .5); spot("broken_tower", x, z, yaw, "perch", (6, 3, 6))
    x, z, _, _, yaw = land.PADS["hermit"][:5]; put("cave", x, z, yaw, "country", id="hermit_cave"); mark("hideout", x + math.sin(yaw) * 1.2, z + math.cos(yaw) * 1.2, yaw, id=2, name="cave", place="hermit"); spot("hermit", x + math.sin(yaw) * 6, z + math.cos(yaw) * 6, yaw, "country", (12, 4, 9))
    # A well in the sand, and herders who winter by the river.
    x, z = land.PADS["wolf_well"][:2]; put("well", x, z, tag="country", id="wolf_well"); thing("trough", x + 2.6, z + 1, .4); put("reed_shade", x - 4.6, z - 3, .2, "country"); spot("wolf_well", x, z + 2, S, "country", (12, 3, 12))
    x, z = land.PADS["herders"][:2]; put("tent", x - 7, z - 4, .4, "country"); put("tent", x + 1, z - 6, -.1, "country"); put("haystack", x + 9, z - 4, 0, "country"); thing("brazier_kettle", x - 2, z + 2); thing("log", x - 3.6, z + 3, .4); thing("trough", x + 6, z + 5, .2); thing("cart_hand", x - 12, z + 4, 1); spot("herders", x, z, S, "country", (26, 3, 20))
    # Ledges.
    for id, name in PERCH.items():
        x, z, _, _, yaw = land.PADS[id][:5]; u, v = x + math.sin(yaw) * .8, z + math.cos(yaw) * .8; mark("perch", u, v, yaw, id=id, name=name)
        if id != "broken_tower": spot(id, u, v, yaw, "perch", (2.6, 2, 2.6))
    b = next(i for i in items if i["id"] == "west_beacon"); x, z = of(b, 1.5, 2.3); mark("perch", x, z, b["yaw"], y=b["at"][1] + 9.6, id="beacon_top", name="West beacon")
    area("crowd", [184, -3, 330, 12], "", id="east_road", most=4, what="walk"); area("crowd", [84, 254, 108, 272], "", id="herders", most=3, what="work")


PERCH = dict(red_bluff="Red Bluff", broken_tower="The broken tower", camel_back="Camel Back", dune_top="The long dune")


def watch():
    """Rounds. A loop comes back to its first point. `when` is the hours it is walked."""
    def beat(id, points, men=2, when=(0, 24), loop=True, tag="city", y=None): routes.append(dict(id=id, points=[[x, round(ground(x, z), 2) if y is None else y, z] for x, z in points], men=men, when=list(when), loop=loop, tag=tag))
    beat("street_west", [(8, 1.4), (56, 1.2), (56, -1.2), (8, -1.4)]); beat("street_east", [(138, -1.4), (66, -1.2), (66, 1.2), (138, 1.4)])
    beat("north_lanes", [(62, -20), (62, -58), (22, -58.6), (22, -23), (62, -22)], 2, (18, 30)); beat("south_lanes", [(62, 22), (62, 98), (62, 68), (19.6, 64), (18.6, 22)], 2, (18, 30), loop=False)
    beat("fort_street", [(-24, 3), (-134, 3), (-134, -3), (-24, -3)], 2, tag="barracks"); beat("headquarters", [(-104, -22), (-64, -22), (-64, -52), (-84, -53.6), (-104, -52)], 2, tag="barracks")
    beat("drill", [(-106, 16), (-62, 16), (-62, 50), (-106, 50)], 4, (7, 18), tag="barracks"); beat("fort_night", [(-122, 12), (-50, 12), (-50, 53), (-122, 53)], 2, (18, 31), tag="barracks")
    beat("wall_north", [(-138, -78), (-26, -78)], 2, loop=False, tag="wall", y=9.0); beat("wall_south", [(-26, 78), (-138, 78)], 2, loop=False, tag="wall", y=9.0); beat("wall_east", [(-14, 66), (-14, 20)], 1, loop=False, tag="wall", y=9.0)
    beat("camp", [(-138, 162), (-88, 162), (-88, 180), (-68, 180), (-68, 162), (-20, 162)], 2, loop=False, tag="barracks"); beat("camp_round", [(-148, 146), (-8, 146), (-8, 206), (-148, 206)], 2, (17, 31), tag="barracks")
    beat("caravan_road", [(182, 4), (330, 11)], 2, (6, 19), loop=False, tag="road"); beat("south_loop", [(170, 104), (150, 128), (20, 133), (-120, 130), (-200, 104)], 2, (6, 20), loop=False, tag="road")


# ------------------------------------------------------------------- what grows
def wild():
    from scipy.spatial import cKDTree
    import numpy as np
    from PIL import Image
    dice = random.Random(9); ways = json.loads((land.OUT / "ways.json").read_text())
    Q = np.array([(p[0], p[2]) for w in ways.values() for p in w["points"]]); R = np.array([w["half"] for w in ways.values() for _ in w["points"]]); tree_ = cKDTree(Q)
    def way(x, z): d, i = tree_.query((x, z)); return d - R[i]
    cover = np.asarray(Image.open(land.OUT / "cover.webp").convert("RGBA"), np.float32) / 255; rock = np.asarray(Image.open(land.OUT / "land.webp").convert("RGBA"), np.float32)[..., 3] / 255
    at = lambda a, x, z: a[min(max(int(round(z)) - land.Z0, 0), a.shape[0] - 1), min(max(int(round(x)) - land.X0, 0), a.shape[1] - 1)]
    boxes = [corners(i, .5) for i in items]; cells = {}
    for q in boxes:
        for u in range(int(min(p[0] for p in q) // 8), int(max(p[0] for p in q) // 8) + 1):
            for v in range(int(min(p[1] for p in q) // 8), int(max(p[1] for p in q) // 8) + 1): cells.setdefault((u, v), []).append(q)
    def free(x, z, r=.3): return not any(overlap([(x - r, z - r), (x + r, z - r), (x + r, z + r), (x - r, z + r)], q) for q in cells.get((int(x // 8), int(z // 8)), []))
    plants = {k: [] for k in ("grass", "grass_low", "weed", "rosette")}
    inside = lambda x, z: -192 < x < 152 and -102 < z < 110
    for _ in range(90000):
        x, z = dice.uniform(land.X0 + 4, land.X1 - 4), dice.uniform(land.Z0 + 4, land.Z1 - 4)
        s, c, w, r = at(cover, x, z)
        if w > .4 or r > .6 and dice.random() > .1 or s > .8 and dice.random() > .06 or at(rock, x, z) > .5 or LAND.slope(x, z) > .5 or not free(x, z): continue
        # Camel thorn and needle grass stand apart, in company along old channels.
        if math.sin(x * .031 + 1.3) + math.sin(z * .043) + math.sin((x + z) * .11) < dice.uniform(-.6, 2.6): continue
        kind = dice.choices(("weed", "grass", "grass_low"), (5, 2, 3))[0]
        for _ in range(dice.choice((1, 1, 2, 3))):
            u, v = x + dice.gauss(0, .5), z + dice.gauss(0, .5); plants[kind].append([round(u, 2), round(ground(u, v) - .03, 2), round(v, 2), round(dice.uniform(0, 6.283), 2), round(dice.uniform(1.0, 2.2) if kind == "weed" else dice.uniform(.8, 1.3), 2)])
        if sum(map(len, plants.values())) > 15000: break
    for it in items:                                          # weeds at the foot of walls, thinly
        if it["type"] in ("earth_wall", "mud_wall", "fort_wall"):
            w, d = SIZE[it["type"]]
            for s in (-1, 1):
                if dice.random() < .35: x, z = of(it, dice.uniform(-w / 2, w / 2), s * (d / 2 + dice.uniform(.15, .5))); plants[dice.choice(("weed", "grass_low"))].append([round(x, 2), round(ground(x, z) - .02, 2), round(z, 2), round(dice.uniform(0, 6.283), 2), round(dice.uniform(.7, 1.2), 2)])
    def stone(x, z, L): stones.append([round(x, 2), round(z, 2), round(L, 2), round(L * dice.uniform(.55, .85), 2), round(L * dice.uniform(.35, .65), 2), round(dice.uniform(0, 6.283), 2)])
    for _ in range(60000):
        x, z = dice.uniform(land.X0 + 6, land.X1 - 6), dice.uniform(land.Z0 + 6, land.Z1 - 6); s, c, w, r = at(cover, x, z)
        near = max(at(rock, x + dx, z + dz) for dx, dz in ((6, 0), (-6, 0), (0, 6), (0, -6)))
        if dice.random() > near * .5 * (1 - s) + r * .10 + .002 or w > .2 or inside(x, z) or not free(x, z, .8) or way(x, z) < 1.6 or LAND.slope(x, z) > 1.1: continue
        stone(x, z, min(.35 + dice.expovariate(1 / (.6 if r < .3 else .3)), 3.4))
        if len(stones) >= 620: break
    for id in PERCH:                                         # a flat one before each ledge for the rifle, cover at the sides
        x, z, _, _, yaw = land.PADS[id][:5]; fx, fz = math.sin(yaw), math.cos(yaw); rx, rz = fz, -fx
        if id == "dune_top": continue
        stones.append([round(x + fx * 1.7, 2), round(z + fz * 1.7, 2), 1.05, .7, .32, round(math.atan2(rz, rx), 2)])
        for s, L, o in ((-1, 1.5, 2.1), (1, 1.2, 2.2)): stone(x + rx * s * o + fx, z + rz * s * o + fz, L)
    for x, z, s in ((198, 150, .9), (204, 178, .8), (232, 250, .9), (196, -60, .85), (240, -180, .8), (90, 278, .9), (112, 270, .8), (-356, 188, .8), (200, 320, .9), (238, 60, .8)): tree("elm" if dice.random() < .6 else "willow", x, z, s)
    print(sum(map(len, plants.values())), "plants,", len(stones), "stones")
    return plants


# ------------------------------------------------------------------- checks
def corners(it, grow=0.0):
    w, d = SIZE[base(it["type"])]; w = w * it["stretch"] / 2 + grow; d = d / 2 + grow
    return [of(it, a, b) for a, b in ((-w, -d), (w, -d), (w, d), (-w, d))]


def overlap(p, q):
    for poly in (p, q):
        for i in range(4):
            ax, az = poly[i][0] - poly[i - 1][0], poly[i][1] - poly[i - 1][1]; n = math.hypot(ax, az); nx, nz = -az / n, ax / n
            a = [nx * x + nz * z for x, z in p]; b = [nx * x + nz * z for x, z in q]
            if max(a) <= min(b) + .02 or max(b) <= min(a) + .02: return False
    return True


def check():
    bad = 0; solid = [(i, corners(i, -.12)) for i in items]
    for k, (a, p) in enumerate(solid):
        for b, q in solid[k + 1:]:
            if a["type"] in LINEAR and b["type"] in LINEAR or "arch_wood" in (a["type"], b["type"]): continue
            if abs(a["at"][0] - b["at"][0]) + abs(a["at"][2] - b["at"][2]) < 60 and overlap(p, q): bad += 1; print("overlap", a["id"], b["id"], a["at"], b["at"])
    boxes = [(i, corners(i)) for i in items if i["type"] not in ("reed_shade", "arch_wood", "tent", "tent_big", "stall_a", "stall_b", "stall_c")]
    square = lambda x, z, r: [(x - r, z - r), (x + r, z - r), (x + r, z + r), (x - r, z + r)]
    for t in list(trees):
        if any(overlap(square(t["at"][0], t["at"][2], .9), q) for _, q in boxes): trees.remove(t); print("tree in a wall", t["at"])
    for m in marks:
        if m["kind"] in ("chest", "hide", "post", "trader") and m["at"][1] < 5:
            for i, q in boxes:
                if overlap(square(m["at"][0], m["at"][2], .4), q): bad += 1; print("inside", m["kind"], m["at"], i["id"])
    ok = {"arch_wood", "farm_gate", "house_gate", "earth_gate", "fort_gate", "stall_a", "stall_b", "stall_c", "reed_shade"}; stands = [(i, corners(i, .35)) for i in items if i["type"] not in ok]
    for r in routes:
        if r["points"][0][1] > 5: continue
        for a, b in list(zip(r["points"], r["points"][1:] + (r["points"][:1] if r["loop"] else []))):
            n = max(1, int(math.dist(a, b)))
            for k in range(n + 1):
                x, z = a[0] + (b[0] - a[0]) * k / n, a[2] + (b[2] - a[2]) * k / n; hit = [i["id"] for i, q in stands if abs(i["at"][0] - x) + abs(i["at"][2] - z) < 40 and overlap(square(x, z, .1), q)]
                if hit: bad += 1; print("round", r["id"], "meets", hit[0], "at", round(x, 1), round(z, 1)); break
    # A thing that fell on a mark, a wall or another thing is taken away again.
    keep = []; firm = {"war_drum", "hay_cart", "lantern_string", "notice_board", "incense_burner", "banner"}
    for p in props:
        x, _, z = p["at"]
        near = any(math.hypot(x - q["at"][0], z - q["at"][2]) < .8 for q in keep if "to" not in q) or any(m["kind"] in ("chest", "post", "trader", "start", "hideout") and math.hypot(x - m["at"][0], z - m["at"][2]) < .9 for m in marks) or any(overlap(square(x, z, .3), q) for _, q in boxes)
        if not near or p["name"] in firm: keep.append(p)
        else: print("dropped", p["name"], p["at"])
    props[:] = keep
    return bad


def picture(path):
    from PIL import Image, ImageDraw
    k = 4; x0, z0, x1, z1 = -200, -120, 200, 230; im = Image.new("RGB", ((x1 - x0) * k, (z1 - z0) * k), "#cbb98f"); d = ImageDraw.Draw(im); at = lambda x, z: ((x - x0) * k, (z - z0) * k)
    for a in areas:
        c = dict(court="#d8c9a4", yard="#d4bd90", drill="#c9ad84", crowd=None).get(a["kind"])
        if c: d.rectangle([at(a["box"][0], a["box"][1]), at(a["box"][2], a["box"][3])], fill=c)
    hue = dict(fort="#5b4d3a", earth="#7a6a50", flat="#a37e4d", stable="#8a6a40", mud="#8f7a58", tent="#e6dcc0", yard="#777", hall="#a8321f", house="#6d6f73", cells="#402020", smithy="#333")
    for it in items:
        d.polygon([at(x, z) for x, z in corners(it)], fill=hue.get(it["type"].split("_")[0], "#887"), outline="#222")
        if it["type"] not in LINEAR: x, z = it["at"][0], it["at"][2]; d.line([at(x, z), at(x + math.sin(it["yaw"]) * 3, z + math.cos(it["yaw"]) * 3)], fill="white", width=2)
    for t in trees: x, z = at(t["at"][0], t["at"][2]); d.ellipse([x - 7, z - 7, x + 7, z + 7], outline="#2c6e2c", width=3)
    for p in props: x, z = at(p["at"][0], p["at"][2]); d.rectangle([x - 1, z - 1, x + 1, z + 1], fill="#345")
    for m in marks: x, z = at(m["at"][0], m["at"][2]); d.ellipse([x - 4, z - 4, x + 4, z + 4], fill=dict(chest="gold", hide="#0a0", post="red", hideout="cyan", start="magenta", trader="blue").get(m["kind"], "white"))
    for r in routes: d.line([at(p[0], p[2]) for p in r["points"]] + ([at(r["points"][0][0], r["points"][0][2])] if r["loop"] else []), fill="red", width=2)
    im.save(path)


def main():
    for step in (fort, town, outside, watch): step()
    bad = check(); plants = wild()
    districts = [("Headquarters", [-117, -68, -51, -10]), ("The Prison", [-144, -63, -120, -12]), ("The Fort", [-154, -82, -7, 82]), ("The Barbican", [-190, -27, -154, 27]), ("Caravan Inn", [91, 27, 143, 85]), ("War God's Shrine", [85, -97, 141, -29]), ("The Stables", [-9, 20, 57, 63]),
                 ("Market Street", [-7, -17, 146, 17]), ("Last Well", [-14, -100, 150, 108]), ("Army Camp", [-156, 134, 0, 218]), ("Red Bluff", [-135, -300, 62, -186]), ("Dry River", [186, -448, 250, 448]), ("The Old Wall", [-280, -448, -196, 448]), ("The Sands", [-512, -448, -280, 448]), ("Caravan Road", [250, -40, 576, 60])]
    plan = dict(name="Last Well", latitude=39.8, declination=-21.8, bounds=[FW, TN, TE, TS], buildings=items, trees=trees, props=props, plants=plants, marks=marks, spots=spots, wood={}, stones=stones, routes=routes, areas=areas, districts=[dict(name=n, box=b) for n, b in districts])
    (ROOT / "places/border/plan.json").write_text(json.dumps(plan, separators=(",", ":")).replace('},{"id"', '},\n{"id"') + "\n")
    if "--picture" in sys.argv: picture(sys.argv[sys.argv.index("--picture") + 1])
    print(len(items), "buildings and pieces,", len(trees), "trees,", len(props), "props,", len(marks), "marks,", bad, "faults")


if __name__ == "__main__": main()
