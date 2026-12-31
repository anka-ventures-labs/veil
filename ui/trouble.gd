extends RefCounted
## How much trouble he is in, in two places. Up on the right the stars, as in
## GTA: how hard they are after him now. Down on the left, over the small map,
## what a guard would do who saw him at this moment, why, and what helps.

const Controls := preload("res://game/controls.gd")
const Stealth := preload("res://ui/stealth.gd")
const WIDE := 372.0
const STARS := 5
## What guards would do, by game.disguise.verdict().
const WOULD := ["Guards ignore you", "Guards will look twice", "Guards will stop you", "Guards will attack you"]
const LIGHT_WORDS := ["Dark", "Half light", "In the light"]
const _KEYED_ACTIONS := ["slot1", "crouch", "dress", "use"]
const _COL_LOOK := Color("e9dfa6")
const _COL_STOP := Color("f0a24a")
const _COL_ENC := Color("7fd0e8")
const _COL_TELL_BLUE := Color("7fc4ec")

static var _star_unit := PackedVector2Array()
static var _star_poly := PackedVector2Array()
static var _star_line := PackedVector2Array()
static var _tri3 := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _ring_cos := PackedFloat32Array()
static var _ring_sin := PackedFloat32Array()
static var _whistle_pts := PackedVector2Array()
static var _keyed_cache := {}
static var _keyed_pad := false
static var _keyed_changed_hash := 0


static func hue(hud: Control, how: int) -> Color:
	match how:
		0: return hud.JADE
		1: return _COL_LOOK
		2: return _COL_STOP
		_: return hud.RED


static func star(hud: Control, mid: Vector2, r: float, c: Color, full := true) -> void:
	if _star_unit.is_empty():
		_star_unit.resize(10)
		for i in 10:
			_star_unit[i] = Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * (1.0 if i % 2 == 0 else 0.44)
		_star_poly.resize(10)
		_star_line.resize(11)
	if full:
		for i in 10: _star_poly[i] = mid + _star_unit[i] * r
		hud.draw_colored_polygon(_star_poly, c)
	else:
		for i in 10: _star_line[i] = mid + _star_unit[i] * r
		_star_line[10] = _star_line[0]
		hud.draw_polyline(_star_line, c, 1.4, true)


# ------------------------------------------------------------------- stars

## Draws them and returns how far down they reach, for what stands below.
static func stars(hud: Control, game: Node3D, at: Vector2, wide: float, time: float, fresh: float) -> float:
	var heat: Dictionary = game.watch.heat()
	if heat.level == 0: return 0.0
	var high := 74.0 + (14.0 if heat.left > 0.0 else 0.0)
	var c: Color = Color("f2c14e") if heat.level < 2 else (hud.GOLD if heat.level < 4 else Color("ff7a52"))
	hud.draw_rect(Rect2(at, Vector2(wide, high)), Color(hud.INK, 0.78))
	hud.box(Rect2(at, Vector2(wide, high)))
	# Out of their sight the stars blink: now is the time to get away.
	var lit := 1.0 if heat.seen or heat.level == 1 else (1.0 if fmod(time, 0.8) < 0.45 else 0.25)
	for i in STARS:
		var mid := at + Vector2(wide - 28 - (STARS - 1 - i) * 36, 27)
		if i < heat.level: star(hud, mid, 15.0 * (1.0 + 0.3 * fresh), Color(c, lit))
		else: star(hud, mid, 14.0, Color(hud.PAPER, 0.28), false)
	hud.txt(at + Vector2(16, 33), "WANTED" if heat.level > 1 else "SUSPECTED", 17, c, hud.BOLD)
	var reason: String = heat.words if not heat.seen or heat.get("why", "") == "" else heat.why
	if game.fight.hot() and is_instance_valid(game.fight.cue): reason = "Under attack. Guard or get clear."
	hud.txt(at + Vector2(16, 60), hud.fit_label(reason, wide - 32, 15) if Controls.touch else reason, 15, hud.PAPER, hud.BOLD)
	if heat.left > 0.0:
		var bar := Rect2(at + Vector2(16, 72), Vector2(wide - 32, 5))
		hud.draw_rect(bar, Color(1, 1, 1, 0.14))
		bar.size.x *= clampf(heat.left / heat.most, 0.0, 1.0)
		hud.draw_rect(bar, c)
	return high + 10.0


# --------------------------------------------------------- if a guard sees him

