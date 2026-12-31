extends RefCounted
## A shoulder, riposte or throw moves one fighter along a short lane.
## Resolve the nearest obstruction on each physics step. Nobody at the
## predicted destination is committed until the moving body reaches them.
const FLAT := Vector3(1, 0, 1)
const RADIUS := 0.285
const WIDTH := 0.64
const DRAG := 7.5

var way: Vector3
var speed: float
var _start_y: float


func _init(direction: Vector3, metres_per_second: float, height: float) -> void:
	way = (direction * FLAT).normalized()
	speed = metres_per_second
	_start_y = height


func advance(who: Node3D, dt: float) -> bool:
	var game: Node3D = who.game
	if who.held_by or not game.fight.after(who) or is_instance_valid(who.steed): return false
	var start := who.global_position
	var next := maxf(0.0, speed - DRAG * dt)
	var travel := (speed + next) * 0.5 * minf(dt, speed / DRAG)
	var scan := lane(who, way, travel)
	var stop: float = scan.distance
	var wall: Dictionary = scan.wall
	var low: bool = scan.low
	var partner: Node3D = scan.partner
	var to := start + way * stop
	var floor_hit: Dictionary = game.ray(to + Vector3.UP * 0.29, to - Vector3.UP * 0.51, 1)
	# Over an open ledge or low kerb with a real drop below, launch them over cleanly.
	if floor_hit.is_empty() or floor_hit.normal.y < 0.58:
		var edge := edge_drop(game, start, way, maxf(travel + 1.2, 2.4))
		if not edge.is_empty(): launch_over(game, who, way, edge)
		return false
	to.y = floor_hit.position.y
	who._track = to
	who._drop = 0.0
	if partner:
		if game.fight.after(partner):
			partner.stun(0.85)
			partner._shove = way * minf(3.5, speed * 0.68)
			partner.person.act("rock")
			partner.person.reel(way, 1.1, "body")
			_hit(who, "fold", to.lerp(partner.global_position, 0.5) + Vector3.UP, -way)
		return false
	if wall:
		var edge := edge_drop(game, to, way, 2.4)
		if not edge.is_empty():
			launch_over(game, who, way, edge)
			return false
		game.cues.hit(game.stuff_of(wall), wall.position)
		game.fx.dust(wall.position, wall.normal, 0.65)
		_hit(who, "buckle" if low else "rock", wall.position, wall.normal)
		return false
	if _start_y - to.y >= 0.30:
		var edge := edge_drop(game, to, way, 2.4)
		if not edge.is_empty():
			launch_over(game, who, way, edge)
			return false
		_hit(who, "buckle", to + Vector3.UP * 0.18, Vector3.UP)
		return false
	speed = next
	return speed > 0.05


func _hit(who: Node3D, reaction: String, point: Vector3, normal: Vector3) -> void:
	var game: Node3D = who.game
	who.stun(1.6 if reaction == "rock" else 1.1)
	who.person.act(reaction)
	who.person.reel(-way, 0.84, "head" if reaction == "rock" else "body")
	game.cues.play("impact_body", point)
	game.fx.impact_at(point, normal, 0.9)
	# Keep a subsequent player hit or defence cue in control of the lens.
	if not game.fight.striking() and not is_instance_valid(game.fight.cue) and not game.view.showing_finish():
		game.view.jolt(0.22)

