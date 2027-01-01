extends "res://ui/ink.gd"
## The streets round the player, turned so that ahead is up: houses, walls,
## water, roads, the way to go in gold, and every guard about.

## Pixels a metre, in town and in the open country.
const NEAR := 1.75
const FAR := 1.25
const _INV_HOUSE_CELL := 1.0 / 128.0
const HUE := {"water": Color("3b6f7f"), "pond": Color("3b6f7f"), "garden": Color("34503f"), "court": Color("454f4c"), "yard": Color("3b4644"), "drill": Color("4d4a3b")}
const _TELLER_COL := Color("f0a24a")
const _ENCOUNTER_COL := Color("7fd0e8")
const _GUARD_CALM_COL := Color("e8ebe6")
const _TEA_COL := Color("e5be6b")
const _INN_COL := Color("9fd0e8")
const _FOOD_COL := Color("e6a063")

const _HIDE_COL := Color("8fe0c2")
const _CIRCLE_SEGS := 16

static var _guard_cone := PackedVector2Array([Vector2(0, 0), Vector2(-9, -20), Vector2(9, -20)])
static var _circle_unit := PackedVector2Array()
static var _batch_v := PackedVector2Array()
static var _batch_c := PackedColorArray()
static var _batch_i := PackedInt32Array()


static func _ensure_circle() -> void:
	if not _circle_unit.is_empty(): return
	_circle_unit.resize(_CIRCLE_SEGS)
	for i in _CIRCLE_SEGS:
		var a := TAU * float(i) / float(_CIRCLE_SEGS)
		_circle_unit[i] = Vector2(cos(a), sin(a))


static func _push_circle(at: Vector2, r: float, col: Color) -> void:
	var base := _batch_v.size()
	_batch_v.append(at)
	_batch_c.append(col)
	for i in _CIRCLE_SEGS:
		_batch_v.append(at + _circle_unit[i] * r)
		_batch_c.append(col)
	for i in _CIRCLE_SEGS:
		_batch_i.append(base)
		_batch_i.append(base + 1 + i)
		_batch_i.append(base + 1 + ((i + 1) % _CIRCLE_SEGS))

var _houses: Array[Dictionary] = []
var _house_grid: Dictionary[int, Array] = {}
var _areas: Array = []
var _of := ""
var _close: Array[Dictionary] = []
var _near_hides := PackedVector2Array()
var _roads: Array[PackedVector2Array] = []
var _clock := 0.0
var _scale := NEAR
var _guards := {}
var _stale: Array = []
var _time := 0.0
var _streets := Node2D.new()
var _centre := Vector2.INF
var _is_web := false
var _dirty := true
var _redraw_accum := 0.0
var _dyn_accum := 0.0
var _prev_yaw := 0.0
var _draw_me := Vector2.INF
var _draw_yaw := INF
var _draw_scale := -1.0
var _draw_size := Vector2.ZERO
var _dyn_sig := 0
var _out := false
var _out_pos := Vector2.INF
var _route_pts := PackedVector2Array()
var _arrow_size := Vector2.ZERO
var _arrow_outer := PackedVector2Array()
var _arrow_inner := PackedVector2Array()


func _ready() -> void:
	_is_web = OS.has_feature("web")
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	var paper := ColorRect.new()
	paper.color = Color("1b262a", 0.88)
	paper.mouse_filter = MOUSE_FILTER_IGNORE
	paper.show_behind_parent = true
	add_child(paper)
	paper.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_streets.show_behind_parent = true
	_streets.draw.connect(_draw_streets)
	add_child(_streets)
	set_process(is_visible_in_tree())


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		var vis := is_visible_in_tree()
		set_process(vis)
		if vis:
			_dirty = true
			_clock = 0.0
			queue_redraw()
	elif what == NOTIFICATION_RESIZED:
		_dirty = true
		queue_redraw()


