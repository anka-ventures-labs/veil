extends Node3D
## A place in plain boxes, with the same interface as world/world.gd. Made
## from its plan for headless tests and for playing before the real city
## stands. Sizes are the SIZE table of city/plan.py.

const SIZE := {"shop_a": [10.5, 8], "shop_b": [10.5, 9], "shop_c": [17, 10], "shop_d": [5, 9], "house_main": [11, 7.5], "house_wing": [9, 5],
	"house_gate": [4, 4], "house_poor": [8, 5], "hall_yamen": [20, 12], "hall_temple": [22, 15], "bell_pavilion": [8, 8], "pagoda": [16, 16],
	"hall_throne": [56, 40], "palace_side": [24, 10], "palace_gate": [26, 12], "library": [19, 11], "barracks": [26, 8], "mansion": [19, 11],
	"warehouse": [18, 10], "market_tower": [14, 14], "lookout": [6.6, 6.6], "watchtower": [6.6, 6.6], "stall_a": [4, 2], "stall_b": [4, 2], "stall_c": [4, 2], "well": [2, 2],
	"stele": [1.6, 1], "city_wall": [10, 6], "city_bastion": [12, 6], "city_corner": [14, 14], "city_gate": [30, 14], "city_ramp": [24, 4],
	"water_gate": [30, 6], "city_wall_open": [10, 6], "shelter_1": [5.2, 4.2], "shelter_2": [9.9, 7.5], "arch_wood": [18, 3], "arch_stone": [10, 2], "bridge_arch": [14, 24], "bridge_flat": [4, 16], "quay": [8, 1], "quay_steps": [8, 3],
	"yard_wall": [4, 0.5], "palace_wall": [8, 1.2], "palace_corner": [1.4, 1.4], "yard_corner": [0.6, 0.6], "yard_wall_end": [0.6, 0.6],
	"farmhouse": [10.2, 6.2], "mud_wall": [4, 0.5], "mud_corner": [0.7, 0.7], "farm_gate": [4, 1.2], "field_shrine": [1.9, 1.6], "levy_bar": [6, 1], "haystack": [3, 3], "corn_rack": [3.6, 0.8],
	"grave": [3.1, 3.6], "grave_posts": [4, 0.3], "ruin": [8.2, 6.2], "cave": [10.5, 8], "kiln": [8, 5], "landing": [3, 7],
	"fort_wall": [10, 6.4], "fort_wall_open": [10, 6.4], "fort_bastion": [10, 8.4], "fort_corner": [12, 12], "fort_ramp": [26, 4.8], "fort_gate": [30, 14], "earth_wall": [8, 2], "earth_corner": [3, 3], "earth_gate": [16, 6],
	"flat_house": [9, 6.4], "flat_house_2": [7.6, 6], "flat_house_3": [11, 6.6], "flat_shop": [8, 7], "flat_tall": [10, 6.8], "flat_row": [18, 6.2], "stable_row": [18, 5.6], "smithy": [9, 6.4], "cells": [17, 8],
	"beacon": [8.2, 8.2], "long_wall": [8, 2.3], "tent": [4.6, 5.6], "tent_big": [8.4, 8.4], "reed_shade": [6, 4],
	"opera_stage": [12, 10], "opera_side": [16, 4.4], "archive_hall": [22, 11], "tenement": [9, 6.6], "roof_plank": [1.2, 5.6], "roof_deck": [3.6, 3.6], "pier": [4, 12], "ship_river": [4.8, 20], "ship_grain": [4, 15], "harbour_crane": [3, 3],
	"shop_e": [10.5, 9], "covered_way": [8, 3],
	"palace_hall": [26, 15], "palace_rooms": [26, 15], "palace_row": [24, 6.6], "palace_door": [9, 3.4], "sky_tower": [22, 24], "drain_wall": [10, 6], "drain_cover": [6, 3], "drain_steps": [2.4, 5]}
## Eave heights of the buildings one can walk into.
const ROOMS := {"shop_a": 3.6, "shop_b": 3.9, "shop_c": 4.2, "shop_d": 3.4, "house_main": 3.5, "house_wing": 3.0, "house_poor": 2.7, "hall_yamen": 5.0,
	"hall_temple": 6.5, "hall_throne": 9.0, "palace_side": 4.5, "library": 5.0, "barracks": 3.8, "mansion": 4.6, "warehouse": 4.6, "farmhouse": 2.6,
	"flat_house": 2.7, "flat_house_2": 2.7, "flat_house_3": 2.8, "flat_row": 2.8, "flat_tall": 2.8, "cells": 3.1, "shop_e": 3.9, "archive_hall": 5.7, "palace_hall": 5.8, "palace_rooms": 5.8, "palace_row": 3.4}
const HUE := {"stone": Color("8a8780"), "brick": Color("6f6d69"), "wood": Color("6b4a35"), "paper": Color("d9cda8"), "cloth": Color("8c4a3a"),
	"roof": Color("4d5054"), "earth": Color("75685a"), "straw": Color("a88f55"), "water": Color("2d3f45")}
## The land outside is the real one, for contact only.
const Country := preload("res://world/country.gd")
const Places := preload("res://places/places.gd")
const RING := [[5.0, 0.0], [7.2, 0.35], [8.5, 1.0], [15.5, 1.0], [17.1, 0.75], [18.6, 0.15], [20.0, 0.0]]

