extends "res://ui/ink.gd"
## What is on the screen while playing. Each thing shows when it changes or
## matters and then goes.

const Controls := preload("res://game/controls.gd")
const Stealth := preload("res://ui/stealth.gd")
const Icons := preload("res://ui/icons.gd")
const ActCard := preload("res://ui/act_card.gd")
const Trouble := preload("res://ui/trouble.gd")
const Minimap := preload("res://ui/minimap.gd")
## The small map: how far from the edges, and how large.
const CHART := Rect2(40, 62, 248, 168)
const POINTS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const GOODS := ["coin", "timber", "salvage", "medicine"]

var _until := {}
var _was := {}
var _time := 0.0
var _ward := ""
var _hits: Array[Dictionary] = []
var _fallen := 0.0
var _meter := 0.0
## How far down the last notice reached.
var _told := 0.0
var _chart := Minimap.new()
var _goods_text := ""
## How white the flash has left everything.
var _white := 0.0
## Whom the reticle of the binoculars is on: how far he is stands under it, and nowhere else.
var _ranged: Node3D = null


func _ready() -> void:
	_chart.game = game
	add_child(_chart)
	_chart.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_chart.position = Vector2(CHART.position.x, size.y - CHART.position.y - CHART.size.y)
	_chart.size = CHART.size


## How strongly to draw something that was last touched at some time.
func _show(what: String, hold := 4.0) -> float:
	return clampf((float(_until.get(what, -9.0)) + hold - _time) / 0.8, 0.0, 1.0)


func _touch(what: String, value: Variant) -> void:
	if not _was.has(what) or _was[what] != value: _until[what] = _time
	_was[what] = value


func enter(ward: String) -> void:
	_ward = ward
	_until.ward = _time


func objective() -> void:
	_until.objective = _time


## A few words in the middle, for a moment, about what has just happened to him.
func tell(words: String, bad := true) -> void:
	_until.tell = _time
	_was.tell = words
	_was.tell_bad = bad


func whistled(heard: int) -> void:
	_until.whistle = _time
	_was.whistle = heard


func dazzle(much: float) -> void:
	_white = maxf(_white, much * 1.6)


## Seconds that a hit is shown for.
const HIT_SHOWN := 2.2


func struck(from: Vector3) -> void:
	var by: Node3D = null
	if from != Vector3.INF:
		for g: Node3D in game.watch.guards:
			if is_instance_valid(g) and g.up() and g.global_position.distance_to(from) < 1.4: by = g
	_hits.append({"from": from, "at": _time, "much": game.player.hurt_by, "who": by})


## Which way somebody is on the screen: up is ahead of the camera, right is right.
func way_to(at: Vector3) -> float:
	var d: Vector3 = at - game.player.global_position
	return atan2(d.z, d.x) + game.view.global_basis.get_euler().y


## A blow or a bolt has told, and from there: the edge of the picture on that
## side goes red, and a broad mark with a point stands round the middle until he
## has had time to turn. It turns with the camera.
func _hit(mid: Vector2, h: Dictionary, k: float) -> void:
	var angle := way_to(h.from)
	var way := Vector2.from_angle(angle)
	var much := clampf(h.much / 30.0, 0.45, 1.3)
	var a := smoothstep(0.0, 0.45, k)
	var red := Color(0.75, 0.05, 0.03, 0.62 * a * k * much)
	var none := Color(red, 0.0)
	var deep := Vector2(size.x * 0.26, size.y * 0.34)
	if way.x > 0.38: fade(Rect2(size.x - deep.x, 0, deep.x, size.y), none, Color(red, red.a * way.x))
	if way.x < -0.38: fade(Rect2(0, 0, deep.x, size.y), Color(red, -red.a * way.x), none)
	if way.y > 0.38: fade(Rect2(0, size.y - deep.y, size.x, deep.y), none, Color(red, red.a * way.y), false)
	if way.y < -0.38: fade(Rect2(0, 0, size.x, deep.y), Color(red, -red.a * way.y), none, false)
	var r := 196.0 + 26.0 * smoothstep(0.86, 1.0, k)
	var half := 0.42 * much
	# Thick in the middle and thin at the ends, on black, so that it reads on any ground.
	for pass_: Array in [[Color(0, 0, 0, 0.5 * a), 7.0], [Color(1.0, 0.20, 0.12, a), 0.0]]:
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in 25:
			var t := i / 24.0 * 2.0 - 1.0
			var thick: float = (20.0 * much * (1.0 - t * t) + 2.0 + pass_[1]) * 0.5
			var dir := Vector2.from_angle(angle + t * (half + pass_[1] * 0.004))
			outer.append(mid + dir * (r + thick))
			inner.append(mid + dir * (r - thick))
		inner.reverse()
		outer.append_array(inner)
		draw_colored_polygon(outer, pass_[0])
	var tip := mid + way * (r + 34.0 * much)
	var side := way.orthogonal() * 13.0 * much
	draw_colored_polygon(PackedVector2Array([tip, mid + way * (r + 12.0 * much) + side, mid + way * (r + 12.0 * much) - side]), Color(1.0, 0.20, 0.12, a))
	# Who it was, if he stands in the picture.
	if is_instance_valid(h.who) and h.who.is_inside_tree() and h.who.up():
		# In a close fight the marker can cross the camera before the attacker does.
		var head: Vector3 = h.who.eye() + Vector3.UP * 0.62
		if game.view.is_position_behind(head): return
		var q: Vector2 = game.view.unproject_position(head)
		if not q.is_finite() or not Rect2(Vector2.ZERO, size).grow(20.0).has_point(q): return
		draw_colored_polygon(PackedVector2Array([q + Vector2(-15, -20), q + Vector2(15, -20), q + Vector2(0, 2)]), Color(INK, 0.8 * a))
		draw_colored_polygon(PackedVector2Array([q + Vector2(-11, -17), q + Vector2(11, -17), q + Vector2(0, -2)]), Color(1.0, 0.20, 0.12, a))


## Those who are about to strike or shoot and cannot be seen: at the edge of the
## picture, before it lands.
func _behind() -> void:
	if game.player.gone: return
	var frame := Rect2(Vector2(40, 40), size - Vector2(80, 80))
	for g: Node3D in game.watch.guards + game.brawls.fighters:
		if not is_instance_valid(g) or not g.up() or g.striking < 0.0 or g.away > 80.0: continue
		var at: Vector3 = g.eye()
		if not game.view.is_position_behind(at) and frame.has_point(game.view.unproject_position(at)): continue
		var whole: float = g.tell_length()
		var near := clampf(1.0 - g.striking / whole, 0.0, 1.0)
		var way := Vector2.from_angle(way_to(g.global_position))
		var room := size * 0.5 - Vector2(120, 130)
		var q := beside(size * 0.5 + way * minf(room.x / maxf(absf(way.x), 0.001), room.y / maxf(absf(way.y), 0.001)), 60.0)
		var big := 24.0 + 7.0 * near
		draw_circle(q, big + 4.0, Color(INK, 0.8))
		var warning := Color(1.0, 0.20, 0.12) if g.using_bow() else _tell_colour(g)
		draw_circle(q, big, Color(warning, 0.55 + 0.45 * near))
		draw_arc(q, big + 5.0, -PI * 0.5, -PI * 0.5 + TAU * near, 32, PAPER, 3.0, true)
		var side := way.orthogonal() * 10.0
		draw_colored_polygon(PackedVector2Array([q + way * (big + 20.0), q + way * (big + 6.0) + side, q + way * (big + 6.0) - side]), warning)
		txt(q + Vector2(0, 10), "!", 28, INK, BOLD, 1)
		var prompt := "Dodge" if g.red else "Counter"
		if g == game.fight.cue: prompt += "  " + Controls.hint("jump" if g.red else "counter")
		txt(q + Vector2(0, big + 24.0), "Crossbow, %d m" % roundi(g.away) if g.using_bow() else prompt, 15, PAPER, BOLD, 1, true)


func fall() -> void:
	_fallen = _time


func reset() -> void:
	_hits.clear()
	_was.clear()
	_until.clear()
	_fallen = 0.0


func _process(dt: float) -> void:
	_time += dt
	_white = maxf(0.0, _white - dt * 0.38)
	_chart.visible = _with_map()
	queue_redraw()


## Not among doubles: the dot on it would say which of them is the real one.
func _with_map() -> bool:
	return visible and not (game.sparring and (game._pressure or game._pub)) and game.settings.of("minimap") and not game.player.gone and game.rifle.glass() <= 0.5 and game.glass_up == 0 and not (ActCard.boss(game) and not ActCard.alike(game).is_empty())


## The boxes on the screen, as they stood in the last picture. A marker at the edge
## keeps out of them.
var boxes: Array[Rect2] = []
var _boxes_now: Array[Rect2] = []


func box(r: Rect2) -> void:
	_boxes_now.append(r)


## The nearest place for a marker that no box covers, towards the middle.
func beside(p: Vector2, room := 46.0) -> Vector2:
	for r: Rect2 in boxes:
		if r.grow(room).has_point(p): p.x = r.end.x + room if r.get_center().x < size.x * 0.5 else r.position.x - room
	return p