func _build() -> void:
	_of = game.world.site.id
	_centre = Vector2.INF
	_out_pos = Vector2.INF
	_guards.clear()
	_houses.clear()
	_house_grid.clear()
	_areas.clear()
	_roads.clear()
	for a: Dictionary in game.world.plan.areas:
		if HUE.has(a.kind):
			_areas.append([Rect2(a.box[0], a.box[1], a.box[2] - a.box[0], a.box[3] - a.box[1]), HUE[a.kind]])
	for b: Dictionary in game.world.plan.buildings:
		var p: Dictionary = game.world.place(b.id)
		if p.is_empty(): continue
		var h := Vector2(p.size.x, p.size.z) * 0.5
		var pts := PackedVector2Array()
		pts.resize(4)
		var rot := Basis(Vector3.UP, p.yaw)
		var q0: Vector3 = p.at + rot * Vector3(-h.x, 0.0, -h.y)
		var q1: Vector3 = p.at + rot * Vector3(h.x, 0.0, -h.y)
		var q2: Vector3 = p.at + rot * Vector3(h.x, 0.0, h.y)
		var q3: Vector3 = p.at + rot * Vector3(-h.x, 0.0, h.y)
		pts[0] = Vector2(q0.x, q0.z)
		pts[1] = Vector2(q1.x, q1.z)
		pts[2] = Vector2(q2.x, q2.z)
		pts[3] = Vector2(q3.x, q3.z)
		var h_at := Vector2(p.at.x, p.at.z)
		var entry := {"pts": pts, "at": h_at, "hue": Color("9b9d95") if "wall" in p.kind or "corner" in p.kind or "bastion" in p.kind else (Color("b3674f") if "gate" in p.kind or "hall" in p.kind else Color("7d7a6e"))}
		_houses.append(entry)
		var key: int = ((floori(h_at.x * _INV_HOUSE_CELL) + 32768) << 16) + (floori(h_at.y * _INV_HOUSE_CELL) + 32768)
		var bucket: Variant = _house_grid.get(key)
		if bucket != null: (bucket as Array).append(entry)
		else: _house_grid[key] = [entry]
	var land: Variant = game.world.get("country")
	if land and land.has_method("ways"):
		for way: Dictionary in land.ways().values():
			var src: Array = way.points
			var line := PackedVector2Array()
			line.resize(src.size())
			for i in src.size():
				var pt: Array = src[i]
				line[i] = Vector2(pt[0], pt[2])
			_roads.append(line)


func _refresh_near(at: Vector2) -> void:
	_close.clear()
	var ax := at.x
	var az := at.y
	var x0: int = floori((ax - 162.0) * _INV_HOUSE_CELL) + 32768
	var x1: int = floori((ax + 162.0) * _INV_HOUSE_CELL) + 32768
	var z0: int = floori((az - 162.0) * _INV_HOUSE_CELL) + 32768
	var z1: int = floori((az + 162.0) * _INV_HOUSE_CELL) + 32768
	for cx in range(x0, x1 + 1):
		var row_key: int = cx << 16
		for cz in range(z0, z1 + 1):
			var bucket: Variant = _house_grid.get(row_key + cz)
			if bucket == null: continue
			for h: Dictionary in (bucket as Array):
				if (h.at as Vector2).distance_squared_to(at) < 26000.0:
					_close.append(h)
	_near_hides.clear()
	for m: Dictionary in game.marks.of("hide"):
		var mat: Vector3 = m.at
		var dx := mat.x - ax
		var dz := mat.z - az
		if dx * dx + dz * dz < 12100.0:
			_near_hides.append(Vector2(mat.x, mat.z))
	for m: Dictionary in game.marks.of("barrel"):
		var mat: Vector3 = m.at
		var dx := mat.x - ax
		var dz := mat.z - az
		if dx * dx + dz * dz < 12100.0:
			_near_hides.append(Vector2(mat.x, mat.z))