static func panel(hud: Control, game: Node3D) -> void:
	if game.ford.courtyard() or game.ford.at_cart() or game.yard.live(): return
	var p: Node3D = game.player
	if p.gone or p.scoped: return
	var d: RefCounted = game.disguise
	var foot: float = hud.size.y - hud.chart.position.y - (hud.chart.size.y + 12 if hud._with_map() else 12.0)
	var how: int = d.verdict()
	if not game.watch.hunted() and not p.hidden and not p.holding and not p.crouched and how == 0 and not d.blended: return
	# Save the explanation of light and sight for a stealth situation.
	if not game.watch.hunted() and not p.hidden and not p.holding and not game.missions.done("red_thread") and game.missions.act() == 1:
		var has_watch := false
		for n: Node3D in game.watch.guards:
			if n.visible and n.away <= 24.0 and n.up():
				has_watch = true
				break
		if not has_watch: return
	var c := hue(hud, how)
	var title: String = WOULD[how]
	var why: Array = d.reasons.slice(0, 3)
	if p.hidden:
		title = "Hidden: nobody can see you"
		why = []
		c = hud.JADE
	elif game.watch.wanted():
		title = "Guards are after you"
		c = hud.RED
		how = 3
	elif game.watch.hunted():
		title = "Somebody attacks you"
		c = hud.RED
		why = []
	elif d.blended and how < 3:
		title = "Blending in with the crowd"
		c = hud.JADE
	if Controls.touch or game.fight.hot():
		if game.watch.hunted(): return # The alert strip already gives the cause.
		var token := Rect2(hud.chart.position.x, hud._chart.get_rect().end.y + 60. if Controls.touch else foot - 44., WIDE, 40.)
		hud.draw_rect(token, Color(hud.INK, .85))
		hud.txt(token.position + Vector2(14, 26), title, 16, c, hud.BOLD)
		hud.box(token)
		return
	var lines := why.size()
	var high := (86.0 if not p.hidden else 62.0) + lines * 24.0
	var at := Vector2(hud.chart.position.x, foot - high)
	hud.draw_rect(Rect2(at, Vector2(WIDE, high)), Color(hud.INK, 0.74))
	hud.box(Rect2(at, Vector2(WIDE, high)))
	hud.draw_rect(Rect2(at, Vector2(5, high)), c)
	# Four steps, as many alight as it is bad.
	for i in 3: hud.draw_rect(Rect2(at + Vector2(WIDE - 74 + i * 21, 15), Vector2(17, 9)), Color(c, 1.0) if i < how else Color(1, 1, 1, 0.16))
	hud.txt(at + Vector2(18, 27), title, 18, c, hud.BOLD)
	var y := at.y + 38
	for r: Array in why:
		hud.draw_circle(Vector2(at.x + 23, y + 10), 3.5, hue(hud, d.step(r[0])))
		hud.txt(Vector2(at.x + 34, y + 15), r[1], 15, hud.PAPER, hud.BOLD)
		var from: float = at.x + 34 + hud.width(r[1], 15, hud.BOLD) + 12
		var room: float = at.x + WIDE - 10 - from
		if r[2] != "" and room > 40.0:
			var fix: String = keyed(r[2])
			if hud.width(fix, 14, hud.BOLD) <= room: hud.txt(Vector2(from, y + 15), fix, 14, hud.MUTE, hud.BOLD)
		y += 24
	if p.hidden: return
	# Whose eyes are on him at this moment. Guards act; people run, or tell.
	var eyes: Dictionary = game.watch.eyes
	var x: float = at.x + 18
	if eyes.guards + eyes.people == 0: hud.txt(Vector2(x, y + 15), "No guard can see you" if game.watch.hunted() else "Nobody can see you", 15, hud.JADE, hud.BOLD)
	else:
		if eyes.guards > 0:
			var words := "%d guard%s" % [eyes.guards, "" if eyes.guards == 1 else "s"]
			hud.txt(Vector2(x, y + 15), words, 15, hud.RED if how > 1 else hud.PAPER, hud.BOLD)
			x += hud.width(words, 15, hud.BOLD)
			if eyes.people > 0:
				hud.txt(Vector2(x, y + 15), ",  ", 15, hud.MUTE, hud.BOLD)
				x += hud.width(",  ", 15, hud.BOLD)
		if eyes.people > 0:
			var words := "%d %s" % [eyes.people, "person" if eyes.people == 1 else "people"]
			hud.txt(Vector2(x, y + 15), words, 15, Color("f0a24a") if how > 2 else hud.PAPER, hud.BOLD)
			x += hud.width(words, 15, hud.BOLD)
		hud.txt(Vector2(x, y + 15), " can see you", 15, hud.MUTE, hud.BOLD)
	y += 24
	# How far off he is seen, and how far his last step was heard.
	var light: float = game.light_on_player
	var now: int = Stealth.step(light)
	var dot_col: Color = hud.JADE if now == 0 else (hud.GOLD if now == 1 else hud.PAPER)
	var mute_ring := Color(hud.MUTE, 0.6)
	for i in 3:
		var mid := Vector2(at.x + 24 + i * 15, y + 8)
		if i <= now: hud.draw_circle(mid, 5.0, dot_col)
		else: hud.draw_arc(mid, 4.5, 0, TAU, 18, mute_ring, 1.2, true)
	hud.txt(Vector2(at.x + 76, y + 13), "%s, up to %d m" % [LIGHT_WORDS[now], roundi(Stealth.seen_from(light, p.low(), p.speed()))], 14, hud.MUTE, hud.BOLD)
	var age: float = game.state.elapsed - game.watch.step_at
	var a := clampf(1.6 - age, 0.0, 1.0)
	if a > 0.0:
		var loud: float = game.watch.step_loud
		hud.txt(Vector2(at.x + WIDE - 12, y + 13), "heard %d m" % roundi(loud), 14, Color(hud.JADE if loud < 3.0 else (hud.GOLD if loud < 7.0 else hud.RED), a), hud.BOLD, 2)