## Keep the street visible in the endurance round. A circle means a
## counter, a diamond means a dodge. Neither depends on colour alone.
func _pressure_round() -> void:
	var f: Node = game.fight
	var remaining: int = game._pairs_left * 2
	for g: Node3D in game.watch.guards + game.brawls.fighters:
		if not is_instance_valid(g) or not g.up(): continue
		remaining += 1
		if g.striking < 0.0 or g.using_bow() or g.away > 3.25: continue
		var head: Vector3 = g.eye() + Vector3.UP * 0.52
		var q: Vector2 = game.view.unproject_position(head)
		var half := size * 0.5
		var margin := half - Vector2(62, 95)
		var edge: bool = game.view.is_position_behind(head) or not Rect2(half - margin, margin * 2.0).has_point(q)
		var colour := _tell_colour(g)
		if edge:
			var way := Vector2.from_angle(way_to(g.global_position))
			q = half + way * minf(margin.x / maxf(absf(way.x), 0.001), margin.y / maxf(absf(way.y), 0.001))
			var side := way.orthogonal() * 7.0
			draw_colored_polygon(PackedVector2Array([q + way * 40.0, q + way * 29.0 + side, q + way * 29.0 - side]), colour)
		var left := clampf(g.striking / g.tell_length(), 0.0, 1.0)
		var radius := 15.0 + 11.0 * left
		if g.red:
			diamond(q, radius + 5, Color(INK, 0.88), true)
			diamond(q, radius + 2, colour)
			txt(q + Vector2(0, 7), "!", 20, colour, BOLD, 1)
		else:
			draw_circle(q, radius + 2.0, Color(INK, 0.82))
			draw_arc(q, radius, -PI * 0.5, TAU * left - PI * 0.5, 40, colour, 3.0, true)
			diamond(q, 6.0, colour, true)
		if g == f.cue:
			var tip := q - Vector2(0, radius + 9)
			draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-9, -10), tip + Vector2(9, -10)]), colour)
	fade(Rect2(0, 0, size.x, 122), Color(INK, 0.66), Color(INK, 0.0), false)
	txt(Vector2(40, 63), "%02d" % f.flow, 42, PAPER, SERIF, 0, true)
	txt(Vector2(104, 58), "COMBO", 15, GOLD, BOLD, 0, true)
	txt(Vector2(size.x - 40, 63), "%02d" % remaining, 42, PAPER, SERIF, 2, true)
	txt(Vector2(size.x - 104, 58), "BRAWLERS" if game._pub else "GUARDS", 15, PAPER, BOLD, 2, true)
	for i in f.FULL:
		draw_rect(Rect2(41 + i * 15.5, 75, 12, 4), GOLD if i < f.charge else Color(INK, 0.52))
	fade(Rect2(0, size.y - 114, size.x, 114), Color(INK, 0.0), Color(INK, 0.57), false)
	var health: float = game.state.health / game.state.full()
	draw_rect(Rect2(40, size.y - 44, 124, 5), Color(INK, 0.52))
	draw_rect(Rect2(40, size.y - 44, 124 * health, 5), JADE if health > 0.3 else RED)
	draw_rect(Rect2(40, size.y - 36, 124 * game.player.stamina, 3), PAPER)
	_harm(size * 0.5)
	if game.wheel_up:
		_wheel(size * 0.5)
		return
	var shown := _show("tell", 1.1)
	if game._pub and remaining == 0:
		if not game.view.showing_finish():
			txt(Vector2(size.x * 0.5, 62), "Press Enter to fight again", 22, PAPER, BOLD, 1, true)
	elif shown > 0.0 and _was.has("tell"):
		txt(Vector2(size.x * 0.5, 62), _was.tell, 24, Color(PAPER, shown), BOLD, 1, true)
	if game.player.armed: return
	if game.settings.of("strip"): _practice_keys()
	if not _defence_prompt() and remaining > 0:
		if f.clinched():
			_combat_key("takedown", "Aim + throw", GOLD)
		elif f.reply_to():
			_combat_key("fire", "Riposte", JADE)
		elif f.open():
			_combat_key("use", "Finish", GOLD)


## Keep the input in one place even if the attacker crosses the camera.
## Count down only the part of the wind-up where the button works.
func _defence_prompt() -> bool:
	var g: Node3D = game.fight.cue
	if not is_instance_valid(g) or not g.up() or g.striking < 0.0: return false
	var duration: float = game.fight.EVADE_WINDOW if g.red else g.PARRY
	_combat_key("jump" if g.red else "counter", "Dodge" if g.red else "Counter", RED if g.red else _tell_colour(g), clampf(g.striking / duration, 0.0, 1.0))
	return true


func _combat_key(action: String, verb: String, colour: Color, left := -1.0) -> void:
	var key := Controls.hint(action)
	var cap := maxf(58.0, width(key, 24, BOLD) + 32.0)
	var wide := cap + width(verb, 25, BOLD) + 58.0
	var high := pt(25) + 41.0
	var at := Vector2((size.x - wide) * 0.5, size.y * 0.78 - high * 0.5).round()
	var plate := Rect2(at, Vector2(wide, high))
	draw_rect(plate.grow(2), Color(INK, 0.55))
	draw_rect(plate, Color(INK, 0.94))
	draw_rect(Rect2(at + Vector2(10, 9), Vector2(cap, high - 22)), colour)
	var y := at.y + high * 0.5 - 2.0
	txt(Vector2(at.x + 10 + cap * 0.5, y + pt(24) * 0.36), key, 24, INK, BOLD, 1)
	txt(Vector2(at.x + cap + 29, y + pt(25) * 0.36), verb, 25, PAPER, BOLD)
	if left >= 0.0:
		draw_rect(Rect2(at + Vector2(0, high - 4), Vector2(wide, 4)), RULE)
		draw_rect(Rect2(at + Vector2(0, high - 4), Vector2(wide * left, 4)), colour)


func _practice_keys() -> void:
	var trapped: bool = game.fight.clinched()
	var pairs := [[Controls.hint("fire"), "Elbow" if trapped else "Strike"], [Controls.hint("reload"), "Knee" if trapped else "Heavy"],
		[Controls.hint("kill"), "Cut"], [Controls.hint("takedown"), "Throw" if trapped else "Grab"],
		[Controls.hint("counter"), "Counter / hold guard"], [Controls.hint("jump"), "Dodge"]]
	if game.reach.grab.on():
		pairs = [[Controls.hint("fire"), "Knock out"], [Controls.hint("kill"), "Kill"], [Controls.hint("takedown"), "Throw"], [Controls.hint("jump"), "Release"]]
	var wide := 0.0
	for pair: Array in pairs: wide += keycap_wide(pair[0], pair[1])
	var gap := clampf((size.x - 365.0 - wide) / (pairs.size() - 1), 8.0, 24.0)
	wide += gap * (pairs.size() - 1)
	var x := (size.x - wide) * 0.5
	var y := size.y - (96.0 if x < 180 else 62.0)
	draw_rect(Rect2(x - 13, y - 5, wide + 26, pt(14) + 22), Color(INK, 0.72))
	for pair: Array in pairs:
		x += keycap(Vector2(x, y), pair[0], pair[1]) + gap


func _tell_colour(g: Node3D) -> Color:
	if g.red: return Color("ff563f")
	return GOLD if g.striking <= game.fight.PERFECT else Color("86dafb")


func _draw() -> void:
	if game.sparring and (game._pressure or game._pub) and not game.player.gone:
		_pressure_round()
		return
	boxes = _boxes_now
	_boxes_now = []
	box(Rect2(CHART.position.x, size.y - CHART.position.y - CHART.size.y, CHART.size.x, CHART.size.y))
	var p: Node3D = game.player
	var state: RefCounted = game.state
	var mid := size * 0.5
	_touch("health", int(state.health))
	var goods := Vector4i(state.bag.get("coin", 0), state.bag.get("timber", 0), state.bag.get("salvage", 0), state.bag.get("medicine", 0))
	if _was.get("bag") != goods:
		_touch("bag", goods)
		_goods_text = "      ".join(GOODS.map(func(i: String) -> String: return "%d  %s" % [state.bag.get(i, 0), game.story.goods.items[i].name.to_lower()]))
	_touch("rounds", [game.rifle.which, game.rifle.gun.count(), game.rifle.spare(), p.armed])
	_touch("throw", [game.throwing.kind, state.bag.get(game.throwing.kind, 0)])
	_touch("clothes", state.worn)
	_ranged = null
	var glass: bool = game.rifle.glass() > 0.5
	if glass:
		_scope(mid)
		_tracked(size.y * 0.43)
		_aimed(size.y * 0.44)
		Trouble.marks(self, game)
	elif game.glass_up > 0:
		_binoculars(mid)
		_tracked(size.y * 0.42)
		_aimed(size.y * 0.44)
		Trouble.marks(self, game)
		_lesson(size.y * 0.6)
		_objective()
		_night_badge()
		return
	else:
		fade(Rect2(0, size.y - 150, size.x, 150), Color(INK, 0.0), Color(INK, 0.55), false)
		fade(Rect2(0, 0, size.x, 110), Color(INK, 0.5), Color(INK, 0.0), false)
		_compass(Vector2(mid.x, 44))
		_tracked()
		_aimed()
		_foes()
		ActCard.strength(self, game)
		if p.armed: _cross(mid)
		elif p.wields == "crossbow": _bow_cross(mid)
		elif not game.throwing.aiming: draw_circle(mid, 1.8, Color(1, 1, 1, 0.55))
	_arcs(mid)
	_behind()
	if not glass:
		_status(state, p)
		_things(state, p)
		_horse()
		_prompts(mid, p)
		_strip(mid, p)
		if not game.watch.hunted(): _card(mid)
		_hearing(mid)
		_flow(mid)
		var told := _show("tell", 1.3)
		if told > 0.0: txt(mid + Vector2(0, -130), str(_was.get("tell", "")), 22 if _was.get("tell_bad", true) else 30, Color(RED if _was.get("tell_bad", true) else GOLD, told), BOLD if _was.get("tell_bad", true) else SERIF, 1, true)
		_drill(mid)
		_breath(mid)
		Trouble.heads(self, game)
		Trouble.marks(self, game)
		Trouble.whistle(self, game, _time - float(_until.get("whistle", -9.0)), int(_was.get("whistle", 0)))
	Stealth.draw(self, game)
	_lesson(size.y * 0.6 if glass else Trouble.panel(self, game))
	_ward_name()
	_lines(mid)
	_night_badge()
	_harm(mid)
	if game.wheel_up: _wheel(mid)
	elif not glass:
		if not _defence_prompt() and game.fight.clinched():
			_combat_key("takedown", "Aim + throw", GOLD)
	if _white > 0.0: draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, clampf(_white, 0.0, 1.0)))
	if _fallen > 0.0 and p.gone:
		var k := clampf((_time - _fallen) / 1.6, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.03, k))
		if game.sparring:
			txt(mid, "Press Enter to fight again", 32, Color(PAPER, k), SERIF, 1)
			txt(mid + Vector2(0, 44), "Esc  ·  Pause", 18, Color(GOLD, k), BOLD, 1)
		else: txt(mid, "Taken", 58, Color(PAPER, k), SERIF, 1)


