extends SceneTree
## The land outside the walls: that it meets the town without a step, that
## every place is there and can be walked to, that legs like the player's get
## there, and that each ledge sees what a rifle is taken there for. In the
## greybox, or in the real city with `-- world`.
var failures := 0
var w: Node3D
var space: PhysicsDirectSpaceState3D

const PLACES := ["farm_house", "farm_yard", "farm_gate", "farm_well", "farm_field", "farm_store", "hamlet", "levy_post", "roadside_shrine", "south_road", "ferry",
	"storm_field", "hermitage", "graves"]
const PERCHES := ["thunder_rock", "eagle_ledge", "farm_ledge", "kiln_knoll", "west_wood", "grave_hill"]
## What each must see: a place and an offset in its own frame, or a point.
const SEES := {
	"thunder_rock": [["throne", Vector3(0, 1.2, 28)], ["", Vector3(161, 1.2, 0)]],
	"eagle_ledge": [["command_hall", Vector3(0, 1.2, 15)], ["", Vector3(150, 11, 20)]],
	"farm_ledge": [["farm_yard", Vector3(0, 1.2, 0)], ["farm_yard", Vector3(-6, 1.2, 6)], ["farm_yard", Vector3(8, 1.2, 8)], ["farm_yard", Vector3(0, 1.2, 9)], ["farm_gate", Vector3(0, 1.2, 9)]],
	"kiln_knoll": [["salt_store_111", Vector3(0, 1.2, 7.5)], ["levy_post", Vector3(0, 1.2, 0)], ["", Vector3(161, 1.2, 0)]],
	"west_wood": [["pond_pavilion", Vector3(0, 1.7, 0)], ["temple_gate", Vector3(0, 1.2, 3.5)]],
	"grave_hill": [["", Vector3(0, 1.2, 181)], ["", Vector3(0, 1.2, 112)]],
}


func _initialize() -> void: call_deferred("run")


func check(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ", what)
	if not ok: failures += 1


func at_place(id: String, off: Vector3) -> Vector3:
	if id == "": return off
	var p: Dictionary = w.place(id)
	return p.at + Basis(Vector3.UP, p.yaw) * off


func way(a: Vector3, b: Vector3) -> PackedVector3Array:
	var ask := NavigationPathQueryParameters3D.new()
	ask.map = w.navigation_map
	ask.start_position = a
	ask.target_position = b
	ask.path_search_max_polygons = 0
	var got := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(ask, got)
	return got.path


func ray(a: Vector3, b: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))


func run() -> void:
	var real := OS.get_cmdline_user_args().has("world")
	w = (load("res://world/world.gd" if real else "res://tests/greybox.gd") as GDScript).new()
	root.add_child(w)
	for i in 3: await physics_frame
	space = w.get_world_3d().direct_space_state
	_seams(real)
	for id: String in PLACES + PERCHES:
		var p: Dictionary = w.place(id)
		check(not p.is_empty(), id + " is a place")
		if p.is_empty(): continue
		if id != "ferry": check(absf(p.at.y - w.country.height(p.at.x, p.at.z)) < 0.35, "%s lies on the ground" % id)
	_ways()
	_sights(real)
	await _legs()
	quit(1 if failures else 0)


## Along the town's edge and across the squares: no hole, no step over 5 cm.
func _seams(real: bool) -> void:
	var worst := 0.0
	var holes := 0
	var n := 0
	var edge: Array = [[Vector2(190, -210), Vector2(190, 210), Vector2(1, 0)], [Vector2(-190, -210), Vector2(-190, 210), Vector2(-1, 0)], [Vector2(-190, 210), Vector2(190, 210), Vector2(0, 1)], [Vector2(-190, -210), Vector2(190, -210), Vector2(0, -1)]]
	for e: Array in edge:
		var steps := int((e[1] as Vector2).distance_to(e[0]) / 0.7)
		for i in range(1, steps):
			var p: Vector2 = (e[0] as Vector2).lerp(e[1], float(i) / steps)
			var tops := []
			for d: float in [-0.12, -0.02, 0.02, 0.12]:
				var q: Vector2 = p + (e[2] as Vector2) * d
				var hit := ray(Vector3(q.x, 3, q.y), Vector3(q.x, -3, q.y))
				if hit: tops.append(hit.position.y)
				else:
					holes += 1
					if holes < 6: print("  nothing under ", q)
			n += 1
			if tops.size() == 4: worst = maxf(worst, tops.max() - tops.min())
	check(holes == 0, "no hole along the town's edge, %d places" % n)
	check(worst < 0.05, "the step there is %.3f m at most" % worst)
	var off := 0.0
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	var lost := 0
	for i in 3000:
		var x := dice.randf_range(-447, 639)
		var z := dice.randf_range(-511, 447)
		if i % 3 == 0: x = roundf(x / 64.0) * 64.0 + dice.randf_range(-0.02, 0.02)
		if not w.country.has(Vector3(x, 0, z)) or absf(x) < 200.0 and absf(z) < 215.0: continue
		var g: float = w.country.height(x, z)
		var hit := ray(Vector3(x, g + 0.6, z), Vector3(x, g - 0.6, z))
		if not hit: lost += 1
		elif not real: off = maxf(off, absf(hit.position.y - g))
	check(lost == 0, "ground under every one of 3000 places (%d without)" % lost)
	if not real: check(off < 0.75, "contact and height() differ by %.2f m at most, things on the ground included" % off)


