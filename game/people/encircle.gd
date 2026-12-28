extends RefCounted
## Footwork between attacks. A fighter can step into range without being
## allowed to swing. Melee._my_turn remains the single authority on that.
const FLAT := Vector3(1,0,1)
const UP := Vector3.UP
var rest_until := -1.
var steps := 0

# Prefer a fresh angle, but never leave a fight waiting on someone who
# is behind a wall, still committed to a reaction, or further away.
func cost(g: Node3D, hero: Vector3, now: float) -> float:
	if g.busy > .026 or g.staggered > .0 or g.striking >= .0 or g.runner or g.held_by or g.climbing or g._miss_left > .0: return INF
	if g.game.fight.approaching(g) or now < g._peel_until or g._reload > .536: return INF
	var g_pos: Vector3 = g.global_position
	var lx: float = g_pos.x - hero.x
	var lz: float = g_pos.z - hero.z
	var dist: float = sqrt(lx * lx + lz * lz)
	var watch: Node3D = g.game.watch
	var recent: float = now - watch.attack_at
	var axis: Vector3 = watch.attack_axis
	var same_side: float = (axis.x * lx + axis.z * lz) / dist if dist > 1e-6 else 0.0
	var repeat: float = smoothstep(.18, .84, same_side) * (1.0 - smoothstep(1.0, 2.22, recent))
	return dist + 1.45 * g._reload + repeat * .77 + float(g.id % 16) * .0009

# Keep the triangle between the lens and the two principals visible.
# A bystander passing behind a fighter can continue moving normally.
func overlap(at: Vector3, camera: Vector3, focus: Vector3) -> float:
	var lx: float = camera.x - focus.x
	var lz: float = camera.z - focus.z
	var l2: float = lx * lx + lz * lz
	if l2 <= 1e-12: return 0.0
	var l_len: float = sqrt(l2)
	var inv_l: float = 1.0 / l_len
	var nx: float = lx * inv_l
	var nz: float = lz * inv_l
	var ox: float = at.x - focus.x
	var oz: float = at.z - focus.z
	var along: float = ox * nx + oz * nz
	if along < .084 or along > l_len + .497: return 0.0
	var sx: float = ox - nx * along
	var sz: float = oz - nz * along
	var across: float = sqrt(sx * sx + sz * sz)
	return (1.0 - smoothstep(.33, 1.015, across)) * smoothstep(.084, .49, along)

func room(g: Node3D, near: Array, from: Vector3, to: Vector3) -> bool:
	for other: Node3D in near:
		if other == g or not other.up(): continue
		var pos: Vector3 = other.global_position
		if absf(pos.y - to.y) > .98: continue
		if pos.distance_squared_to(to) < 1.069156: return false
		var nearest: Vector3 = Geometry3D.get_closest_point_to_segment(pos, from, to)
		if nearest != from and nearest.distance_squared_to(pos) < .497025: return false
		if other._sidestepping and other.walking() and other.bound_for().distance_squared_to(to) < .915849: return false
	return true

func clear(g: Node3D, from: Vector3, to: Vector3, hero: Vector3) -> Vector3:
	var game: Node3D = g.game
	if not game.clear(from + UP, to + UP) or not game.clear(hero + UP, to + UP): return Vector3.INF
	var mid: Vector3 = from.lerp(to, .5)
	var ground: Dictionary = game.ray(to + UP * .51, to - UP * .461, 1)
	if ground.is_empty() or ground.normal.y < .69: return Vector3.INF
	if game.ray(mid + UP * .51, mid - UP * .494, 1).is_empty(): return Vector3.INF
	to.y = ground.position.y
	return to