## Night vision is on: up in the corner, through a glass as well.
func _night_badge() -> void:
	if not game.goggles.on or game.player.gone: return
	var c := Color("7dffa6")
	var plate := Rect2(CHART.position.x, 8, width("NVG", 13, BOLD) + 44, pt(13) + 11)
	draw_rect(plate, Color(INK, 0.82))
	draw_rect(plate, Color(c, 0.55), false, 1.2)
	Icons.draw(self, "goggles", Vector2(plate.position.x + 18, plate.get_center().y), 8, c)
	txt(Vector2(plate.position.x + 34, plate.get_center().y + pt(13) * 0.36), "NVG", 13, c, BOLD)


func _compass(at: Vector2) -> void:
	var base := rad_to_deg(-game.player.yaw)
	var first := roundi(base / 5.0)
	for i in range(first - 11, first + 12):
		var off := (i * 5.0 - base) * 4.6
		var a := clampf(1.0 - absf(off) / 255.0, 0.0, 1.0) * 0.9
		if i % 9 == 0: txt(at + Vector2(off, 4), POINTS[posmod(int(i / 9.0), 8)], 15, Color(PAPER, a), BOLD, 1, true)
		else: draw_line(at + Vector2(off, -5), at + Vector2(off, 1), Color(PAPER, a * 0.6), 1.2, true)
	diamond(at + Vector2(0, 15), 3.5, GOLD, true)
	txt(at + Vector2(0, 38), _clock_line(), 13, Color(MUTE, 0.9), BOLD, 1, true)
	var to := _target()
	if not to.is_empty():
		var d: Vector3 = to.at - game.player.global_position
		var turn := wrapf(atan2(d.x, -d.z) + game.player.yaw, -PI, PI)
		diamond(at + Vector2(clampf(rad_to_deg(turn) * 4.6, -240, 240), -20), 6, GOLD, true)


func _clock_line() -> String:
	return "Day %d    %s%s" % [game.state.day, clock(game.state.hour), "    CURFEW" if game.curfew() else ""]


## Where the mission goes. One among doubles is not pointed out: then it is the
## middle of them all, and `alike` says so.
func _target() -> Dictionary:
	var to: Dictionary = game.guide.target()
	var same := ActCard.alike(game)
	if to.is_empty() or same.is_empty() or to.at.distance_to(same[0].global_position) > 1.5: return to
	to.at = same.reduce(func(sum: Vector3, g: Node3D) -> Vector3: return sum + g.global_position, Vector3.ZERO) / same.size()
	to.alike = true
	return to


## Brackets round what the mission is about, never so small that they cannot be
## seen, with how far it is.
func _aimed(round_ := 0.0) -> void:
	var view: Camera3D = game.view
	var mid := size * 0.5
	for o: Node3D in ActCard.aims(game):
		var tall := 0.42 if o is StaticBody3D else 1.75
		var far: float = view.global_position.distance_to(o.global_position)
		if far > 420.0 or o.get("away") != null and far > 60.0 and round_ <= 0.0: continue
		var at: Vector3 = o.global_position + Vector3(0, tall * 0.5, 0)
		if view.is_position_behind(at): continue
		var q := view.unproject_position(at)
		if round_ > 0.0 and q.distance_to(mid) > round_: continue
		var half := maxf(absf(view.unproject_position(at + Vector3(0, tall * 0.5, 0)).y - q.y) + 6.0, 13.0 + 2.0 * sin(_time * 4.0))
		var wide := half * (1.0 if tall < 1.0 else 0.62)
		for x: float in [-1.0, 1.0]: for y: float in [-1.0, 1.0]:
			var corner := q + Vector2(x * wide, y * half)
			for pass_: Array in [[Color(INK, 0.8), 4.5], [GOLD, 2.2]]:
				draw_line(corner, corner - Vector2(x * wide * 0.5, 0), pass_[0], pass_[1], true)
				draw_line(corner, corner - Vector2(0, y * half * 0.5), pass_[0], pass_[1], true)
		if o != _ranged: txt(q + Vector2(0, half + 18), "%d m" % roundi(game.player.global_position.distance_to(o.global_position)), 14, PAPER, BOLD, 1, true)


## The marker over the place to go to. When that is out of the picture it waits
## at the edge, with an arrow that says which way to turn.
## Through a glass it keeps within the round of it: `round_` pixels from the middle.
func _tracked(round_ := 0.0) -> void:
	var to := _target()
	if to.is_empty() or game.player.gone or (ActCard.boss(game) and not game.player.armed): return
	var at: Vector3 = to.at + Vector3(0, 2.1, 0)
	var far: float = game.player.global_position.distance_to(to.at)
	# Each of them has his own mark.
	if to.has("alike") and far < 150.0: return
	var way: float = maxf(far, game.guide.metres)
	var view: Camera3D = game.view
	var behind: bool = view.is_position_behind(at)
	var p: Vector2 = view.unproject_position(at) if not behind else Vector2.ZERO
	var mid := size * 0.5
	var room := Rect2(70, 150, size.x - 140, size.y - 400)
	# Through a glass, and with what he will shoot before him, it is the straight line that counts.
	var aims: Array = ActCard.aims(game)
	var words := "%d m" % roundi(far if round_ > 0.0 or not aims.is_empty() else way)
	if behind or (p.distance_to(mid) > round_ if round_ > 0.0 else not room.has_point(p)):
		var d: Vector3 = view.global_basis.inverse() * (at - view.global_position)
		var dir := Vector2(d.x, -d.y * 0.35)
		if behind and absf(dir.x) < 0.2 * absf(d.z): dir.x = (1.0 if d.x >= 0.0 else -1.0) * absf(d.z)
		dir = dir.normalized()
		var half := Vector2(size.x * 0.5 - 96, size.y * 0.5 - 215)
		p = mid + dir * (round_ if round_ > 0.0 else minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001)))
		if round_ <= 0.0: p = beside(p)
		var tip := p + dir * 27
		var side := dir.orthogonal() * 9
		draw_colored_polygon(PackedVector2Array([tip, p + dir * 15 + side, p + dir * 15 - side]), GOLD)
	elif far < 2.5: return
	# The brackets are round it already.
	elif aims.any(func(o: Node3D) -> bool: return o.global_position.distance_to(to.at) < 3.0) and (round_ > 0.0 or aims[0] is StaticBody3D): return
	# On whom he aims at it is only a ring, or it would hide him.
	elif round_ > 0.0 and p.distance_to(mid) < 70.0:
		diamond(p - Vector2(0, 46), 9, INK, true)
		diamond(p - Vector2(0, 46), 6.5, GOLD, true)
		return
	var pulse := 1.0 + 0.10 * sin(_time * 3.2)
	diamond(p, 13 * pulse, Color(INK, 0.85), true)
	diamond(p, 9.5 * pulse, GOLD, true)
	diamond(p, 4, INK, true)
	# On a roof, a tower or a deck, or down below: how much higher or lower.
	var rise: float = game.beacon.rise(to.at)
	if rise != 0.0:
		words += "   %d m %s" % [roundi(absf(rise)), "up" if rise > 0.0 else "down"]
		var tip := Vector2(0, -5 if rise > 0.0 else 5)
		for i in 2:
			var c := p + Vector2(24, (i * 2 - 1) * 5.0)
			for pass_: Array in [[Color(INK, 0.85), 5.0], [GOLD, 2.4]]: draw_polyline(PackedVector2Array([c + Vector2(-6, 0) - tip * 0.5, c + tip * 0.5, c + Vector2(6, 0) - tip * 0.5]), pass_[0], pass_[1], true)
	txt(p + Vector2(0, 32), words, 17, PAPER, BOLD, 1, true)
	var goal: Dictionary = game.beacon.goal
	var does: String = goal.get("does", to.name) if goal.get("kind", "") in ["use", "paper", "talk", "listen", "chest", "board", "shelter"] or goal.has("sleep") else to.name
	if goal.get("kind", "") == "paper": does = "Read: " + does
	if does != "" and far < 60.0: txt(p - Vector2(0, 21), does, 17, PAPER, BOLD, 1, true)


