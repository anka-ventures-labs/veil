#!/usr/bin/env python3
"""Lays out Yunjing, the capital, and writes places/capital/plan.json,
art/capital/ground.png and, with --picture PATH, a map to look at.

    python places/capital/land.py ; python places/capital/plan.py

The name is invented, and so is the city. It has 2.7 times the ground of
Lingzhou inside its walls and by its harbour: 480 by 500 m, and a strip of 480
by 72 m along the river. What it follows (sources with the numbers in
city/kit/capital.py, city/kit/walls.py and docs/SOURCES.md):
  Kaifeng of the Song: an avenue from the south gate to the palace, a canal
    that brings grain in through the wall, markets and theatres open on streets;
  Beijing: the palace behind a moat and a wall of its own at the north end of
    the avenue, great houses near it, a house of files of brick and stone;
  river towns of the Grand Canal: stores and piers outside the wall.

Whoever wants a story here finds his places by id; they are listed in
docs/PLACES.md. x east, z south, metres. A front faces local +Z, so yaw 0
looks south. The palace is a closed mass: see `shut` in place.json.
"""
import importlib.util
import json
import math
import random
import sys
import zlib
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent; ROOT = HERE.parents[1]


def _load(name, path): s = importlib.util.spec_from_file_location(name, path); m = importlib.util.module_from_spec(s); s.loader.exec_module(m); return m


land = _load("capital_land", HERE / "land.py")
B = _load("border_plan", ROOT / "places/border/plan.py")      # its ways of putting things down
LAND = B.LAND = land.Height()
B.SIZE.update(shop_a=(10.5, 8), shop_b=(10.5, 9), shop_c=(17, 10), shop_d=(5, 9), shop_e=(10.5, 9), house_poor=(8, 5), library=(19, 11), barracks=(26, 8), mansion=(19, 11), market_tower=(14, 14), lookout=(6.6, 6.6), pagoda=(16, 16),
              hall_throne=(56, 40), palace_side=(24, 10), city_wall=(10, 6), city_wall_open=(10, 6), city_bastion=(12, 6), city_corner=(14, 14), city_gate=(30, 14), city_ramp=(24, 4), water_gate_2=(30, 7), arch_stone=(10, 2), bridge_arch=(14, 24), bridge_flat=(4, 16), quay=(8, 1), quay_steps=(8, 3),
              palace_wall=(8, 1.2), palace_corner=(1.4, 1.4), landing=(3, 7), shelter_1=(5.2, 4.2), shelter_2=(9.9, 7.5), farmhouse=(10.2, 6.2), opera_stage=(12, 10), opera_side=(16, 4.4), archive_hall=(22, 11), tenement=(9, 6.6), tenement_2=(9, 6.6), roof_plank=(1.2, 5.6), roof_deck=(3.6, 3.6), pier=(4, 12),
              ship_river=(4.8, 20), ship_grain=(4, 15), harbour_crane=(3, 3), covered_way=(8, 3), palace_hall=(26, 20.6), palace_rooms=(26, 20.6), palace_row=(24, 6.6), palace_door=(9, 3.4), sky_tower=(26, 26), drain_wall=(10, 6), drain_cover=(6, 3), drain_steps=(2.4, 5))
B.LINEAR |= {"city_wall", "city_wall_open", "city_bastion", "city_corner", "city_ramp", "city_gate", "water_gate_2", "palace_wall", "palace_corner", "quay", "quay_steps", "bridge_arch", "bridge_flat", "roof_plank", "covered_way", "pier", "arch_stone", "market_tower", "lookout", "palace_door", "drain_wall", "drain_cover", "drain_steps"}
B.FORMS.update(ginkgo=2, persimmon=2, bamboo=3, plum=2)
S, N, E, W = B.S, B.N, B.E, B.W; SIZE, base = B.SIZE, B.base
items, trees, props, marks, routes, areas, spots = B.items, B.trees, B.props, B.marks, B.routes, B.areas, B.spots
put, thing, mark, tree, spot, area, of, beside, wall, compound = B.put, B.thing, B.mark, B.tree, B.spot, B.area, B.of, B.beside, B.wall, B.compound
rng = B.rng = random.Random(1410)
CW, CE, CN, CS = -240, 240, -272, 228          # middles of the city's walls
AV, ST, ZS = 13.0, 8.0, 8                         # half the avenue, half the cross street, and its middle
CANAL, ARM = 100.0, 106.0                          # middles of the canal and of its arm
QUAY = 300.0
PX, PS, PN = 120, -142, -334                                 # of the palace's wall


# ------------------------------------------------------------- walls and water
def fortify():
    t = "wall"; mid = (CN + CS) // 2
    ends, sides = (-190, 60, 150, 200) if False else (-190, -140, -60, 60, 150, 200), (-222, -172, -122, -72, 48, 98, 158, 198)
    for sign, z in ((-1, CN), (1, CS)):
        for along in range(-230, 231, 10):
            if sign > 0 and (abs(along) < 15.1 or abs(along - CANAL) < 15.1) or sign < 0 and abs(along) < 155: continue
            put("city_wall_open" if along in ends else "city_wall", along, z, S if sign > 0 else N, t)
        for k in ends:
            if sign > 0 or abs(k) > 155: put("city_bastion", k, z + sign * 6, S if sign > 0 else N, t)
    for sign, x in ((-1, CW), (1, CE)):
        for z in range(mid - 240, mid + 241, 10):
            if abs(z - ZS) < 15.1: continue
            put("city_wall_open" if z in sides else "city_wall", x, z, E if sign > 0 else W, t)
        for z in sides: put("city_bastion", x + sign * 6, z, E if sign > 0 else W, t)
    for a, b, yaw in ((CE, CS, S), (CE, CN, E), (CW, CN, N), (CW, CS, W)): put("city_corner", a, b, yaw, t)
    put("city_gate", 0, CS, S, t, id="south_gate"); put("city_gate", CE, ZS, E, t, id="east_gate"); put("city_gate", CW, ZS, W, t, id="west_gate"); put("water_gate_2", CANAL, CS, S, t, id="water_gate")
    for x, z, yaw in ((40, CS - 5, N), (-190 + 60, CS - 5, N), (CE - 5, 44, W), (CW + 5, 52, E), (CE - 5, -60, W), (CW + 5, -70, E)): put("city_ramp", x, z, yaw, t)


def water():
    # The canal from the river to the palace, stone to both sides, with steps where people wash and load.
    def bank(x0, z0, x1, z1, face, steps=(), skip=()):
        L = math.hypot(x1 - x0, z1 - z0); n = round(L / 8)
        for i in range(n):
            f = (i + .5) / n; x, z = x0 + (x1 - x0) * f, z0 + (z1 - z0) * f; v = z if abs(x1 - x0) < 1 else x
            if any(a < v < b for a, b in skip): continue
            put("quay_steps" if any(abs(v - q) < 4 for q in steps) else "quay", x, z, face, "canal", L / n / 8)
    gate = (CS - 5, CS + 5)
    bank(94, -120, 94, 100, E, (-84, -20, 44, 76), ()); bank(94, 112, 94, 300, E, (136, 160, 196, 256), (gate,)); bank(106, -120, 106, 300, W, (-90, -36, 52, 130, 150, 180, 206, 262), (gate,))
    bank(-204, 100, 94, 100, S, (-180, -84, -24, 40, 72)); bank(-204, 112, 94, 112, N, (-168, -108, -44, 24, 66)); bank(-204, 100, -204, 112, E)
    for x, yaw in ((-144, E), (144, W)): bank(x, -356, x, -120, yaw)
    bank(-132, -344, -132, -235.4, W); bank(-132, -232.6, -132, -132, W); bank(132, -344, 132, -132, E)
    bank(-144, -120, 94, -120, N); bank(106, -120, 144, -120, N); bank(-132, -132, 132, -132, S); bank(-144, -356, 144, -356, S); bank(-132, -344, 132, -344, N)
    # The drain has banks of stone where one sees it: before the wall, and round the pool in the kitchens' yard.
    for z, yaw in ((-235.2, S), (-232.8, N)): put("quay", -127.5, z, yaw, "canal", 9 / 8)
    for x, z, yaw, L in ((-85, -237, S, 6), (-85, -231, N, 6), (-82, -234, W, 6), (-88, -236.1, E, 1.8), (-88, -231.9, E, 1.8)): put("quay", x, z, yaw, "canal", L / 8)
    for s in (-1, 1): put("water_gate_2", s * 138, CN, N, "wall"); put("city_wall", s * 154.2, CN, N, "wall", .24); put("city_wall_open", s * 122.4, CN, N, "wall", .24)
    # The harbour's quay: whole along the river, broken where the canal comes out.
    bank(-288, QUAY, 94, QUAY, S, (-222, -76, 8, 128)); bank(106, QUAY, 288, QUAY, S, (188, 252)); bank(-288, 380, 288, 380, N, (0, -120, 190))
    for k in range(7): put("pier", -240, 305.7 + 11.43 * k, S, "bridge", id="boat_bridge" if k == 0 else None)
    for z in (312, 326, 340, 354, 368): props.append(dict(name="sampan", at=[-240, -1.1, z], yaw=round(E, 3), float=True))
    put("bridge_arch", 0, -126, S, "palace", id="palace_bridge"); put("bridge_arch", 0, -350, S, "palace", id="palace_north_bridge"); put("bridge_flat", -138, -174, E, "palace", id="palace_west_bridge"); put("bridge_arch", 0, ARM, S, "canal", id="avenue_bridge"); put("bridge_arch", CANAL, ZS, E, "canal", id="east_bridge")
    for z in (-110, -46, 60, 114.5, 170): put("bridge_flat", CANAL, z, E, "canal")
    put("bridge_arch", CANAL, 288, E, "canal", id="harbour_bridge")
    for x in (-180, -130.5, -78, 56): put("bridge_flat", x, ARM, S, "canal")
    for x0, z0, x1, z1, *_ in land.CUTS: area("water", [x0, z0, x1, z1], "canal" if z0 < 290 else "river")
    area("water", [land.X0, 296, land.GROUND[0], 384], "river"); area("water", [land.GROUND[2], 296, land.X1, 384], "river")
    for z in range(-104, 220, 17):
        for s in (-1, 1):
            if abs(z - ZS) < 16 or (s < 0 and 90 < z < 122) or any(abs(z - q) < 5 for q in (-110, -46, 60, 114.5, 170)): continue
            if rng.random() < .62: tree("willow", CANAL + s * 9.4, z + rng.uniform(-2, 2), .95)
    for x in range(-196, 90, 19):
        for s in (-1, 1):
            if abs(x) < 16 or any(abs(x - q) < 5 for q in (-180, -130, -78, 56)): continue
            if rng.random() < .5: tree("willow", x + rng.uniform(-2, 2), ARM + s * 8.6, .85)
    for x, z, y in ((97, -98, .05), (103, -30, 3.1), (97, 34, .04), (103, 84, .1), (97, 140, 3.2), (103, 160, .0), (97, 186, .1), (103, 212, 3.1), (97, 262, 0), (-190, 103.4, E), (-150, 108.8, E), (-100, 103.4, E + .06), (-52, 108.6, -E), (-28, 103.4, E), (34, 108.8, E), (74, 103.4, -E)): props.append(dict(name="sampan", at=[x, -1.1, z], yaw=round(y, 3), float=True))


# ----------------------------------------------------------------- the palace
def red(x0, z0, x1, z1, doors=()):
    """A red wall six metres high, with doors in it: (place along it, name, which way it looks)."""
    along = abs(x1 - x0) > abs(z1 - z0); lo = min(x0, x1) if along else min(z0, z1)
    wall(min(x0, x1), min(z0, z1), max(x0, x1), max(z0, z1), "palace_wall", "palace", gaps=[(p - lo - 4.4, p - lo + 4.4) for p, *_ in doors])
    for p, id, yaw in doors: put("palace_door", *((p, z0) if along else (x0, p)), yaw, "palace", id=id)