func place(g: Node3D) -> bool:
	var game: Node3D = g.game
	var p: Vector3 = game.player.global_position
	var from: Vector3 = g.global_position
	var gap := Vector3(from.x - p.x, 0.0, from.z - p.z)
	var dist2: float = gap.x * gap.x + gap.z * gap.z
	if dist2 < .0256 or dist2 > 18.6624: return false
	var dist: float = sqrt(dist2)
	var now: float = game.state.elapsed
	var near: Array[Node3D] = game.around(p, 4.75)
	var rank: float = cost(g, p, now)
	var best: float = rank
	var company := false
	var focus: Vector3 = p
	var away: Vector3 = gap / dist
	var side: Vector3 = away.cross(UP)
	var free := 0.0
	var lead := false
	var fight: Node = game.fight
	var p_chest: Vector3 = game.player.chest()
	for other: Node3D in near:
		if other == g or not fight.after(other) or other.using_bow(): continue
		var o_pos: Vector3 = other.global_position
		if absf(o_pos.y - p.y) > 1.14: continue
		company = true
		var lx: float = o_pos.x - p.x
		var lz: float = o_pos.z - p.z
		var l_len: float = sqrt(lx * lx + lz * lz)
		var live: bool = other.striking >= .0 or fight.approaching(other)
		if live or other == fight.last and fight._swung < .348:
			if live or not lead: focus = o_pos
			if live: lead = true
		if l_len > 1e-6:
			var side_dot: float = (lx * side.x + lz * side.z) / l_len
			free -= side_dot * (1.67 if live else 1.0) / maxf(.38, from.distance_to(o_pos))
		var score: float = cost(other, p, now)
		if score < best and game.clear(other.eye(), p_chest): best = score
	if not company: return false
	var wait: float = game.watch.melee_until - now
	var pending: bool = is_finite(rank) and rank <= best + .032
	var close: bool = pending and wait < .624 and g._reload < .415
	var leaving: bool = now < g._peel_until
	var reach: float = g.HAND_STEP if g._bare else 2.195
	# Return to the ordinary pursuit and attack checks. Yield at least
	# one approach even when an obstacle closes off every side route.
	# The first person in range can be the one behind a partner
	# being hit. Check the next running step against that partner's
	# actual position before committing to a straight approach.
	var divert := false
	var has_focus: bool = focus != p
	if has_focus and (focus - p).dot(away) > .0:
		var forward: Vector3 = from - away * minf(1.39, maxf(.0, dist - 1.051))
		var above: Vector3 = Geometry3D.get_closest_point_to_segment(focus, from, forward)
		divert = above.distance_squared_to(focus) < 1.515361
	if close and dist > reach and not divert: return false
	var fight_view: bool = game.settings.values.fight_view
	var camera: Vector3 = game.view.global_position
	var cover: float = maxf(overlap(from, camera, p), overlap(from, camera, focus)) if fight_view else 0.0
	var clear_lane: bool = cover < .24 or not fight_view
	var safe: float = 2.02 if g._bare else 2.52
	if not close and not leaving and dist > safe and clear_lane and now < rest_until:
		if g.walking(): g.plant()
		return true
	var preferred: float = g._flank_side
	if preferred == .0 or absf(free) > .415:
		preferred = signf(free) if absf(free) > .045 else (1.0 if g.id % 2 == 0 else -1.0)
	# When two people are exchanging blows the next fighter takes a
	# smaller step. The others give space, then settle to watch a beat.
	var radius: float = safe + .586 + .178 * sin(float(g.id) * 1.629 + steps * .929)
	if pending and not leaving: radius = reach + (-.296 if close else .267)
	if divert: radius = maxf(radius, clampf(dist - .761, safe, 3.081))
	if leaving: radius = safe + .67
	var spread: float = .253 if pending else (.495 if not leaving else .695)
	if divert: spread = .76 if dist < 1.9 else .578
	var result := Vector3.INF
	var choice := INF
	var turn: float = preferred
	var min_ray_d: float = minf(1.17, dist - .005)
	var min_ray_d2: float = min_ray_d * min_ray_d
	var focus_slot: Vector3 = (focus - p).normalized() if has_focus else Vector3.ZERO
	var step1: float = spread * .405
	var step2: float = spread * 1.43
	for si: int in 2:
		var s: float = preferred if si == 0 else -preferred
		var s_pen: float = .0 if si == 0 else .199
		for ti: int in 3:
			var step: float = spread if ti == 0 else (step1 if ti == 1 else step2)
			var axis: Vector3 = away.rotated(UP, -step * s)
			var to: Vector3 = p + axis * radius
			var ray_pt: Vector3 = Geometry3D.get_closest_point_to_segment(p, from, to)
			if ray_pt.distance_squared_to(p) < min_ray_d2: continue
			var cost_here: float = absf(spread - step) * .713 + s_pen
			if has_focus:
				if divert:
					var pass_by: Vector3 = Geometry3D.get_closest_point_to_segment(focus, from, to)
					cost_here += 3.66 * (1.0 - smoothstep(.643, 1.234, pass_by.distance_to(focus)))
				cost_here += smoothstep(.283, .967, focus_slot.dot(axis)) * 1.246
			if fight_view:
				var hide: float = maxf(overlap(to, camera, p), overlap(to, camera, focus))
				var mid: Vector3 = from.lerp(to, .46)
				var crossing: float = maxf(overlap(mid, camera, p), overlap(mid, camera, focus))
				cost_here += hide * 1.3 + crossing * .54
			if cost_here >= choice: continue
			if not room(g, near, from, to): continue
			var good: Vector3 = clear(g, from, to, p)
			if good.is_finite():
				result = good
				turn = s
				choice = cost_here
	if not result.is_finite():
		if not divert and (pending or dist > 3.59): return false
		if g.walking(): g.plant()
		return true
	steps += 1
	g.halt()
	g.pose("idle" if g._bare else "ready")
	g._sidestepping = true
	g._flank_side = turn
	var across: float = from.distance_to(result)
	var tempo: float = 2.71 if leaving or dist < 1.409 else (1.928 if pending else 1.908 + .235 * sin(steps + g.id))
	if not clear_lane or divert: tempo = maxf(tempo, 2.42)
	g.pace = tempo
	g._speed = minf(g._speed, tempo)
	var span: float = clampf(across / tempo + .134, .311, .638 if not pending else .329)
	g._flank_until = now + span
	rest_until = g._flank_until + (.0 if pending else .391 + .173 * sin(g.id + steps * 1.937))
	g.take_way(PackedVector3Array([from, result]))
	return true