## For the crossbow: a ring that closes as it comes to the shoulder, and fills while it is wound.
func _bow_cross(mid: Vector2) -> void:
	var bow: Node3D = game.bow
	if bow.winding >= 0.0:
		draw_arc(mid, 20, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - bow.winding / bow.WIND), 40, GOLD, 3.0, true)
		txt(mid + Vector2(0, 46), "Loading", 14, PAPER, BOLD, 1, true)
		return
	var r := lerpf(22.0, 8.0, bow.up)
	draw_arc(mid, r, 0, TAU, 32, Color(PAPER, 0.85 if game.state.wound else 0.35), 1.6, true)
	draw_circle(mid, 1.8, PAPER if game.state.wound else MUTE)
	if not game.state.wound: rich(mid + Vector2(-60, 32), "{reload} to load", 200, 15, PAPER)


func _cross(mid: Vector2) -> void:
	# Gives way to the gun's own sights as they come up.
	var a: float = 0.85 * (1.0 - smoothstep(0.2, 0.8, game.rifle.aim.ready))
	if a <= 0.0: return
	for i in 4:
		var v := Vector2.RIGHT.rotated(i * PI * 0.5)
		draw_line(mid + v * 9, mid + v * 17, Color(PAPER, a), 1.5, true)


## The horse under him, over the bars: its name, its breath and its health, and
## what it would not do just now.
func _horse() -> void:
	var s: Node3D = game.riding.on
	if s == null or not is_instance_valid(s): return
	var at := Vector2(CHART.end.x + 16, size.y - CHART.position.y - 66)
	draw_rect(Rect2(at, Vector2(196, 74)), Color(INK, 0.74))
	horseshoe(at + Vector2(20, 20), 8.0, GOLD)
	txt(at + Vector2(36, 26), s.title, 17, PAPER, BOLD)
	var said: String = {"wall": "No way through", "spears": "Afraid of the spears"}.get(s.refuses, "") if absf(s.speed) < 1.6 else ""
	if s.wild > 0.0: said = "Frightened"
	elif s.blown: said = "Out of breath"
	elif said == "" and game.riding.walks: said = "Walking"
	txt(at + Vector2(186, 26), said if said else "%d%% trust" % roundi(s.trust * 100), 13, Color("f0a24a") if said else MUTE, BOLD, 2)
	for row: Array in [[38, s.wind, Color("7fb4d8") if not s.blown else Color("d98a5b")], [54, s.health / s.full(), RED if s.health < s.full() * 0.35 else Color("8fc98a")]]:
		draw_rect(Rect2(at + Vector2(12, row[0]), Vector2(172, 8)), Color(1, 1, 1, 0.13))
		draw_rect(Rect2(at + Vector2(12, row[0]), Vector2(172 * clampf(row[1], 0.0, 1.0), 8)), row[2])


## A curve towards each watcher, filled by how sure he is.
func _arcs(mid: Vector2) -> void:
	for g: Node3D in game.watch.watchers:
		if not is_instance_valid(g) or not g.up(): continue
		var hunting: bool = g.mind == g.Mind.HUNT
		if g.meter < 0.06 and not hunting: continue
		# In a fight only those behind him need pointing out.
		if game.fight.on() and not game.view.is_position_behind(g.eye()): continue
		var angle := way_to(g.global_position)
		var c := RED if hunting else (GOLD if g.meter > 0.35 else PAPER)
		var a := clampf(g.meter * 2.0, 0.25, 1.0)
		var r := 128.0
		draw_arc(mid, r, angle - 0.2, angle + 0.2, 20, Color(0, 0, 0, 0.35 * a), 8, true)
		var half := 0.2 * clampf(g.meter, 0.05, 1.0)
		draw_arc(mid, r, angle - half, angle + half, 20, Color(c, a), 5, true)
		if g.striking >= 0.0:
			var near: float = 1.0 - g.striking / g.tell_length()
			draw_arc(mid, r + 12 + 26 * (1.0 - near), angle - 0.1, angle + 0.1, 12, RED, 3, true)
			if g == game.fight.cue:
				txt(mid + Vector2.from_angle(angle) * (r + 40), Controls.hint("jump" if g.red else "counter"), 18, PAPER, BOLD, 1, true)


func _status(state: RefCounted, p: Node3D) -> void:
	var left := CHART.position.x
	var foot := size.y - CHART.position.y
	Icons.draw(self, "heart", Vector2(left - 13, foot + 12), 8, RED if state.health < state.full() * 0.3 else Color("8fc98a"))
	Icons.draw(self, "bolt", Vector2(left - 13, foot + 28), 8, Color("7fb4d8"))
	var health := 1.0
	if health > 0.0:
		var bar := Rect2(left, foot + 7, CHART.size.x * (0.63 if state.know("has.vest") else 1.0), 10)
		draw_rect(bar, Color(INK, 0.7 * health))
		bar.size.x *= state.health / state.full()
		draw_rect(bar, Color(RED if state.health < state.full() * 0.3 else Color("8fc98a"), health))
	# The plates, as a second bar on the end of the first, as in any such game.
	if state.know("has.vest"):
		var plates := Rect2(left + CHART.size.x * 0.64, foot + 7, CHART.size.x * 0.36, 10)
		draw_rect(plates, Color(INK, 0.8))
		plates.position.x += 2
		plates.size.x = (plates.size.x - 2) * state.armor / 100.0
		draw_rect(plates, Color("8aa0c8"))
	draw_rect(Rect2(left, foot + 24, CHART.size.x, 7), Color(INK, 0.6))
	draw_rect(Rect2(left, foot + 24, CHART.size.x * p.stamina, 7), Color("7fb4d8") if not p.winded else Color("d98a5b"))
	if p.winded: txt(Vector2(left + CHART.size.x + 14, foot + 32), "Out of breath", 13, Color("d98a5b"), BOLD, 0, true)
	if state.health < state.full() * 0.7 and not p.gone and p.able():
		var with: String = game.healing.best()
		if with != "": rich(Vector2(left + CHART.size.x + 14, foot - 30), "{heal} %s (+%d)" % [{"bun": "Eat a bun", "ration": "Eat a ration", "medicine": "Use medicine", "medkit": "Use a med kit"}[with], minf(game.healing.USE[with][0], state.full() - state.health)], 320, 16, PAPER)
	var goods := _show("bag", 5.0)
	if goods > 0.0:
		var s := _goods_text
		txt(Vector2(size.x - 40, size.y - 112), s, 14, Color(GOLD, goods), BOLD, 2, true)


func _things(state: RefCounted, p: Node3D) -> void:
	var right := size.x - 46
	var rifle: Node3D = game.rifle
	var a := 1.0 if p.armed else 0.0
	if a > 0.0:
		var gun: RefCounted = rifle.gun
		var n: int = gun.count() - gun.coming
		var most: int = rifle.sheet.feed.rounds + 1
		var step := 14 if most < 10 else 8
		for i in most:
			var r := Rect2(right - step + 6 - i * step, size.y - 68, 6 if most < 10 else 4, 22 if most < 10 else 14)
			draw_rect(r, Color(GOLD if i < n else INK, a * (1.0 if i < n else 0.6)))
		var words: String = "Loading" if gun.doing == "reload" else ""
		if n == 0 and gun.doing == "": words = "%s to load" % Controls.hint("reload") if rifle.spare() > 0 else "Empty"
		if words != "": txt(Vector2(right, size.y - 80), words, 14, Color(PAPER, a), BOLD, 2, true)
		txt(Vector2(right, size.y - 24), "%s    %d in the pouch" % [rifle.arm.row.name, rifle.spare()], 13, Color(MUTE, a), BOLD, 2, true)
	if p.wields == "crossbow": txt(Vector2(right, size.y - 52), "Crossbow    %s    %d bolts" % ["loaded" if state.wound else "empty", state.bag.bolt - (1 if state.wound else 0)], 14, PAPER, BOLD, 2, true)
	elif p.wields != "": txt(Vector2(right, size.y - 52), p.wields.capitalize() + ("    %s to throw" % Controls.hint("throw") if p.knife else ""), 14, PAPER, BOLD, 2, true)
	a = 1.0 if game.throwing.aiming or game.throwing.held else 0.0
	if a > 0.0 and not p.armed:
		txt(Vector2(right, size.y - 24), "%s   %d" % [game.throwing.NAMES[game.throwing.kind], state.bag.get(game.throwing.kind, 0)], 16, Color(PAPER, a), BOLD, 2, true)