var hour := 16.5: set = set_hour
var night := 0.0
var rain := 0.0
var plan: Dictionary
## The place this is. Set before it enters the tree, or it is the first.
var site: Dictionary
var navigation_map: RID
## Things with leaves that open: {id, tag, at, yaw, width, height, leaves}.
var doors: Array[Dictionary] = []
## {at, lit, reach}. The game may put one out.
var lamps: Array[Dictionary] = []

var country := Country.new()

var _places := {}
var _marks := {}
var _boxes: Array[Dictionary] = []
var _lamp_grid := {}
## The highest platform on a ladder: the map of ways has to reach it.
var _decks := 0.0
var _sun := DirectionalLight3D.new()
var _env := Environment.new()
var _regions: Array[RID] = []
var _rooms_ways: Array[RID] = []


func _ready() -> void:
	build()


func build() -> void:
	if plan: return
	if site.is_empty(): site = Places.row(Places.first())
	plan = JSON.parse_string(FileAccess.get_file_as_string(site.plan))
	for m in plan.marks:
		_mark(m.kind, _v(m.at), m.yaw, m)
	if site.streets: _ground()
	add_child(country)
	country.of(site.land)
	country.build(DisplayServer.get_name() != "headless")
	for b in plan.buildings: _building(b)
	for s in plan.get("spots", []):
		_places[s.id] = {"id": s.id, "kind": "spot", "tag": s.tag, "at": _v(s.at), "yaw": s.yaw, "size": _v(s.size)}
	for p in plan.props: _prop(p)
	for t in plan.trees: _put("tree", _v(t.at), 0.0, Vector3(0, 0, 0), Vector3(0.45, 5.0, 0.45) * float(t.size), "wood")
	_solids()
	if DisplayServer.get_name() != "headless": _light()
	_bake()
	set_hour(hour)


# ------------------------------------------------------------- the interface

func set_hour(h: float) -> void:
	hour = fposmod(h, 24.0)
	night = 1.0
	for i in RING.size() - 1:
		if hour >= RING[i][0] and hour <= RING[i + 1][0]:
			night = 1.0 - lerpf(RING[i][1], RING[i + 1][1], inverse_lerp(RING[i][0], RING[i + 1][0], hour))
	if not is_inside_tree() or DisplayServer.get_name() == "headless": return
	var angle := (hour - 12.0) / 12.0 * PI
	_sun.look_at_from_position(Vector3.ZERO, Vector3(sin(angle), -maxf(0.12, cos(angle) * 0.55), -0.6))
	_sun.light_energy = 1.3 * (1.0 - night) + 0.06
	_sun.light_color = Color("ffd3a0").lerp(Color("8fa6d6"), night)
	_env.background_color = Color("9fb0c4").lerp(Color("141a26"), night)
	_env.ambient_light_energy = lerpf(1.0, 0.28, night)


func light_at(p: Vector3) -> float:
	var sky := lerpf(1.0, 0.07, night)
	if _indoors(p): sky *= 0.45
	if night < 0.25: return sky
	var most := 0.0
	var cell := Vector2i(floori(p.x / 10.0), floori(p.z / 10.0))
	for dx in 3:
		for dz in 3:
			for i: int in _lamp_grid.get(cell + Vector2i(dx - 1, dz - 1), []):
				var lamp := lamps[i]
				if lamp.lit: most = maxf(most, 1.0 - p.distance_to(lamp.at) / lamp.reach)
	return clampf(sky + most * 0.85 * night, 0.0, 1.0)


func marks(kind: String) -> Array:
	return _marks.get(kind, [])


func place(id: String) -> Dictionary:
	return _places.get(id, {})



func places(tag: String) -> Array:
	return _places.values().filter(func(p: Dictionary) -> bool: return p.tag == tag or p.kind == tag)


func district(p: Vector3) -> String:
	for d in plan.districts:
		if p.x >= d.box[0] and p.z >= d.box[1] and p.x <= d.box[2] and p.z <= d.box[3]: return d.name
	return "Outside the walls"


func areas(kind: String) -> Array:
	return plan.areas.filter(func(a: Dictionary) -> bool: return a.kind == kind)


func surface_at(p: Vector3) -> String:
	for a in plan.areas:
		if a.kind in ["water", "pond"] and _within(a.box, p) and p.y < -0.5: return "water"
	if country.has(p): return "wood" if _indoors(p) else country.surface(p)
	if p.y > 9.5: return "stone"
	if p.y > 2.4: return "tile"
	if _indoors(p): return "wood"
	if site.paved.any(func(b: Array) -> bool: return p.x > b[0] and p.z > b[1] and p.x < b[2] and p.z < b[3]): return "stone"
	return "earth"


func set_lamp(i: int, lit: bool) -> void:
	lamps[i].lit = lit
	if lamps[i].has("node"): lamps[i].node.visible = lit


func set_quality(_tier: String) -> void:
	pass


# ----------------------------------------------------------------- building

static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _within(box: Array, p: Vector3) -> bool:
	return p.x >= box[0] and p.z >= box[1] and p.x <= box[2] and p.z <= box[3]


func _indoors(p: Vector3) -> bool:
	for id in _rooms_near(p):
		var r: Dictionary = _places[id]
		var q: Vector3 = (p - r.at).rotated(Vector3.UP, -r.yaw)
		if absf(q.x) < r.size.x * 0.5 and absf(q.z) < r.size.z * 0.5 and q.y < r.size.y: return true
	return false


var _room_grid := {}
func _rooms_near(p: Vector3) -> Array:
	return _room_grid.get(Vector2i(floori(p.x / 30.0), floori(p.z / 30.0)), [])


