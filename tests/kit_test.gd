extends SceneTree
## Checks every building file against the contract in docs/ARCHITECTURE.md, then
## walks a player-sized capsule through every door and up every stair.
##   tools/godot.sh --headless --script res://tests/kit_test.gd [-- type ...]
const DIR := "res://art/city"
const Places := preload("res://places/places.gd")
const SIZE := {  # footprints the plan counts on, frontage by depth
	"shop_a": [10.5, 8], "shop_b": [10.5, 9], "shop_c": [17, 10], "shop_d": [5, 9], "house_main": [11, 7.5], "house_wing": [9, 5],
	"house_gate": [4, 4], "house_poor": [8, 5], "hall_yamen": [20, 12], "hall_temple": [22, 15], "bell_pavilion": [8, 8], "pagoda": [16, 16],
	"hall_throne": [56, 40], "palace_side": [24, 10], "palace_gate": [26, 12], "library": [19, 11], "barracks": [26, 8], "mansion": [19, 11],
	"warehouse": [18, 10], "market_tower": [14, 14], "lookout": [6.6, 6.6], "watchtower": [6.6, 6.6], "stall_a": [4, 2], "stall_b": [4, 2], "stall_c": [4, 2], "well": [2, 2],
	"stele": [1.6, 1], "city_wall": [10, 6], "city_wall_open": [10, 6], "city_bastion": [12, 6], "city_corner": [14, 14], "city_gate": [30, 14], "city_ramp": [24, 4],
	"water_gate": [30, 7], "arch_wood": [18, 3], "arch_stone": [10, 2], "bridge_arch": [14, 24], "bridge_flat": [4, 16], "quay": [8, 1], "quay_steps": [8, 3],
	"yard_wall": [4, 0.5], "palace_wall": [8, 1.2], "palace_corner": [1.4, 1.4], "yard_corner": [0.6, 0.6], "yard_wall_end": [0.6, 0.6],
	"shelter_1": [5, 4], "shelter_2": [9, 8],
	"farmhouse": [10.2, 6.2], "mud_wall": [4, 0.5], "mud_corner": [0.7, 0.7], "farm_gate": [4, 1.2], "field_shrine": [1.9, 1.6], "levy_bar": [6, 1], "haystack": [3, 3], "corn_rack": [3.6, 0.8],
	"grave": [3.1, 3.6], "grave_posts": [4, 0.3], "ruin": [8.2, 6.2], "cave": [10.5, 8], "kiln": [8, 5], "landing": [3, 7],
	"fort_wall": [10, 6.4], "fort_wall_open": [10, 6.4], "fort_bastion": [10, 8.4], "fort_corner": [12, 12], "fort_ramp": [26, 4.8], "fort_gate": [30, 14], "earth_wall": [8, 2], "earth_corner": [3, 3], "earth_gate": [16, 6],
	"flat_house": [9, 6.4], "flat_tall": [11, 6.8], "flat_shop": [8, 7], "flat_row": [18, 6.2], "stable_row": [18, 5.6], "smithy": [9, 6.4], "cells": [17, 8], "beacon": [8.2, 8.2], "long_wall": [8, 2.3], "tent": [6.6, 5.6], "tent_big": [10.5, 10.5], "reed_shade": [6, 4],
	"opera_stage": [12, 10], "opera_side": [16, 4.4], "archive_hall": [22, 11], "tenement": [9, 6.6], "roof_plank": [1.2, 5.6], "roof_deck": [3.6, 3.6], "pier": [4, 12], "ship_river": [4.8, 21], "ship_grain": [4, 16], "harbour_crane": [3, 8.6], "shop_e": [10.5, 9], "covered_way": [8, 3],
	"palace_hall": [26, 20.6], "palace_rooms": [26, 20.6], "palace_row": [24, 6.6], "palace_door": [9, 4.6], "sky_tower": [22, 24], "drain_wall": [10, 6], "drain_cover": [6, 3], "drain_steps": [2.4, 5]}