## A prediction must never stun an onlooker or move either actor.
static func lane(who: Node3D, way: Vector3, travel: float) -> Dictionary:
	var game: Node3D = who.game
	var start := who.global_position
	var stop := travel
	var wall: Dictionary
	var low := false
	# Shoulder and thigh height distinguish a wall from a bench or table.
	# A stair tread lower than the shin is sampled as floor below.
	for height: float in [1.16, 0.38]:
		var from := start + Vector3.UP * height
		var hit: Dictionary = game.ray(from, from + way * (travel + RADIUS), 1)
		if hit.is_empty(): continue
		var room := maxf(0.0, from.distance_to(hit.position) - RADIUS)
		if room > stop or (not wall.is_empty() and room >= stop - 0.015): continue
		stop = room
		wall = hit
		low = height < 1.0
	var partner: Node3D
	for g: Node3D in game.around(start, travel + 1.15):
		if g == who or not g.up() or g.held_by or g.climbing or is_instance_valid(g.steed): continue
		var offset := g.global_position - start
		if absf(offset.y) > 0.72: continue
		var along := offset.dot(way)
		var side := (offset * FLAT - way * along).length_squared()
		if along <= 0.0 or side >= WIDTH * WIDTH: continue
		var room := maxf(0.0, along - sqrt(WIDTH * WIDTH - side))
		if room >= stop or not game.clear(who.eye(), g.eye()): continue
		partner = g
		stop = room
	return {"distance": stop, "wall": wall, "low": low, "partner": partner}


## How far to either side of the push an opening is looked for, and how often.
## Battlements stand two metres apart with half a metre between them.
const SIDEWAYS := 1.4
const SIDE_STEP := 0.1
## Half of the opening a body needs, and the hips over the ground and the sill.
const SHOULDERS := 0.2
const HIPS := 0.95
const OVER_SILL := 0.36


## Detect a drop (> 2.2 m) past an open edge or waist-high parapet/railing/kerb.
## Rejects full-height solid walls (blocked at y + 1.55). A push against a
## merlon is steered to the nearest embrasure beside it, straight out of the wall.
static func edge_drop(game: Node3D, origin: Vector3, way: Vector3, reach := 2.4) -> Dictionary:
	var dir := (way * FLAT).normalized()
	if dir.length_squared() < 0.01: return {}
	var straight := _over_at(game, origin, dir, 0.0, reach)
	# Whatever stands in the way at the shins is the wall itself, not the side
	# of a merlon. A slanting push goes out square to it.
	var foot: Dictionary = game.ray(origin + Vector3.UP * 0.3, origin + Vector3.UP * 0.3 + dir * reach, 1)
	var out := dir
	if not foot.is_empty() and absf(foot.normal.y) < 0.35:
		var square: Vector3 = (-foot.normal * FLAT).normalized()
		if square.dot(dir) > 0.5: out = square
	if not straight.is_empty() and (foot.is_empty() or _fits(game, origin, dir, straight)): return straight
	if foot.is_empty(): return {}
	var right := out.cross(Vector3.UP)
	var waist := origin + Vector3.UP * 1.0
	for i in range(0, roundi(SIDEWAYS / SIDE_STEP) + 1):
		for hand: float in ([0.0] if i == 0 else [1.0, -1.0]):
			var side := hand * i * SIDE_STEP
			if side != 0.0 and not game.clear(waist, waist + right * side): continue
			var found := _over_at(game, origin, out, side, reach)
			if not found.is_empty() and _fits(game, origin + right * side, out, found): return found
	return straight


## Room for both shoulders over the sill.
static func _fits(game: Node3D, from: Vector3, dir: Vector3, info: Dictionary) -> bool:
	var right := dir.cross(Vector3.UP)
	var far: float = maxf(float(info.wall_dist), 0.0) + 1.1
	for height: float in [1.25, 1.55]:
		for hand: float in [-SHOULDERS, SHOULDERS]:
			var at := from + Vector3.UP * height + right * hand
			if not game.clear(at, at + dir * far): return false
	return true