def palace():
    """Five courts deep, each stricter than the last. In the middle what everybody may see on a feast day, to the
    west what feeds it, to the east what guards it and what it owns, behind all of it where one man lives."""
    t = "palace"; opens = (-60, 60)
    for along in range(-110, 111, 10):
        for z, yaw in ((PS, S), (PN, N)):
            if abs(along) >= 15.1: put("city_wall_open" if along in opens else "city_wall", along, z, yaw, t)
    for k in opens: put("city_bastion", k, PS + 6, S, t); put("city_bastion", k, PN - 6, N, t)
    for sign in (-1, 1):
        for i in range(18):
            z = -154 - 10 * i
            if sign < 0 and i in (1, 2, 3): continue
            tower = i in (6, 9, 15); put("drain_wall" if sign < 0 and i == 8 else "city_wall_open" if tower or i == 12 else "city_wall", sign * PX, z, E if sign > 0 else W, t); (put("city_bastion", sign * (PX + 6), z, E if sign > 0 else W, t) if tower else None)
        put("city_corner", sign * PX, PS, S if sign > 0 else W, t); put("city_corner", sign * PX, PN, E if sign > 0 else N, t)
    put("city_gate", 0, PS, S, t, id="palace_gate"); put("city_gate", 0, PN, N, t, id="palace_north_gate"); put("city_gate", -PX, -174, W, t, id="palace_west_gate")
    put("city_ramp", 40, PS - 5, S, t) if False else None
    for x, z, yaw in ((-PX + 5, -216, E), (PX - 5, -212, W)): put("city_ramp", x, z, yaw, t)
    # Before the gate.
    for s in (-1, 1):
        thing("stone_lion_l" if s < 0 else "stone_lion_r", s * 9, -110.5); thing("bronze_vat", s * 18, -106); thing("banner", s * 24, -112, S); thing("banner", s * 34, -112, S)
        for x in (44, 64): thing("stone_lantern", s * x, -108)
        mark("post", s * 5.6, -111, S, tag="palace"); mark("post", s * 30, -113, S, tag="palace")
    spot("palace_square", 0, -106, S, "avenue", (90, 3, 20)); put("arch_wood", 0, -92, S, "avenue", id="palace_arch")

    # The walls. Between them a lane on either side, where those walk who must not be seen from the courts.
    AX, LN, NW = 58., 63., -309.
    red(-AX, -149, -AX, NW, [(-177, "west_court_door", W), (-267, "servants_door", E)]); red(AX, -149, AX, NW, [(-177, "east_court_door", E)])
    red(-LN, -149, -LN, NW, [(-190, "stores_door", W), (-216, "kitchens_door", W), (-288, "ladies_door", W)]); red(LN, -149, LN, NW, [(-162, "barracks_door", E), (-216, "palace_archive_door", E), (-240, "treasury_door", E), (-292, "garden_door", E)])
    red(-AX, -250, AX, -250, [(0, "inner_gate", S)]); red(-AX, NW, AX, NW, [(0, "garden_gate", N)]); red(-117, -200, -LN, -200, [(-76.6, "cooks_door", N)]); red(-117, -262, -LN, -262, [(-73, "kitchens_back_door", N)]); red(-117, NW, -LN, NW, [(-73, "ladies_garden_door", N)])
    red(LN, -200, 117, -200); red(LN, -232, 117, -232); red(LN, -262, 117, -262)
    for x, z in [(sx * a, z) for sx in (-1, 1) for a in (AX, LN) for z in (-149, NW)] + [(-LN, -200), (-LN, -262), (LN, -200), (LN, -232), (LN, -262), (-AX, -250), (AX, -250)]: put("palace_corner", x, z, tag=t)
    for s in (-1, 1): red(s * AX, NW, s * LN, NW)

    # The great court: ten thousand can stand in it, and nobody can cross it unseen.
    put("hall_throne", 0, -222, S, t, id="throne")
    for s in (-1, 1):
        for z in (-160.3, -193.7): put("palace_row", s * 53.7, z, -s * E, t)
        thing("bronze_vat", s * 34, -204); thing("bronze_vat", s * 34, -238); thing("stone_lion_l" if s < 0 else "stone_lion_r", s * 9, -196.4)
        for k in range(4): thing("incense_burner" if k == 3 else "stone_lantern", s * 12, -158 - 11 * k)
        for k in range(3): thing("banner", s * 22, -160 - 13 * k, S)
    thing("war_drum", 36, -198, S); thing("war_drum", -36, -245, N)
    for s in (-1, 1):
        for x, z in ((14.4, -198), (49.6, -150), (49.6, -174.6), (49.6, -179.4), (31.4, -240), (31.4, -204.6), (48, -248), (24, -247.6)): thing("vat_lidded", s * x, z)
    spot("great_court", 0, -172, S, t, (90, 3, 40)); spot("throne_back", 0, -246, S, t, (40, 3, 6))

    # The inner court: the hall where ministers are heard, and behind it his own rooms.
    put("palace_hall", 0, -269, S, t, id="audience_hall"); put("palace_rooms", 0, -295, S, t, id="emperor_rooms")
    put("palace_row", -53.7, -292.6, E, t, id="eunuchs_rooms"); put("palace_row", 53.7, -267, W, t, id="secretaries_rooms"); put("palace_row", 53.7, -293, W, t, id="tea_rooms")
    for s in (-1, 1):
        tree("pine", s * 22, -258, .9); tree("juniper", s * 26, -282, .95); tree("plum", s * 34, -300, 1.); thing("bronze_vat", s * 17, -258); thing("stone_lantern", s * 8, -282); thing("stone_lantern", s * 30, -270); thing("garden_rock", s * 40, -283, s)
        mark("post", s * 3.2, -304.4 - 2, N, tag=t) if False else None
    lines(["jar_large", "vat_lidded", "barrel_wine"], 45.4, -281, 0, 1.4); lines(["vat_lidded", "firewood"], -45.6, -276.4, 0, 1.4); mark("chest", -33, -255, 1); thing("war_drum", 30, -254.6, S)
    spot("inner_court", 0, -282, S, t, (90, 3, 5))

    # West: what is brought in, what is cooked, and those who carry it.
    put("warehouse", -84, -154.6, N, t, id="palace_stores"); put("palace_row", -98, -195.6, S, t, id="porters_rooms"); put("stable_row", -72, -172, W if False else E, t) if False else None
    lines(["cart_hand", "sacks", "sacks", "cart_hand"], -100, -168, 3.6, 0); lines(["wooden_barrel", "wooden_barrel", "barrel_wine", "vat_lidded", "sacks"], -70, -166, 0, 1.6); lines(["hand_cart", "wicker_basket_01", "sacks"], -84, -184, 2.6, 0); put("haystack", -67.6, -152.6, 0, t); put("well", -88, -176, tag=t)
    thing("hay_cart", -106, -186.4, 0); mark("hide", -106, -186.4, 0, what="hay_cart"); mark("chest", -114.4, -196.6, 1); mark("chest", -97.6, -150.8, 1); spot("service_yard", -90, -172, S, t, (40, 3, 14))
    put("palace_row", -94.4, -204.6, N, t, id="palace_kitchens"); put("palace_row", -92, -257.4, S, t, id="bakehouse"); put("palace_row", -112.2, -248.6, E, t, id="cooks_rooms")
    for i in range(5): put("drain_cover", -114 + 6 * i, -234, S, t)
    put("drain_steps", -84.4, -233.6, S, t, id="drain_steps"); put("well", -78, -224, tag=t); put("reed_shade", -98, -221, N, t); lines(["steamers", "tea_table", "steamers", "vat_water"], -101.6, -220.6, 2.2, 0); put("reed_shade", -74, -246, W, t); lines(["firewood", "firewood", "log", "axe"], -74, -249, 0, 1.6)
    lines(["vat_lidded", "vat_lidded", "jar_large", "wooden_barrel", "wicker_basket_01"], -95, -210.4, 2.0, 0); lines(["wooden_barrel", "sacks", "tub"], -90, -251.4, 2.2, 0); lines(["clothes_line", "tub"], -104, -242, 3., 0); lines(["wooden_bucket_01", "tub", "wicker_basket_01"], -79.6, -238.6, 0, 1.5)
    thing("hay_cart", -68.4, -222.6 - 4, 1.57); mark("hide", -68.4, -226.6, 1.57, what="hay_cart"); mark("chest", -115, -231, 0); mark("smoke", -94, -204.6, y=7.); mark("smoke", -92, -257.4, y=7.); spot("kitchen_yard", -92, -228, S, t, (30, 3, 10)); spot("drain_pool", -80, -234, W, t, (3, 3, 5)); spot("palace_drain", -129, -231.4, W, "street", (4, 3, 3))
    # The ladies' court: painted walls, a persimmon, someone always awake.
    put("palace_row", -96, -304.4, S, t, id="ladies_rooms"); put("palace_row", -112.2, -283.6, E, t, id="ladies_house"); tree("persimmon", -88, -286, 1); tree("plum", -78, -296, 1); tree("plum", -100, -272, 1); put("bell_pavilion", -84, -274, S, t, id="ladies_pavilion"); lines(["jar_small", "bench", "vat_lidded"], -69, -278, 0, 1.6); thing("stone_lantern", -92, -294); thing("garden_rock", -96, -290, 1); mark("chest", -115, -266, 1); spot("ladies_court", -90, -288, S, t, (24, 3, 12))

    # East: those who guard, what is written down, what is locked away.
    put("barracks", 111.4, -168, W, t, id="palace_barracks"); put("barracks", 86, -195.2, S, t); put("lookout", 70, -186, E, "lookout", id="palace_lookout_1"); thing("war_drum", 92, -174, W)
    for k in range(4): thing("weapon_rack", 84 + 5 * k, -151.4, N); thing("target_butt", 78 + 5 * k, -187.6, S) if k < 3 else None
    for x, z in ((82, -160), (98, -160), (98, -182)): thing("brazier_watch", x, z)
    lines(["wooden_barrel", "sacks", "log"], 104.6, -188, 0, 1.7); mark("chest", 114.6, -197.4, 1); spot("guards_yard", 90, -170, S, t, (30, 3, 20))
    put("library", 95, -223.6, S, t, id="palace_archive"); put("house_wing", 72.4, -227, S, t); tree("pine", 78, -206, .9); tree("pine", 104, -205, .9); thing("stone_lantern", 90, -209); thing("stone_lantern", 100, -209); lines(["vat_lidded", "bench"], 112, -219, 0, 1.8); mark("chest", 114, -229, 1); spot("palace_archive_yard", 90, -209, S, t, (30, 3, 10))
    thing("hay_cart", 111, -211, 1.57); mark("hide", 111, -211, 1.57, what="hay_cart")
    put("archive_hall", 94, -252.4, S, t, id="treasury"); thing("stone_lion_l", 89, -238.6); thing("stone_lion_r", 99, -238.6); thing("brazier_watch", 80, -240); thing("brazier_watch", 108, -240); lines(["chest_plain", "chest_plain", "vat_lidded"], 70, -255, 0, 1.6); mark("chest", 114, -259, 1); spot("treasury_yard", 94, -238, S, t, (30, 3, 8))

    # The gardens, all along the north, and the tower.
    area("pond", [-46, -325, -12, -314], t); area("pond", [14, -325, 48, -314], t); area("pond", [70, -280, 78, -268], t)
    for x in (-40, -32, -24, 24, 32, 40): put("covered_way", x, -311.6, S, t)
    put("bell_pavilion", -58, -320, E, t, id="garden_west_pavilion"); put("bell_pavilion", 58, -320, W, t, id="garden_east_pavilion"); put("sky_tower", 96, -292, W, t, id="sky_tower"); put("lookout", -100, -318, S, "lookout", id="palace_lookout_2")
    for x, z, k, q in ((-50, -311.4, "willow", .9), (-8, -326, "plum", 1), (9, -312, "plum", 1), (52, -326.6, "willow", .9), (-70, -326, "ginkgo", 1.1), (-86, -314, "pine", 1), (-112, -326, "pine", 1), (70, -326, "ginkgo", 1.1), (84, -326, "bamboo", 1), (86, -325, "bamboo", 1), (88, -327, "bamboo", 1), (112, -326, "pine", 1), (110, -268, "pine", 1), (84, -268, "plum", 1), (68, -300, "willow", .9), (-110, -314, "bamboo", 1), (-112, -316, "bamboo", 1)): tree(k, x, z, q)
    for x, z in ((-30, -312.8 - 13.6), (-52, -318), (30, -326.4), (66, -272), (80, -274), (74, -314), (-78, -322)): thing("garden_rock", x, z, rng.uniform(0, 6))
    thing("hay_cart", 104, -318, .4); mark("hide", 104, -318, .4, what="hay_cart"); lines(["vat_lidded", "bench"], -66, -314, 1.7, 0); lines(["vat_lidded", "firewood", "log"], 74, -320, 1.8, 0); thing("vat_lidded", -14, -312.6); thing("vat_lidded", 12.6, -326.4); thing("vat_lidded", -52, -326); mark("chest", 113, -304, 1); mark("chest", -114, -312, 1)
    spot("palace_garden", 0, -318, S, t, (20, 3, 14)); spot("tower_garden", 74, -290, E, t, (12, 3, 20))

    # Those who work there. Among them somebody in the right clothes is one more.
    for id, box, most, what in (("palace_kitchen", [-108, -228, -70, -209], 8, "work"), ("palace_stores_yard", [-108, -184, -68, -162], 7, "work"), ("palace_court_walk", [-24, -192, 24, -156], 5, "walk"), ("palace_ladies_walk", [-104, -298, -70, -280], 4, "walk"), ("palace_garden_walk", [-60, -313, 60, -310], 3, "walk")): area("crowd", box, "", id=id, most=most, what=what)
    for x, z in ((-94, -208.4), (-92, -253.4), (-98, -191.6), (-96, -300.6), (-107.6, -248), (-84, -160)): mark("home", x, z, S)

    # How strict: 2 in the yards that feed it, 3 past them. Who wears the right clothes is let in by the tag.
    for box, rank in (([-117, -200, -LN, -145], 2), ([-117, -262, -LN, -200], 2), ([-LN, NW, -AX, -149], 2), ([-AX, -200, AX, -145], 2), ([AX, NW, LN, -149], 3), ([-117, -331, 117, -145], 3)): area("court", box, t, rank=rank)
    for x0, z0, x1, z1 in ((-116, -329, 116, -310), (64, -308, 116, -263), (-116, -308, -64, -263)): area("garden", [x0, z0, x1, z1], t, rank=3)

    def beat(id, points, men, when, loop=True, y=0, tag=t): routes.append(dict(id=id, points=[[x, y, z] for x, z in points], men=men, when=list(when), loop=loop, tag=tag))
    day, night = (5, 19), (19, 29)
    # By day the watch looks at whoever comes. By night it looks for whoever has.
    beat("palace_day_court", [(-30, -156), (30, -156), (30, -194), (-30, -194)], 3, day); beat("palace_night_court", [(-40, -152), (40, -196), (40, -152), (-40, -196)], 2, night); beat("palace_night_terrace", [(-42, -200), (-42, -247), (42, -247), (42, -200)], 2, night)
    beat("palace_lane_west", [(-60.6, -152), (-60.6, -304)], 1, day, False); beat("palace_lane_west_night", [(-60.6, -304), (-60.6, -210)], 2, night, False); beat("palace_lane_east", [(60.6, -152), (60.6, -304)], 2, night, False)
    beat("palace_inner_day", [(-20, -256), (20, -256), (20, -283), (-20, -283)], 2, day); beat("palace_inner_night", [(-36, -254), (36, -254), (36, -306.8), (-36, -306.8)], 3, night)
    beat("palace_kitchen_day", [(-92, -214), (-74, -214), (-74, -230), (-92, -230)], 1, day); beat("palace_stores_night", [(-108, -180), (-68, -180), (-68, -162), (-104, -162)], 1, night)
    beat("palace_barracks_round", [(76, -156), (102, -156), (102, -178), (76, -178)], 2, day); beat("palace_treasury", [(70, -238), (108, -238)], 2, (0, 24), False); beat("palace_ladies", [(-104, -280.4), (-72, -280.4), (-72, -300), (-90, -298)], 1, night)
    beat("palace_garden_day", [(-4, -314), (-4, -326), (4, -326), (4, -314)], 1, day, True); beat("palace_garden_night", [(-108, -324), (-60, -326.4), (60, -326.4), (76, -324)], 2, night, False)
    beat("palace_wall", [(-104, PS), (-20, PS)], 1, (0, 24), False, 10, "wall"); beat("palace_wall_east", [(104, PS), (20, PS)], 1, (0, 24), False, 10, "wall"); beat("palace_wall_west", [(-PX, -190), (-PX, -320)], 1, night, False, 10, "wall"); beat("palace_wall_north", [(-104, PN), (-20, PN)], 1, night, False, 10, "wall")
    # The east wall by the tower garden is walked by day alone. The guards say that nobody is mad enough.
    beat("palace_wall_garden", [(PX, -230), (PX, -320)], 2, day, False, 10, "wall")
    for x, z, yaw in ((-128, -178, W), (-128, -170, W), ): mark("post", x, z, yaw, tag=t)