func _mark(kind: String, at: Vector3, yaw: float, more := {}) -> void:
	var m := more.duplicate()
	m.merge({"kind": kind, "at": at, "yaw": yaw}, true)
	if not _marks.has(kind): _marks[kind] = []
	_marks[kind].append(m)


## A box by the middle of its underside, in the space of a thing standing at
## `base` and turned by `yaw`.
func _put(id: String, base: Vector3, yaw: float, at: Vector3, size: Vector3, stuff: String, tilt := 0.0) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var spin := turn * Basis(Vector3.BACK, tilt)
	_boxes.append({"id": id, "stuff": stuff, "size": size, "at": Transform3D(spin, base + turn * (at + Vector3(0, size.y * 0.5, 0)))})


func _ground() -> void:
	if not site.ground.is_empty():
		_cut_ground(site.ground)
		return
	for z in [[-210.0, 84.0], [96.0, 210.0]]:
		_put("ground", Vector3.ZERO, 0.0, Vector3(0, -3, (z[0] + z[1]) * 0.5), Vector3(380, 3, z[1] - z[0]), "earth")
	_put("bed", Vector3.ZERO, 0.0, Vector3(0, -3, 90), Vector3(366, 1.1, 12.1), "earth")
	for s in [-1, 1]: _put("bank", Vector3.ZERO, 0.0, Vector3(s * 186.5, -3, 90), Vector3(7, 3, 12.1), "earth")


## Slabs between the cuts of any other town, and beds in them.
func _cut_ground(own: Dictionary) -> void:
	var xs := [own.reach[0], own.reach[0] + own.reach[2]]
	var zs := [own.reach[1], own.reach[1] + own.reach[3]]
	var cuts: Array = own.cuts + areas("pond").map(func(a: Dictionary) -> Array: return a.box)
	for c: Array in cuts:
		for v: float in [c[0], c[2]]: if not v in xs: xs.append(v)
		for v: float in [c[1], c[3]]: if not v in zs: zs.append(v)
	xs.sort()
	zs.sort()
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			var mid := Vector3((xs[i] + xs[i + 1]) * 0.5, 0, (zs[j] + zs[j + 1]) * 0.5)
			var wet: bool = cuts.any(func(c: Array) -> bool: return _within(c, mid))
			_put("bed" if wet else "ground", Vector3.ZERO, 0.0, Vector3(mid.x, -3.6, mid.z), Vector3(xs[i + 1] - xs[i], 1.0 if wet else 3.6, zs[j + 1] - zs[j]), "earth")


