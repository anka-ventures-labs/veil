extends "res://ui/ink.gd"
## What is on the screen while playing. Each thing shows when it changes or
## matters and then goes.

const Controls := preload("res://game/controls.gd")
const Stealth := preload("res://ui/stealth.gd")
const POINTS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const GOODS := ["coin", "timber", "salvage", "medicine"]

var _until := {}
var _was := {}
var _time := 0.0
var _ward := ""
var _hits: Array[Dictionary] = []
var _fallen := 0.0
var _meter := 0.0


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


func struck(from: Vector3) -> void:
	_hits.append({"from": from, "at": _time})


func fall() -> void:
	_fallen = _time


func reset() -> void:
	_hits.clear()
	_was.clear()
	_until.clear()
	_fallen = 0.0


func _process(dt: float) -> void:
	_time += dt
	queue_redraw()


func _draw() -> void:
	var p: Node3D = game.player
	var state: RefCounted = game.state
	var mid := size * 0.5
	_touch("health", int(state.health))
	_touch("bag", GOODS.map(func(i: String) -> int: return state.bag.get(i, 0)))
	_touch("rounds", [state.loaded, state.bag.rounds, p.armed])
	_touch("throw", [game.throwing.kind, state.bag.get(game.throwing.kind, 0)])
	_touch("clothes", state.worn)
	if p.scoped: _scope(mid)
	else:
		fade(Rect2(0, size.y - 150, size.x, 150), Color(INK, 0.0), Color(INK, 0.55), false)
		fade(Rect2(0, 0, size.x, 110), Color(INK, 0.5), Color(INK, 0.0), false)
		_compass(Vector2(mid.x, 44))
		_tracked()
		if p.armed: _cross(mid)
		elif not game.throwing.aiming: draw_circle(mid, 1.8, Color(1, 1, 1, 0.55))
	_arcs(mid)
	if not p.scoped:
		_status(state, p)
		_things(state, p)
		_prompts(mid, p)
	Stealth.draw(self, game)
	_ward_name()
	_lines(mid)
	_harm(mid)
	if _fallen > 0.0 and p.gone:
		var k := clampf((_time - _fallen) / 1.6, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.03, k))
		txt(mid, "Taken", 58, Color(PAPER, k), SERIF, 1)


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
	var to: Variant = _track_point()
	if to != null:
		var d: Vector3 = (to as Vector3) - game.player.global_position
		var turn := wrapf(atan2(d.x, -d.z) + game.player.yaw, -PI, PI)
		diamond(at + Vector2(clampf(rad_to_deg(turn) * 4.6, -240, 240), -20), 6, GOLD, true)


func _clock_line() -> String:
	return "Day %d    %s%s" % [game.state.day, clock(game.state.hour), "    after the drum" if game.curfew() else ""]


## Where to go: somebody the player chose to follow on the map, or else the
## next step of the mission that is followed.
func _track_point() -> Variant:
	var id: String = game.state.tracked
	if id == "":
		var row: Dictionary = game.missions.followed()
		if row.is_empty(): return null
		var to: Variant = game.find(game.missions.step_of(row.id).get("mark", {}))
		return to + Vector3(0, 2.0, 0) if to != null else null
	if id == "trader": return game.marks.of("trader")[0].at + Vector3(0, 2.4, 0)
	if id == "hideout":
		var at: Vector3 = game.home_at()
		if game.state.base < 0:
			at = game.marks.of("hideout")[0].at
			for m: Dictionary in game.marks.of("hideout"):
				if m.at.distance_to(game.player.global_position) < at.distance_to(game.player.global_position): at = m.at
		return at + Vector3(0, 2.4, 0)
	var who: Node3D = game.court.who(id)
	if who == null or not who.up() or who.gone_away: return null
	return who.global_position + Vector3(0, 2.2, 0)


func _tracked() -> void:
	var to: Variant = _track_point()
	if to == null or game.view.is_position_behind(to): return
	var at: Vector2 = game.view.unproject_position(to)
	if at.x < 50 or at.y < 95 or at.x > size.x - 50 or at.y > size.y - 150: return
	diamond(at, 8, Color(INK, 0.8), true)
	diamond(at, 6, GOLD)
	txt(at - Vector2(0, 15), "%d m" % int(game.player.global_position.distance_to(to)), 14, PAPER, BOLD, 1, true)


func _cross(mid: Vector2) -> void:
	for i in 4:
		var v := Vector2.RIGHT.rotated(i * PI * 0.5)
		draw_line(mid + v * 9, mid + v * 17, Color(PAPER, 0.85), 1.5, true)