# ------------------------------------------------------------ the great houses
def lines(names, x, z, dx, dz, spread=.3):
    for i, n in enumerate(names): thing(n, x + dx * i, z + dz * i, rng.uniform(-spread, spread))


def steward():
    """Grand Steward Cao at home: three courts one behind another, a side for the kitchens, a garden with water."""
    t = "exchange"; x0, z0, x1, z1 = -234, -240, -154, -124
    compound(x0, z0, x1, z1, ("s", -196), t, "yard_wall", "house_gate", more=[("e", -176, "house_gate", "steward_side_gate")], id="steward_gate")
    area("court", [x0, z0, x1, z1], t, rank=3); area("garden", [x0, z0, x1, -196], t, rank=3)
    put("hall_yamen", -196, -146, S, t, id="steward_hall"); put("mansion", -196, -178, S, t, id="steward_house")
    for s in (-1, 1): put("house_wing", -196 + s * 14, -133, -s * E, t); put("house_wing", -196 + s * 14.5, -162, -s * E, t); thing("stone_lion_l" if s < 0 else "stone_lion_r", -196 + s * 4.4, -120.8); tree("ginkgo", -196 + s * 6, -160, .9); thing("stone_lantern", -196 + s * 5, -130)
    put("house_main_2", -168, -186, W, t); put("house_wing", -164, -140, W, t, id="steward_kitchen"); put("warehouse", -166, -158, W, t, id="steward_treasury"); put("house_main", -226, -178, E, t); put("house_wing", -228, -146, E, t); put("house_wing", -228, -158, E, t)
    # A pond with a stage-like pavilion, covered walks about it, rocks from a southern lake.
    area("pond", [-206, -226, -182, -210], t); put("bell_pavilion", -194, -205, N, t, id="steward_pavilion")
    for x in (-222, -214, -206): put("covered_way", x, -201, S, t)
    for x in (-182, -174, -166): put("covered_way", x, -201, S, t)
    for z in (-212, -220, -228): put("covered_way", -222, z, E, t); put("covered_way", -164, z, E, t)
    put("library", -194, -234, S, t, id="steward_library")
    for x, z, k, s in ((-212, -230, "willow", .9), (-178, -228, "willow", .9), (-176, -212, "plum", 1), (-212, -210, "plum", 1), (-214, -236, "bamboo", 1), (-216, -234, "bamboo", 1), (-172, -236, "bamboo", 1), (-170, -234, "bamboo", 1), (-158, -208, "pine", .9), (-229, -206, "pine", .9), (-229, -192, "ginkgo", 1), (-158, -196, "scholar", .9)): tree(k, x, z, s)
    for x, z in ((-209, -218), (-179.6, -219), (-201, -228), (-186, -208), (-188, -228)): thing("garden_rock", x, z, rng.uniform(0, 6))
    lines(["firewood", "jar_large", "vat_water", "wooden_barrel", "sacks"], -158, -146, 0, 2.0); lines(["silk", "chest_plain", "jar_large"], -159.5, -166, 0, 2.2); thing("hand_cart", -160, -128.6, .4)
    for x, z, y in ((-231, -128, 0), (-157, -236, 3), (-181, -192, 0), (-230.6, -236, 0)): mark("chest", x, z, y)
    for x, z, yaw in ((-199.4, -121.6, S), (-192.6, -121.6, S), (-151.4, -173, E), (-188, -155.4, S), (-204, -155.4, S)): mark("post", x, z, yaw, tag="exchange")
    spot("steward_street", -178, -116, S, "street", (40, 3, 8)); spot("steward_court", -196, -135, S, t, (24, 3, 14)); spot("steward_garden", -194, -200, N, t, (60, 3, 12))
    thing("hay_cart", -150.4, -190, 1.57); mark("hide", -150.4, -190, 1.57, what="hay_cart")


def secretariat():
    """Where he works: every order in the country goes over these tables."""
    t = "yamen"; x0, z0, x1, z1 = -126, -104, -30, -50
    compound(x0, z0, x1, z1, ("n", -78), t, "yard_wall", "house_gate", more=[("e", -76, "house_gate", "secretariat_side_gate")], id="secretariat_gate"); area("court", [x0, z0, x1, z1], t)
    put("hall_yamen", -78, -72, N, t, id="secretariat"); put("barracks", -108, -56.5, N, t, id="clerks_room"); put("barracks", -50, -56.5, N, t, id="records_room"); put("house_main_2", -118, -78, E, t); put("house_wing", -118, -92, E, t); put("house_main_2", -42, -92, S, t, id="seal_office")
    for s in (-1, 1): tree("scholar", -78 + s * 14, -90, .95); thing("stone_lion_l" if s > 0 else "stone_lion_r", -78 + s * 4.4, -106.8); thing("stone_lantern", -78 + s * 6, -84); thing("banner", -78 + s * 9, -82, N)
    thing("war_drum", -68, -84, N); thing("notice_board", -64, -107, N); thing("bronze_vat", -92, -84); mark("chest", -123, -101); mark("chest", -33, -64)
    for x, z, yaw in ((-81.4, -106.6, N), (-74.6, -106.6, N), (-27.4, -73, E)): mark("post", x, z, yaw, tag="yamen")
    spot("secretariat_yard", -78, -90, N, t, (60, 3, 18))


def archive():
    """The censors: a hall where complaints are heard, and the house of files, which nothing can burn."""
    t = "archive"; x0, z0, x1, z1 = -228, -106, -138, -46
    compound(x0, z0, x1, z1, ("s", -176), t, "yard_wall", "house_gate", more=[("n", -150, "house_gate", "archive_back_gate")], id="archive_gate"); area("court", [x0, z0, x1, z1], t)
    put("archive_hall", -176, -92, S, t, id="archive"); put("hall_yamen", -176, -66, S, t, id="censorate"); put("house_main", -214, -92, E, t, id="censor_house"); put("house_wing", -216, -72, E, t); put("house_wing", -216, -58, E, t); put("house_wing", -146, -62, W, t, id="copyists_room"); put("house_main_2", -147, -82, W, t, id="reading_room")
    put("bell_pavilion", -202, -56, S, t, id="archive_pavilion")
    for x, z, k, s in ((-198, -100, "pine", .9), (-154, -100, "pine", .9), (-196, -76, "juniper", .95), (-156, -74, "juniper", .95), (-194, -52, "plum", 1), (-160, -54, "plum", 1), (-225, -103, "bamboo", 1), (-222, -102, "bamboo", 1), (-224, -99, "bamboo", 1)): tree(k, x, z, s)
    for s in (-1, 1): put("stele", -176 + s * 8, -50, S, t); thing("stone_lantern", -176 + s * 4, -79); mark("post", -176 + s * 3.4, -43.2, S, tag="archive")
    mark("chest", -141, -49); mark("chest", -225, -50); spot("archive_yard", -176, -80, S, t, (40, 3, 10))


def guild():
    """The merchants who lend him money, and the vault where it lies."""
    t = "exchange"; x0, z0, x1, z1 = 28, -104, 88, -50
    compound(x0, z0, x1, z1, ("n", 58), t, "yard_wall", "house_gate", id="guild_gate"); area("court", [x0, z0, x1, z1], t)
    put("mansion", 58, -74, N, t, id="guild_hall"); put("house_main", 38, -88, E, t, id="guild_office"); put("house_main_2", 78, -88, W, t); put("warehouse", 58, -56.5, N, t, id="guild_vault"); put("house_wing", 34, -66, E, t); put("house_wing", 82, -66, W, t)
    for s in (-1, 1): thing("stone_lion_l" if s > 0 else "stone_lion_r", 58 + s * 4.4, -106.8); tree("persimmon", 58 + s * 9, -92, .9); mark("post", 58 + s * 3.4, -106.6, N, tag="exchange")
    lines(["silk", "silk", "chest_plain", "jar_large"], 46, -65, 2.2, 0); lines(["chest_plain", "sacks", "barrel_wine"], 66, -65, 2.2, 0); mark("chest", 31, -53); mark("chest", 85, -101); spot("guild_yard", 58, -88, N, t, (24, 3, 16))


def temple():
    t = "temple"; x0, z0, x1, z1 = 114, -106, 196, -44
    compound(x0, z0, x1, z1, ("s", 155), t, "yard_wall", "house_gate"); area("court", [x0, z0, x1, z1], t)
    put("pagoda", 155, -72, S, t, id="pagoda"); put("hall_temple", 155, -96, S, t, id="temple_hall"); put("bell_pavilion", 130, -58, S, t, id="bell"); put("bell_pavilion", 180, -58, S, t, id="drum")
    put("house_main_2", 122, -92, E, t, id="monks_house"); put("house_main_2", 188, -92, W, t, id="guest_house"); put("house_wing", 120, -76, E, t); put("house_wing", 190, -76, W, t)
    thing("bronze_bell", 130, -58, 0, .5); thing("war_drum", 180, -58, 0, .5); thing("incense_burner", 155, -54)
    for s in (-1, 1): tree("juniper", 155 + s * 14, -52, 1); tree("ginkgo", 155 + s * 18, -84, 1.1); put("stele", 155 + s * 8, -48.5, S, t); thing("stone_lion_l" if s < 0 else "stone_lion_r", 155 + s * 4.4, -41)
    mark("chest", 117, -103); mark("chest", 193, -103); area("crowd", [142, -58, 168, -47], "", id="temple", most=6, what="pray")