const ROOMS := ["shop_c", "hall_yamen", "hall_temple", "pagoda", "hall_throne", "library", "barracks", "mansion", "warehouse", "shelter_1", "shelter_2", "farmhouse", "flat_house", "flat_house_2", "flat_house_3", "flat_tall", "flat_shop", "flat_shop_2", "flat_shop_3", "flat_shop_4", "flat_row", "cells", "tent", "tent_big", "opera_stage", "archive_hall", "ship_river", "ship_grain", "shop_e", "palace_hall", "palace_rooms", "palace_row"]
## Ways a player must be able to walk, as points on the plan; height follows the ground.
const WALKS := {
	"hall_throne": [[Vector3(4.5, 0, 24), Vector3(4.5, 0, 10.5), Vector3(0, 0, 10.5), Vector3(0, 0, 4)]],
	"hall_temple": [[Vector3(0, 0, 11), Vector3(0, 0, 3.6)]],
	"hall_yamen": [[Vector3(0, 0, 9), Vector3(0, 0, 0)]],
	"pagoda": [[Vector3(0, 0, 11), Vector3(0, 0, 2.6)]],
	"bridge_arch": [[Vector3(0, 0, -13), Vector3(0, 0, 13)], [Vector3(5.5, 0, 13), Vector3(5.5, 0, -13)]],
	"bridge_flat": [[Vector3(0, 0, -9), Vector3(0, 0, 9)]],
	"market_tower": [[Vector3(0, 0, -9), Vector3(0, 0, 9)], [Vector3(-9, 0, 0), Vector3(9, 0, 0)]],
	"palace_gate": [[Vector3(0, 0, 9), Vector3(0, 0, -9)], [Vector3(7.6, 0, 9), Vector3(7.6, 0, -9)], [Vector3(-7.6, 0, 9), Vector3(-7.6, 0, -9)]],
	"farmhouse": [[Vector3(0.15, 0, 5), Vector3(0.15, 0, 0)]],
	"farm_gate": [[Vector3(0, 0, 3), Vector3(0, 0, -3)]],
	"ruin": [[Vector3(0, 0, 5.5), Vector3(0, 0, 0)]],
	"cave": [[Vector3(0, 0, 5), Vector3(0, 0, -1)]],
	"city_gate": [[Vector3(0, 0, 10), Vector3(0, 0, -10)]],
	"house_gate": [[Vector3(0, 0, 4), Vector3(0, 0, -4)]],
	"arch_wood": [[Vector3(0, 0, 4), Vector3(0, 0, -4)], [Vector3(6.1, 0, 4), Vector3(6.1, 0, -4)]],
	"arch_stone": [[Vector3(0, 0, 4), Vector3(0, 0, -4)]],
	"quay_steps": [[Vector3(3.6, 0, 0.8), Vector3(0, 0, 0.8), Vector3(-3.6, 0, 0.8)]],
	"bell_pavilion": [[Vector3(0, 0, 7), Vector3(0, 0, 2.4)]],
	"fort_gate": [[Vector3(0, 0, 10), Vector3(0, 0, -10)]], "earth_gate": [[Vector3(0, 0, 6), Vector3(0, 0, -6)]],
	"fort_ramp": [[Vector3(-14.4, 0, 0), Vector3(11, 0, 0)]],
	"flat_house": [[Vector3(0.6, 0, 5), Vector3(0.6, 0, 0.6)]], "flat_house_2": [[Vector3(-1, 0, 5), Vector3(-1, 0, 0.4)], [Vector3(4.4, 0, 5), Vector3(4.4, 0, -2.2), Vector3(2, 0, -1.6)]],
	"flat_house_3": [[Vector3(-1.6, 0, 7), Vector3(-1.6, 0, 1)]], "flat_tall": [[Vector3(-0.8, 0, 5), Vector3(-0.8, 0, 1)], [Vector3(5.6, 0, 5), Vector3(5.6, 0, -2.4), Vector3(3.4, 0, -1.8)]],
	"flat_shop": [[Vector3(-2.65, 0, 6), Vector3(-2.65, 0, 1)]], "flat_row": [[Vector3(-6, 0, 6), Vector3(-6, 0, 1)], [Vector3(0, 0, 6), Vector3(0, 0, 1)], [Vector3(6, 0, 6), Vector3(6, 0, 1)]],
	"stable_row": [[Vector3(-3.3, 0, 5), Vector3(-3.3, 0, 0.6)]], "smithy": [[Vector3(2.4, 0, 6), Vector3(1.6, 0, 0.6)]], "cells": [[Vector3(-6, 0, 6), Vector3(-6, 0, 0.3), Vector3(-1.2, 0, 0.3), Vector3(5.6, 0, 0.6)], [Vector3(-1.5, 0, 0.6), Vector3(-1.5, 0, -1.4)]],
	"palace_hall": [[Vector3(0, 0, 11.5), Vector3(0, 0, 6), Vector3(0, 0, 0.5)], [Vector3(0, 0, -11.5), Vector3(0, 0, -7)]], "palace_rooms": [[Vector3(0, 0, 11.5), Vector3(0, 0, 1), Vector3(-3.4, 0, 1), Vector3(-3.4, 0, -3.4), Vector3(0, 0, -4.6), Vector3(0, 0, -7)]],
	"palace_row": [[Vector3(0, 0, 5), Vector3(0, 0, 0.6), Vector3(-4, 0, 0.6)]], "palace_door": [[Vector3(0, 0, 4), Vector3(0, 0, -4)]], "sky_tower": [[Vector3(-3.2, 0, 12), Vector3(10, 0, 12), Vector3(10, 0, 9.6)]], "drain_steps": [[Vector3(0, 0, -2), Vector3(0, 0, 2.3)]],
	"opera_stage": [[Vector3(3.3, 0, -9), Vector3(3.2, 0, -4.4), Vector3(3.1, 0, -2.6), Vector3(2.75, 0, -1.6), Vector3(2.75, 0, 1), Vector3(0, 0, 2.6)], [Vector3(9, 0, 3.1), Vector3(4, 0, 3.1)]],
	"opera_side": [[Vector3(6.6, 0, 3), Vector3(7.1, 0, -1), Vector3(2.2, 0, -1), Vector3(0, 0, 0.8), Vector3(-6.4, 0, 0.8)]], "archive_hall": [[Vector3(0, 0, 9), Vector3(0, 0, -0.7), Vector3(8, 0, -0.7)]],
	"tenement": [[Vector3(3.7, 0, 5), Vector3(3.7, 0, 2.5), Vector3(-0.6, 0, 2.5), Vector3(-3, 0, 2.5)]], "pier": [[Vector3(0, 0, -6), Vector3(0, 0, 5.6)]], "covered_way": [[Vector3(-3.9, 0, 0), Vector3(3.9, 0, 0)]],
	"tent": [[Vector3(0.7, 0, 5), Vector3(0.7, 0, 0)]], "tent_big": [[Vector3(0, 0, 7), Vector3(0, 0, 1.4)]],
}
## Where the last step should end, in height.
const TOPS := {"hall_throne": 4.5, "fort_ramp": 9.0}