## {action} becomes the name of its key.
static func keyed(text: String) -> String:
	var ch_hash := 0 if Controls.changed.is_empty() else Controls.changed.hash()
	if Controls.pad != _keyed_pad or ch_hash != _keyed_changed_hash:
		_keyed_pad = Controls.pad
		_keyed_changed_hash = ch_hash
		_keyed_cache.clear()
	if _keyed_cache.has(text): return _keyed_cache[text]
	var out := text
	for action: String in _KEYED_ACTIONS:
		var token := "{%s}" % action
		if out.contains(token): out = out.replace(token, Controls.hint(action))
	if _keyed_cache.size() > 128: _keyed_cache.clear()
	_keyed_cache[text] = out
	return out


# ------------------------------------------------------ people who matter now

## An arrow over somebody's head, or at the edge of the picture towards him,
## with his name and how long there is. For what happens in the street, and for
## those who run to tell.
static func pointer(hud: Control, game: Node3D, who: Node3D, name_: String, c: Color, part := -1.0) -> void:
	var view: Camera3D = game.view
	var at: Vector3 = who.eye() + Vector3(0, 0.75, 0)
	var mid: Vector2 = hud.size * 0.5
	var room := Rect2(80, 150, hud.size.x - 160, hud.size.y - 420)
	var q := Vector2.ZERO
	var out := view.is_position_behind(at)
	if not out:
		q = view.unproject_position(at)
		out = not room.has_point(q)
	if out:
		var d: Vector3 = view.global_basis.inverse() * (at - view.global_position)
		var dir := Vector2(d.x, -d.y * 0.35)
		if d.z > 0.0 and absf(dir.x) < 0.2 * absf(d.z): dir.x = (1.0 if d.x >= 0.0 else -1.0) * absf(d.z)
		dir = dir.normalized()
		q = mid + dir * minf((room.size.x * 0.5) / maxf(absf(dir.x), 0.001), (room.size.y * 0.5) / maxf(absf(dir.y), 0.001))
		q = hud.beside(q)
		var tip := q + dir * 26
		var side := dir.orthogonal() * 10
		_tri3[0] = tip
		_tri3[1] = q + dir * 12 + side
		_tri3[2] = q + dir * 12 - side
		hud.draw_colored_polygon(_tri3, c)
		hud.draw_circle(q, 9, c)
	else:
		_tri3[0] = q + Vector2(-13, -22)
		_tri3[1] = q + Vector2(13, -22)
		_tri3[2] = q + Vector2(0, 2)
		hud.draw_colored_polygon(_tri3, Color(hud.INK, 0.85))
		_tri3[0] = q + Vector2(-9, -19)
		_tri3[1] = q + Vector2(9, -19)
		_tri3[2] = q + Vector2(0, -3)
		hud.draw_colored_polygon(_tri3, c)
	if part >= 0.0: hud.draw_arc(q - Vector2(0, 0 if out else 13), 19, -PI * 0.5, -PI * 0.5 + TAU * part, 32, c, 3.0, true)
	var words := "%s  %d m" % [name_, roundi(who.away)]
	var half: float = hud.width(words, 15, hud.BOLD) * 0.5 + 12
	hud.txt(Vector2(clampf(q.x, half, hud.size.x - half), q.y + (-34 if not out else 36)), words, 15, hud.PAPER, hud.BOLD, 1, true)


static func marks(hud: Control, game: Node3D, objs: Variant = null) -> void:
	var one: Dictionary = game.encounters.marked()
	if not one.is_empty(): pointer(hud, game, one.who, one.name, _COL_ENC, one.left / one.most)
	# Each of those whom the mission is about.
	var list: Array = objs if objs != null else game.guide.objects()
	for o: Node3D in list:
		if o.get("away") != null and o.away < 160.0: pointer(hud, game, o, "", hud.RED if o.is_in_group("watch") else hud.GOLD)
	for who: Node3D in game.watch.tellers():
		if who.away < 70.0: pointer(hud, game, who, "Witness", _COL_STOP)