def barracks():
    t = "barracks"; x0, z0, x1, z1 = 152, -262, 230, -124
    compound(x0, z0, x1, z1, ("s", 190), t, "yard_wall", "house_gate", id="barracks_gate"); area("drill", [x0, z0, x1, z1], t)
    for z in (-150, -180, -210): put("barracks", 224, z, W, t)
    put("barracks", 158, -160, E, t); put("hall_yamen", 190, -250, S, t, id="command_hall"); put("warehouse", 160, -200, E, t, id="armoury"); put("stable_row", 162, -236, E, t, id="guard_stables"); put("cells", 214, -244, W, t, id="prison"); put("house_main_2", 168, -138, E, t, id="captains_house")
    for k in range(5): thing("target_butt", 180 + 5 * k, -238, S); thing("weapon_rack", 180 + 5 * k, -136, N)
    for k in range(6): thing("banner", 174, -224 + 14 * k, E); thing("banner", 210, -224 + 14 * k, W)
    for x, z in ((178, -190), (206, -190), (178, -150), (206, -150), (190, -232)): thing("brazier_watch", x, z)
    thing("war_drum", 200, -130, S); lines(["log", "log", "sacks", "wooden_barrel", "wooden_barrel"], 168, -218, 0, 3); lines(["chest_plain", "weapon_rack", "chest_plain"], 167, -204, 0, 3.2); mark("chest", 155, -258); mark("chest", 227, -127); thing("hay_cart", 172, -246, 1.2); mark("hide", 172, -246, 1.2, what="hay_cart"); put("well", 204, -168, tag=t)
    for s in (-1, 1): mark("post", 190 + s * 3.4, -121.4, S, tag="barracks")
    spot("drill_yard", 192, -190, S, t, (30, 3, 70)); spot("prison_yard", 204, -244, W, t, (8, 3, 16))


def opera():
    """The Moon Garden: a stage, galleries on two floors, tea on tables in the yard."""
    t = "opera"; x0, z0, x1, z1 = 30, 32, 86, 92
    compound(x0, z0, x1, z1, ("s", 58), t, "yard_wall", "house_gate", more=[("e", 42, "house_gate", "opera_side_gate")], id="opera_gate"); area("court", [x0, z0, x1, z1], t, rank=0)
    put("opera_stage", 58, 52, S, t, id="opera_stage"); put("opera_side", 36, 66, E, t, id="opera_west"); put("opera_side", 80, 66, W, t, id="opera_east"); put("house_main", 39, 38.6, S, t, id="opera_master"); put("house_wing", 78, 39, S, t, id="players_house"); put("house_wing", 47, 85.6, N, t); put("house_wing", 70, 85.6, N, t)
    for z in (62, 66.4, 70.8):
        for x in (50.5, 55.5, 60.5, 65.5): thing("tea_table", x, z); thing("stool_rough", x - 1, z + .4, 1); thing("stool_rough", x + 1, z + .3, 2)
    for x in (50, 66): props.append(dict(name="lantern_string", at=[x, 5.4, 58], to=[x + rng.uniform(-1, 1), 5.4, 80], yaw=0))
    for s in (-1, 1): thing("lantern_post", 58 + s * 4, 94.2, S); thing("stone_lantern", 58 + s * 9, 77); tree("plum", 58 + s * 11.4, 78.6, .9)
    lines(["chest_plain", "war_drum", "weapon_rack", "bench"], 47, 36, 2.6, 0); lines(["chest_plain", "bench", "wooden_barrel"], 63, 36, 2.6, 0); thing("notice_board", 66, 94, S); mark("chest", 32.6, 90); mark("chest", 83.6, 90.4)
    spot("opera", 58, 68, N, t, (24, 4, 18)); spot("opera_back", 58, 41.6, S, t, (18, 3, 6)); area("crowd", [47, 60, 69, 74], "", id="opera", most=10, what="market")


# ------------------------------------------------------------------- streets
SHOPS = ["shop_e", "shop_e_2", "shop_e", "shop_e_2", "shop_d", "shop_a", "shop_a_2", "shop_a_3"]


def front(a, b, line, side, face, tag, skip=(), pick=None, named=None):
    """Shop fronts from a to b on a line. side: which way they stand back from it."""
    at, since = a, 0; named = dict(named or {})
    while at < b - 4.8:
        want = next((k for k in named if at <= k < at + 12), None)
        kind, id = named[want] if want is not None else (rng.choice(pick or SHOPS), None); w, d = SIZE[base(kind)]
        if at + w > b:
            if at + 5 <= b and kind != "shop_c": kind, w, d = "shop_d", 5, 9
            else: break
        mid = at + w / 2
        if any(p - w / 2 - .8 < mid < q + w / 2 + .8 for p, q in skip): at += .5; continue
        named.pop(want, None); k = line + side * d / 2; x, z = (mid, k) if face in (S, N) else (k, mid)
        it = put(kind, x, z, face, tag, id=id); since += 1; at += w + (2.6 if since % 4 == 0 else .12)
        for _ in range(rng.randint(0, 3)): beside(it, rng.choice((-1, 1)) * rng.uniform(2, w / 2 - .5), d / 2 + rng.uniform(.6, .95), rng.choice(["jar_large", "sacks", "jar_small", "wooden_barrel", "wicker_basket_01", "barrel_wine", "wine_jars", "steamers", "silk", "bench", "basket_flat", "tub"]), rng.uniform(-.4, .4))


def streets():
    put("market_tower", 0, ZS, S, "avenue", id="drum_tower")
    t = "avenue"
    for a, b in ((18, 95), (120, 217)):
        front(a, b, -AV, -1, E, t, [(57, 62), (166, 171)], named={70: ("shop_c", "teahouse")} if a < 100 else {190: ("shop_c", "inn")}); front(a, b, AV, 1, W, t, [(57, 62), (166, 171)], named={140: ("shop_c", "wine_house")} if a > 100 else {})
    front(-88, -4, -AV, -1, E, t, [(-49, -43.5), (-78, -74)]); front(-88, -4, AV, 1, W, t, [(-49, -43.5)])
    t = "market"
    for a, b in ((-224, -25), (25, 87), (113, 224)):
        front(a, b, ZS - ST, -1, S, t, [(-133.5, -127), (54, 58), (168, 173)]); front(a, b, ZS + ST, 1, N, t, [(-133.5, -127), (54, 58), (168, 173)])
    for x in (-210, -150, -60, 40, 150, 210):
        for s in (-1, 1): put(rng.choice(["stall_a", "stall_b", "stall_c"]), x + rng.uniform(-6, 6), ZS + s * 5.2, N if s > 0 else S, "market")
    put("arch_wood", -26, ZS, E, "market", id="west_arch"); put("arch_wood", 26, ZS, E, "market", id="east_arch"); put("arch_wood", 0, 210, S, "avenue", id="south_arch"); put("arch_wood", 0, -30, S, "avenue")
    for z in range(-84, 222, 15):
        if abs(z - ZS) < 14 or 90 < z < 122: continue
        for s in (-1, 1): thing("lantern_post", s * (AV - 2), z, -s * E)
    for z in range(-80, 222, 13):
        if abs(z - ZS) < 16 or 88 < z < 124 or abs(z + 30) < 4 or abs(z - 210) < 4: continue
        for s in (-1, 1):
            if rng.random() < .75: tree("scholar", s * 9.2, z + rng.uniform(-1.5, 1.5), .85)
    for x in range(-222, 226, 16):
        if abs(x) < 26 or abs(x - CANAL) < 16: continue
        for s in (-1, 1): thing("lantern_post", x, ZS + s * (ST - 1.4), N if s > 0 else S)
    for x in list(range(-212, -30, 22)) + [38, 62, 126, 148, 184, 206]: props.append(dict(name="lantern_string", at=[x, 5.6, ZS - ST + .4], to=[x + rng.uniform(-1.5, 1.5), 5.6, ZS + ST - .4], yaw=0))


def trade():
    """What makes the avenue and the quay narrower than they are: stalls, awnings, loads, people's things."""
    t = "market"
    for a, b in ((25, 86), (124, 204), (-84, -36)):
        for z in np.arange(a, b, 7.4):
            for s in (-1, 1):
                q = rng.random(); x, zz = s * rng.uniform(6.2, 6.8), z + rng.uniform(-1, 1)
                if q < (.62 if a > 0 else .3): put(rng.choice(["stall_a", "stall_b", "stall_c"]), x, zz, -s * E + rng.uniform(-.06, .06), t)
                elif q < .74: lines(rng.sample(["sacks", "wicker_basket_01", "jar_large", "cart_hand", "basket_flat", "bench", "wooden_barrel"], 2), x, zz - .8, 0, 1.6)
    for x in np.arange(-232, 226, 15.5):
        if abs(x) < 15 or abs(x - CANAL) < 15 or abs(abs(x) - 120) < 5 or 50 < x < 64 or 162 < x < 174: continue
        q = rng.random(); z = rng.uniform(284.6, 286)
        if q < .30: put("reed_shade", x, z, S, "harbour"); lines(rng.sample(["sacks", "wooden_barrel", "chest_plain", "jar_large", "bench", "tea_table"], 3), x - 1.6, z + .3, 1.5, 0)
        elif q < .52: put(rng.choice(["stall_a", "stall_b", "stall_c"]), x, z, rng.choice((S, N)), "harbour")
        elif q < .90:
            # A load waiting for its ship: three rows of it.
            n = rng.choice(["sacks", "sacks", "wooden_barrel", "chest_plain", "jar_large"])
            for k in range(3): lines([n] * rng.randint(2, 4), x - 2, z - 1.2 + 1.25 * k, 1.35, 0, .1)
    for x in range(-222, 230, 27):
        if abs(x) > 18 and abs(x - CANAL) > 16 and abs(x - 58) > 6 and abs(x - 168) > 6 and abs(x + 120) > 6: tree("willow", x + rng.uniform(-2, 2), 294.2, .9)
    for x in range(-214, 230, 30): props.append(dict(name="lantern_string", at=[x, 4.4, 275], to=[x + rng.uniform(-2, 2), 4.4, 288], yaw=0)) if abs(x) > 16 and abs(x - CANAL) > 14 and not 26 < x < 86 else None


def back_lanes():
    """What people put out behind their houses: wood, jars, washing, a tree, a bench in the sun."""
    dice = random.Random(31)
    for x0, z0, x1, z1 in ((-23.4, 24, -23.4, 92), (-32, 124, -32, 216), (23.4, 24, 23.4, 92), (23.6, 122, 23.6, 216), (-23.4, -92, -23.4, -12), (23.4, -92, 23.4, -12), (-126.4, 26, -62, 26), (-230, 26, -140, 26), (118, 26, 230, 26), (-134.6, -100, -134.6, -14), (-228, -42.6, -34, -42.6), (118, -42.6, 200, -42.6), (112, 100, 230, 100), (112, 113, 140, 113),
                           (-230, 240, -20, 240), (-230, 250, -20, 250), (112, 236, 150, 236), (236, -250, 236, -20), (236, 24, 236, 210), (-236.6, 124, -236.6, 214), (147.6, -250, 147.6, -130), (-147.4, -250, -147.4, -130)):
        L = math.hypot(x1 - x0, z1 - z0); at = dice.uniform(1, 5)
        while at < L:
            x, z = x0 + (x1 - x0) * at / L + dice.uniform(-.3, .3), z0 + (z1 - z0) * at / L + dice.uniform(-.3, .3); q = dice.random()
            if q < .14: tree(dice.choice(("elm", "scholar", "persimmon", "willow")), x, z, dice.uniform(.7, .95))
            elif q < .20 and not any(abs(i["at"][0] - x) + abs(i["at"][2] - z) < 24 and B.overlap(B.corners(i, .2), [(x - 1.9, z - 1.9), (x + 1.9, z - 1.9), (x + 1.9, z + 1.9), (x - 1.9, z + 1.9)]) for i in items): put("haystack" if dice.random() < .5 else "corn_rack", x, z, E if abs(x1 - x0) < 1 else S, "street")
            else:
                for k in range(dice.randint(1, 3)): thing(dice.choice(("firewood", "firewood", "jar_large", "jar_small", "wooden_barrel", "barrel_old", "wicker_basket_01", "bench", "stool_rough", "log", "broom", "cart_hand", "clothes_line", "vat_water", "barrel_broken", "trough", "ladder", "wooden_bucket_01")), x + dice.uniform(-.2, .2) + (k * 1.15 if abs(x1 - x0) > 1 else 0), z + dice.uniform(-.2, .2) + (k * 1.15 if abs(x1 - x0) < 1 else 0), dice.uniform(0, 6.28))
            at += dice.uniform(5, 11)