func _building(b: Dictionary) -> void:
	var kind: String = b.type
	if not SIZE.has(kind): kind = kind.left(kind.rfind("_"))
	var w: float = SIZE[kind][0] * b.stretch
	var d: float = SIZE[kind][1]
	var at := _v(b.at)
	var put := func(p: Vector3, s: Vector3, stuff := "brick", tilt := 0.0) -> void: _put(b.id, at, b.yaw, p, s, stuff, tilt)
	var tall := 3.0
	if ROOMS.has(kind):
		tall = ROOMS[kind]
		_house(put, w, d, tall, 3.2 if kind.begins_with("hall") else 1.8)
		var cell := Vector2i(floori(at.x / 30.0), floori(at.z / 30.0))
		for dx in 3:
			for dz in 3:
				var c := cell + Vector2i(dx - 1, dz - 1)
				if not _room_grid.has(c): _room_grid[c] = []
				_room_grid[c].append(b.id)
		var turn := Basis(Vector3.UP, b.yaw)
		if kind.begins_with("flat_"): _mark("home", at + turn * Vector3(0, 0, d * 0.5 + 1.2), b.yaw, {"place": b.id})
		_mark("desk", at + turn * Vector3(w * 0.22, 0, -d * 0.2 - 0.7), b.yaw, {"place": b.id})
		put.call(Vector3(w * 0.22, 0, -d * 0.2 - 0.7), Vector3(1.6, 0.8, 0.7), "wood")
		_mark("seat", at + turn * Vector3(-w * 0.22, 0, -d * 0.2), b.yaw, {"place": b.id})
		if kind.begins_with("hall") or kind in ["mansion", "library", "barracks"]: _lamp(at + Vector3(0, 2.4, 0), 7.0)
	else:
		match kind:
			"yard_wall", "yard_corner", "yard_wall_end":
				tall = 2.6
				put.call(Vector3.ZERO, Vector3(w, tall, d))
			"mud_wall", "mud_corner":
				tall = 2.1
				put.call(Vector3.ZERO, Vector3(w, tall, d))
			"farm_gate":
				for s in [-1, 1]: put.call(Vector3(s * 1.6, 0, 0), Vector3(0.8, 2.1, 0.55))
				put.call(Vector3(0, 2.15, 0), Vector3(w, 0.8, 1.4), "straw")
				_door(b, 2.36, 2.06)
			"field_shrine": put.call(Vector3.ZERO, Vector3(1.6, 1.9, 1.2), "stone")
			"levy_bar":
				put.call(Vector3(0.1, 0.9, 0), Vector3(6, 0.16, 0.12), "wood")
				for x in [-2.3, 2.1]: put.call(Vector3(x, 0, 0), Vector3(0.3, 1.0, 0.8), "wood")
			"haystack": put.call(Vector3.ZERO, Vector3(2.6, 2.2, 2.6), "straw")
			"corn_rack": put.call(Vector3(0, 0.55, 0), Vector3(3.6, 1.9, 0.25), "straw")
			"grave": put.call(Vector3(0, -0.3, -0.3), Vector3(2.2, 1.1, 2.4), "earth")
			"grave_posts":
				for x in [-1.9, -0.95, 0.0, 0.92, 1.85]: put.call(Vector3(x, 0, 0), Vector3(0.1, 1.1 if x == 0.0 else 0.85, 0.1), "wood")
			"ruin":
				put.call(Vector3(0, -0.5, 0.05), Vector3(8.2, 0.92, 6.1), "stone")
				put.call(Vector3(0, 0.42, -2.6), Vector3(7.2, 1.7, 0.42))
				put.call(Vector3(0, 0.42, -1.8), Vector3(2.7, 0.74, 1.1), "stone")
				_put(b.id, at + Basis(Vector3.UP, b.yaw) * Vector3(0, 0, 3.6), b.yaw - PI * 0.5, Vector3(0, -0.32, 0), Vector3(1.2, 0.5, 2.7), "stone", 0.36)
			"kiln": put.call(Vector3(0, 0, -0.6), Vector3(4, 2.4, 4), "brick")
			"landing": pass
			"cave":
				tall = 3.6
				for s in [-1, 1]: put.call(Vector3(s * 3.1, 0, -0.4), Vector3(1.6, 3.0, 6.2), "stone")
				put.call(Vector3(0, 0, -3.0), Vector3(6, 3.0, 0.8), "stone")
				put.call(Vector3(0, 2.6, -0.4), Vector3(7.8, 1.0, 6.4), "stone")
			"fort_wall", "fort_wall_open", "fort_bastion", "fort_corner":
				tall = 9.0
				put.call(Vector3(0, 0, 0.8) if kind == "fort_bastion" else Vector3.ZERO, Vector3(w, tall, d if kind != "fort_bastion" else 8.4))
				if kind == "fort_wall": put.call(Vector3(0, tall, 1.7), Vector3(w, 1.4, 0.4))
			"fort_ramp":
				tall = 9.0
				var long := sqrt(22.6 * 22.6 + 81.0)
				put.call(Vector3(-1.7, tall * 0.5 - 0.42, -0.7), Vector3(long, 0.4, 4.6), "brick", atan2(tall, 22.6))
				put.call(Vector3(11.3, 0, -0.7), Vector3(3.4, tall, 4.6))
			"fort_gate":
				tall = 9.0
				for s in [-1, 1]: put.call(Vector3(s * 8.65, 0, 0), Vector3(12.7, tall, d))
				put.call(Vector3(0, 5.3, 0), Vector3(4.6, 3.7, d))
				_door(b, 4.6, 3.9)
				for s in [-1, 1]: _mark("post", at + Basis(Vector3.UP, b.yaw) * Vector3(s * 3.4, 0, 8.2), b.yaw, {"in": "fort_gate", "place": b.id})
			"earth_wall", "earth_corner", "long_wall":
				tall = 4.4 if kind == "earth_wall" else (5.1 if kind == "earth_corner" else 1.8)
				put.call(Vector3.ZERO, Vector3(w, tall, d))
			"earth_gate":
				tall = 5.2
				for s in [-1, 1]: put.call(Vector3(s * 5.15, 0, 0), Vector3(5.7, tall, d))
				put.call(Vector3(0, 4.1, 0), Vector3(4.6, 1.1, d))
				_door(b, 4.24, 3.8)
				_mark("ladder", at + Basis(Vector3.UP, b.yaw) * Vector3(5.2, 0, -3.54), b.yaw + PI, {"height": 5.2, "place": b.id, "bare": true, "lean": 0.05})
			"beacon":
				tall = 9.6
				put.call(Vector3.ZERO, Vector3(7.4, tall, 7.6))
				_mark("ladder", at + Basis(Vector3.UP, b.yaw) * Vector3(0, 0, 4.5), b.yaw, {"height": 9.6, "place": b.id, "bare": true, "lean": 0.052})
				_mark("post", at + Basis(Vector3.UP, b.yaw) * Vector3(1.6, 9.6, 1.6), b.yaw, {"in": "beacon", "place": b.id})
			"tenement":
				# Closed below; its roof is what one walks on.
				tall = 5.6
				put.call(Vector3(0, 0, -0.6), Vector3(w, tall, 5.4))
				put.call(Vector3(0, tall - 0.05, 0), Vector3(w + 0.1, 0.3, 7.3), "roof")
				if b.type == "tenement_2": _mark("ladder", at + Basis(Vector3.UP, b.yaw) * Vector3(-3.75, 0, 4.69), b.yaw, {"height": 5.85, "place": b.id, "bare": true, "lean": 0.2})
			"roof_plank": put.call(Vector3(0, -0.12, 0), Vector3(1.1, 0.4, 5.6), "wood")
			"roof_deck":
				tall = 5.6
				for x in [-1.65, 1.65]:
					for z in [-1.65, 1.65]: put.call(Vector3(x, 0, z), Vector3(0.2, tall, 0.2), "wood")
				put.call(Vector3(0, tall - 0.15, 0), Vector3(3.6, 0.15, 3.6), "wood")
				_mark("ladder", at + Basis(Vector3.UP, b.yaw) * Vector3(0, 0, 2.89), b.yaw, {"height": 5.6, "place": b.id, "bare": true, "lean": 0.14})
			"opera_stage":
				tall = 1.15
				put.call(Vector3.ZERO, Vector3(12, tall, 10), "stone")
				put.call(Vector3(0, tall, -0.9), Vector3(7.5, 3.2, 0.2), "wood")
				# Ramps for the steps behind and at the side.
				_put(b.id, at + Basis(Vector3.UP, b.yaw) * Vector3(3.3, 0, -6.2), b.yaw - PI * 0.5, Vector3(0, 0.38, 0), Vector3(2.9, 0.2, 1.4), "stone", 0.44)
				_put(b.id, at + Basis(Vector3.UP, b.yaw) * Vector3(7.2, 0, 3.1), b.yaw + PI, Vector3(0, 0.38, 0), Vector3(2.9, 0.2, 1.4), "stone", 0.44)
				put.call(Vector3(0, 5.6, 0), Vector3(12, 0.3, 10), "roof")
			"opera_side":
				tall = 5.2
				put.call(Vector3(0, 0, -1.9), Vector3(w, tall, 0.3))
				put.call(Vector3(-2.7, 2.78, 0), Vector3(10.6, 0.2, 3.6), "wood")
				_put(b.id, at + Basis(Vector3.UP, b.yaw) * Vector3(4.5, 0, -0.9), b.yaw + PI, Vector3(0, 1.38, 0), Vector3(4.9, 0.2, 1.3), "wood", 0.61)
				put.call(Vector3(0, tall, 0), Vector3(w, 0.3, d), "roof")
			"pier": put.call(Vector3(0, -0.24, 0), Vector3(w, 0.3, d), "wood")
			"ship_river", "ship_grain":
				tall = -0.15 if kind == "ship_river" else -0.35
				put.call(Vector3(0, -1.8, 0), Vector3(w, 1.8 + tall, d), "wood")
			"harbour_crane":
				put.call(Vector3.ZERO, Vector3(3, 0.3, 3), "stone")
				put.call(Vector3.ZERO, Vector3(0.44, 6.4, 0.44), "wood")
			"covered_way":
				tall = 2.8
				for s in [-1, 1]: put.call(Vector3(0, 0, s * 1.15), Vector3(w, 0.6, 0.3), "wood")
				put.call(Vector3(0, tall, 0), Vector3(w, 0.2, 3.4), "roof")
			"palace_door":
				tall = 5.2
				for s in [-1, 1]: put.call(Vector3(s * 3.05, 0, 0), Vector3(2.9, tall, 3.2))
				put.call(Vector3(0, 3.5, 0), Vector3(3.2, 1.7, 3.2))
				_door(b, 2.9, 3.44)
				_mark("post", at + Basis(Vector3.UP, b.yaw) * Vector3(2.4, 0, 2.5), b.yaw, {"in": "palace_door", "place": b.id})
			"sky_tower":
				tall = 24.0
				var side := [11.0, 8.2, 5.6]
				for i in 3: put.call(Vector3(0, 8.0 * i, 0), Vector3(side[i] * 2, 8.0, side[i] * 2))
				for i in 3:
					var run: float = 11.5 if i < 2 else 10.5
					_put(b.id, at + Basis(Vector3.UP, b.yaw + i * PI * 0.5) * Vector3(side[i] - 1.9 - run * 0.5, 8.0 * i, side[i] + 1.0), b.yaw + i * PI * 0.5, Vector3(0, 3.6, 0), Vector3(sqrt(run * run + 64.0), 0.4, 2.0), "stone", atan2(8.0, run))
					_put(b.id, at + Basis(Vector3.UP, b.yaw + i * PI * 0.5) * Vector3(side[i] - 0.95, 8.0 * i, side[i] + 1.0), b.yaw + i * PI * 0.5, Vector3.ZERO, Vector3(1.9, 8.0, 2.0), "stone")
			"drain_wall":
				tall = 10.0
				for s in [-1, 1]: put.call(Vector3(s * 3.1, -3.0, 0), Vector3(3.8, 13.0, 6.0))
				put.call(Vector3(0, 0.55, 0), Vector3(2.4, 9.45, 6.0))
			"drain_cover": put.call(Vector3(0, -0.26, 0), Vector3(6, 0.28, 3), "stone")
			"drain_steps": _put(b.id, at, b.yaw - PI * 0.5, Vector3(0, -1.6, 0), Vector3(5.4, 0.3, 2.4), "stone", 0.5)
			"tent", "tent_big":
				tall = 2.4
				for s in [-1, 1]: put.call(Vector3(s * w * 0.5, 0, 0), Vector3(0.2, 1.9, d * 0.9), "cloth")
				put.call(Vector3(0, 0, -d * 0.5), Vector3(w, 1.9, 0.2), "cloth")
				put.call(Vector3(0, 2.2, 0), Vector3(w, 0.2, d), "cloth")
			"stable_row", "smithy", "reed_shade":
				tall = 2.9
				if kind != "reed_shade": put.call(Vector3(0, 0, -d * 0.5 + 0.25), Vector3(w, tall, 0.5))
				for s in [-1, 1]: put.call(Vector3(s * (w * 0.5 - 0.3), 0, d * 0.5 - 0.3), Vector3(0.2, tall, 0.2), "wood")
				put.call(Vector3(0, tall, 0), Vector3(w, 0.25, d), "roof")
				if kind == "stable_row": for i in 5: _mark("horse", at + Basis(Vector3.UP, b.yaw) * Vector3(-6.8 + 3.4 * i, 0, 0.2), b.yaw + PI, {"place": b.id})
			"flat_shop":
				tall = 3.0
				put.call(Vector3(0, 0, -d * 0.5 + 0.25), Vector3(w, tall, 0.5))
				for s in [-1, 1]: put.call(Vector3(s * (w * 0.5 - 0.25), 0, 0), Vector3(0.5, tall, d))
				put.call(Vector3(1.0, 0, d * 0.5 - 0.25), Vector3(5.0, 1.0, 0.6), "wood")
				put.call(Vector3(0, tall, 0), Vector3(w, 0.25, d), "roof")
			"palace_wall", "palace_corner":
				tall = 6.0
				put.call(Vector3.ZERO, Vector3(w, tall, d))
			"house_gate":
				for s in [-1, 1]: put.call(Vector3(s * 1.5, 0, 0), Vector3(1.0, 2.7, d * 0.5))
				put.call(Vector3(0, 2.7, 0), Vector3(w, 0.3, d * 0.8), "roof")
				_door(b, 2.0, 2.5)
				_lamp(at + Basis(Vector3.UP, b.yaw) * Vector3(0, 2.3, 2.2), 7.0)
			"palace_gate":
				tall = 8.0
				for s in [-1, 1]: put.call(Vector3(s * 7.75, 0, 0), Vector3(10.5, 5, d))
				put.call(Vector3(0, 5, 0), Vector3(w, 3, d), "wood")
				_door(b, 5.0, 4.8)
				for s in [-1, 1]: _lamp(at + Basis(Vector3.UP, b.yaw) * Vector3(s * 4, 3.4, 7), 9.0)
			"city_gate":
				tall = 10.0
				for s in [-1, 1]: put.call(Vector3(s * 9, 0, 0), Vector3(12, 10, d), "stone")
				put.call(Vector3(0, 6, 0), Vector3(6, 4, d), "stone")
				_door(b, 6.0, 5.8)
				for s in [-1, 1]: _lamp(at + Basis(Vector3.UP, b.yaw) * Vector3(s * 4, 3.4, -8), 9.0)
			"city_wall", "city_wall_open", "city_bastion", "city_corner":
				tall = 10.0
				put.call(Vector3.ZERO, Vector3(w, tall, d), "stone")
				if kind == "city_wall": put.call(Vector3(0, tall, d * 0.5 - 0.3), Vector3(w, 1.4, 0.5), "stone")
			"water_gate":
				tall = 10.0
				# The plan leaves five metres open on either side of the gate. Close them.
				for s in [-1, 1]: put.call(Vector3(s * 10.5, -2, 0), Vector3(9, 12, d), "stone")
				put.call(Vector3(0, 1.2, 0), Vector3(12, 8.8, d), "stone")
				put.call(Vector3(0, -2, 0), Vector3(12, 3.2, 0.3), "wood")
			"city_ramp":
				tall = 10.0
				var long := sqrt(w * w + tall * tall)
				put.call(Vector3(0, tall * 0.5 - 0.42, 0), Vector3(long, 0.4, d), "stone", atan2(tall, w))
				put.call(Vector3(w * 0.5 + 0.9, 0, -1.0), Vector3(2.4, tall - 0.05, d + 2.0), "stone")
			"market_tower":
				tall = 12.0
				for x in [-1, 1]:
					for z in [-1, 1]: put.call(Vector3(x * 4.75, 0, z * 4.75), Vector3(4.5, 6, 4.5))
				put.call(Vector3(0, 6, 0), Vector3(w, 6, d), "wood")
			"pagoda":
				tall = 24.0
				put.call(Vector3.ZERO, Vector3(12, tall, 12), "wood")
			"lookout": _lookout(b, put)
			"watchtower":
				tall = 22.0
				_lookout(b, put, 18.0)
			"bell_pavilion":
				for x in [-1, 1]:
					for z in [-1, 1]: put.call(Vector3(x * 3, 0, z * 3), Vector3(0.4, 3.4, 0.4), "wood")
				put.call(Vector3(0, 3.4, 0), Vector3(w, 0.4, d), "roof")
			"stall_a", "stall_b", "stall_c":
				tall = 2.4
				put.call(Vector3(0, 0, 0.3), Vector3(w * 0.9, 0.85, 0.9), "wood")
				put.call(Vector3(0, tall, 0), Vector3(w, 0.06, d), "cloth")
				_mark("stall", at + Basis(Vector3.UP, b.yaw) * Vector3(0, 0, 1.7), b.yaw + PI)
			"well":
				_mark("well", at, b.yaw)
				put.call(Vector3.ZERO, Vector3(1.4, 0.7, 1.4), "stone")
			"stele": put.call(Vector3.ZERO, Vector3(1.4, 2.6, 0.5), "stone")
			"arch_wood", "arch_stone":
				tall = 6.0
				for s in [-1, 1]: put.call(Vector3(s * w * 0.3, 0, 0), Vector3(0.7, 5, 0.7), "stone")
				put.call(Vector3(0, 5, 0), Vector3(w, 1, 1), "wood")
			"bridge_arch", "bridge_flat":
				tall = 2.2 if kind == "bridge_arch" else 0.5
				var run := (d - 6.0) * 0.5
				put.call(Vector3(0, tall - 0.35, 0), Vector3(w, 0.35, 6.2), "stone")
				for s in [-1, 1]:
					var long := sqrt(run * run + tall * tall)
					var turn := Basis(Vector3.UP, b.yaw - s * PI * 0.5)
					_put(b.id, at + turn * Vector3(-3.0 - run * 0.5, 0, 0), b.yaw - s * PI * 0.5, Vector3(0, tall * 0.5 - 0.36, 0), Vector3(long, 0.35, w), "stone", atan2(tall, run))
				if kind == "bridge_arch":
					for s in [-1, 1]: put.call(Vector3(s * (w * 0.5 - 0.2), tall, 0), Vector3(0.3, 0.9, 6), "stone")
			"quay": put.call(Vector3(0, -3, 0), Vector3(w, 3.0, d), "stone")
			"quay_steps": put.call(Vector3(0, -3, -1), Vector3(w, 3.0, 1), "stone")
	_places[b.id] = {"id": b.id, "kind": kind, "tag": b.tag, "at": at, "yaw": b.yaw, "size": Vector3(w, tall, d)}
	if kind == "quay_steps":
		var out := Basis(Vector3.UP, b.yaw)
		for s in [-1, 1]: _put(b.id, at + out * Vector3(s * 2.0, 0, 1.2), b.yaw + PI * 0.5, Vector3(0, -1.2, 0), Vector3(3.8, 0.25, 4), "stone", atan2(1.9, 3.2))


