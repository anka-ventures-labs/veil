extends "res://ui/ink.gd"
## The streets round the player, turned so that ahead is up: houses, walls,
## water, roads, the way to go in gold, and every guard about. Among doubles it
## shows all of them alike, and the way into the midst of them.

const ActCard := preload("res://ui/act_card.gd")
const Trail := preload("res://game/trail.gd")

## Pixels a metre, in town and in the open country.
const NEAR := 1.75
const FAR := 1.25
const HUE := {"water": Color("3b6f7f"), "pond": Color("3b6f7f"), "garden": Color("34503f"), "court": Color("454f4c"), "yard": Color("3b4644"), "drill": Color("4d4a3b")}

var _houses: Array[Dictionary] = []
var _of := ""
var _close: Array[Dictionary] = []
var _roads: Array[PackedVector2Array] = []
var _clock := 0.0
var _scale := NEAR
var _guards := {}
var _time := 0.0
var _streets := Node2D.new()
var _centre := Vector2.INF


func _ready() -> void:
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


func _build() -> void:
	_of = game.world.site.id
	_centre = Vector2.INF
	_guards.clear()
	_houses.clear()
	_roads.clear()
	for b: Dictionary in game.world.plan.buildings:
		var p: Dictionary = game.world.place(b.id)
		if p.is_empty(): continue
		var h := Vector2(p.size.x, p.size.z) * 0.5
		var pts := PackedVector2Array()
		for c: Vector2 in [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)]:
			var q: Vector3 = p.at + Basis(Vector3.UP, p.yaw) * Vector3(c.x, 0, c.y)
			pts.append(Vector2(q.x, q.z))
		_houses.append({"pts": pts, "at": Vector2(p.at.x, p.at.z), "hue": Color("9b9d95") if "wall" in p.kind or "corner" in p.kind or "bastion" in p.kind else (Color("b3674f") if "gate" in p.kind or "hall" in p.kind else Color("7d7a6e"))})
	var land: Variant = game.world.get("country")
	if land and land.has_method("ways"):
		for way: Dictionary in land.ways().values(): _roads.append(PackedVector2Array(way.points.map(func(p: Array) -> Vector2: return Vector2(p[0], p[2]))))


func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	_time += dt
	_clock -= dt
	var me: Vector3 = game.player.global_position
	if _clock <= 0.0 or _of != game.world.site.id:
		_clock = 0.4
		if _of != game.world.site.id: _build()
		var at := Vector2(me.x, me.z)
		if at != _centre:
			_centre = at
			_close = _houses.filter(func(h: Dictionary) -> bool: return h.at.distance_squared_to(at) < 26000.0)
			_streets.queue_redraw()
		_see_guards(me)
	var out: bool = not game.zones.inside(game.world.site.inside, me, 18.0)
	_scale = lerpf(_scale, FAR if out else NEAR, 1.0 - exp(-2.0 * dt))
	var turn := Transform2D(game.player.yaw, Vector2.ZERO).scaled(Vector2.ONE * _scale)
	turn.origin = Vector2(size.x * 0.5, size.y * 0.62) - turn.basis_xform(Vector2(me.x, me.z))
	_streets.transform = turn
	queue_redraw()


## Every guard about, whether he can be seen or not.
func _see_guards(me: Vector3) -> void:
	# Fewer than a hundred guards, versus 41 x 41 spatial buckets.
	for g: Node3D in game.watch.guards:
		if g.visible and g.global_position.distance_squared_to(me) <= 6400.0 and g.up(): _guards[g] = _time
	for g: Variant in game.marked: _guards[g] = _time
	for g: Variant in _guards.keys():
		if not is_instance_valid(g) or _time - float(_guards[g]) > 1.0: _guards.erase(g)


func _draw_streets() -> void:
	for a: Dictionary in game.world.plan.areas:
		if HUE.has(a.kind): _streets.draw_rect(Rect2(a.box[0], a.box[1], a.box[2] - a.box[0], a.box[3] - a.box[1]), HUE[a.kind])
	for r in _roads: _streets.draw_polyline(r, Color("8a7a5c"), 3.0)
	for h in _close: _streets.draw_colored_polygon(h.pts, h.hue)