def west_market():
    """Cloth, pots, grain and rumours: a square of stalls behind the shops of the avenue."""
    x0, z0, x1, z1 = -126, 31, -60, 92; t = "market"
    front(x0 + 2, x1 - 2, z0 + 1, 1 if False else -1, S, t, [], pick=["shop_a", "shop_a_2", "shop_a_3"]) if False else None
    front(x0, x1, 92.4, 1 if False else -1, N, t, [(-96, -90)]) if False else None
    for i, z in enumerate((40, 48.5, 57, 65.5, 74, 82.5)):
        for x in (-119, -112.5, -106, -99.5, -87, -80.5, -74, -67.5):
            if rng.random() < .8: put(rng.choice(["stall_a", "stall_b", "stall_c"]), x + rng.uniform(-.4, .4), z, S if i % 2 else N, t)
            elif rng.random() < .7: thing(rng.choice(["cart_hand", "sacks", "wicker_basket_01", "jar_large"]), x, z, rng.uniform(0, 6))
    for z in (36, 91): put("arch_wood", -93, z, S, t)
    put("reed_shade", -93, 61, S, t); thing("tea_table", -94, 61); thing("bench", -92, 61.4); mark("trader", -93.4, 70, S); thing("hand_cart", -90.6, 71.4, 2.2); spot("west_market", -93, 62, S, t, (60, 3, 54))
    area("crowd", [-122, 36, -95, 88], "", id="west_market", most=24, what="market"); area("crowd", [-91, 36, -64, 88], "", id="west_market_2", most=24, what="market"); put("well", -128.4, 95.4, tag="street")
    for x in (-118, -104, -82, -68): props.append(dict(name="lantern_string", at=[x, 5.0, 38], to=[x + 1, 5.0, 60], yaw=0))


def canal_market():
    """Fish, greens and firewood, sold off boats."""
    t = "market"
    front(118, 166, 82, -1, E, t, [], named={136: ("shop_a_2", "fishmonger")}); front(172, 218, 82, -1, E, t)
    for z in (122, 129, 143, 150, 157, 178, 185, 199, 211): put(rng.choice(["stall_a", "stall_b", "stall_c"]), 87.4, z, rng.choice((E, W)), t)
    for z in (126, 139.5, 147, 165, 182, 204): lines(rng.sample(["wicker_basket_01", "tub", "sacks", "basket_flat", "wooden_barrel", "jar_large"], 2), 91, z, 0, 1.1)
    area("crowd", [84, 120, 92, 216], "", id="canal_market", most=22, what="market"); spot("canal_market", 88, 145, E, t, (10, 3, 60))


def courtyard(x, z, tag, poor=False):
    """A house round a yard, 17 by 21 m, its gate at the south-east. As in city/plan.py."""
    x0, x1, z0, z1 = x - 8.5, x + 8.5, z - 10.5, z + 10.5
    put("house_poor" if poor else rng.choice(["house_main", "house_main_2"]), x, z0 + 4, S, tag); put("house_poor" if poor else "house_wing", x0 + 2.8, z + (3.4 if poor else 1.9), E, tag)
    if not poor and rng.random() < .6: put("house_wing", x1 - 2.8, z + 1.9, W, tag)
    g = x1 - 2.6; wall(x0, z1, x1, z1, "yard_wall", tag, gaps=[(g - x0 - 2, g - x0 + 2)]); put("house_gate", g, z1 - .4, S, tag)
    for a in (x0, x1): wall(a, z0, a, z1, "yard_wall", tag)
    wall(x0, z0, x1, z0, "yard_wall", tag)
    if rng.random() < .6: tree(rng.choice(["persimmon", "scholar", "plum", "elm"]), x + rng.uniform(-1.5, 1.5), z + 2.5, .8)
    for _ in range(rng.randint(1, 3)): thing(rng.choice(["jar_large", "firewood", "wicker_basket_01", "wooden_bucket_01", "clothes_line", "jar_small", "wooden_barrel"]), x + rng.uniform(-3.4, 1.2), z + rng.uniform(6.4, 8.6), rng.uniform(0, 6.28))
    area("yard", [x0, z0, x1, z1], tag)
    if rng.random() < .25: mark("chest", x + rng.uniform(-2, 2), z - .9, rng.uniform(0, 6.28))


def houses():
    r = "residential"
    # Good addresses, north of the cross street and behind it to the south.
    for x in (-224, -205, -186, -167, -148, -114, -95, -76, -57, -38): courtyard(x, -27, r)
    for x in (39, 58, 77, 122, 141, 160, 183, 202, 221): courtyard(x, -27, r)
    for z in (38.6, 64.4):
        for x in (-224, -205, -186, -167, -146): courtyard(x, z, "south" if x < -200 else r, x < -200)
        courtyard(-41, z, r)
        for x in (122, 141, 160, 183, 202, 222): courtyard(x, z, r)
    for a, b in ((-231, -136), (-51, -30), (113, 229)): front(a, b, 93, -1, S, "market", pick=["shop_a", "shop_a_2", "shop_a_3", "shop_d"])
    for z in (178, 204): courtyard(34, z, r); courtyard(53, z, r)
    courtyard(34, 130, r); courtyard(53, 130, r); put("house_main", 40, 152, S, "market", id="healer"); put("bell_pavilion", 56, 153, S, "street", id="well_pavilion"); put("well", 64, 160, tag="street"); tree("ginkgo", 36, 162, 1); thing("bench", 60, 160)
    # A garden for whoever is tired of streets.
    t = "gardens"; area("garden", [206, -106, 234, -42], t, rank=0); area("pond", [214, -88, 226, -74], t); put("bell_pavilion", 220, -66, N, t, id="garden_pavilion")
    for x, z, k in ((210, -98, "ginkgo"), (230, -98, "plum"), (210, -60, "plum"), (230, -58, "ginkgo"), (222, -100, "willow"), (211, -78, "willow"), (229, -80, "pine")): tree(k, x, z)
    for x, z in ((212, -90), (228, -72), (216, -70)): thing("garden_rock", x, z, rng.uniform(0, 6))
    for x, z in ((209, -69), (231, -88)): thing("bench", x, z, E)


def granary():
    """The state's grain: eight stores round a yard, with a landing on the canal."""
    t = "granary"; x0, z0, x1, z1 = 146, 118, 232, 214
    compound(x0, z0, x1, z1, ("w", 150), t, "yard_wall", "house_gate", more=[("n", 189, "house_gate", "granary_north_gate")], id="granary_gate"); area("court", [x0, z0, x1, z1], t, rank=2)
    for k, z in enumerate((130, 155, 180, 204)): put("warehouse", 160, z, E, t, id=f"granary_{k + 1}") if z != 155 else None; put("warehouse", 222, z, W, t, id=f"granary_{k + 5}")
    for z in (138, 186): put("warehouse", 191, z, S, t)
    put("house_main_2", 191, 206, N, t, id="granary_office"); put("house_wing", 191, 160, S, t)
    for _ in range(16): thing(rng.choice(["sacks", "sacks", "sack", "cart_hand", "hand_cart", "wooden_barrel"]), rng.uniform(170, 212), rng.choice((149, 170, 174, 196)) + rng.uniform(-1.5, 1.5), rng.uniform(0, 6))
    mark("chest", 229, 121); mark("chest", 149, 211); thing("hay_cart", 178, 172, .4); mark("hide", 178, 172, .4, what="hay_cart")
    for s in (-1, 1): mark("post", 143.4, 150 + s * 3.4, W, tag="granary")
    spot("granary_yard", 190, 172, W, t, (40, 3, 20))
    # Between the grain and the water: rope, tar, and a lane of low houses.
    for z in (124, 134, 144, 160, 176, 186, 196, 206): put("house_poor", 120, z, E if False else W, "south") if z != 160 else None
    put("warehouse", 134, 130, W, "south", id="rope_store") if False else None
    for z, k in ((128, "firewood"), (139, "log"), (155, "jar_large"), (181, "sacks"), (191, "clothes_line"), (201, "wooden_barrel")): thing(k, 126.4, z, rng.uniform(0, 6))
    put("smithy", 134, 204, W, "market", id="smithy"); area("crowd", [126, 120, 144, 212], "", id="rope_lane", most=6, what="work")


def stables():
    t = "stables"; z = 246
    put("stable_row", 168, z, S, t, id="stables"); put("stable_row", 189, z, S, t, id="stables_back"); put("house_main_2", 209, z, S, t, id="stable_master"); put("haystack", 156, 247, 0, t); put("haystack", 199, 251, 0, t)
    for x in (164, 176, 186): thing("trough", x, 253, 0)
    thing("cart_hand", 158, 255, 1); thing("yoke", 194, 252); spot("horse_yard", 178, 255, S, t, (46, 3, 10)); thing("hay_cart", 200, 256, .3); mark("hide", 200, 256, .3, what="hay_cart"); put("well", 217, 254, tag=t); area("crowd", [160, 252, 206, 259], "", id="stables", most=4, what="work")


# ------------------------------------------------------------- the poor lanes
LANES = [122.6 + 18.7 * i for i in range(6)]           # middles of the lanes that run east; roofs lie between them
CROSS = [(-232., 5), (-181.6, 5), (-131.0, 5), (-80.6, 5)]   # each block's west end and how many houses it has
roofs, planks = {}, []


def poor():
    """The Reeds: tall poor houses in rows back to back. Planks lie from roof to roof, since the lanes flood."""
    t = "south"; dice = random.Random(77)
    # What stands in place of a row: (block, pair of rows).
    other = {(0, 1): "square", (2, 2): "yards", (1, 3): "shelter", (3, 0): "temple"}
    for b, (west, n) in enumerate(CROSS):
        for p in range(5):
            what = other.get((b, p)); za, zb = LANES[p] + 5.6, LANES[p] + 13.1; mid = west + n * 9.15 / 2
            if what == "square": put("well", mid - 4, za + 3, tag="street", id="reeds_well"); put("field_shrine", mid + 16, zb - 1, S, "street", id="reeds_shrine"); tree("elm", mid + 5, za + 4, 1.1); tree("elm", mid - 14, zb, 1.0); lines(["bench", "tea_table", "stool_rough", "bench"], mid - 12, za + 1, 2.0, 0); put("haystack", mid - 20, za, 0, t); lines(["cart_hand", "clothes_line", "tub"], mid + 8, zb + 1, 3.4, 0); spot("reeds_square", mid, za + 4, S, t, (40, 3, 14)); area("crowd", [mid - 20, za - 3, mid + 20, zb + 3], "", id="reeds_square", most=9, what="walk"); continue
            if what == "yards":
                for dx, z, yaw in ((-18, za + 1, S), (-8, zb, N), (4, za + 1, S), (15, zb, N)): put("house_poor", mid + dx, z, yaw, t)
                tree("persimmon", mid + 14, za + 1, .9); tree("elm", mid - 18, zb, .9); lines(["clothes_line", "jar_large", "firewood"], mid - 8, za + 1, 2.4, 0); wall(mid - 2, za - 3, mid - 2, zb + 3, "mud_wall", t); mark("chest", mid - 3.4, za - 2.4, 1); continue
            if what == "shelter": put("shelter_2", mid - 13, za + 3.6, S, "shelter", id="hideout"); mark("hideout", mid - 13, za + 3.6, 0, id=0, name="ferryman's store", place="hideout"); thing("green_flag", mid - 7.4, za + 6); lines(["sacks", "wooden_barrel", "log"], mid - 20, zb + 1, 1.8, 0); wall(mid - 22, zb + 3.4, mid - 1, zb + 3.4, "mud_wall", t); put("house_poor", mid + 6, za + 1, N, t); put("house_poor", mid + 16, za + 1, N, t); put("house_poor", mid + 6, zb, S, t); put("house_poor", mid + 16, zb, S, t); continue
            if what == "temple": put("hall_temple", mid, (za + zb) / 2 + 1, S, "street", id="reeds_temple"); put("bell_pavilion", mid - 18, (za + zb) / 2, S, "street", id="reeds_pavilion"); tree("ginkgo", mid + 16, za, 1); thing("incense_burner", mid + 7.5, zb + 8 - 3); continue
            for side, z, yaw in ((0, za, N), (1, zb, S)):
                for i in range(n):
                    x = west + 4.55 + 9.15 * i; ladder = dice.random() < .16; put("tenement_2" if ladder else "tenement", x, z, yaw, t); roofs[(b, p, side, i)] = (x, z)
                    if not ladder and dice.random() < .5: beside(items[-1], dice.uniform(-2, 3), 4.0 if False else 3.75, dice.choice(["firewood", "jar_large", "sacks", "wooden_barrel", "wicker_basket_01", "tub", "clothes_line" if False else "barrel_old"]), dice.uniform(-.3, .3))
    y = 5.58
    def plank(a, b):
        (x0, z0), (x1, z1) = roofs[a], roofs[b]; along = abs(x1 - x0) > abs(z1 - z0); planks.append((a, b)); put("roof_plank", (x0 + x1) / 2, (z0 + z1) / 2 + (0 if not along else (1.2 if a[2] else -1.2)), E if along else S, "roof", y=6.2 if along else y)
    for p in range(4):                                                   # over the lanes
        for b in range(4):
            for i in ((1, 3) if (b + p) % 2 else (0, 2, 4)):
                if (b, p, 1, i) in roofs and (b, p + 1, 0, i) in roofs: plank((b, p, 1, i), (b, p + 1, 0, i))
    for b in range(3):                                                  # over the cross lanes
        for p in range(5):
            for side in (0, 1):
                if (b, p, side, 4) in roofs and (b + 1, p, side, 0) in roofs and (p + side + b) % 2 == 0: plank((b, p, side, 4), (b + 1, p, side, 0))
    for x, z, yaw in ((-184, LANES[0] + 13.1 + 1.4, S), (-83, LANES[2] + 13.1 + 1.4 if False else LANES[2] + 5.6 - 1.4, N), (-133.4, LANES[4] + 5.6 - 1.4, N)): put("roof_deck", x, z, yaw, "roof", id=f"roof_deck_{count('roof_deck') + 1}")
    for i, z in enumerate(LANES): area("crowd", [-228, z - 1.4, -34, z + 1.4], "", id=f"reeds_{i}", most=5 if i % 2 else 7, what="walk")
    for x, z in ((-184, 150), (-133.4, 186), (-83, 205), (-26.4, 166), (-229, 217.4)): mark("chest", x, z, rng.uniform(0, 6))
    for x, z, y_ in ((-134.4, 170, 0), (-84.2, 137, 3.1), (-183.4, 200, 0), (-33, 196, 0)): thing("hay_cart", x, z, y_); mark("hide", x, z, y_, what="hay_cart")
    spot("reeds", -131, LANES[2], S, t, (190, 3, 90))