## Rings that run out from him, so that it is plain that he whistled, and how far it goes.
static func whistle(hud: Control, game: Node3D, age: float, heard: int) -> void:
	if age > 1.4 or age < 0.0: return
	if _ring_cos.is_empty():
		_ring_cos.resize(49)
		_ring_sin.resize(49)
		for j in 49:
			var ang := TAU * j / 48.0
			_ring_cos[j] = cos(ang)
			_ring_sin[j] = sin(ang)
	var view: Camera3D = game.view
	var c: Color = hud.GOLD if heard > 0 else hud.PAPER
	var from: Vector3 = game.player.global_position + Vector3(0, 0.12, 0)
	for i in 3:
		var k := clampf((age - i * 0.16) / 1.0, 0.0, 1.0)
		if k <= 0.0 or k >= 1.0: continue
		var rad := 14.0 * k
		var col := Color(c, 0.75 * (1.0 - k))
		_whistle_pts.clear()
		for j in 49:
			var on := Vector3(from.x + _ring_cos[j] * rad, from.y, from.z + _ring_sin[j] * rad)
			if view.is_position_behind(on):
				if _whistle_pts.size() > 1: hud.draw_polyline(_whistle_pts, col, 2.5, true)
				_whistle_pts.clear()
				continue
			_whistle_pts.append(view.unproject_position(on))
		if _whistle_pts.size() > 1: hud.draw_polyline(_whistle_pts, col, 2.5, true)


# ------------------------------------------------------------- over their heads

static func _key(hud: Control, at: Vector2, words: String, ground: Color, ink: Color) -> void:
	var w: float = hud.width(words, 18, hud.BOLD) + 26
	hud.draw_rect(Rect2(at - Vector2(w * 0.5 + 2, 19), Vector2(w + 4, 36)), Color(hud.INK, 0.85))
	hud.draw_rect(Rect2(at - Vector2(w * 0.5, 17), Vector2(w, 32)), ground)
	hud.txt(at + Vector2(0, 6), words, 18, ink, hud.BOLD, 1)


static func _head_one(hud: Control, game: Node3D, g: Node3D, guard: bool, view: Camera3D, fight: Node, armed: bool, eye_pos: Vector3) -> void:
	if not g.visible or g.away > 45.0 or not g.up(): return
	var after: bool = fight.after(g)
	if not after:
		# Townspeople fight too, but only the watch has alert states.
		if not guard: return
		var m: int = g.mind
		if m != g.Mind.CURIOUS and m != g.Mind.SEARCH and m != g.Mind.CHALLENGE: return
	var by: Vector3 = g.eye() + Vector3(0, 0.62, 0)
	# Open: the key that ends it stands over him.
	if g.staggered > 0.0:
		if g.away < 4.0 and not view.is_position_behind(by) and not armed: _key(hud, view.unproject_position(by), Controls.hint("use"), hud.GOLD, hud.INK)
		return
	# A blow is on its way: what to press, where the eyes are, and a ring that
	# closes until it lands. Red is for one that can only be stepped out of.
	if g.striking >= 0.0 and not g.using_bow() and g.away < 4.0:
		if view.is_position_behind(by): return
		var on := view.unproject_position(by)
		var left: float = clampf(g.striking / g.tell_length(), 0.0, 1.0)
		var c: Color = Color(1.0, 0.20, 0.12) if g.red else (hud.GOLD if g.striking <= fight.PERFECT else _COL_TELL_BLUE)
		hud.draw_arc(on, 22.0 + 34.0 * left, 0, TAU, 40, c, 4.0, true)
		if g.red:
			var words := "Dodge  " + Controls.hint("jump") if g == fight.cue else "Unblockable"
			_key(hud, on, words, c, hud.PAPER)
		elif g == fight.cue: _key(hud, on, Controls.hint("counter"), c, hud.INK)
		return
	if view.is_position_behind(by) or not game.clear(eye_pos, by): return
	var q := view.unproject_position(by)
	var s := clampf(30.0 - g.away * 0.35, 16.0, 28.0)
	hud.draw_circle(q, s * 0.62, Color(hud.INK, 0.72))
	hud.txt(q + Vector2(0, s * 0.36), "!" if after else "?", s, hud.RED if after else _COL_STOP, hud.BOLD, 1)


## ? for one who wonders or looks for him, ! for one who is after him.
static func heads(hud: Control, game: Node3D) -> void:
	var view: Camera3D = game.view
	var fight: Node = game.fight
	var armed: bool = game.player.armed
	var eye_pos: Vector3 = view.global_position
	for g: Node3D in game.watch.guards:
		_head_one(hud, game, g, true, view, fight, armed, eye_pos)
	for g: Node3D in game.brawls.fighters:
		if is_instance_valid(g) and not g.is_in_group("watch"):
			_head_one(hud, game, g, false, view, fight, armed, eye_pos)
