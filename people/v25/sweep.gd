extends RefCounted
## The primary opponent belongs to the input controller. For a wheel,
## leg sweep or pair of blades, let the part actually passing a second
## fighter determine whether, where and when they are struck.
const FLAT := Vector3(1,0,1)
const Y := Vector3.UP
var live: bool = false
var take: int = -1
var move: String = ""
var sharp: bool = false
var radius: float = .0
var harm: float = .0
var previous: Array[Vector3] = []
var _next_buf: Array[Vector3] = []
var met: Dictionary = {}

func clear() -> void:
	live = false
	previous.clear()
	met.clear()

func enter(body, target, strength: float, distance: float) -> void:
	clear()
	if not is_instance_valid(target): return
	move = body._flow.form
	if move != "twin" and move != "spin" and move != "sweep_low": return
	live = true
	sharp = move == "twin"
	take = body._flow.count
	met[target.get_instance_id()] = true
	radius = distance
	harm = strength * .7

func _fill_endpoints(body, points: Array[Vector3]) -> void:
	points.clear()
	var world: Transform3D = body._world()
	if sharp:
		var weapon_r: Transform3D = world * body._grip("R")
		var edge_r: Vector3 = weapon_r.basis.y * .775
		points.append(weapon_r.origin + edge_r * .19)
		points.append(weapon_r.origin + edge_r)
		if body._other:
			var weapon_l: Transform3D = world * body._grip("L")
			# The second sword is mounted the other way up.
			var edge_l: Vector3 = weapon_l.basis.y * -.775
			points.append(weapon_l.origin + edge_l * .19)
			points.append(weapon_l.origin + edge_l)
	else:
		var bones: Skeleton3D = body._bones
		var sole: Transform3D = world * bones.get_bone_global_pose(body._flow._b_r_foot)
		var ankle: Vector3 = sole.origin
		var knee: Vector3 = (world * bones.get_bone_global_pose(body._flow._b_r_calf)).origin
		# Two segments follow the real boot and lower shin. In a
		# spinning kick the toe is almost perpendicular to the shin.
		points.append(knee.lerp(ankle, .32))
		points.append(ankle)
		points.append(sole * Vector3(.0, -.088, -.047))
		points.append(sole * Vector3(.0, -.066, .182))

func endpoints(body) -> Array[Vector3]:
	var points: Array[Vector3] = []
	_fill_endpoints(body, points)
	return points

func near(from: Vector3, to: Vector3, a: Vector3, b: Vector3, width: float) -> Vector3:
	var points: PackedVector3Array = Geometry3D.get_closest_points_between_segments(from, to, a, b)
	if points[0].distance_squared_to(points[1]) > width * width: return Vector3.INF
	return points[0]

func touches(body, from: Vector3, to: Vector3) -> Vector3:
	var world: Transform3D = body._world()
	var bones: Skeleton3D = body._bones
	if move == "sweep_low":
		var l_foot: Vector3 = (world * bones.get_bone_global_pose(body._b_l_foot)).origin
		var l_calf: Vector3 = (world * bones.get_bone_global_pose(body._b_l_calf)).origin
		var p_l: Vector3 = near(from, to, l_foot, l_calf, .181)
		if p_l != Vector3.INF: return p_l
		var r_foot: Vector3 = (world * bones.get_bone_global_pose(body._b_r_foot)).origin
		var r_calf: Vector3 = (world * bones.get_bone_global_pose(body._b_r_calf)).origin
		return near(from, to, r_foot, r_calf, .181)
	var core: Vector3 = (world * bones.get_bone_global_pose(body._b_spine2)).origin
	var head_pos: Vector3 = world * (bones.get_bone_global_pose(body._b_head) * Vector3(0, 0.085, 0.02))
	var point: Vector3 = near(from, to, core, head_pos, .164 if sharp else .242)
	if point != Vector3.INF: return point
	var pelvis: Vector3 = (world * bones.get_bone_global_pose(body._b_pelvis)).origin
	return near(from, to, pelvis, core, .201 if sharp else .266)

func contact(body, next: Array[Vector3]) -> Vector3:
	var n: int = next.size()
	var has_prev: bool = previous.size() == n
	for j in range(0, n, 2):
		var a: Vector3 = next[j]
		var b: Vector3 = next[j + 1]
		var start: Vector3 = previous[j] if has_prev else a
		var end: Vector3 = previous[j + 1] if has_prev else b
		# Subdivide the arc, including the space between the two
		# ends of the blade. Do not tunnel through a shin at 30 Hz.
		var gap_sq: float = maxf(start.distance_squared_to(a), end.distance_squared_to(b))
		var count: int = clampi(ceili(sqrt(gap_sq) / .105), 1, 13)
		var inv_count: float = 1.0 / float(count)
		for k in range(1, count + 1):
			var u: float = float(k) * inv_count
			var point: Vector3 = touches(body, start.lerp(a, u), end.lerp(b, u))
			if point != Vector3.INF: return point
	return Vector3.INF

func sample(f) -> void:
	if not live: return
	var game = f.game
	var body = game.player.person
	var m = body._flow
	if not m or m.count != take or m.form != move or body.dead or m.spent > m.until_hit + .228:
		clear()
		return
	if m.phase < (.405 if sharp else .685): return
	_fill_endpoints(body, _next_buf)
	for g: Node3D in game.around(body.global_position, radius + .19):
		var id: int = g.get_instance_id()
		if met.has(id) or not f.after(g) or not f._eligible(g): continue
		if not g.has_method("struck_by_hand") or game.friendly(g): continue
		var point: Vector3 = contact(g.person, _next_buf)
		if point == Vector3.INF or not f._reachable(g): continue
		met[id] = true
		var out: Vector3 = ((g.global_position - body.global_position) * FLAT).normalized()
		g.person.prepare_combat()
		g.struck_on = point
		var how: String = g.struck_by_hand(harm, true, sharp, out)
		if how == "blocked" or how == "rallied":
			game.cues.play("parry", point)
			continue
		f._scored(1)
		if how == "down":
			var push: Vector3 = out * 2.2 + Y * .3
			if sharp: game.killed(g, push, "knife")
			else: game.knocked(g, push)
		elif how == "hit":
			f._besides(g, out)
			f._react(g, move, out, 1.4)
		game.fx.impact_at(point, out, .91)
		game.cues.strike(move, point, .76, sharp, how == "down")
	var swap: Array[Vector3] = previous
	previous = _next_buf
	_next_buf = swap