func _prompts(mid: Vector2, p: Node3D) -> void:
	if p.gone: return
	var rows: Array = []
	var reach: Node = game.reach
	var ends: Node3D = game.fight.open()
	if ends: rows.append([Controls.hint("use"), "Kill him" if game.blade() else "Finish him", true])
	# In the saddle it is on the strip below: here only while the horse stands.
	elif not reach.use.is_empty() and (game.riding.on == null or absf(game.riding.on.speed) < 1.6):
		if reach.use.has("hold"): rows.append(["Hold " + Controls.hint("use"), reach.use.hold[0]])
		rows.append([Controls.hint("use"), reach.use.label, reach.wanted(reach.use)])
	if p.holding:
		rows.append([Controls.hint("takedown"), "Throw him"])
		rows.append([Controls.hint("kill"), "Kill him: " + ("cut his throat" if game.has_hand("knife") else "break his neck")])
		rows.append([Controls.hint("fire"), "Knock him out"])
	# Nobody at a kitchen table wants to be reminded that they could.
	elif reach.grip.has("who") and (p.crouched or reach.grip.how == "saddle" or reach.grip.who.is_in_group("watch")):
		var reels: bool = reach.grip.who.get("staggered") != null and reach.grip.who.staggered > 0.0
		if reach.grip.how == "ladder": rows.append([Controls.hint("fire"), reach.grip.label])
		if not reels or reach.grip.how == "": rows.append([Controls.hint("takedown"), {"ladder": "Haul him up"}.get(reach.grip.how, reach.grip.label if reach.grip.label != "" else "Grab him")])
	elif reach.next and is_instance_valid(reach.next): rows = [[Controls.hint("takedown"), "Next guard: " + ("kill" if game.blade() else "knock out")]]
	if game.riding.jump_hint() != "": rows.append([Controls.hint("jump"), game.riding.jump_hint()])
	var calls: String = game.riding.hint()
	if calls != "": rows.append([Controls.hint("horse"), calls])
	if p.doing == "ladder": rows = [[Controls.hint("forward"), "Up"], [Controls.hint("back"), "Down"]]
	if game.throwing.aiming: rows = [[Controls.hint("fire"), "Let go to throw"], [Controls.hint("aim"), "Cancel"]]
	var target: Variant = game.brawls.marked
	if is_instance_valid(target):
		var head: Vector3 = target.eye() + Vector3.UP * 0.45
		if not game.view.is_position_behind(head):
			var q: Vector2 = game.view.unproject_position(head)
			diamond(q, 10, Color(INK, 0.9), true)
			diamond(q, 7, GOLD, true)
		rows = [[Controls.hint("fire") + " / " + Controls.hint("reload"), game.brawls.preview()]]
	elif is_instance_valid(game.brawls.warning):
		rows = [[Controls.hint("back"), "Walk away before they swing"]]
	var y := size.y - 176.0
	for row: Array in rows:
		var w := keycap_wide(row[0], row[1])
		var goal_: bool = row.size() > 2 and row[2]
		draw_rect(Rect2(mid.x - w * 0.5 - 12, y - 5, w + 26, pt(14) + 22), Color(INK, 0.88 if goal_ else 0.72))
		# This is what the mission waits for.
		if goal_: draw_rect(Rect2(mid.x - w * 0.5 - 15, y - 8, w + 32, pt(14) + 28), GOLD.lerp(Color.WHITE, 0.35 + 0.35 * sin(_time * 6.0)), false, 3.0)
		keycap(Vector2(mid.x - w * 0.5, y), row[0], row[1])
		y -= pt(14) + 28


func _ward_name() -> void:
	var a := _show("ward", 5.0)
	if a <= 0.0: return
	var rise := 1.0 - clampf((_time - float(_until.ward)) / 0.9, 0.0, 1.0)
	txt(Vector2(46, 72 + rise * 8), _ward, 40, Color(PAPER, a * (1.0 - rise)), SERIF, 0, true)
	draw_line(Vector2(48, 88), Vector2(48 + 130 * (1.0 - rise), 88), Color(GOLD, a), 1.4)


## What is said, what happened, and what to try next.
func _lines(mid: Vector2) -> void:
	var y := size.y - 232.0
	if game.settings.of("subtitles"):
		var back: Array = game.spoken.duplicate()
		back.reverse()
		for s: Dictionary in back:
			if not is_instance_valid(s.who): continue
			var who: String = s.who.title
			var line := "%s:  %s" % [who.left(1).to_upper() + who.substr(1), s.text]
			var a := clampf(s.left * 2.0, 0.0, 1.0)
			var w := width(line, 18) + 28
			draw_rect(Rect2(mid.x - w * 0.5, y - pt(18), w, pt(18) + 14), Color(INK, 0.6 * a))
			txt(Vector2(mid.x, y + 2), line, 18, Color(PAPER, a), SANS, 1)
			y -= pt(18) + 20
	# Below the bar of whom he fights.
	var top := 118.0 if ActCard.boss(game) == null else 178.0
	_objective()
	if not game.notices.is_empty():
		var n: Dictionary = game.notices[0]
		var a := clampf(n.left * 2.0, 0.0, 1.0)
		# Between the lesson on the left and the mission on the right: a long one breaks into lines.
		var w := minf(width(n.text, 16, BOLD) + 40, size.x - 832.0)
		var high := passage_high(n.text, w - 36, 16, BOLD)
		draw_rect(Rect2(mid.x - w * 0.5, top - 24, w, high + 14), Color(INK, 0.82 * a))
		draw_multiline_string(BOLD, Vector2(mid.x - w * 0.5 + 18, top - 17 + BOLD.get_ascent(pt(16))), n.text, HORIZONTAL_ALIGNMENT_CENTER, w - 36, pt(16), -1, Color(GOLD, a))
		_told = top - 10 + high
	else: _told = 0.0


## The mission that is followed, what to do now, how, and how far it is.
func _objective() -> void:
	if game.player.gone: return
	if game.player.scoped:
		_deadlines()
		return
	var heat: int = game.watch.heat().level
	if heat > int(_was.get("heat", 0)): _until.heat = _time
	_was.heat = heat
	var y := 40.0
	y += Trouble.stars(self, game, Vector2(size.x - 40 - 336, y), 336.0, _time, clampf((float(_until.get("heat", -9.0)) + 0.5 - _time) / 0.5, 0.0, 1.0))
	if not game.settings.of("tracker"): return
	var row: Dictionary = game.missions.followed()
	var pinned: bool = game.state.tracked != ""
	if row.is_empty() and not pinned: return
	var fresh := clampf((float(_until.get("objective", -99.0)) + 6.0 - _time) / 1.5, 0.0, 1.0)
	var wide := 336.0
	var x := size.x - 40 - wide
	var step: Dictionary = game.missions.now(row.id) if not row.is_empty() else {}
	var way: String = "%s   (step %d of %d)" % [step.way, step.n, step.of] if step.has("way") else ""
	var ways: int = game.missions.options(row.id).size() if way != "" else 0
	var help: String = step.get("help", "")
	var text: String = step.get("text", "")
	# Hand to hand with him there is one thing to do, whatever way was planned.
	var foe := ActCard.boss(game) if not game.player.armed else null
	if foe:
		text = "Beat %s." % foe.get_meta("boss")
		help = "Press {use} to finish." if game.fight.open() == foe else ("Counter with {counter} or break his guard with {reload}. Press {use} when he staggers." if foe.rallied else "Strike with {fire}. Dodge red attacks with {jump}. At half health he calls for help.")
		way = ""
		ways = 0
		# Nor does this say which of them it is.
		if game.fight.open() in ActCard.alike(game): help = "Press {use} to finish."
	text = game.missions.said(text)
	help = game.missions.said(help)
	var clock_: Array = game.missions.clock(row.id) if not row.is_empty() else []
	# Too early: how to it is of no use yet, and waiting is what there is to do.
	var early: bool = not row.is_empty() and game.missions.opens_in(row.id) > 0.0
	if early: help = "{wait} Wait until %s" % clock(game.missions.now(row.id).open[0]) + (". Or do another mission first." if game.missions.under_way().size() > 1 else "")
	var others: int = game.missions.under_way().size() - 1
	var left: Array = game.scenes.standing(step.mark.stage) if step.get("mark", {}).has("stage") and not step.mark.has("tag") else [0, 0]
	var high: float = 14.0 + pt(13) + 8 + (24.0 if left[1] > 1 else 0.0) + (pt(14) + 8 if way != "" else 0.0) + (pt(13) + 10 if ways > 1 else 0.0) + (passage_high(text, wide - 32, 19, BOLD) + 6 if text else 0.0) + (rich_high(help, wide - 32, 15) + 6 if help else 0.0) + (pt(14) + 10 if pinned else 0.0) + clock_.size() * (pt(14) + 8) + (pt(12) + 10 if others > 0 else 0.0) + 8
	draw_rect(Rect2(x, y, wide, high), Color(INK, 0.74))
	box(Rect2(x, y, wide, high))
	draw_rect(Rect2(x, y, 4, high), GOLD.lerp(Color.WHITE, 0.5 * fresh * (0.5 + 0.5 * sin(_time * 7.0))))
	y += 14 + pt(13) * 0.8
	if not row.is_empty():
		txt(Vector2(x + 18, y), row.title.to_upper(), 13, GOLD, BOLD)
		y += 10
		if way != "":
			var big := 14.0
			while big > 9.0 and width(way, big, BOLD) > wide - 28: big -= 0.5
			txt(Vector2(x + 18, y + pt(14)), way, big, JADE, BOLD)
			y += pt(14) + 8
		y += passage(Vector2(x + 18, y), text, wide - 32, 19, Color.WHITE if not early else MUTE, BOLD) + 6
		if help: y += rich(Vector2(x + 18, y), help, wide - 32, 15, Color("d5dcda")) + 6
		if left[1] > 1:
			for i: int in left[1]: draw_rect(Rect2(x + 18 + i * 22, y + 6, 18, 8), Color(1, 1, 1, 0.2) if i >= left[0] else RED)
			txt(Vector2(x + 26 + left[1] * 22, y + 15), "%d of %d left" % left, 14, PAPER, BOLD)
			y += 24
	if ways > 1:
		rich(Vector2(x + 18, y), "{missions} %d other way%s to do this" % [ways - 1, "" if ways == 2 else "s"], wide - 32, 14, JADE)
		y += pt(13) + 10
	for c: Array in clock_:
		txt(Vector2(x + 18, y + pt(14)), c[0], 14, RED if c[1] else GOLD, BOLD)
		y += pt(14) + 8
	if pinned:
		passage(Vector2(x + 18, y), "Going to: %s" % game.guide.target().get("name", "%s, %s" % [game.court.who(game.state.tracked).title, game.guide.absent(game.state.tracked)] if game.court.who(game.state.tracked) else "nobody there now"), wide - 32, 14, GOLD, BOLD)
		y += pt(14) + 10
	if others > 0: rich(Vector2(x + 18, y), "{missions} %d other mission%s" % [others, "" if others == 1 else "s"], wide - 32, 13, MUTE)