## A curve towards each watcher, filled by how sure he is.
func _arcs(mid: Vector2) -> void:
	var at: Vector3 = game.player.global_position
	for g: Node3D in game.watch.watchers:
		if not is_instance_valid(g) or not g.up(): continue
		var hunting: bool = g.mind == g.Mind.HUNT
		if g.meter < 0.06 and not hunting: continue
		var d: Vector3 = g.global_position - at
		var angle: float = atan2(d.z, d.x) + game.player.yaw
		var c := RED if hunting else (GOLD if g.meter > 0.35 else PAPER)
		var a := clampf(g.meter * 2.0, 0.25, 1.0)
		var r := 128.0
		draw_arc(mid, r, angle - 0.2, angle + 0.2, 20, Color(0, 0, 0, 0.35 * a), 8, true)
		var half := 0.2 * clampf(g.meter, 0.05, 1.0)
		draw_arc(mid, r, angle - half, angle + half, 20, Color(c, a), 5, true)
		if g.striking >= 0.0:
			var near: float = 1.0 - g.striking / (1.15 if g.ranged else g.WINDUP)
			draw_arc(mid, r + 12 + 26 * (1.0 - near), angle - 0.1, angle + 0.1, 12, RED, 3, true)
			if not g.ranged and g.striking <= g.PARRY:
				txt(mid + Vector2.from_angle(angle) * (r + 40), Controls.hint("takedown"), 18, PAPER, BOLD, 1, true)


func _status(state: RefCounted, p: Node3D) -> void:
	var at := Vector2(46, size.y - 62)
	var d: RefCounted = game.disguise
	var line := ""
	var c := MUTE
	var watch: Node3D = game.watch
	if watch.hunted():
		line = "They see you" if watch.guards.any(func(g: Node3D) -> bool: return g.up() and g.seen) else "They have lost sight of you"
		c = RED
	elif p.hidden: line = "Hidden"
	elif d.blended: line = "One of the crowd"
	elif d.offence > 0.15:
		line = d.why
		c = GOLD if d.offence < 0.7 else RED
	elif watch.searched():
		line = "They are looking"
		c = GOLD
	elif watch.alarmed(game.ward):
		line = "The ward is awake"
		c = GOLD
	_touch("line", line)
	var a := 1.0 if line != "" else 0.0
	if p.hidden or d.blended: c = JADE
	txt(at, line, 16, Color(c, a), BOLD, 0, true)
	# How much light falls on the player, as a moon that fills.
	var dark: float = 1.0 - game.light_on_player
	var moon := at + Vector2(-14, -5) if line != "" else at + Vector2(4, -5)
	if line == "": moon.x = 52
	draw_circle(moon - Vector2(6, 0), 6, Color(INK, 0.5))
	draw_circle(moon - Vector2(6, 0), 5, Color(PAPER, 0.2 + 0.8 * (1.0 - dark)))
	var health := maxf(_show("health"), 1.0 if state.health < 60 else 0.0)
	if health > 0.0:
		var bar := Rect2(46, size.y - 48, 190, 5)
		draw_rect(bar, Color(INK, 0.7 * health))
		bar.size.x *= state.health / 100.0
		draw_rect(bar, Color(RED if state.health < 35 else PAPER, health))
	if p.stamina < 0.98 or p.scoped:
		var bar := Rect2(46, size.y - 39, 190 * p.stamina, 2)
		draw_rect(bar, Color(JADE, 0.8))
	var goods := _show("bag", 5.0)
	if goods > 0.0:
		var s := "      ".join(GOODS.map(func(i: String) -> String: return "%d  %s" % [state.bag.get(i, 0), game.story.goods.items[i].name.to_lower()]))
		txt(Vector2(46, size.y - 18), s, 13, Color(GOLD, goods), BOLD, 0, true)