def count(kind): return sum(i["type"] == kind for i in items)


def over():
    """A way over the roofs from the first deck to the far end, for the test and for whoever wants a chase."""
    from collections import deque
    link = {k: [] for k in roofs}
    for (b, p, s, i) in roofs:
        for other in ((b, p, s, i + 1), (b, p, 1 - s, i)):
            if other in roofs: link[(b, p, s, i)].append(other); link[other].append((b, p, s, i))
    for a, b in planks: link[a].append(b); link[b].append(a)
    start = (0, 0, 1, 4); seen = {start: None}; todo = deque([start])
    while todo:
        q = todo.popleft()
        for r in link[q]:
            if r not in seen: seen[r] = q; todo.append(r)
    missed = [k for k in roofs if k not in seen]; print("roofs joined:", len(seen), "of", len(roofs)); end = (3, 4, 1, 4)
    way = [end]
    while seen[way[-1]] is not None: way.append(seen[way[-1]])
    way = way[::-1]; deck = next(i for i in items if i["type"] == "roof_deck")["at"]; out = [[deck[0], deck[2]]]
    for a, b in zip(way, way[1:] + [None]):
        out.append(list(roofs[a]))
        if b and ((a, b) in planks or (b, a) in planks) and a[0] != b[0]: off = 1.2 if a[2] else -1.2; out += [[roofs[a][0], roofs[a][1] + off], [roofs[b][0], roofs[b][1] + off]]
    return out, len(missed)


# ---------------------------------------------------------------- the harbour
def harbour():
    t = "harbour"
    for x in (-226, -206, -186, -150, -130, -110, -74, -54): put("warehouse", x, 262, S, t, id=f"store_{-x}")
    for x in (124, 144): put("warehouse", x, 262 if x == 144 else 262, S, t, id=f"store_e{x}")
    put("warehouse", 232, 262, S, t, id="store_e232") if False else None
    # The customs house: every bale is written down here, or isn't.
    q = "yamen"; compound(28, 240, 84, 274, ("s", 56), q, "yard_wall", "house_gate", id="customs_gate"); area("court", [28, 240, 84, 274], q); put("hall_yamen", 56, 250, S, q, id="customs"); put("house_wing", 34, 262, E, q); put("house_wing", 78, 262, W, q, id="customs_office"); mark("chest", 81, 243); mark("chest", 31, 243); thing("notice_board", 64, 276.6, S)
    for s in (-1, 1): thing("banner", 56 + s * 7, 277, S); mark("post", 56 + s * 3.4, 276.8, S, tag="yamen")
    # Where sailors sleep and spend it, and the lady they pray to.
    put("shop_c", -28, 264, S, "inn", id="sailors_inn"); put("shop_d", -16 - 1.2, 264, S, "inn"); put("hall_temple", -168, 258, S, "street", id="river_temple") if False else put("bell_pavilion", -168, 262, S, "street", id="river_temple"); thing("incense_burner", -168, 270)
    area("crowd", [-240, 286, -128, 293], "", id="quay_west", most=18, what="work"); area("crowd", [-124, 286, -12, 293], "", id="quay_ships", most=22, what="work"); area("crowd", [14, 280, 90, 294], "", id="quay_mid", most=10, what="work"); area("crowd", [114, 288, 230, 293], "", id="quay_east", most=10, what="work"); area("crowd", [-10, 238, 10, 292], "", id="harbour_road", most=8, what="market")
    for x, side, kind, off in ((-210, 1, "ship_grain", 3), (-210, -1, "ship_river", 6), (-150, 1, "ship_river", 5), (-90, 1, "ship_grain", 2), (-90, -1, "ship_grain", 5), (-34, -1, "ship_river", 4), (40, 1, "ship_river", 5), (150, -1, "ship_grain", 4), (150, 1, "ship_river", 6), (214, -1, "ship_river", 4)):
        put(kind, x + side * (SIZE[kind][0] / 2 + 2.25), 311 + off, S if side > 0 else N, t, id=None)
    for x in (-210, -150, -90, -34, 40, 150, 214):
        for k in range(2): put("pier", x, QUAY + 5.9 + 12 * k, S, t, id=f"pier_{'w' if x < 0 else 'e'}{abs(x)}" if k == 0 else None)
        for z in (303, 321): thing(rng.choice(["wooden_barrel", "sacks", "jar_large"]), x + rng.choice((-1.2, 1.2)), z, rng.uniform(0, 6), y=.06)
    for x, z, k, yaw in ((-60, 345, "ship_river", 1.7), (96, 352, "ship_grain", -1.5), (246, 338, "ship_grain", 1.4), (-178, 356, "ship_river", 1.6)): put(k, x, z, yaw, t)          # at anchor in the stream
    put("harbour_crane", 58, 295.5, S, t, id="crane"); put("harbour_crane", -120, 295.5, S, t); put("harbour_crane", 168, 295.5, S, t)
    for x in range(-236, 236, 13):
        if abs(x) < 12 or abs(x - CANAL) < 12 or abs(x - 58) < 5: continue
        z = rng.uniform(276.5, 279) if rng.random() < .6 else rng.uniform(293, 296); lines(rng.sample(["sacks", "chest_plain", "wooden_barrel", "jar_large", "log", "barrel_wine", "silk", "wicker_basket_01"], 3), x, z, 1.3, 0)
    for x in (-196, -140, -64, 20, 76, 136, 190, 226): thing("cart_hand" if x % 4 else "hand_cart", x, rng.uniform(281, 291), rng.uniform(0, 6))
    for x in range(-228, 236, 24):
        if abs(x) > 14 and abs(x - CANAL) > 12: thing("lantern_post", x, 297.6, N)
    for x, z in ((112, 240), (-94, 268), (-196, 250), (226, 262)): mark("chest", x, z, rng.uniform(0, 6))
    for x, z, y in ((-96, 276, .2), (116, 276.6, 3.0), (-240, 270, 1.5)): thing("hay_cart", x, z, y); mark("hide", x, z, y, what="hay_cart")
    thing("war_drum", 90, 279, S); spot("boat_bridge_south", -240, 385, N, "country", (6, 3, 6)); spot("harbour", 0, 288, S, t, (460, 3, 20)); spot("harbour_square", 0, 270, S, t, (20, 3, 40)); spot("ship_stop", -34, 316, S, t, (4, 3, 12), y=.06); spot("mooring", 128, 296, S, t, (6, 3, 4))
    put("lookout", 236, 280, W, "lookout", id="harbour_lookout"); put("lookout", -130.8, 96 if False else 268 + 6, S, "lookout", id="lookout_w") if False else None
    stables()
    # From here people come to the quay who have no house in sight of it.
    for x in (-216, -196, -160, -140, -90, -64, -40, -12, 14, 92, 114, 134, 156, 214): mark("home", x, 270, S)
    for x, z in ((-130, -112), (20, -110), (110, -104), (110, 160), (110, 200), (76, 116.4)): mark("home", x, z, S)