func _dynamic_sig() -> int:
	var h: int = _guards.size() * 31
	for g: Variant in _guards:
		if not is_instance_valid(g) or not g.is_inside_tree() or not g.up(): continue
		var gp: Vector3 = g.global_position
		h = h * 31 + roundi(gp.x * 4.0) * 13 + roundi(gp.z * 4.0) * 7 + roundi(g.rotation.y * 20.0) + int(g.mind) * 3 + (1 if g.meter > 0.3 else 0)
	var mine: Node3D = game.riding.fav()
	if mine and mine != game.riding.on:
		var mp: Vector3 = mine.global_position
		h = h * 31 + roundi(mp.x * 4.0) * 17 + roundi(mp.z * 4.0)
	var way: PackedVector3Array = game.guide.route
	var wn := way.size()
	h = h * 31 + wn
	if wn > 1:
		var wlast := way[wn - 1]
		h = h * 31 + roundi(wlast.x * 2.0) * 19 + roundi(wlast.z * 2.0)
	for stable: Dictionary in game.riding.stables():
		h = h * 31 + int(stable.found)
	var to: Dictionary = game.guide.target()
	if not to.is_empty():
		var tp: Vector3 = to.at
		h = h * 31 + roundi(tp.x * 2.0) * 23 + roundi(tp.z * 2.0) * 29
	h = h * 31 + (1 if game.watch.heat().level > 0 else 0) + game.state.stashes.size() * 37 + (1 if game.healing.su_closet_open() else 0)
	h = h * 31 + (1 if game.healing.tea_at() != null else 0) + (2 if game.healing.inn_at() != null else 0) + (4 if game.healing.food_store_at() != null else 0) + (8 if _out else 0)
	var tellers: Array = game.watch.tellers()
	for w: Node3D in tellers:
		var wp: Vector3 = w.global_position
		h = h * 31 + roundi(wp.x * 2.0) + roundi(wp.z * 2.0) * 7
	var objs: Array = game.guide.objects()
	for o: Node3D in objs:
		var op: Vector3 = o.global_position
		h = h * 31 + roundi(op.x * 2.0) + roundi(op.z * 2.0) * 11
	var one: Dictionary = game.encounters.marked()
	if not one.is_empty():
		var ep: Vector3 = one.who.global_position
		h = h * 31 + roundi(ep.x * 2.0) + roundi(ep.z * 2.0) * 13
	return h


func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	_time += dt
	_clock -= dt
	_redraw_accum += dt
	_dyn_accum += dt
	var me: Vector3 = game.player.global_position
	var at := Vector2(me.x, me.z)
	if _clock <= 0.0 or _of != game.world.site.id:
		_clock = 0.4
		if _of != game.world.site.id:
			_build()
			_dirty = true
		if _centre == Vector2.INF or at.distance_squared_to(_centre) > 16.0:
			_centre = at
			_refresh_near(at)
			_streets.queue_redraw()
			_dirty = true
		_see_guards(me)
	if _out_pos == Vector2.INF or at.distance_squared_to(_out_pos) > 0.25:
		_out_pos = at
		_out = not game.zones.inside(game.world.site.inside, me, 18.0)
	var target_scale := FAR if _out else NEAR
	if absf(_scale - target_scale) > 0.0005:
		_scale = lerpf(_scale, target_scale, 1.0 - exp(-2.0 * dt))
	else:
		_scale = target_scale
	var yaw: float = game.player.yaw
	var yaw_rate := absf(yaw - _prev_yaw) / maxf(dt, 0.001)
	_prev_yaw = yaw
	var moved_sq := INF if _draw_me == Vector2.INF else at.distance_squared_to(_draw_me)
	var dyaw := INF if _draw_yaw == INF else absf(yaw - _draw_yaw)
	var dscale := absf(_scale - _draw_scale)
	var resized := size != _draw_size
	var hot: bool = game.fight.hot() or game.watch.heat().level > 0
	var need_redraw := _dirty or resized or _redraw_accum >= 0.4
	if not need_redraw:
		var fast := hot or yaw_rate > 1.8
		if fast:
			if moved_sq > 0.0016 or dyaw > 0.004 or dscale > 0.001:
				need_redraw = true
			elif _dyn_accum >= 0.066:
				_dyn_accum = 0.0
				var sig := _dynamic_sig()
				if sig != _dyn_sig:
					_dyn_sig = sig
					need_redraw = true
		else:
			if _redraw_accum >= 0.032 and (moved_sq > 0.01 or dyaw > 0.008 or dscale > 0.0015):
				need_redraw = true
			elif _dyn_accum >= 0.12:
				_dyn_accum = 0.0
				var sig := _dynamic_sig()
				if sig != _dyn_sig:
					_dyn_sig = sig
					need_redraw = true
	if not need_redraw: return
	_dirty = false
	_redraw_accum = 0.0
	_draw_me = at
	_draw_yaw = yaw
	_draw_scale = _scale
	_draw_size = size
	var turn := Transform2D(yaw, Vector2.ZERO).scaled(Vector2.ONE * _scale)
	turn.origin = Vector2(size.x * 0.5, size.y * 0.62) - turn.basis_xform(at)
	_streets.transform = turn
	queue_redraw()