func _ways() -> void:
	var yard: Vector3 = w.place("farm_yard").at
	var goals := {"the market": Vector3(30, 0, 0), "the south gate": Vector3(0, 0, 150)}
	for id: String in PLACES + PERCHES:
		goals[id] = w.place(id).at
	for m: Dictionary in w.marks("perch"): goals["the mark at " + m.id] = m.at
	for name: String in goals:
		var path := way(yard, goals[name])
		var gap := path[-1].distance_to(goals[name]) if not path.is_empty() else 999.0
		check(gap < (3.2 if name in ["farm_well", "farm_store", "ferry"] else 1.5), "from the farm to %s, ending %.1f m off" % [name, gap])


func _sights(real: bool) -> void:
	for m: Dictionary in w.marks("perch"):
		check(ray(m.at + Vector3(0, 1.9, 0), m.at + Vector3(0, 0.12, 0)).is_empty(), "%s: room to kneel" % m.id)
		for row: Array in SEES[m.id]:
			var to := at_place(row[0], row[1])
			var best := {}
			var clear := false
			# Kneeling anywhere on the flat of it.
			for back: float in [0.0, 0.3, -0.3]:
				var eye: Vector3 = m.at + Vector3(sin(m.yaw), 0, cos(m.yaw)) * back + Vector3(0, 1.0, 0)
				var hit := ray(eye, to)
				if hit.is_empty() or hit.position.distance_to(to) < 0.4: clear = true
				elif best.is_empty(): best = hit
			check(clear, "%s sees %s %s at %.0f m%s" % [m.id, row[0], row[1], (m.at as Vector3).distance_to(to), "" if clear else ", but for something at %s" % best.position])


## The player's legs: a capsule of 0.32 by 1.8 m that floats up nothing over 48 degrees.
func _legs() -> void:
	var body := CharacterBody3D.new()
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	body.add_child(shape)
	body.collision_layer = 0
	body.collision_mask = 1
	body.floor_max_angle = deg_to_rad(48.0)
	body.floor_snap_length = 0.4
	root.add_child(body)
	var legs := [["farm_yard", "hermitage"], ["hermitage", "thunder_rock"], ["thunder_rock", "eagle_ledge"], ["farm_yard", "farm_ledge"], ["hamlet", "kiln_knoll"], ["south_road", "grave_hill"],
		["eagle_ledge", "west_wood"], ["farm_yard", "storm_field"], ["levy_post", "farm_field"], ["farm_gate", "graves"], ["farm_yard", "east_gate"], ["farm_yard", "farm_house"]]
	for leg: Array in legs:
		var from: Vector3 = w.place(leg[0]).at
		var to: Vector3 = w.place(leg[1]).at
		var path := way(from, to)
		body.global_position = path[0] + Vector3(0, 0.3, 0)
		body.velocity = Vector3.ZERO
		var took := 0
		var stuck := 0
		var fell := false
		var i := 1
		var last := body.global_position
		while i < path.size() and took < 60 * 500:
			var d := path[i] - body.global_position
			d.y = 0.0
			if d.length() < 0.35:
				i += 1
				continue
			d = d.normalized() * 4.6
			body.velocity = Vector3(d.x, body.velocity.y - 9.8 / 60.0 if not body.is_on_floor() else -0.5, d.z)
			body.move_and_slide()
			took += 1
			if took % 60 == 0:
				if body.global_position.distance_to(last) < 0.4: stuck += 1
				last = body.global_position
				if stuck > 2: break
			if body.global_position.y < w.country.height(body.global_position.x, body.global_position.z) - 1.0 and w.country.has(body.global_position):
				fell = true
				break
		var gap := Vector2(body.global_position.x - to.x, body.global_position.z - to.z).length()
		check(gap < 1.8 and not fell, "legs from %s to %s in %.0f s, %.1f m off%s" % [leg[0], leg[1], took / 60.0, gap, "" if gap < 1.8 else " at %s" % body.global_position])
		await physics_frame
	body.free()