func _house(put: Callable, w: float, d: float, tall: float, gap: float) -> void:
	var t := 0.3
	put.call(Vector3(0, 0, -d * 0.5 + t), Vector3(w, tall, t))
	for s in [-1, 1]:
		put.call(Vector3(s * (w * 0.5 - t * 0.5), 0, 0), Vector3(t, tall, d - t * 2))
		var side := (w - gap) * 0.5
		var x: float = s * (gap + side) * 0.5
		put.call(Vector3(x, 0, d * 0.5 - t), Vector3(side, 1.0, t), "wood")
		put.call(Vector3(x, 1.0, d * 0.5 - t), Vector3(side, 1.3, 0.05), "paper")
		put.call(Vector3(x, 2.3, d * 0.5 - t), Vector3(side, tall - 2.3, t), "wood")
	if tall > 2.4: put.call(Vector3(0, 2.4, d * 0.5 - t), Vector3(gap, tall - 2.4, t), "wood")
	put.call(Vector3(0, tall, 0), Vector3(w + 0.8, 0.35, d + 0.8), "roof")


func _lookout(b: Dictionary, put: Callable, high := 8.0) -> void:
	_decks = maxf(_decks, high)
	for x in [-1, 1]:
		for z in [-1, 1]: put.call(Vector3(x * 2.9, 0, z * 2.9), Vector3(0.35, high + 3.0, 0.35), "wood")
	put.call(Vector3(0, high - 0.25, 0), Vector3(6.4, 0.25, 6.4), "wood")
	put.call(Vector3(0, high, -3.1), Vector3(6.4, 0.9, 0.12), "wood")
	for s in [-1, 1]:
		put.call(Vector3(s * 3.1, high, 0), Vector3(0.12, 0.9, 6.2), "wood")
		put.call(Vector3(s * 2.0, high, 3.1), Vector3(2.3, 0.9, 0.12), "wood")
	put.call(Vector3(0, high + 3.0, 0), Vector3(7.4, 0.3, 7.4), "roof")
	var turn := Basis(Vector3.UP, b.yaw)
	_mark("ladder", _v(b.at) + turn * Vector3(0, 0, 3.55), b.yaw, {"height": high, "place": b.id})
	put.call(Vector3(0, 0, 3.22), Vector3(0.6, high, 0.06), "wood")