static func _over_at(game: Node3D, from: Vector3, dir: Vector3, side: float, reach: float) -> Dictionary:
	var origin := from + dir.cross(Vector3.UP) * side
	var top_from := origin + Vector3(0.0, 1.55, 0.0)
	if not game.clear(top_from, top_from + dir * (reach + 0.4)): return {}
	var wall_dist := -1.0
	for h: float in [1.05, 0.90, 0.30]:
		var low := origin + Vector3(0.0, h, 0.0)
		var hit: Dictionary = game.ray(low, low + dir * reach, 1)
		if not hit.is_empty():
			var d: float = low.distance_to(hit.position)
			if wall_dist < 0.0 or d < wall_dist: wall_dist = d
	var samples: Array[float] = []
	if wall_dist >= 0.0:
		samples = [wall_dist + 1.25, wall_dist + 1.85]
	else:
		samples = [minf(reach, 1.25), reach]
	var best_pos := Vector3.ZERO
	var best_ground := Vector3.ZERO
	var best_drop := 0.0
	for dist: float in samples:
		var over_pos := origin + dir * dist
		if not game.clear(top_from, Vector3(over_pos.x, top_from.y, over_pos.z)): continue
		var ground: Dictionary = game.ray(over_pos + Vector3(0.0, 1.5, 0.0), over_pos - Vector3(0.0, 26.0, 0.0), 1)
		if ground.is_empty(): continue
		var drop: float = origin.y - ground.position.y
		if drop > 2.2 and drop > best_drop:
			best_drop = drop
			best_pos = over_pos
			best_ground = ground.position
	if best_drop <= 2.2: return {}
	# The top of the sill, where his hips have to pass.
	var lip := origin + dir * maxf(wall_dist, 0.0)
	if wall_dist >= 0.0:
		var inside := lip + dir * 0.2
		var sill: Dictionary = game.ray(inside + Vector3.UP * 1.5, inside, 1)
		if not sill.is_empty(): lip = sill.position
	return {
		"over": Vector3(best_pos.x, origin.y + 0.35, best_pos.z),
		"ground": best_ground,
		"drop": best_drop,
		"wall_dist": wall_dist,
		"out": dir,
		"lip": lip,
		"gate": origin + dir * maxf(0.0, wall_dist - RADIUS),
	}


## A pushed or thrown person goes over the parapet in one arc of a quarter to a
## third of a second: along the wall to the opening, hips over the sill, head
## first down the other side. There the body is let go with the speed and the
## turn it has, and the fall kills him or knocks him out.
static func launch_over(game: Node3D, whom: Node3D, _way: Vector3, info: Dictionary) -> void:
	if not is_instance_valid(whom) or not whom.up() or whom.has_meta("vaulting"): return
	if whom.is_in_group("watch"): whom.stun(1.2)
	whom.set_meta("vaulting", true)
	var start: Vector3 = whom.global_position
	var over: Vector3 = info.over
	var gate: Vector3 = info.gate
	gate.y = start.y
	var first := (gate - start).length()
	# Already past it, or against the wall.
	if first < 0.05 or (gate - start).dot(info.out) < -0.05 and first < 0.4:
		gate = start
		first = 0.0
	var second := ((over - gate) * FLAT).length()
	var whole := first + second
	var top := maxf(info.lip.y + OVER_SILL, start.y + HIPS + 0.1)
	var pass_ := clampf((first + ((info.lip - gate) * FLAT).length()) / whole, 0.2, 0.8)
	var curve := _arc(HIPS + start.y, pass_, top, info.lip.y - 0.15)
	var long := clampf(whole / 7.0, 0.25, 0.35)
	var rest: Transform3D = whom.person.transform
	var state := {"over": false}
	game.cues.play("takedown", start)
	var step := func(u: float) -> void:
		if state.over or not is_instance_valid(whom): return
		if not whom.up():
			# Shot out of the air. He still comes down on the far side.
			state.over = true
			whom.person.transform = rest
			whom.remove_meta("vaulting")
			if game.player.carrying != whom: whom.laid(info.ground)
			return
		var along := u * whole
		var at := Vector3.ZERO
		# Three points of the bent path make a turn of its corner.
		for k: Array in [[-0.12, 0.25], [0.0, 0.5], [0.12, 0.25]]:
			var s := clampf(along + k[0] * sin(PI * u), 0.0, whole)
			at += (start.lerp(gate, s / first) if s < first else gate.lerp(Vector3(over.x, gate.y, over.z), (s - first) / second)) * float(k[1])
		at.y = curve.x + curve.y * u + curve.z * u * u
		whom.jump_to(at - Vector3.UP * HIPS)
		var turn := Basis(Vector3.UP.cross(info.out).normalized(), 2.5 * smoothstep(0.0, 1.15, u))
		var hip := Vector3.UP * HIPS
		var there: Transform3D = whom.global_transform * rest
		there = Transform3D(turn, at) * Transform3D(Basis.IDENTITY, -hip - whom.global_position) * there
		whom.person.transform = whom.global_transform.affine_inverse() * there
		if u >= 1.0:
			state.over = true
			whom.remove_meta("vaulting")
			_let_go(game, whom, info, rest, clampf(whole / long, 2.0, 3.6), (curve.y + 2.0 * curve.z) / long)
	var tween: Tween = whom.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(step, 0.0, 1.0, long)