func _things(state: RefCounted, p: Node3D) -> void:
	var right := size.x - 46
	var a := 1.0 if p.armed else 0.0
	if a > 0.0:
		var gun: RefCounted = game.rifle.gun
		var n: int = gun.count()
		for i in 6:
			var r := Rect2(right - 8 - i * 14, size.y - 68, 6, 22)
			draw_rect(r, Color(GOLD if i < n else INK, a * (1.0 if i < n else 0.6)))
		var words: String = {"reload": "Loading", "bolt": ""}.get(gun.doing, "")
		if n == 0 and gun.doing == "": words = "%s to load" % Controls.hint("reload")
		if words != "": txt(Vector2(right, size.y - 80), words, 14, Color(PAPER, a), BOLD, 2, true)
		txt(Vector2(right, size.y - 24), "%d in the pouch" % state.bag.rounds, 13, Color(MUTE, a), BOLD, 2, true)
	a = 1.0 if game.throwing.aiming else _show("throw", 3.0)
	if a > 0.0 and not p.armed:
		txt(Vector2(right, size.y - 24), "%s   %d" % [game.throwing.NAMES[game.throwing.kind], state.bag.get(game.throwing.kind, 0)], 16, Color(PAPER, a), BOLD, 2, true)


func _prompts(mid: Vector2, p: Node3D) -> void:
	if p.gone: return
	var rows: Array = []
	var reach: Node = game.reach
	if not reach.use.is_empty(): rows.append([Controls.hint("use"), reach.use.label])
	if not reach.grip.is_empty():
		if reach.grip.has("who"):
			rows.append([Controls.hint("takedown"), reach.grip.label])
			rows.append([Controls.hint("kill"), "Kill"])
		else: rows.append([Controls.hint("takedown"), reach.grip.label])
		if p.holding: rows.append_array([[Controls.hint("kill"), "Kill"], [Controls.hint("jump"), "Let go"]])
	if p.doing == "ladder": rows = [[Controls.hint("forward"), "Up"], [Controls.hint("back"), "Down"]]
	if game.throwing.aiming: rows = [[Controls.hint("throw"), "Let go to throw"]]
	var y := size.y - 176.0
	for row: Array in rows:
		var w := keycap_wide(row[0], row[1])
		draw_rect(Rect2(mid.x - w * 0.5 - 12, y - 5, w + 26, pt(14) + 22), Color(INK, 0.72))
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
	var top := 118.0
	_objective()
	if not game.notices.is_empty():
		var n: Dictionary = game.notices[0]
		var a := clampf(n.left * 2.0, 0.0, 1.0)
		var w := width(n.text, 16, BOLD) + 40
		draw_rect(Rect2(mid.x - w * 0.5, top - 24, w, pt(16) + 20), Color(INK, 0.82 * a))
		txt(Vector2(mid.x, top), n.text, 16, Color(GOLD, a), BOLD, 1)


## The mission, its next step, and how. The first two stay, small, at the right.
## How it is done shows while it is new, and in the first act until it is done.
func _objective() -> void:
	var row: Dictionary = game.missions.followed()
	if row.is_empty() or game.player.scoped: return
	var step: Dictionary = game.missions.step_of(row.id)
	var fresh := clampf((float(_until.get("objective", -99.0)) + 16.0 - _time) / 1.5, 0.0, 1.0)
	var right := size.x - 46
	var wide := 330.0
	var y := 58.0
	txt(Vector2(right, y), row.title, 17, Color(GOLD, 0.75 + 0.25 * fresh), SERIF, 2, true)
	y += 12
	var high := passage_high(step.text, wide, 16)
	draw_rect(Rect2(right - wide - 14, y - 2, wide + 28, high + 14), Color(INK, 0.35 + 0.35 * fresh))
	draw_rect(Rect2(right + 12, y - 2, 2, high + 14), Color(GOLD, 0.5 + 0.5 * fresh))
	passage(Vector2(right - wide, y + 4), step.text, wide, 16, Color(PAPER, 0.8 + 0.2 * fresh))
	y += high + 20
	var a := 1.0 if game.missions.act() <= 1 else fresh
	if not step.has("help") or a <= 0.0: return
	var help := said(step.help)
	high = passage_high(help, wide, 14)
	draw_rect(Rect2(right - wide - 14, y - 2, wide + 28, high + 12), Color(INK, 0.5 * a))
	passage(Vector2(right - wide, y + 3), help, wide, 14, Color(JADE, a))


## Words with the keys that are bound now.
static func said(text: String) -> String:
	for action: String in Controls.ACTIONS:
		if text.contains("{" + action + "}"): text = text.replace("{" + action + "}", Controls.hint(action))
	return text