func _door(b: Dictionary, width: float, height: float) -> void:
	var at := _v(b.at)
	var leaves: Array[Node3D] = []
	for s in [-1, 1]:
		var hinge := Node3D.new()
		hinge.transform = Transform3D(Basis(Vector3.UP, b.yaw), at + Basis(Vector3.UP, b.yaw) * Vector3(s * width * 0.5, 0, 0))
		add_child(hinge)
		if DisplayServer.get_name() != "headless":
			var m := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(width * 0.5, height, 0.1)
			box.material = _paint(HUE.wood)
			m.mesh = box
			m.position = Vector3(-s * width * 0.25, height * 0.5, 0)
			hinge.add_child(m)
		leaves.append(hinge)
	doors.append({"id": b.id, "tag": b.tag, "at": at, "yaw": b.yaw, "width": width, "height": height, "leaves": leaves})


func _prop(p: Dictionary) -> void:
	var at := _v(p.at)
	match p.name:
		"hay_cart":
			_put(p.name, at, p.yaw, Vector3(0, 0.5, 0), Vector3(1.3, 0.9, 2.2), "straw")
		"jar_large", "wooden_barrel", "firewood", "sacks":
			_put(p.name, at, p.yaw, Vector3.ZERO, Vector3(0.9, 0.95, 0.9), "wood")
		"garden_rock", "stone_lion_l", "stone_lion_r", "bronze_vat", "incense_burner":
			_put(p.name, at, p.yaw, Vector3.ZERO, Vector3(1.1, 1.5, 1.1), "stone")
			if p.name == "incense_burner": _mark("pray", at + Vector3(0, 0, 1.4), 0.0)
		"weapon_rack", "target_butt", "notice_board":
			_put(p.name, at, p.yaw, Vector3.ZERO, Vector3(1.6, 1.6, 0.4), "wood")
			if p.name == "notice_board": _mark("notice", at + Vector3(0, 0, 0.8), 0.0)
		"war_drum":
			_put(p.name, at, p.yaw, Vector3(0, 0.4, 0), Vector3(0.9, 1.3, 0.9), "wood")
			_mark("drum", at, p.yaw)
		"lantern_post": _lamp(at + Vector3(0, 2.6, 0), 8.0)
		"stone_lantern": _lamp(at + Vector3(0, 1.2, 0), 6.0)
		"lantern_string":
			for k in 3: _lamp(at.lerp(_v(p.to), 0.2 + 0.3 * k), 8.5)