var bad := 0
var bytes := 0
var body: StaticBody3D
var capsule := CapsuleShape3D.new()

func _initialize(): run.call_deferred()

func say(type: String, what: String):
	bad += 1
	print("  FAIL ", type, ": ", what)

func run():
	capsule.radius = 0.32; capsule.height = 1.86
	var asked := OS.get_cmdline_user_args()
	var all: Array[String] = []
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".json"): all.append(f.get_basename())
		if f.ends_with(".glb") or f.ends_with(".json"): bytes += FileAccess.get_file_as_bytes(DIR.path_join(f)).size() if asked.is_empty() else 0
	for t in SIZE:
		if not all.has(t): say(t, "is missing")
	for t in all:
		if asked.is_empty() or t in asked: await check(t)
	if asked.is_empty():
		print("%d types, %.1f MB" % [all.size(), bytes / 1e6])
		# What counts on the card is what one place uses at a time, not what they use between them.
		for place: String in Places.all():
			var used := {}
			for b: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(Places.row(place).plan)).buildings: used[b.type] = true
			var much := 0
			for t: String in used: much += FileAccess.get_file_as_bytes(DIR.path_join(t + ".glb")).size()
			print("  %s: %d types, %.1f MB" % [place, used.size(), much / 1e6])
			if much > 188743680: say(place, "over 180 MB")
	print("KIT ", "OK" if bad == 0 else "%d FAILED" % bad)
	quit(1 if bad else 0)