## Every guard about, whether he can be seen or not.
func _see_guards(me: Vector3) -> void:
	# Fewer than a hundred guards, versus 41 x 41 spatial buckets.
	for g: Node3D in game.watch.guards:
		if g.visible and g.global_position.distance_squared_to(me) <= 6400.0 and g.up(): _guards[g] = _time
	for g: Variant in game.marked: _guards[g] = _time
	if _guards.is_empty(): return
	_stale.clear()
	for g: Variant in _guards:
		if not is_instance_valid(g) or _time - float(_guards[g]) > 1.0: _stale.append(g)
	for g: Variant in _stale: _guards.erase(g)


func _draw_streets() -> void:
	const ORDER := [0, 1, 2, 0, 2, 3]
	if not _areas.is_empty():
		var av := PackedVector2Array()
		var ac := PackedColorArray()
		var ai := PackedInt32Array()
		av.resize(4 * _areas.size())
		ac.resize(av.size())
		ai.resize(6 * _areas.size())
		for i in _areas.size():
			var a: Array = _areas[i]
			var r: Rect2 = a[0]
			var col: Color = a[1]
			var base := i * 4
			av[base] = r.position
			av[base + 1] = Vector2(r.end.x, r.position.y)
			av[base + 2] = r.end
			av[base + 3] = Vector2(r.position.x, r.end.y)
			for j in 4: ac[base + j] = col
			for j in 6: ai[i * 6 + j] = base + ORDER[j]
		RenderingServer.canvas_item_add_triangle_array(_streets.get_canvas_item(), ai, av, ac)
	for r: PackedVector2Array in _roads: _streets.draw_polyline(r, Color("8a7a5c"), 3.0)
	# Each footprint is a convex quad. Submit its two triangles together
	# with the rest of the neighbourhood, in the original draw order.
	if _close.is_empty(): return
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	vertices.resize(4 * _close.size())
	colors.resize(vertices.size())
	indices.resize(6 * _close.size())
	for i in _close.size():
		var h: Dictionary = _close[i]
		var base := i * 4
		for j in 4:
			vertices[base + j] = h.pts[j]
			colors[base + j] = h.hue
		for j in 6: indices[i * 6 + j] = base + ORDER[j]
	RenderingServer.canvas_item_add_triangle_array(_streets.get_canvas_item(), indices, vertices, colors)