func _lamp(at: Vector3, reach: float) -> void:
	var cell := Vector2i(floori(at.x / 10.0), floori(at.z / 10.0))
	if not _lamp_grid.has(cell): _lamp_grid[cell] = []
	_lamp_grid[cell].append(lamps.size())
	lamps.append({"at": at, "lit": true, "reach": reach})


func _solids() -> void:
	var bodies := {}
	for b in _boxes:
		var key: String = b.id + b.stuff
		if not bodies.has(key):
			var body := StaticBody3D.new()
			body.collision_layer = 1
			body.collision_mask = 0
			body.set_meta("stuff", b.stuff)
			bodies[key] = body
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = b.size
		shape.shape = box
		shape.transform = b.at
		bodies[key].add_child(shape)
	for body: Node in bodies.values(): add_child(body)
	if DisplayServer.get_name() == "headless": return
	for stuff: String in HUE:
		var these := _boxes.filter(func(b: Dictionary) -> bool: return b.stuff == stuff)
		if these.is_empty(): continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		var cube := BoxMesh.new()
		cube.material = _paint(HUE[stuff])
		many.mesh = cube
		many.instance_count = these.size()
		for i in these.size(): many.set_instance_transform(i, these[i].at * Transform3D(Basis.from_scale(these[i].size), Vector3.ZERO))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		add_child(node)