func _harm(mid: Vector2) -> void:
	for h in _hits.duplicate():
		var k: float = 1.0 - (_time - h.at) / 1.1
		if k <= 0.0:
			_hits.erase(h)
			continue
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.6, 0.06, 0.03, 0.2 * k))
		if h.from == Vector3.INF: continue
		var d: Vector3 = h.from - game.player.global_position
		var angle: float = atan2(d.z, d.x) + game.player.yaw
		draw_arc(mid, 176, angle - 0.3, angle + 0.3, 24, Color(RED, k), 9 * k, true)
	if game.state.health < 35 and not game.player.gone:
		var pulse := 0.10 + 0.05 * sin(_time * 4.0)
		for side in [Rect2(0, 0, size.x * 0.22, size.y), Rect2(size.x, 0, -size.x * 0.22, size.y)]:
			fade(side, Color(0.5, 0.03, 0.02, pulse * 3.0), Color(0.5, 0.03, 0.02, 0.0))


## The scope: a first-plane reticle in milliradians, so that a hash is worth
## the same at every magnification. A man of 1.7 m fills 17 at a hundred metres.
func _scope(mid: Vector2) -> void:
	var r := size.y * 0.455
	var out := size.length()
	for i in 72:
		var a := Vector2.from_angle(TAU * i / 72.0)
		var b := Vector2.from_angle(TAU * (i + 1) / 72.0)
		draw_colored_polygon(PackedVector2Array([mid + a * r, mid + b * r, mid + b * out, mid + a * out]), Color("06090b"))
	for k in 5: draw_arc(mid, r - 3 - k * 6, 0, TAU, 128, Color(0.02, 0.03, 0.04, 0.55 - k * 0.1), 7, true)
	var mil := size.y * 0.5 / tan(deg_to_rad(game.view.fov) * 0.5) * 0.001
	var line := Color("0a0e10")
	for i in 4:
		var v := Vector2.from_angle(i * PI * 0.5)
		var side := v.orthogonal()
		draw_line(mid + v * 3, mid + v * r, line, 1.3, true)
		draw_line(mid + v * mil * (25 if mil > 5 else 40), mid + v * r, line, 4.5, true)
		for m in range(1, 41):
			var reach := m * mil
			if reach > r - 14: break
			if mil < 4.0 and m % 5: continue
			var long := 9.0 if m % 10 == 0 else (6.0 if m % 5 == 0 else 3.0)
			draw_line(mid + v * reach + side * long, mid + v * reach - side * long, line, 1.2, true)
			if m % 10 == 0 and i < 2: txt(mid + v * reach + side * -14 + Vector2(0, 5), str(m), 11, line, BOLD, 1)
	draw_circle(mid, 1.6, Color("d8301a"))
	var p: Node3D = game.player
	var x := mid.x + r * 0.44
	txt(Vector2(x, mid.y + r * 0.60), "%d×" % int(game.view.ZOOMS[game.view.zoom]), 16, PAPER, BOLD, 0, true)
	txt(Vector2(x, mid.y + r * 0.60 + 24), "zero " + game.rifle.zero_text(), 14, GOLD, BOLD, 0, true)
	if game.state.difficulty != "ghost" and game.view.aim:
		var far: float = game.view.global_position.distance_to(game.view.aim.position)
		txt(Vector2(x, mid.y + r * 0.60 + 46), "about %d m" % (roundi(far / 10.0) * 10), 14, PAPER, BOLD, 0, true)
	# Breath, as a line that runs out.
	draw_arc(mid, r - 34, PI * 0.5 - 0.5 * p.breath, PI * 0.5 + 0.5 * p.breath, 40, Color(JADE if p.breath > 0.35 else RED, 0.8), 3, true)
	var hint := "%s  hold breath" % Controls.hint("run")
	if game.rifle.gun.doing == "bolt": hint = "working the bolt"
	txt(Vector2(mid.x, mid.y + r - 48), hint, 13, Color(PAPER, 0.75), BOLD, 1, true)
	var n: int = game.rifle.gun.count()
	for i in 6: draw_rect(Rect2(mid.x - 40 + i * 14, mid.y + r * 0.72, 5, 16), GOLD if i < n else Color(INK, 0.6))
	var who: Node3D = game.view.who_in_sight()
	if who and who.up():
		_touch("face", who.id)
		_meter = minf(1.0, _meter + 0.03) if _was.get("last", -1) == who.id else 0.0
		_was.last = who.id
		var a := clampf(_meter * 2.0 - 0.6, 0.0, 1.0)
		txt(Vector2(mid.x, mid.y + r * 0.4), who.title.left(1).to_upper() + who.title.substr(1), 24, Color(PAPER, a), SERIF, 1, true)
		if who.is_in_group("figures") and who.row.has("office"): txt(Vector2(mid.x, mid.y + r * 0.4 + 25), who.row.office, 15, Color(GOLD, a), BOLD, 1, true)