func _draw() -> void:
	# A round can start before the HUD has received its first layout.
	if minf(size.x, size.y) <= 22.0: return
	var p: Node3D = game.player
	var me := Vector2(p.global_position.x, p.global_position.z)
	var mid := Vector2(size.x * 0.5, size.y * 0.62)
	var turn := _streets.transform
	var way: PackedVector3Array = game.guide.route
	if way.size() > 1:
		draw_set_transform_matrix(turn)
		var wn := way.size()
		if _route_pts.size() != wn: _route_pts.resize(wn)
		_route_pts[0] = me
		for i in range(1, wn): _route_pts[i] = Vector2(way[i].x, way[i].z)
		var inv_scale := 1.0 / _scale
		draw_polyline(_route_pts, Color(INK, 0.8), 6.0 * inv_scale)
		draw_polyline(_route_pts, GOLD, 3.4 * inv_scale)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	var guard_bounds := Rect2(Vector2(-24., -24.), size + Vector2(48., 48.))
	_ensure_circle()
	_batch_v.clear()
	_batch_c.clear()
	_batch_i.clear()
	for g: Variant in _guards:
		if not is_instance_valid(g) or not g.is_inside_tree() or not g.up(): continue
		var q: Vector2 = turn * Vector2(g.global_position.x, g.global_position.z)
		if not guard_bounds.has_point(q): continue
		var hue := RED if g.mind == g.Mind.HUNT else (GOLD if g.meter > 0.3 else _GUARD_CALM_COL)
		var ang: float = p.yaw - g.rotation.y
		var ca := cos(ang)
		var sa := sin(ang)
		var cone_col := Color(hue, 0.22)
		var base := _batch_v.size()
		_batch_v.append(q)
		_batch_v.append(q + Vector2(-9.0 * ca + 20.0 * sa, -9.0 * sa - 20.0 * ca))
		_batch_v.append(q + Vector2(9.0 * ca + 20.0 * sa, 9.0 * sa - 20.0 * ca))
		_batch_c.append(cone_col)
		_batch_c.append(cone_col)
		_batch_c.append(cone_col)
		_batch_i.append(base)
		_batch_i.append(base + 1)
		_batch_i.append(base + 2)
		_push_circle(q, 4.2, INK)
		_push_circle(q, 3.2, hue)
	if not _batch_i.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _batch_i, _batch_v, _batch_c)
	var rect_6 := Rect2(6.0, 6.0, size.x - 12.0, size.y - 12.0)
	var chests_rows: Array = game.chests.rows
	var chests_n := chests_rows.size()
	for i: int in game.state.stashes:
		if i >= chests_n: continue
		var ca: Vector3 = chests_rows[i].at
		var h: Vector2 = turn * Vector2(ca.x, ca.z)
		if rect_6.has_point(h): house(h, 6.0)
	if game.healing.su_closet_open():
		var closet: Variant = game.healing.su_closet_at()
		if closet != null:
			var ch: Vector2 = turn * Vector2(closet.x, closet.z)
			if rect_6.has_point(ch): house(ch, 6.5)
	var svc_edge := Rect2(10.0, 10.0, size.x - 20.0, size.y - 20.0)
	var in_town := not _out
	_service_badge(game.healing.tea_at(), "T", _TEA_COL, me, mid, turn, svc_edge, in_town)
	_service_badge(game.healing.inn_at(), "I", _INN_COL, me, mid, turn, svc_edge, in_town)
	_service_badge(game.healing.food_store_at(), "F", _FOOD_COL, me, mid, turn, svc_edge, in_town)
	# Where he could hide, close by; larger while they look for him.
	var wanted: bool = game.watch.heat().level > 0
	var hide_r := 5.2 if wanted else 3.4
	var rect_5 := Rect2(5.0, 5.0, size.x - 10.0, size.y - 10.0)
	if _hide_unit.is_empty():
		_hide_unit.resize(13)
		_hide_lid.resize(13)
		for i in 13: _hide_unit[i] = Vector2(-1.0, -0.05).rotated(PI * i / 12.0)
	_batch_v.clear()
	_batch_c.clear()
	_batch_i.clear()
	for pt: Vector2 in _near_hides:
		if pt.distance_squared_to(me) > 8100.0: continue
		var h: Vector2 = turn * pt
		if not rect_5.has_point(h): continue
		_push_circle(h, hide_r + 1.8, INK)
		var lbase := _batch_v.size()
		for i in 13:
			_batch_v.append(h + _hide_unit[i] * hide_r)
			_batch_c.append(_HIDE_COL)
		for i in range(1, 12):
			_batch_i.append(lbase)
			_batch_i.append(lbase + i)
			_batch_i.append(lbase + i + 1)
		_push_circle(Vector2(h.x, h.y + hide_r * 0.48), hide_r * 0.34, _HIDE_COL)
	if not _batch_i.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _batch_i, _batch_v, _batch_c)
	# Stables that he knows, and his own horse, at the rim if it is far.
	var rect_8 := Rect2(8.0, 8.0, size.x - 16.0, size.y - 16.0)
	for y: Dictionary in game.riding.stables():
		if not y.found: continue
		var h: Vector2 = turn * Vector2(y.at.x, y.at.z)
		if rect_8.has_point(h): horseshoe(h, 6.0, PAPER)
	var mine: Node3D = game.riding.fav()
	if mine and mine != game.riding.on:
		var h: Vector2 = (turn * Vector2(mine.global_position.x, mine.global_position.z)).clamp(Vector2(11.0, 11.0), size - Vector2(11.0, 11.0))
		horseshoe(h, 6.5, JADE)
	# Whom it is about in the street, and who runs to tell.
	var clamp_min := Vector2(9.0, 9.0)
	var clamp_max := size - clamp_min
	for w: Node3D in game.watch.tellers():
		var at_: Vector2 = (turn * Vector2(w.global_position.x, w.global_position.z)).clamp(clamp_min, clamp_max)
		draw_circle(at_, 6.5, INK)
		draw_circle(at_, 5.0, _TELLER_COL)
	for o: Node3D in game.guide.objects():
		var at_: Vector2 = (turn * Vector2(o.global_position.x, o.global_position.z)).clamp(clamp_min, clamp_max)
		draw_circle(at_, 6.5, INK)
		draw_circle(at_, 5.0, RED if o.get("away") != null and o.is_in_group("watch") else GOLD)
	var one: Dictionary = game.encounters.marked()
	if not one.is_empty():
		var at_: Vector2 = (turn * Vector2(one.who.global_position.x, one.who.global_position.z)).clamp(clamp_min, clamp_max)
		draw_circle(at_, 6.5, INK)
		draw_circle(at_, 5.0, _ENCOUNTER_COL)
	var to: Dictionary = game.guide.target()
	if not to.is_empty():
		var q: Vector2 = turn * Vector2(to.at.x, to.at.z)
		var edge := Rect2(11.0, 11.0, size.x - 22.0, size.y - 22.0)
		if not edge.has_point(q):
			# At the rim, on the line towards it.
			var d := q - mid
			var k := INF
			if absf(d.x) > 0.01: k = minf(k, ((edge.end.x if d.x > 0.0 else edge.position.x) - mid.x) / d.x)
			if absf(d.y) > 0.01: k = minf(k, ((edge.end.y if d.y > 0.0 else edge.position.y) - mid.y) / d.y)
			q = mid + d * k
		diamond(q, 9, INK, true)
		diamond(q, 7, GOLD, true)
	# North, at the rim.
	var n := Vector2(0.0, -1.0).rotated(p.yaw)
	txt(mid + Vector2(n.x * (size.x * 0.5 - 12.0), n.y * (size.y * 0.36 - 10.0)).clamp(Vector2(10.0, 14.0) - mid, size - mid - Vector2(10.0, 6.0)) + Vector2(0.0, 5.0), "N", 13, PAPER, BOLD, 1, true)
	if size != _arrow_size:
		_arrow_size = size
		_arrow_outer = PackedVector2Array([mid + Vector2(0, -10), mid + Vector2(7, 8), mid + Vector2(0, 4), mid + Vector2(-7, 8)])
		_arrow_inner = PackedVector2Array([mid + Vector2(0, -7.5), mid + Vector2(5, 6), mid + Vector2(0, 3), mid + Vector2(-5, 6)])
	draw_colored_polygon(_arrow_outer, INK)
	draw_colored_polygon(_arrow_inner, Color.WHITE)
	draw_rect(Rect2(Vector2.ZERO, size), Color(PAPER, 0.35), false, 2.0)


func _service_badge(at: Variant, letter: String, hue: Color, me: Vector2, mid: Vector2, turn: Transform2D, edge: Rect2, in_town: bool) -> void:
	if at == null: return
	var wp := Vector2(at.x, at.z)
	if not in_town and wp.distance_squared_to(me) > 78400.0: return
	var q: Vector2 = turn * wp
	var inside := edge.has_point(q)
	if not inside:
		var d := q - mid
		var k := INF
		if absf(d.x) > 0.01: k = minf(k, ((edge.end.x if d.x > 0.0 else edge.position.x) - mid.x) / d.x)
		if absf(d.y) > 0.01: k = minf(k, ((edge.end.y if d.y > 0.0 else edge.position.y) - mid.y) / d.y)
		q = mid + d * k
	var r := 7.5 if inside else 6.0
	var alpha := 1.0 if inside else 0.85
	var col := Color(hue, alpha)
	draw_circle(q, r, Color(INK, alpha * 0.94))
	draw_arc(q, r, 0.0, TAU, 24, col, 1.8 if inside else 1.5, true)
	txt(q + Vector2(0.0, 4.2), letter, 12.0, col, BOLD, 1)