## While he looks through the scope only what runs out is told, in the dark beside it:
## of the mission that is followed, and of any other whose time is nearly up.
func _deadlines() -> void:
	var first: String = game.missions.followed().get("id", "")
	var y := 40.0
	for r: Dictionary in game.missions.under_way():
		# The last of them says between which hours it can be done, and that does not run out.
		var left: Array = game.missions.clock(r.id)
		if game.missions.now(r.id).has("open"): left = left.slice(0, -1)
		for c: Array in left:
			if r.id != first and not c[1]: continue
			var wide := width(c[0], 15, BOLD) + 32
			draw_rect(Rect2(size.x - 40 - wide, y, wide, pt(15) + 16), Color(INK, 0.82))
			draw_rect(Rect2(size.x - 40 - wide, y, 4, pt(15) + 16), RED if c[1] else GOLD)
			txt(Vector2(size.x - 54, y + 8 + pt(15) * 0.86), c[0], 15, RED if c[1] else GOLD, BOLD, 2)
			y += pt(15) + 22


## The keys of a move, as they are pressed one after the other.
func keys_of(m: Dictionary) -> Array:
	var out: Array = [Controls.hint("run")] if m.get("run", false) else []
	for c: String in m.keys: out.append(Controls.hint("fire" if c == "L" else "reload"))
	return out


## The breath of an exercise: a ring that fills, and what to do now.
func _breath(mid: Vector2) -> void:
	var t: RefCounted = game.training
	if not t.on(): return
	var at := Vector2(mid.x, size.y * 0.60)
	draw_rect(Rect2(at - Vector2(230, 74), Vector2(460, 262)), Color(INK, 0.86))
	draw_rect(Rect2(at - Vector2(230, 74), Vector2(460, 3)), GOLD)
	txt(at + Vector2(0, -42), "%s, level %d" % [t.now.row.name, t.level(t.now.row.id) + 1], 22, GOLD, SERIF, 1)
	var c := at + Vector2(0, 40)
	draw_arc(c, 50, 0, TAU, 64, Color(1, 1, 1, 0.16), 8, true)
	var full: float = t.breath()
	var now: bool = t.now.phase == "in" and t.now.time > t.IN - t.EASY * 0.8
	draw_circle(c, 12.0 + 30.0 * full, Color(JADE if now else Color("7fb4d8"), 0.55))
	if full > 0.0: draw_arc(c, 50, -PI * 0.5, -PI * 0.5 + TAU * full, 64, JADE if now else GOLD, 8, true)
	var w: float = width(t.says().replace("{use}", Controls.hint("use")), 20) + (16.0 if "{" in t.says() else 0.0)
	rich(at + Vector2(-w * 0.5, 108), t.says(), 440, 20, JADE if now else PAPER)
	for i in t.ROUNDS: diamond(at + Vector2((i - (t.ROUNDS - 1) * 0.5) * 24, 152), 6, JADE if i < t.now.done else MUTE, i < t.now.done)
	txt(at + Vector2(0, 178), t.now.says if t.now.says != "" else "Space to stop", 14, MUTE, BOLD, 1)


func _drill(mid: Vector2) -> void:
	var d: Dictionary = game.fight.drill
	if d.is_empty(): return
	for m: Dictionary in game.fight.moves:
		if m.id != d.id: continue
		var at := Vector2(mid.x - 230, size.y * 0.62)
		draw_rect(Rect2(at, Vector2(460, 104)), Color(INK, 0.88))
		draw_rect(Rect2(at, Vector2(460, 3)), GOLD)
		txt(at + Vector2(230, 34), m.name, 24, GOLD, SERIF, 1)
		var keys := keys_of(m)
		caps(Vector2(mid.x - caps_wide(keys, 16) * 0.5, at.y + 46), keys, 16)
		txt(at + Vector2(230, 92), "%s%d more time%s" % ["Run, then press. " if m.get("run", false) else "One after the other. ", d.left, "" if d.left == 1 else "s"], 14, PAPER, BOLD, 1)


## Blows landed without one taken. At the end of it stands a finishing blow.
func _flow(mid: Vector2) -> void:
	var f: Node = game.fight
	# His own balance, low in the middle, while it is worn.
	if f.strain > 0.02:
		var bar := Rect2(mid.x - 110, size.y * 0.70, 220, 8)
		draw_rect(bar.grow(2), Color(INK, 0.8))
		var wide: float = bar.size.x * f.strain
		draw_rect(Rect2(mid.x - wide * 0.5, bar.position.y, wide, 8), RED if f.strain > 0.66 else GOLD)
		txt(Vector2(mid.x, bar.position.y - 8), "BALANCE", 12, PAPER, BOLD, 1, true)
	if f.flow < 2 and f.charge == 0 and not f.reply_to(): return
	# Left of what the mission says, which reaches down here while there are stars.
	var at := mid + Vector2(minf(size.x * 0.27, size.x * 0.5 - 456.0), -40)
	var fresh := clampf(1.0 - (game.state.elapsed - f.flow_at) / 0.25, 0.0, 1.0)
	var c := GOLD if f.full() else PAPER
	if f.reply_to():
		txt(at + Vector2(0, -59), Controls.hint("fire") + "  Riposte", 16, GOLD, BOLD, 1, true)
	elif f.on_beat():
		txt(at + Vector2(0, -59), Controls.hint("fire") + "  Strike", 16, GOLD, BOLD, 1, true)
	if f.flow >= 2:
		txt(at, "%d" % f.flow, 46 + 18 * fresh, GOLD if f.flow >= f.FREE else PAPER, SERIF, 1, true)
		txt(at + Vector2(0, 24), "COMBO", 13, PAPER, BOLD, 1, true)
		# How long the string still holds.
		draw_rect(Rect2(at + Vector2(-60, 32), Vector2(119.5 * clampf(1.0 - (game.state.elapsed - f.flow_at) / f.COOLS, 0.0, 1.0), 3)), Color(PAPER, 0.7))
	for i in f.FULL:
		var box := Rect2(at + Vector2(-60 + i * 15.2, 44), Vector2(12, 8))
		draw_rect(box, Color(INK, 0.75))
		if i < f.charge: draw_rect(box, c)
	if f.full(): txt(at + Vector2(0, 78), Controls.hint("use") + "  Finisher ready", 14, GOLD, BOLD, 1, true)


## Overhearing somebody: how much of it he has, or how much nearer he must come.
func _hearing(mid: Vector2) -> void:
	var h: Dictionary = game.gossip.hearing()
	var wants: bool = game.beacon.goal.get("kind", "") == "listen"
	if h.is_empty() or not wants and h.away > h.reach: return
	var near: bool = h.away <= h.reach
	var words: String = "Listening   %d of %d" % [mini(h.line + 1, h.of), h.of] if near else "Come %d m closer to hear them" % ceili(h.away - h.reach)
	var wide := maxf(280.0, width(words, 18, BOLD) + 60)
	# Under what is told just then.
	var at := Vector2(mid.x - wide * 0.5, maxf(128.0, _told + 8.0))
	draw_rect(Rect2(at, Vector2(wide, 52)), Color(INK, 0.86))
	draw_rect(Rect2(at, Vector2(4, 52)), JADE if near else GOLD)
	txt(Vector2(mid.x, at.y + 26), words, 18, JADE if near else GOLD, BOLD, 1)
	draw_rect(Rect2(at + Vector2(18, 38), Vector2(wide - 36, 5)), Color(1, 1, 1, 0.15))
	draw_rect(Rect2(at + Vector2(18, 38), Vector2((wide - 36) * clampf((h.line + (1.0 if near else 0.0)) / float(h.of), 0.0, 1.0), 5)), JADE)