func _paint(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	return m


func _light() -> void:
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 140.0
	add_child(_sun)
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color("8793a8")
	_env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var holder := WorldEnvironment.new()
	holder.environment = _env
	add_child(holder)
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(306, 12)
	plane.material = _paint(HUE.water)
	water.mesh = plane
	water.position = Vector3(0, -1.1, 90)
	add_child(water)
	for lamp in lamps:
		var light := OmniLight3D.new()
		light.position = lamp.at
		light.omni_range = lamp.reach
		light.light_color = Color("ffb066")
		light.light_energy = 0.7
		light.distance_fade_enabled = true
		light.distance_fade_begin = 60.0
		add_child(light)
		lamp.node = light


# --------------------------------------------------------------- navigation

func _bake() -> void:
	var mesh := NavigationMesh.new()
	mesh.cell_size = 0.2
	mesh.cell_height = 0.2
	mesh.agent_radius = 0.4
	mesh.agent_height = 1.8
	mesh.agent_max_climb = 0.4
	mesh.agent_max_slope = 38.0
	mesh.region_min_size = 20.0
	# As far as the town's own map goes, see tools/navigate.gd.
	var within: Rect2 = Places.box(site.baked)
	mesh.filter_baking_aabb = AABB(Vector3(within.position.x, -2.2, within.position.y), Vector3(within.size.x, maxf(14.5, _decks + 4.2), within.size.y))
	var source := NavigationMeshSourceGeometryData3D.new()
	for b in _boxes: source.add_faces(_faces(b.size), b.at)
	if not site.streets: source.add_faces(country.around(within.grow(6.0)), Transform3D.IDENTITY)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	navigation_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(navigation_map, 0.2)
	NavigationServer3D.map_set_cell_height(navigation_map, 0.2)
	NavigationServer3D.map_set_active(navigation_map, true)
	NavigationServer3D.map_set_use_async_iterations(navigation_map, false)
	NavigationServer3D.map_set_edge_connection_margin(navigation_map, 1.4)
	for each: NavigationMesh in [mesh] + ([load(site.outside)] if site.outside != "" and ResourceLoader.exists(site.outside) else []):
		var region := NavigationServer3D.region_create()
		NavigationServer3D.region_set_map(region, navigation_map)
		NavigationServer3D.region_set_use_async_iterations(region, false)
		NavigationServer3D.region_set_navigation_mesh(region, each)
		_regions.append(region)
	_rooms_ways = Country.rooms(plan, navigation_map)


# The six sides, and floors inside a thick box so that no path is laid in it.
static func _faces(size: Vector3) -> PackedVector3Array:
	var h := size * 0.5
	var out := PackedVector3Array()
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void: out.append_array([a, b, c, a, c, d])
	quad.call(Vector3(-h.x, h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z))
	for s in [-1.0, 1.0]:
		quad.call(Vector3(-h.x, -h.y, s * h.z), Vector3(h.x, -h.y, s * h.z), Vector3(h.x, h.y, s * h.z), Vector3(-h.x, h.y, s * h.z))
		quad.call(Vector3(s * h.x, -h.y, -h.z), Vector3(s * h.x, -h.y, h.z), Vector3(s * h.x, h.y, h.z), Vector3(s * h.x, h.y, -h.z))
	if minf(size.x, size.z) > 1.0:
		var y := -h.y + 0.5
		while y < h.y:
			quad.call(Vector3(-h.x, y, h.z), Vector3(h.x, y, h.z), Vector3(h.x, y, -h.z), Vector3(-h.x, y, -h.z))
			y += 1.2
	return out


func _exit_tree() -> void:
	if not _sun.is_inside_tree() and _sun.get_parent() == null: _sun.queue_free()
	if navigation_map.is_valid():
		for rid in _regions + _rooms_ways: NavigationServer3D.free_rid(rid)
		NavigationServer3D.free_rid(navigation_map)
		navigation_map = RID()