## Height by the share of the way gone: a parabola from the hips, over the
## sill at `at`, to `end`.
static func _arc(begin: float, at: float, top: float, end: float) -> Vector3:
	var c := ((top - begin) / at - (end - begin)) / (at - 1.0)
	return Vector3(begin, end - begin - c, c)


static func _let_go(game: Node3D, whom: Node3D, info: Dictionary, rest: Transform3D, speed: float, sink: float) -> void:
	var dir: Vector3 = info.out
	var ground: Vector3 = info.ground
	var drop := float(info.drop)
	var push := dir * 2.4 + Vector3.UP * 0.5
	game.watch.noise(ground, 14.0, "struggle", whom)
	if drop > game.reach.DEADLY: game.killed(whom, push, "fall")
	else: game.knocked(whom, push)
	if not is_instance_valid(whom): return
	var person: Node3D = whom.person
	person.transform = rest
	if whom.up(): return
	if DisplayServer.get_name() == "headless" or person._tumble == null:
		person._tumble = null
		person._still = true
		whom.laid(ground)
		game.cues.play("body_fall", ground)
		return
	# The points of the body go on along the arc and round the hips.
	var fall = person._tumble
	var axis := Vector3.UP.cross(dir).normalized()
	var on := dir * speed + Vector3.UP * clampf(sink, -4.5, -1.0)
	fall.support = null
	fall.drift = on
	for i in fall.at.size(): fall.was[i] = fall.at[i] - (on + axis.cross(fall.at[i] - fall.at[0]) * 4.2) * fall.STEP
	fall.pose(person._bones, person._world())
	if person._flow: person._flow.capture_fall()
	var fall_time := clampf(sqrt(2.0 * maxf(drop, 1.0) / 9.8) + 0.35, 0.5, 2.2)
	game.get_tree().create_timer(fall_time).timeout.connect(func() -> void:
		if not is_instance_valid(whom) or whom.up() or game.player.carrying == whom: return
		game.cues.play("body_fall", ground)
		if whom.global_position.y > ground.y + 1.0:
			whom.person._tumble = null
			whom.person._still = true
			whom.laid(ground))


static func preview(who: Node3D, way: Vector3, speed: float) -> Dictionary:
	var origin := who.global_position
	var path := lane(who, way, speed * speed / (2.0 * DRAG))
	var length: float = path.distance
	var end := origin
	var blocked: bool = not path.wall.is_empty() and path.partner == null
	var edge := {}
	for i in range(1, 7):
		var point := origin + way * (length * float(i) / 6.0)
		point.y = end.y
		var floor_hit: Dictionary = who.game.ray(point + Vector3.UP * 0.29, point - Vector3.UP * 0.51, 1)
		if floor_hit.is_empty() or floor_hit.normal.y < 0.58:
			edge = edge_drop(who.game, end, way, 2.4)
			if not edge.is_empty():
				end = edge.over
				blocked = false
			else:
				blocked = true
			path.partner = null
			break
		end = floor_hit.position
		if origin.y - end.y >= 0.30:
			edge = edge_drop(who.game, end, way, 2.4)
			if not edge.is_empty():
				end = edge.over
				blocked = false
			else:
				blocked = true
			path.partner = null
			break
	if blocked and edge.is_empty():
		edge = edge_drop(who.game, end, way, 2.4)
		if not edge.is_empty():
			end = edge.over
			blocked = false
	return {"start": origin, "end": end, "way": way, "wall": blocked, "actor": path.partner, "drop": float(edge.get("drop", 0.0))}