func check(type: String):
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR.path_join(type + ".json")))
	var doc := GLTFDocument.new(); var state := GLTFState.new()
	if doc.append_from_file(ProjectSettings.globalize_path(DIR.path_join(type + ".glb")), state, 8) != OK: say(type, "does not load"); return
	var node := doc.generate_scene(state)
	var mesh := node.find_child("mesh", true, false) as MeshInstance3D; var solid := node.find_child("solid", true, false) as MeshInstance3D
	if not mesh or not solid: say(type, "no mesh or no solid"); node.free(); return
	if mesh.mesh.surface_get_material(0).resource_name != "surface": say(type, "surface 0 is not surface")
	if mesh.mesh.get_surface_count() > 1 and mesh.mesh.surface_get_material(1).resource_name != "paper": say(type, "surface 1 is not paper")
	var a := mesh.mesh.surface_get_arrays(0)
	for k in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
		if a[k] == null or a[k].is_empty(): say(type, "surface lacks array %d" % k)
	for i in range(0, a[Mesh.ARRAY_NORMAL].size(), 997):
		if absf(a[Mesh.ARRAY_NORMAL][i].length() - 1.0) > 0.05: say(type, "normals are off"); break
	for key in ["size", "boxes", "rooms", "lanterns", "lamps", "doors", "marks"]:
		if not info.has(key): say(type, "json lacks " + key)
	for m in info.marks:
		if not (m.has("kind") and m.has("at") and m.has("yaw")): say(type, "a mark is incomplete")
		if m.kind == "ladder" and not m.has("height"): say(type, "ladder without height")
	# Size, against the plan, eaves and steps allowed.
	var base := type if SIZE.has(type) else type.left(type.rfind("_"))
	var want: Array = SIZE[base]
	for i in 2:
		var is_: float = info.size[0 if i == 0 else 2]
		if is_ < want[i] * 0.8 - 0.2 or is_ > want[i] + maxf(4.6, want[i] * 0.35): say(type, "%s is %.1f m, plan has %.1f" % ["front" if i == 0 else "depth", is_, want[i]])
	if type in ROOMS and info.rooms.is_empty(): say(type, "has no rooms")
	# Leaves hang where the json says.
	for i in info.doors.size():
		var l := node.find_child("door_%d_l" % i, true, false) as Node3D
		if not l: say(type, "door %d has no left leaf" % i); continue
		var d: Dictionary = info.doors[i]
		var hinge: Vector3 = Vector3(d.at[0], d.at[1], d.at[2]) - Vector3(cos(d.yaw), 0, -sin(d.yaw)) * (d.width * 0.5)
		if l.position.distance_to(hinge) > 0.02: say(type, "door %d hinge is off by %.2f" % [i, l.position.distance_to(hinge)])
		if d.width < 0.9 or d.height < 1.95: say(type, "door %d is %.2f by %.2f" % [i, d.width, d.height])
	# Solid: every edge used once each way.
	var faces := solid.mesh.get_faces()
	var edges := {}
	for i in range(0, faces.size(), 3):
		for j in 3:
			var e := [faces[i + j].snappedf(0.001), faces[i + (j + 1) % 3].snappedf(0.001)]
			edges[e] = edges.get(e, 0) + 1
	var open := 0
	for e in edges:
		if edges.get([e[1], e[0]], 0) != edges[e]: open += 1
	if open: say(type, "solid has %d open edges" % open)
	# A body to walk on, with ground beneath.
	body = StaticBody3D.new()
	var hold := CollisionShape3D.new(); var shape := ConcavePolygonShape3D.new(); shape.set_faces(faces); shape.backface_collision = true; hold.shape = shape
	body.add_child(hold)
	var floor_ := CollisionShape3D.new(); var slab := BoxShape3D.new(); slab.size = Vector3(200, 1, 200); floor_.shape = slab; floor_.position.y = -0.5
	if not (type.begins_with("quay") or type.begins_with("bridge") or type == "water_gate"): body.add_child(floor_)
	else:
		floor_.free()
		for s in [-1, 1]:                             # banks either side of the water
			if type.begins_with("quay") and s > 0: continue
			var land := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(200, 1, 40); land.shape = b; land.position = Vector3(0, -0.5, s * (20 + (0 if type.begins_with("quay") else 6))); body.add_child(land)
	root.add_child(body)
	await physics_frame
	await physics_frame
	for i in info.doors.size():
		var d: Dictionary = info.doors[i]
		var at := Vector3(d.at[0], d.at[1], d.at[2]); var out := Vector3(sin(d.yaw), 0, cos(d.yaw))
		walk(type, "door %d" % i, [at + out * 0.9, at - out * 0.75], at.y + 0.3)
	for w in WALKS.get(type, []): walk(type, "way", w, 0.6, TOPS.get(type, -99.0))
	if type == "city_ramp":
		walk(type, "stair", [Vector3(-13, 0, -0.3), Vector3(10.2, 0, -0.3), Vector3(10.2, 0, -2.6)], 0.4, 10.3)
	for s in info.get("stairs", []): walk(type, "stair", [Vector3(s.at[0], 0, s.at[2]), Vector3(s.to[0], 0, s.to[2])], s.at[1] + 0.3, s.to[1])
	body.free(); node.free()