def outside():
    P = land.PADS
    for id, name in (("east_stop", "East gate stop"), ("west_stop", "West gate stop")):
        x, z = P[id][:2]; spot(id, x, z, W if x > 0 else E, "country", (18, 3, 14)); put("reed_shade", x, z + 9, N, "country"); thing("bench", x - 1, z + 9); thing("jar_large", x + 2, z + 9.4); thing("cart_hand", x + 6, z + 7.6, .4); thing("trough", x - 6, z + 8, .1); put("stele", x + (10 if x < 0 else -10), z - 10, S, "country")
    x, z = P["ferry_south"][:2]; spot("ferry_south", x, z, N, "country", (20, 3, 10)); put("reed_shade", x + 9, z + 5, N, "country"); thing("bench", x + 9, z + 5); spot("ferry_landing", 0, 382, N, "country", (6, 3, 4))
    x, z = P["hamlet"][:2]; spot("ferry_hamlet", x, z, S, "country", (40, 3, 26))
    for dx, dz, yaw in ((-15, -9, S), (0, -11, S), (14, -8, -.2), (-16, 9, .3), (4, 10, N)): put("house_poor", x + dx, z + dz, yaw, "country")
    put("well", x + 14, z + 6, tag="country"); put("haystack", x - 4, z + 13, 0, "country"); put("corn_rack", x + 21, z, E, "country"); tree("elm", x - 4, z, 1)
    x, z = P["graves"][:2]; spot("graves", x, z, S, "country", (26, 2, 20))
    for i in range(6): put("grave", x - 8 + (i % 3) * 7, z - 4 + (i // 3) * 7, rng.uniform(-.12, .12), "country")
    for dx in (-13, 13): tree("juniper", x + dx, z - 10, 1)
    x, z = P["river_shrine"][:2]; put("field_shrine", x, z, N, "country", id="river_shrine"); tree("pine", x + 5, z + 4, 1)
    x, z = P["kiln"][:2]; put("kiln", x, z - 3, S, "country", id="kiln"); mark("hideout", x - 8, z + 5, 0, id=1, name="kiln", place="kiln"); put("ruin", x + 6, z + 5, W, "country"); thing("log", x - 4, z + 7, 1)
    for id, name in PERCH.items():
        x, z, _, _, yaw = P[id][:5]; u, v = x + math.sin(yaw) * .8, z + math.cos(yaw) * .8; mark("perch", u, v, yaw, id=id, name=name); spot(id, u, v, yaw, "perch", (2.6, 2, 2.6))
    for z, k in (((470), "elm"), ((500), "willow"), ((530), "elm")): tree(k, -34, z, 1)
    area("crowd", [290, 4, 330, 14], "", id="east_road", most=3, what="walk"); area("crowd", [-330, 2, -290, 12], "", id="west_road", most=3, what="walk"); area("crowd", [-10, 394, 12, 406], "", id="ferry", most=2, what="walk")


PERCH = dict(reed_hill="Reed Hill", west_hill="Willow Hill")


def high():
    """Ledges in the city: over the archive and the steward's house, over the harbour, the market, the Reeds."""
    from_ = lambda id: next(i for i in items if i["id"] == id)
    for id, x, z, yaw, tag in (("lookout_1", -148.6, -114, S, "lookout"), ("lookout_2", 174, 107, S, "lookout"), ("lookout_3", -57.2, 94, N, "lookout")): put("lookout", x, z, yaw, tag, id=id)
    for id, name, building, a, b, y, turn in (("steward_view", "Fire tower by the steward's house", "lookout_1", -1.8, .6, 8.05, N), ("harbour_view", "Harbour lookout", "harbour_lookout", 1.4, 1.6, 8.05, 0), ("market_view", "Fire tower by the west market", "lookout_3", 1.4, 1.6, 8.05, 0), ("granary_view", "Fire tower by the granary", "lookout_2", 1.4, 1.6, 8.05, 0)):
        it = from_(building); x, z = of(it, a, b); mark("perch", x, z, it["yaw"] + turn, y=y, id=id, name=name)
    for id, name, x, z, yaw in (("south_wall", "South wall, over the harbour", -99, CS + 1.9, S), ("west_wall", "West wall, over the archive", CW + 1.2, -89, E), ("east_wall", "East wall, over the granary", CE - 1.2, 171, W)): mark("perch", x, z, yaw, y=10.02, id=id, name=name)
    mark("perch", 91.6, -288, S, y=24.02, id="sky_view", name="The high tower")


def watch():
    def beat(id, points, men=2, when=(0, 24), loop=True, tag="city", y=0): routes.append(dict(id=id, points=[[x, y, z] for x, z in points], men=men, when=list(when), loop=loop, tag=tag))
    beat("avenue_south", [(2.6, 22), (2.6, 86), (-2.6, 86), (-2.6, 22)]); beat("avenue_low", [(2.6, 126), (2.6, 200), (-2.6, 200), (-2.6, 126)]); beat("avenue_north", [(2.6, -12), (2.6, -86), (-2.6, -86), (-2.6, -12)])
    beat("palace_front", [(-84, -109), (84, -109)], 2, loop=False, tag="palace"); beat("street_west", [(-34, 10), (-220, 10), (-220, 6), (-34, 6)]); beat("street_east", [(118, 6), (222, 6), (222, 10), (118, 10)], 2)
    beat("steward_street", [(-155, -115), (-232, -115)], 2, loop=False); beat("steward_court", [(-205, -128), (-187, -128), (-187, -137.4), (-205, -137.4)], 2, tag="exchange"); beat("steward_garden", [(-213, -206), (-213, -227.2), (-175, -227.2), (-175, -206)], 2, loop=False, tag="exchange")
    beat("secretariat", [(-98, -88), (-58, -88), (-58, -80), (-98, -80)], 2, tag="yamen"); beat("archive", [(-200, -82), (-154, -82), (-154, -76.5), (-200, -76.5)], 2, tag="archive"); beat("censor_lane", [(-134, -44), (-134, 90)], 2, (18, 30), loop=False)
    beat("west_market", [(-93, 40), (-93, 86)], 2, loop=False); beat("canal_side", [(90, 22), (90, 90)], 1, loop=False); beat("canal_low", [(110, 122), (110, 210)], 2, loop=False)
    beat("reeds_night", [(-226, LANES[3]), (-36, LANES[3])], 2, (19, 29), loop=False); beat("reeds_edge", [(-28, 124), (-28, 212)], 2, loop=False)
    beat("granary", [(174, 146), (208, 146), (208, 197), (174, 197)], 2, tag="granary"); beat("drill", [(182, -146), (202, -146), (202, -222), (182, -222)], 3, tag="barracks")
    beat("quay_west", [(-20, 290.5), (-232, 290.5)], 2, loop=False); beat("quay_east", [(116, 290.5), (232, 290.5)], 2, loop=False); beat("customs", [(16, 281), (86, 281)], 2, loop=False)
    beat("wall_south", [(-180, CS), (-110, CS)], 1, loop=False, tag="wall", y=10); beat("wall_east", [(CE, 60), (CE, 140)], 1, loop=False, tag="wall", y=10); beat("wall_west", [(CW, -50), (CW, -140)], 1, loop=False, tag="wall", y=10)
    for x, z, yaw in ((-6, 216, N), (6, 216, N), (-6, 240, S), (6, 240, S), (229, 3, W), (229, 13, W), (-229, 3, E), (-229, 13, E), (-9.4, 16.8, S), (9.4, -1, N)): mark("post", x, z, yaw, tag="wall")
    area("crowd", [-4, 20, 4, 88], "", id="avenue_s", most=26, what="market"); area("crowd", [-4, 122, 4, 204], "", id="avenue_low", most=20, what="walk"); area("crowd", [-8, -84, 8, -8], "", id="avenue_n", most=9, what="walk"); area("crowd", [-222, 4, -132, 12], "", id="street_w", most=12, what="market"); area("crowd", [-126, 4, -30, 12], "", id="street_w2", most=14, what="market"); area("crowd", [30, 4, 84, 12], "", id="street_e", most=10, what="market"); area("crowd", [116, 4, 224, 12], "", id="street_e2", most=12, what="market")
    area("crowd", [-60, -112, 60, -100], "", id="palace_square", most=8, what="walk"); area("crowd", [30, -44, 90, -41], "", id="north_lane", most=4, what="walk"); area("crowd", [112, 98, 230, 114], "", id="granary_lane", most=5, what="work")
    # He wakes in the ferryman's store until somebody writes him another bed.
    h = next(m for m in marks if m["kind"] == "hideout" and m["id"] == 0); mark("start", h["at"][0], h["at"][2] + 5.6, S)
    for x, z, y in ((-134, -8 + 1, 0), (90, 26, 0), (24.6, 130, 0), (-25, 40, 0), (110, -70, 0), (236 - 4, 20, 0), (-25, -60, 0)): thing("hay_cart", x, z, y); mark("hide", x, z, y, what="hay_cart")
    for x, z in ((-232, 20), (24.6, 88), (110, -40), (234, -36), (-134, -110.6), (148, -112), (91, -106), (235, 112), (-26, 216), (24.6, 174)): mark("chest", x, z, rng.uniform(0, 6))
    for x, z in ((-25, 66), (24.4, 40), (24.4, -60), (110, 26), (110, -90), (-131, 95)): put("well", x, z, tag="street") if abs(x) != 131 else None


# --------------------------------------------------------------- paving, plants
SPAN, SIDE = 800, 2048


def cover():
    """r stone, g courtyard brick, b alley brick, a leaf litter, over 800 m."""
    from PIL import Image, ImageDraw, ImageFilter
    px = SIDE / SPAN; at = lambda v: (v + SPAN / 2) * px
    def layer(shapes, blur):
        im = Image.new("L", (SIDE, SIDE)); d = ImageDraw.Draw(im)
        for (x0, z0, x1, z1), v in shapes: d.rectangle([at(x0), at(z0), at(x1), at(z1)], fill=v)
        return np.asarray(im.filter(ImageFilter.GaussianBlur(blur)), np.float32) / 255
    stone = layer([(b, 255) for b in ((-AV, -118, AV, QUAY), (-240, ZS - ST, 240, ZS + ST), (-90, -118, 90, -96), (-57, -200, 57, -148), (-12, -330, 12, -308), (-240, 280, 240, QUAY), (-126, 34, -60, 92), (80, 116, 94, 218), (-204, 95, 94, 100), (-204, 112, 94, 117), (88, -118, 94, 96), (106, -118, 113, 218), (-14, 228, 14, 300), (-288, 3, -240, 13), (240, 3, 288, 13))], .6)
    court = layer([(a["box"], 255) for a in areas if a["kind"] in ("court", "yard", "drill") and a["tag"] != "south"] + [(a["box"], 0) for a in areas if a["kind"] == "garden" and a["tag"] == "palace"] + [(b, 235) for b in ((-114, -311, 114, -309.4), (-112, -328.6, 112, -326.6), (62, -293.5, 84, -290.5), (-90, -302, -72, -299), (-74.6, -309, -71.4, -262))], .6)
    alley = layer([(b, 230) for b in ((-234, -120, 234, -108), (-236, -44, 236, -39), (-136, -118, -128, 98), (-152, -262, -145, -108), (22, 16, 28, 222), (-28, -96, -22, 222), (146, -262, 151, -110), (-62.4, -308, -58.6, -148), (58.6, -308, 62.4, -148), (108, 96, 236, 116), (-236, 24, -60, 28), (-240, 232, 240, 280), (165, -44, 176, 116))] + [((-236, z - 2.2, -30, z + 2.2), 150) for z in LANES], .8)
    rs = np.random.default_rng(7); noise = np.zeros((SIDE, SIDE), np.float32)
    for k, amp in ((80, .5), (320, .3), (1024, .2)): noise += np.asarray(Image.fromarray((rs.random((k, k)) * 255).astype(np.uint8)).resize((SIDE, SIDE), Image.BICUBIC), np.float32) / 255 * amp
    leaf = np.zeros((SIDE, SIDE), np.float32); g = (np.arange(SIDE) + .5) / px - SPAN / 2
    for t in trees:
        x, y, z = t["at"]; r = 5.5 * t["size"]; much = dict(ginkgo=1.5, willow=.7, scholar=.7, elm=.6, persimmon=.7, plum=.5).get(t["species"], .2)
        i, j = [slice(max(int(at(v - 3 * r)), 0), max(int(at(v + 3 * r)), 0)) for v in (z, x)]; leaf[i, j] += much * np.exp(-((g[j][None] - x) ** 2 + (g[i][:, None] - z) ** 2) / (r * r))
    for a in areas:
        if a["kind"] == "garden": x0, z0, x1, z1 = (int(at(v)) for v in a["box"]); leaf[z0:z1, x0:x1] += .5
    solid = Image.new("L", (SIDE, SIDE)); d = ImageDraw.Draw(solid)
    for it in items:
        if it["type"] not in ("lookout", "arch_wood", "arch_stone", "market_tower", "bridge_arch", "bridge_flat", "roof_plank", "roof_deck"): d.polygon([(at(x), at(z)) for x, z in B.corners(it)], fill=255)
    near = np.asarray(solid.filter(ImageFilter.GaussianBlur(3.2)), np.float32) / 255; leaf = np.clip(leaf * (.45 + near * 1.3) + near * .22, 0, 1); leaf = np.clip((leaf + noise - .92) * 2.6, 0, 1) * (1 - .55 * stone)
    worn = lambda a: np.clip((a + (noise - .5) * .5 - .32) * 3, 0, 1) * (a > .02)
    out = np.dstack([worn(stone), worn(court) * (1 - worn(stone)), worn(alley) * (1 - worn(stone)), leaf]); land.OUT.mkdir(parents=True, exist_ok=True); Image.fromarray((out * 255 + .5).astype(np.uint8), "RGBA").save(land.OUT / "ground.png"); return out


def grow(paved):
    from PIL import Image, ImageDraw
    dice = random.Random(7); plants = {k: [] for k in ("grass", "grass_low", "weed", "rosette", "reed", "creeper", "creeper_red", "carpet_ginkgo", "carpet_brown", "carpet_thin")}
    built = Image.new("L", ((land.X1 - land.X0) * 4, (land.Z1 - land.Z0) * 4)); d = ImageDraw.Draw(built); q = lambda x, z: ((x - land.X0) * 4, (z - land.Z0) * 4)
    for it in items:
        if it["type"] not in ("arch_wood", "arch_stone", "lookout", "market_tower"): d.polygon([q(x, z) for x, z in B.corners(it, .12)], fill=255)
    for a in areas:
        if a["kind"] in ("water", "pond"): d.rectangle([q(*a["box"][:2]), q(*a["box"][2:])], fill=255)
    built = built.load(); free = lambda x, z: land.X0 < x < land.X1 and land.Z0 < z < land.Z1 and not built[int((x - land.X0) * 4), int((z - land.Z0) * 4)]
    flat = lambda x, z: land.GROUND[0] < x < land.GROUND[2] and land.GROUND[1] < z < land.GROUND[3]
    def bare(x, z):
        if not (abs(x) < 399 and abs(z) < 399) or not flat(x, z): return 1.
        r, g, b, _ = paved[int((z + SPAN / 2) * SIDE / SPAN), int((x + SPAN / 2) * SIDE / SPAN)]; return 1 - max(r, g * .6, b * .75)
    def add(kind, x, z, scale=1., y=None, yaw=None): plants[kind].append([round(x, 2), round((B.ground(x, z) - (.03 if not flat(x, z) else 0)) if y is None else y, 2), round(z, 2), round(dice.uniform(0, 6.283) if yaw is None else yaw, 2), round(scale * dice.uniform(.75, 1.25), 2)])
    low = lambda: dice.choices(("grass", "grass_low", "weed", "rosette"), (4, 5, 1.5, 2))[0]
    for it in items:
        w, dd = SIZE[base(it["type"])]; w *= it["stretch"]
        if it["type"] in ("yard_wall", "city_wall", "city_wall_open", "city_ramp", "mud_wall"):
            for side in (-1, 1):
                for _ in range(round(w / 2.2)):
                    x, z = of(it, dice.uniform(-w / 2, w / 2), side * (dd / 2 + dice.uniform(.16, .5) + (.4 if "city" in it["type"] else 0)))
                    if free(x, z) and dice.random() < .1 + .7 * bare(x, z): add(low(), x, z, .8)
            if it["type"] == "yard_wall" and dice.random() < .02:
                side = dice.choice((-1, 1))
                for _ in range(4): x, z = of(it, dice.uniform(-w / 2 + .3, w / 2 - .3), side * dd / 2); add(dice.choice(("creeper", "creeper_red")), x, z, 1., dice.uniform(.5, 1.9), it["yaw"] + (0 if side > 0 else math.pi))
        elif it["type"].startswith(("house_", "warehouse", "barracks", "tenement")):
            for _ in range(3):
                x, z = of(it, dice.uniform(-w / 2, w / 2), -dd / 2 - dice.uniform(.2, .6))
                if free(x, z) and dice.random() < .2 + .5 * bare(x, z): add(low(), x, z, .8)
    for a in areas:
        x0, z0, x1, z1 = a["box"]
        if a["kind"] == "garden":
            for _ in range(int((x1 - x0) * (z1 - z0) * .36)):
                u, v = dice.uniform(x0, x1), dice.uniform(z0, z1)
                if math.sin(u * .45 + 1.7) + math.sin(v * .52) + math.sin((u + v) * .21) < dice.uniform(-1.2, 1.6): continue
                for _ in range(3):
                    x, z = u + dice.gauss(0, .5), v + dice.gauss(0, .5)
                    if free(x, z): add(low(), x, z)
        if a["kind"] == "pond":
            for _ in range(60): t = dice.random(); u, v = dice.choice(((x0 + t * (x1 - x0), z0 + .7), (x0 + t * (x1 - x0), z1 - .7), (x0 + .7, z0 + t * (z1 - z0)), (x1 - .7, z0 + t * (z1 - z0)))); (add("reed", u, v, 1., -1.15) if math.sin(u * .9) + math.sin(v * .8 + 1) > -.3 else None)
    # Past the walls: grass where nobody ploughs, reeds along the river.
    cov = np.asarray(Image.open(land.OUT / "cover.webp").convert("RGBA"), np.float32) / 255
    for _ in range(26000):
        x, z = dice.uniform(land.X0 + 4, land.X1 - 4), dice.uniform(land.Z0 + 4, land.Z1 - 4)
        if flat(x, z) and (abs(x) < 246 and -278 < z < 300) or not free(x, z) or B.ground(x, z) < -.3: continue
        c = cov[min(int(z - land.Z0), cov.shape[0] - 1), min(int(x - land.X0), cov.shape[1] - 1)]
        if not flat(x, z) and (c[1] > .4 and dice.random() > .05 or c[2] > .4) or math.sin(x * .05) + math.sin(z * .06 + 1) < dice.uniform(-1.5, 1.6): continue
        for _ in range(2): u, v = x + dice.gauss(0, .5), z + dice.gauss(0, .5); (add(low(), u, v, 1.1) if free(u, v) else None)
    for _ in range(5000):
        x = dice.choice((-1, 1)) * dice.uniform(290, 383); z = dice.choice((300, 380)) + dice.uniform(-3, 3); y = B.ground(x, z)
        if -1.5 < y < -.5 and math.sin(x * .23) > -.4: add("reed", x, z, 1.1, y - .05)
    for t in trees:
        x, y, z = t["at"]; kind = dict(ginkgo="carpet_ginkgo", pine=None, juniper=None, bamboo="carpet_thin").get(t["species"], "carpet_brown")
        for _ in range(0 if not kind else 14 if t["species"] == "ginkgo" else 3):
            u, v = x + dice.gauss(0, 2.3), z + dice.gauss(0, 2.3)
            if all(free(u + p, v + r) for p in (-.6, .6) for r in (-.6, .6)): add(kind, u, v)
    # Trees on the hills and single ones in the fields, off the ways and off the line from a ledge to the city.
    ways = json.loads((land.OUT / "ways.json").read_text()); W_ = np.array([(p[0], p[2], w["half"]) for w in ways.values() for p in w["points"]]); wood = {k: [] for k in ("pine", "juniper", "elm")}
    pads = [p for p in land.PADS.values()]
    for _ in range(9000):
        x, z = dice.uniform(land.X0 + 6, land.X1 - 6), dice.uniform(land.Z0 + 6, land.Z1 - 6)
        if flat(x, z) or not free(x, z) or 288 < z < 392: continue
        c = cov[int(z - land.Z0), int(x - land.X0)]
        if dice.random() > c[0] * .55 + .004 or (np.hypot(W_[:, 0] - x, W_[:, 1] - z) - W_[:, 2]).min() < 2 or any(math.hypot(p[0] - x, p[1] - z) < max(p[2], p[3]) + 5 for p in pads): continue
        if any(math.hypot(x - land.PADS[n][0], z - land.PADS[n][1]) < 46 and ((x - land.PADS[n][0]) * math.sin(land.PADS[n][4]) + (z - land.PADS[n][1]) * math.cos(land.PADS[n][4])) > 0 for n in land.PERCHES): continue
        if any(math.hypot(x - t[0], z - t[2]) < 3.2 for k in wood.values() for t in k): continue
        k = dice.choices(("pine", "juniper", "elm"), (5, 3, 2) if c[0] > .2 else (0, 1, 5))[0]; wood[k].append([round(x, 2), round(B.ground(x, z) - .08, 2), round(z, 2), round(dice.uniform(0, 6.283), 2), round(dice.uniform(.7, 1.1), 2), 1 + dice.randrange(3) % B.FORMS[k]])
    print({k: len(v) for k, v in plants.items()}, "wood", {k: len(v) for k, v in wood.items()}); return plants, wood


def check():
    aloft = [i for i in items if i["type"] == "roof_plank"]; items[:] = [i for i in items if i["type"] != "roof_plank"]
    bad = B.check(); items.extend(aloft)
    for p in aloft:
        for i in items:
            if i["type"] == "roof_deck" and B.overlap(B.corners(i), B.corners(p)): bad += 1; print("deck under a plank", i["id"], p["id"])
    # Nothing but bridges, ships and what floats may stand over water.
    wet = [a["box"] for a in areas if a["kind"] in ("water", "pond")]; ok = ("drain", "bridge", "ship", "pier", "quay", "water_gate", "landing", "bell_pavilion")
    for it in items:
        if it["type"].startswith(ok): continue
        for x, z in B.corners(it, -.3):
            if any(b[0] < x < b[2] and b[1] < z < b[3] for b in wet): bad += 1; print("in the water", it["id"], it["at"]); break
    for m in marks:
        if m["at"][1] < 1 and any(b[0] < m["at"][0] < b[2] and b[1] < m["at"][2] < b[3] for b in wet) and not (m.get("place", "") or "").startswith("pier"): bad += 1; print("mark in the water", m["kind"], m["at"])
    props[:] = [p for p in props if p.get("float") or p["at"][1] > .03 or "to" in p or not any(b[0] - .2 < p["at"][0] < b[2] + .2 and b[1] - .2 < p["at"][2] < b[3] + .2 for b in wet)]
    trees[:] = [t for t in trees if not any(b[0] - .3 < t["at"][0] < b[2] + .3 and b[1] - .3 < t["at"][2] < b[3] + .3 for b in wet)]
    return bad


def picture(path):
    from PIL import Image, ImageDraw
    k = 3; x0, z0, x1, z1 = -384, -372, 384, 420; im = Image.new("RGB", ((x1 - x0) * k, (z1 - z0) * k), "#b8a884"); d = ImageDraw.Draw(im); at = lambda x, z: ((x - x0) * k, (z - z0) * k)
    for a in areas:
        c = dict(court="#d8c9a4", yard="#cdbb95", drill="#c9ad84", water="#7f9cb0", pond="#7f9cb0", garden="#a9b684").get(a["kind"])
        if c: d.rectangle([at(*a["box"][:2]), at(*a["box"][2:])], fill=c)
    hue = dict(city="#444", palace="#a8321f", shop="#a0522d", house="#6d6f73", hall="#a8321f", warehouse="#5b4a36", tenement="#8b6f47", stall="#c96", quay="#555", bridge="#999", pier="#865", ship="#643", roof="#e0b040", opera="#c02060", archive="#d8a800", mansion="#a8321f", barracks="#604040", market="#c0392b", pagoda="#c0392b", water="#333")
    for it in items: d.polygon([at(x, z) for x, z in B.corners(it)], fill=hue.get(it["type"].split("_")[0], "#887"), outline="#222")
    for t in trees: x, z = at(t["at"][0], t["at"][2]); d.ellipse([x - 4, z - 4, x + 4, z + 4], outline="#2c6e2c", width=2)
    for m in marks: x, z = at(m["at"][0], m["at"][2]); d.ellipse([x - 3, z - 3, x + 3, z + 3], fill=dict(chest="gold", hide="#0a0", post="red", hideout="cyan", start="magenta", trader="blue", perch="white").get(m["kind"], "black"))
    for r in routes: d.line([at(p[0], p[2]) for p in r["points"]] + ([at(r["points"][0][0], r["points"][0][2])] if r["loop"] else []), fill="red", width=2)
    im.save(path)


def main():
    for step in (fortify, water, palace, steward, secretariat, archive, guild, temple, barracks, opera, streets, trade, west_market, canal_market, houses, granary, poor, harbour, outside, high, back_lanes, watch): step()
    way, missed = over(); bad = check() + missed; paved = cover() / 1.0; plants, wood = grow(paved)
    districts = [("The Emperor's Rooms", [-58, -309, 58, -283.5]), ("The Inner Court", [-58, -283.5, 58, -250]), ("The Throne Hall", [-58, -250, 58, -200]), ("The Great Court", [-58, -200, 58, -135]), ("Palace Stores", [-128, -200, -58, -135]), ("Palace Kitchens", [-128, -262, -58, -200]), ("The Ladies' Court", [-128, -309, -58, -262]), ("Palace Guards", [58, -200, 128, -135]), ("Palace Archive", [58, -232, 128, -200]), ("The Treasury", [58, -262, 128, -232]), ("Palace Garden", [-128, -344, 128, -262]), ("The Palace", [-146, -358, 146, -119]), ("Steward's House", [-236, -262, -147, -121]), ("The Secretariat", [-127, -109, -28, -49]), ("Censor's Archive", [-229, -109, -137, -45]), ("Merchants' Guild", [27, -109, 90, -49]), ("Pagoda Temple", [112, -108, 198, -42]), ("Guard Barracks", [150, -264, 236, -119]),
                 ("Moon Garden Theatre", [29, 31, 87, 95]), ("West Market", [-128, 30, -58, 95]), ("Canal Market", [66, 113, 94, 222]), ("State Granary", [144, 116, 234, 216]), ("The Reeds", [-238, 113, -29, 224]), ("Harbour", [-288, 233, 288, 330]), ("Cross Street", [-240, -10, 240, 26]), ("Grand Avenue", [-24, -119, 24, 228]), ("Good Wells", [-240, -272, 240, 228]), ("South Bank", [-288, 380, 288, 576])]
    plan = dict(name="Yunjing", latitude=34.8, declination=-21.8, bounds=[CW, PN, CE, CS], buildings=items, trees=trees, props=props, plants=plants, marks=marks, spots=spots, wood=wood, stones=[], routes=routes, areas=areas, over=[[round(a, 2), round(b, 2)] for a, b in way], districts=[dict(name=n, box=b) for n, b in districts])
    (HERE / "plan.json").write_text(json.dumps(plan, separators=(",", ":")).replace('},{"id"', '},\n{"id"') + "\n")
    if "--picture" in sys.argv: picture(sys.argv[sys.argv.index("--picture") + 1])
    kit = {t: json.loads((ROOT / f"art/city/{t}.json").read_text())["triangles"] for t in {i["type"] for i in items} if (ROOT / f"art/city/{t}.json").exists()}
    print(len(items), "buildings and pieces of", len({i["type"] for i in items}), "kinds,", round(sum(kit.get(i["type"], 0) for i in items) / 1e6, 1), "M triangles,", len(trees), "trees,", len(props), "props,", len(marks), "marks,", sum(r["men"] for r in routes), "men on rounds,", bad, "faults")


if __name__ == "__main__": main()