func _draw() -> void:
	# A round can start before the HUD has received its first layout.
	if minf(size.x, size.y) <= 22.0: return
	var p: Node3D = game.player
	var me := Vector2(p.global_position.x, p.global_position.z)
	var mid := Vector2(size.x * 0.5, size.y * 0.62)
	var turn := _streets.transform
	draw_set_transform_matrix(turn)
	var to: Dictionary = Trail.target(game)
	var way: PackedVector3Array = Trail.way_to(game, to)
	if way.size() > 1:
		var line := PackedVector2Array([me])
		for i in range(1, way.size()): line.append(Vector2(way[i].x, way[i].z))
		draw_polyline(line, Color(INK, 0.8), 6.0 / _scale)
		draw_polyline(line, GOLD, 3.4 / _scale)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for g: Variant in _guards:
		if not is_instance_valid(g) or not g.is_inside_tree() or not g.up(): continue
		var q: Vector2 = turn * Vector2(g.global_position.x, g.global_position.z)
		var hue := RED if g.mind == g.Mind.HUNT else (GOLD if g.meter > 0.3 else Color("e8ebe6"))
		draw_set_transform(q, p.yaw - g.rotation.y)
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(-9, -20), Vector2(9, -20)]), Color(hue, 0.22))
		draw_set_transform(Vector2.ZERO)
		draw_circle(q, 4.2, INK)
		draw_circle(q, 3.2, hue)
	for i: int in game.state.stashes:
		if i >= game.chests.rows.size(): continue
		var h: Vector2 = turn * Vector2(game.chests.rows[i].at.x, game.chests.rows[i].at.z)
		if Rect2(Vector2.ZERO, size).grow(-6).has_point(h): house(h, 6.0)
	# Where he could hide, close by; larger while they look for him.
	var wanted: bool = game.watch.heat().level > 0
	for kind: String in ["hide", "barrel"]:
		for m: Dictionary in game.marks.of(kind):
			if Vector2(m.at.x, m.at.z).distance_to(me) > 90.0: continue
			var h: Vector2 = turn * Vector2(m.at.x, m.at.z)
			if Rect2(Vector2.ZERO, size).grow(-5).has_point(h): hideaway(h, 5.2 if wanted else 3.4)
	# Stables that he knows, and his own horse, at the rim if it is far.
	for y: Dictionary in game.riding.stables():
		if not y.found: continue
		var h: Vector2 = turn * Vector2(y.at.x, y.at.z)
		if Rect2(Vector2.ZERO, size).grow(-8).has_point(h): horseshoe(h, 6.0, PAPER)
	var mine: Node3D = game.riding.fav()
	if mine and mine != game.riding.on:
		var h: Vector2 = (turn * Vector2(mine.global_position.x, mine.global_position.z)).clamp(Vector2(11, 11), size - Vector2(11, 11))
		horseshoe(h, 6.5, JADE)
	# Whom it is about in the street, and who runs to tell.
	var others: Array = game.watch.tellers().map(func(w: Node3D) -> Array: return [w, Color("f0a24a")])
	var one: Dictionary = game.encounters.marked()
	for o: Node3D in ActCard.aims(game): others.append([o, RED if o.get("away") != null and o.is_in_group("watch") else GOLD])
	if not one.is_empty(): others.append([one.who, Color("7fd0e8")])
	for o: Array in others:
		var at_: Vector2 = (turn * Vector2(o[0].global_position.x, o[0].global_position.z)).clamp(Vector2(9, 9), size - Vector2(9, 9))
		draw_circle(at_, 6.5, INK)
		draw_circle(at_, 5.0, o[1])
	# Each of them has his own mark.
	if not to.is_empty() and not to.has("wide"):
		var q: Vector2 = turn * Vector2(to.at.x, to.at.z)
		var edge := Rect2(Vector2.ZERO, size).grow(-11)
		if not edge.has_point(q):
			# At the rim, on the line towards it.
			var d := q - mid
			var k := INF
			for i in 2:
				if absf(d[i]) > 0.01: k = minf(k, ((edge.end[i] if d[i] > 0.0 else edge.position[i]) - mid[i]) / d[i])
			q = mid + d * k
		diamond(q, 9, INK, true)
		diamond(q, 7, GOLD, true)
	# North, at the rim.
	var n := Vector2(0, -1).rotated(p.yaw)
	txt(mid + Vector2(n.x * (size.x * 0.5 - 12), n.y * (size.y * 0.36 - 10)).clamp(Vector2(10, 14) - mid, size - mid - Vector2(10, 6)) + Vector2(0, 5), "N", 13, PAPER, BOLD, 1, true)
	draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -10), mid + Vector2(7, 8), mid + Vector2(0, 4), mid + Vector2(-7, 8)]), INK)
	draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -7.5), mid + Vector2(5, 6), mid + Vector2(0, 3), mid + Vector2(-5, 6)]), Color.WHITE)
	draw_rect(Rect2(Vector2.ZERO, size), Color(PAPER, 0.35), false, 2.0)