## What has just begun, moved on or been done, in the middle for a moment.
func _card(mid: Vector2) -> void:
	if game.guide.cards.is_empty() or game.player.gone: return
	var c: Dictionary = game.guide.cards[0]
	var a := clampf(minf((c.long - c.left) / 0.35, c.left / 0.6), 0.0, 1.0)
	var y := size.y * 0.23
	if c.kind == "step":
		var w := width(c.title, 24, BOLD) + 64
		draw_rect(Rect2(mid.x - w * 0.5, y, w, 58), Color(INK, 0.80 * a))
		draw_rect(Rect2(mid.x - w * 0.5, y, 4, 58), Color(GOLD, a))
		txt(Vector2(mid.x + 2, y + 37), c.title, 24, Color(Color.WHITE, a), BOLD, 1)
		return
	var wide := 720.0
	var high := 132.0 + (passage_high(c.text, 600, 19) + 8 if c.text else 0.0)
	fade(Rect2(mid.x - wide * 0.5, y, wide * 0.5, high), Color(INK, 0.0), Color(INK, 0.88 * a))
	fade(Rect2(mid.x, y, wide * 0.5, high), Color(INK, 0.88 * a), Color(INK, 0.0))
	var head: String = "MISSION COMPLETE" if c.kind == "done" else ("NEW SIDE MISSION" if c.get("side", false) else "NEW MISSION")
	# The one with the boss of an Act, and how it went with him.
	if c.has("act"): head = {"begun": "%s: THE LAST MISSION", "won": "%s: YOU WON", "lost": "%s: HE GOT WHAT HE WANTED"}.get(c.kind, "%s") % c.act.to_upper()
	txt(Vector2(mid.x, y + 36), head, 16, Color(JADE if c.kind in ["done", "won"] else (RED if c.kind == "lost" else GOLD), a), BOLD, 1)
	txt(Vector2(mid.x, y + 90), c.title, 46, Color(PAPER, a), SERIF, 1)
	draw_line(Vector2(mid.x - 90 * a, y + 108), Vector2(mid.x + 90 * a, y + 108), Color(GOLD, a), 1.4)
	if c.text: draw_multiline_string(SANS, Vector2(mid.x - 300, y + 122 + SANS.get_ascent(pt(19))), c.text, HORIZONTAL_ALIGNMENT_CENTER, 600, pt(19), -1, Color(Color.WHITE, a))


## One thing to learn, with its keys, at the top left, under the name of the ward.
## It ends above `foot`: a long one in large letters gives way a little.
func _lesson(foot: float) -> void:
	var l: RefCounted = game.lessons
	if l.row.is_empty() or game.player.gone: return
	var a := clampf(l.age / 0.3, 0.0, 1.0) * (1.0 if l.over < 0.0 else clampf(l.over / 0.4, 0.0, 1.0))
	var wide := 372.0
	var at := Vector2(40, 118)
	var big := 20.0
	while big > 14.0 and at.y + rich_high(l.row.text, wide - 40, big) + 44.0 > foot: big -= 1.0
	var high := rich_high(l.row.text, wide - 40, big) + 32
	box(Rect2(at, Vector2(wide, high)))
	var done: bool = l.over >= 0.0
	draw_rect(Rect2(at, Vector2(wide, high)), Color(0.02, 0.03, 0.04, 0.88 * a))
	draw_rect(Rect2(at, Vector2(wide, 3)), Color(JADE if done else GOLD, a))
	rich(at + Vector2(20, 17), l.row.text, wide - 40, big, Color(JADE if done else Color.WHITE, a))


## The keys that matter now, along the bottom, and the one that shows them all.
func _strip(mid: Vector2, p: Node3D) -> void:
	if not game.settings.of("strip") or p.gone: return
	var rows: Array = _keys_now(p)
	# In large letters all of it still has to fit beside the small map.
	var big := 14.0
	var wide := _strip_wide(rows, big)
	while big > 9.0 and wide > size.x - CHART.end.x - 72.0:
		big -= 0.5
		wide = _strip_wide(rows, big)
	var x := maxf(mid.x - wide * 0.5, CHART.end.x + 40.0)
	var y := size.y - 44.0
	draw_rect(Rect2(x - 16, y - 6, wide + 32, pt(big - 1) + 24), Color(INK, 0.55))
	for r: Array in rows:
		x += caps(Vector2(x, y), r[0], big - 1) + 8
		txt(Vector2(x, y + pt(big - 1) * 0.5 + 6 + pt(big) * 0.36), r[1], big, PAPER, BOLD, 0, true)
		x += width(r[1], big, BOLD) + 22


func _strip_wide(rows: Array, big: float) -> float:
	var wide := -22.0
	for r: Array in rows: wide += caps_wide(r[0], big - 1) + 8 + width(r[1], big, BOLD) + 22
	return wide


## Over whoever is fought: what is left in him, and whether the eyes are on
## him. And over whoever was marked with the binoculars, through any wall.
func _foes() -> void:
	var view: Camera3D = game.view
	for g: Variant in game.marked:
		if not is_instance_valid(g) or not g.up(): continue
		var at: Vector3 = g.global_position + Vector3(0, 2.15, 0)
		if view.is_position_behind(at): continue
		var q := view.unproject_position(at)
		var hue := RED if g.mind == g.Mind.HUNT else GOLD
		draw_colored_polygon(PackedVector2Array([q + Vector2(-7, -10), q + Vector2(7, -10), q]), Color(INK, 0.8))
		draw_colored_polygon(PackedVector2Array([q + Vector2(-5, -9), q + Vector2(5, -9), q + Vector2(0, -2)]), hue)
		# The brackets round whom the mission is about say it already.
		if g != _ranged and not (game.glass_up > 0 and g in ActCard.aims(game)): txt(q + Vector2(0, -14), "%d m" % int(g.away), 12, PAPER, BOLD, 1, true)
	var f: Node = game.fight
	# Among doubles what is left in one would say who he is. The bar at the top moves when the right one is hit.
	var same := ActCard.alike(game)
	var shown: Array = []
	if f.locked: shown.append(f.foe)
	if f.before and not f.before in shown: shown.append(f.before)
	if game.state.elapsed - f.hit_at < 4.0 and not f.last in shown: shown.append(f.last)
	for g: Variant in shown:
		if g == null or not is_instance_valid(g) or not g.up() or g.get("grit") == null: continue
		var at: Vector3 = g.eye() + Vector3(0, 0.42, 0)
		if view.is_position_behind(at): continue
		var q := view.unproject_position(at)
		if not g in same:
			draw_rect(Rect2(q.x - 42, q.y - 5, 84, 9), Color(INK, 0.85))
			draw_rect(Rect2(q.x - 40, q.y - 3, 80.0 * clampf(g.grit / g.full_grit(), 0.0, 1.0), 5), RED if g.staggered <= 0.0 else GOLD)
		# His balance: full, he stands open.
		draw_rect(Rect2(q.x - 40, q.y + 5, 80, 3), Color(INK, 0.85))
		draw_rect(Rect2(q.x - 40, q.y + 5, 80.0 * (1.0 if g.staggered > 0.0 else g.sway), 3), GOLD)
		if (f.locked and g == f.foe) or (not f.locked and g == f.before):
			var m := view.unproject_position(g.global_position + Vector3(0, 1.15, 0))
			draw_arc(m, 15, 0, TAU, 28, Color(PAPER, 0.75), 1.6, true)
			draw_circle(m, 2.2, PAPER)


## Two round fields that run together, a scale, and how far it is.
func _binoculars(mid: Vector2) -> void:
	var r := size.y * 0.47
	var apart := r * 0.62
	# Black everywhere but in the two circles, in slices.
	var step := 4.0
	var y := 0.0
	while y < size.y:
		var h := absf(y + step * 0.5 - mid.y)
		var half := sqrt(maxf(r * r - h * h, 0.0)) + (apart if h < r else 0.0)
		draw_rect(Rect2(0, y, mid.x - half, step + 0.5), Color(0.01, 0.012, 0.015))
		draw_rect(Rect2(mid.x + half, y, size.x - mid.x - half, step + 0.5), Color(0.01, 0.012, 0.015))
		y += step
	for s: float in [-1.0, 1.0]: draw_arc(mid + Vector2(s * apart, 0), r - 2, -PI * 0.5 if s > 0 else PI * 0.5, PI * 0.5 if s > 0 else PI * 1.5, 80, Color(0, 0, 0, 0.7), 12, true)
	var thin := Color(0.05, 0.06, 0.06, 0.85)
	draw_line(mid - Vector2(70, 0), mid + Vector2(70, 0), thin, 1.6, true)
	draw_line(mid - Vector2(0, 40), mid + Vector2(0, 40), thin, 1.6, true)
	for i in range(-3, 4): draw_line(mid + Vector2(i * 20, -5), mid + Vector2(i * 20, 5), thin, 1.4, true)
	var hit: Dictionary = game.view.aim
	_ranged = _under_reticle(mid)
	var far := "---" if hit.is_empty() else "%d m" % roundi(game.view.global_position.distance_to(hit.position))
	if _ranged: far = "%d m" % roundi(game.player.global_position.distance_to(_ranged.global_position))
	txt(mid + Vector2(0, r * 0.62), far, 25, GOLD, BOLD, 1, true)
	txt(mid + Vector2(0, r * 0.62 + 26), "%d x" % roundi(tan(deg_to_rad(32.0)) / tan(deg_to_rad(game.GLASS[game.glass_up - 1] * 0.5))), 14, PAPER, BOLD, 1, true)
	if game._marked_who:
		draw_arc(mid, 26, -PI * 0.5, -PI * 0.5 + TAU * game._marking / game.MARKING, 32, GOLD, 4.0, true)
		# Beside the cross, at the end of its scale: over it stands his head.
		txt(mid + Vector2(86, 5), "Marking", 14, GOLD, BOLD, 0, true)
	_foes()
	_strip(mid, game.player)


## Him whom the reticle is on, of those who have their distance written at them.
func _under_reticle(mid: Vector2) -> Node3D:
	var best: Node3D = null
	var near := 70.0
	for o: Variant in ActCard.aims(game) + game.marked.keys():
		if not is_instance_valid(o) or o.has_method("up") and not o.up(): continue
		var at: Vector3 = o.global_position + Vector3(0, 0.2 if o is StaticBody3D else 0.9, 0)
		if game.view.is_position_behind(at): continue
		var off: float = game.view.unproject_position(at).distance_to(mid)
		if off < near:
			near = off
			best = o
	return best