func blocked(p: Vector3) -> String:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = capsule; q.transform.origin = p + Vector3.UP * (0.93 + 0.02); q.margin = 0.0
	return "" if root.world_3d.direct_space_state.intersect_shape(q, 1).is_empty() else "blocked"

func fall(p: Vector3, down := 1.2) -> float:
	## How low the capsule sinks from p, stopping on what holds it.
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = capsule; q.transform.origin = p + Vector3.UP * 0.95; q.motion = Vector3.DOWN * down; q.margin = 0.0
	return p.y - down * root.world_3d.direct_space_state.cast_motion(q)[0]

func walk(type: String, name: String, points: Array, y: float, top := -99.0):
	## Steps of six centimetres, up to 0.4 m of climb each, as the player moves.
	var p: Vector3 = points[0]; p.y = fall(Vector3(p.x, y, p.z), 3.0)
	for i in range(1, points.size()):
		var to: Vector3 = points[i]
		var n := int(ceilf(Vector2(to.x - p.x, to.z - p.z).length() / 0.06)); var from := p
		for k in n:
			var next := Vector3(lerpf(from.x, to.x, (k + 1.0) / n), p.y, lerpf(from.z, to.z, (k + 1.0) / n))
			var lift := 0.0
			while lift <= 0.4 and blocked(next + Vector3.UP * lift) != "": lift += 0.05
			if lift > 0.4: say(type, "%s: stuck at (%.2f, %.2f, %.2f)" % [name, next.x, next.y, next.z]); return
			next.y = fall(next + Vector3.UP * lift, lift + 0.45); p = next
	if top > -90 and absf(p.y - top) > 0.35: say(type, "%s ends at height %.2f, not %.2f" % [name, p.y, top])