## The weapon wheel: what the hands can take up, and what is pointed at.
func _wheel(mid: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 0.55))
	var all: Array = game.RACK
	var pointed: int = game.wheel_choice()
	if pointed < 0: for i in all.size(): if game.in_hand() in all[i]: pointed = i
	var part := TAU / all.size()
	for i in all.size():
		var id: String = game.wheel_item(i)
		var own: Array = all[i].filter(game.has_hand)
		var mine: bool = not own.is_empty()
		var a := i * part - PI * 0.5
		var on := i == pointed
		var ring := PackedVector2Array()
		for k in 17: ring.append(mid + Vector2.from_angle(a - part * 0.48 + part * 0.96 * k / 16.0) * 262.0)
		for k in 17: ring.append(mid + Vector2.from_angle(a + part * 0.47 - part * 0.94 * k / 16.0) * 122.0)
		draw_colored_polygon(ring, Color(GOLD, 0.92) if on and mine else Color(INK, 0.86))
		var at := mid + Vector2.from_angle(a) * 194.0
		var hue := INK if on and mine else Color(PAPER, 1.0 if mine else 0.22)
		Icons.draw(self, id, at - Vector2(0, 8), 25, hue)
		var n := ""
		if id in ["rifle", "pistol"]: n = "%d / %d" % [game.rifle.arms[id].gun.count(), game.state.bag.get(game.rifle.GUNS[id].bag, 0)] if mine else ""
		elif id == "crossbow": n = "%d bolts" % game.state.bag.bolt if mine else ""
		elif not id in ["", "knife", "sword", "spear"]: n = "x%d" % game.state.bag.get(id, 0)
		txt(at + Vector2(0, 38), n, 14, hue, BOLD, 1)
		# More of the kind behind it.
		if own.size() > 1: for k in own.size(): draw_circle(at + Vector2((k - (own.size() - 1) * 0.5) * 11, 50), 3.2, Color(hue, 1.0 if own[k] == id else 0.35))
	var id: String = game.wheel_item(pointed)
	var names := {"": "Empty hands", "rifle": "Rifle", "pistol": "Pistol", "knife": "Knife", "sword": "Sword", "spear": "Spear", "crossbow": "Crossbow", "flash": "Flashbangs", "smoke": "Smoke grenades", "stone": "Stones", "cracker": "Firecrackers", "thunder": "Thunder charge"}
	txt(mid + Vector2(0, 2), names[id], 21, PAPER, BOLD, 1, true)
	var more: bool = all[pointed].filter(game.has_hand).size() > 1
	txt(mid + Vector2(0, 26), "" if game.has_hand(id) and not more else ("mouse wheel: next" if more else "you have none"), 14, MUTE, BOLD, 1, true)


func _keys_now(p: Node3D) -> Array:
	var h := func(action: String) -> String: return Controls.hint(action)
	var all: Array = [["help"], "All controls"] if not Controls.pad else [["pause"], "Menu"]
	var out: Array
	if p.scoped and game.riding.on: out = [[["fire"], "Fire"], [["aim"], "Stop aiming"], [["forward", "left", "back", "right"], "Ride"], [["reload"], "Reload"]]
	elif p.scoped: out = [[["fire"], "Fire"], [["scope"], "Zoom"], [["run"], "Hold breath"], [["aim"], "Leave scope"]]
	elif p.armed: out = [[["aim"], "Aim"], [["scope"], "Scope"], [["fire"], "Fire"], [["reload"], "Reload"], [["draw"], "Put away"]]
	elif game.riding.mounted(): out = game.riding.keys()
	elif game.glass_up > 0: out = [[["glass"], "Closer, then put away"], [["forward", "left", "back", "right"], "Walk"]]
	elif p.wields == "crossbow": out = [[["aim"], "Aim"], [["fire"], "Shoot" if game.state.wound else "Load"], [["scope"], "Zoom"], [["reload"], "Load"], [["wheel"], "Weapons"]]
	elif game.throwing.held: out = [[["fire"], "Hold to aim, let go to throw"], [["wheel"], "Weapons"]]
	elif p.holding: out = [[["forward", "left", "back", "right"], "Drag him"], [["fire"], "Knock out"], [["kill"], "Kill"], [["takedown"], "Throw"], [["use"], "Talk, or stuff him away"], [["jump"], "Let go"]]
	elif game.fight.hot() and not p.carrying and not p.laden():
		var trapped: bool = game.fight.clinched()
		var light: String = {"knife": "Stab", "sword": "Slash", "spear": "Stab"}.get(p.wields, "Hit")
		out = [[["fire"], "Elbow" if trapped else light], [["reload"], "Knee" if trapped else "Heavy"],
			[["counter"], "Counter / guard"], [["jump"], "Dodge"], [["takedown"], "Throw" if trapped else "Grab"]]
		if game.has_hand("knife"): out.append([["kill"], "Cut"])
		out.append_array([[["use"], "Finish"], [["wheel"], "Weapons"]])
	elif p.laden(): out = [[["forward", "left", "back", "right"], "Walk"], [["use"], "Put chest down"]]
	elif p.carrying: out = [[["forward", "left", "back", "right"], "Walk"], [["use"], "Put body down"]]
	elif p.doing == "ladder": out = [[["forward"], "Up"], [["back"], "Down"]]
	elif p.crouched: out = [[["crouch"], "Stand up"], [["whistle"], "Lure a guard"], [["throw"], "Throw"], [["map"], "Map"]]
	else:
		out = [[["forward", "left", "back", "right"], "Walk"], [["run"], "Run"], [["jump"], "Jump, climb"], [["crouch"], "Crouch"]]
		# Only once he holds up his guard at somebody. Merely standing by is no reason.
		if is_instance_valid(game.brawls.marked): out.append([["fire"], "Pick a fight"])
		if game.state.know("has.rifle"): out.append([["wheel"], "Weapons"])
		out.append_array([[["bag"], "Inventory"], [["map"], "Map"]])
	out.append(all)
	return out.map(func(r: Array) -> Array: return [r[0].map(h), r[1]])


func _harm(mid: Vector2) -> void:
	for h in _hits.duplicate():
		var k: float = 1.0 - (_time - h.at) / HIT_SHOWN
		if k <= 0.0:
			_hits.erase(h)
			continue
		if h.from == Vector3.INF:
			# From a fall: from everywhere.
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.6, 0.06, 0.03, 0.22 * k * k))
			continue
		_hit(mid, h, k)
	if game.state.health < game.state.full() * 0.3 and not game.player.gone:
		var pulse := 0.10 + 0.05 * sin(_time * 4.0)
		for side in [Rect2(0, 0, size.x * 0.22, size.y), Rect2(size.x, 0, -size.x * 0.22, size.y)]:
			fade(side, Color(0.5, 0.03, 0.02, pulse * 3.0), Color(0.5, 0.03, 0.02, 0.0))


## What is written round the picture of the scope. The picture, the cross and its
## marks, one every milliradian, are anka_world/weapons/scope.gd. A man of 1.7 m
## fills 17 of them at a hundred metres.
func _scope(mid: Vector2) -> void:
	var r := size.y * 0.465
	var p: Node3D = game.player
	var rifle: Node3D = game.rifle
	var x := mid.x + r * 0.44
	txt(Vector2(x, mid.y + r * 0.56), "%d×" % roundi(rifle.power()), 16, PAPER, BOLD, 0, true)
	txt(Vector2(x, mid.y + r * 0.56 + 24), "zero " + rifle.zero_text(), 14, GOLD, BOLD, 0, true)
	if game.state.difficulty != "ghost" and game.view.aim:
		var far: float = game.view.global_position.distance_to(game.view.aim.position)
		txt(Vector2(x, mid.y + r * 0.56 + 46), "about %d m" % (roundi(far / 10.0) * 10), 14, PAPER, BOLD, 0, true)
	# Breath, as a line that runs out.
	draw_arc(mid, r - 34, PI * 0.5 - 0.5 * p.breath, PI * 0.5 + 0.5 * p.breath, 40, Color(JADE if p.breath > 0.35 else RED, 0.8), 3, true)
	var hint := "%s  hold breath" % Controls.hint("run")
	if rifle.gun.doing == "bolt": hint = "working the bolt"
	elif rifle.gun.chamber == 2: hint = "let go to work the bolt"
	elif p.holding_breath: hint = ""
	elif rifle.rested(): hint += "      rifle at rest"
	txt(Vector2(mid.x, mid.y + r - 48), hint, 13, Color(PAPER, 0.75), BOLD, 1, true)
	var n: int = rifle.gun.count() - rifle.gun.coming
	for i in 6: draw_rect(Rect2(mid.x - 40 + i * 14, mid.y + r * 0.72, 5, 16), GOLD if i < n else Color(INK, 0.6))
	var who: Node3D = game.view.who_in_sight()
	if who and who.up():
		_touch("face", who.id)
		_meter = minf(1.0, _meter + 0.03) if _was.get("last", -1) == who.id else 0.0
		_was.last = who.id
		var a := clampf(_meter * 2.0 - 0.6, 0.0, 1.0)
		# One double is called like the other, and so is he whom they play.
		var same := ActCard.alike(game)
		var name_: String = same[-1].title if who in same else who.title
		txt(Vector2(mid.x, mid.y + r * 0.4), name_.left(1).to_upper() + name_.substr(1), 24, Color(PAPER, a), SERIF, 1, true)
		if who.is_in_group("figures") and who.row.has("office"): txt(Vector2(mid.x, mid.y + r * 0.4 + 25), who.row.office, 15, Color(GOLD, a), BOLD, 1, true)
