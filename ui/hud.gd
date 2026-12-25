extends "res://ui/ink.gd"
## What is on the screen while playing. Each thing shows when it changes or
## matters and then goes.

const Controls := preload("res://game/controls.gd")
const Stealth := preload("res://ui/stealth.gd")
const Icons := preload("res://ui/icons.gd")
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
var _chart := Minimap.new()
## How white the flash has left everything.
var _white := 0.0


func _ready() -> void:
	_chart.game = game
	add_child(_chart)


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


func dazzle(much: float) -> void:
	_white = maxf(_white, much * 1.6)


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
	_white = maxf(0.0, _white - dt * 0.38)
	_chart.visible = _with_map()
	_chart.position = Vector2(CHART.position.x, size.y - CHART.position.y - CHART.size.y)
	_chart.size = CHART.size
	queue_redraw()


func _with_map() -> bool:
	return visible and game.settings.of("minimap") and not game.player.gone and game.rifle.glass() <= 0.5 and game.glass_up == 0


func _draw() -> void:
	var p: Node3D = game.player
	var state: RefCounted = game.state
	var mid := size * 0.5
	_touch("health", int(state.health))
	_touch("bag", GOODS.map(func(i: String) -> int: return state.bag.get(i, 0)))
	_touch("rounds", [game.rifle.which, game.rifle.gun.count(), game.rifle.spare(), p.armed])
	_touch("throw", [game.throwing.kind, state.bag.get(game.throwing.kind, 0)])
	_touch("clothes", state.worn)
	var glass: bool = game.rifle.glass() > 0.5
	if glass: _scope(mid)
	elif game.glass_up > 0:
		_binoculars(mid)
		return
	else:
		fade(Rect2(0, size.y - 150, size.x, 150), Color(INK, 0.0), Color(INK, 0.55), false)
		fade(Rect2(0, 0, size.x, 110), Color(INK, 0.5), Color(INK, 0.0), false)
		_compass(Vector2(mid.x, 44))
		_tracked()
		_foes()
		if p.armed: _cross(mid)
		elif p.wields == "crossbow": _bow_cross(mid)
		elif not game.throwing.aiming: draw_circle(mid, 1.8, Color(1, 1, 1, 0.55))
	_arcs(mid)
	if not glass:
		_status(state, p)
		_things(state, p)
		_prompts(mid, p)
		_strip(mid, p)
		_card(mid)
	Stealth.draw(self, game)
	_lesson()
	_ward_name()
	_lines(mid)
	_harm(mid)
	if game.wheel_up: _wheel(mid)
	if _white > 0.0: draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, clampf(_white, 0.0, 1.0)))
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
	var to: Dictionary = game.guide.target()
	if not to.is_empty():
		var d: Vector3 = to.at - game.player.global_position
		var turn := wrapf(atan2(d.x, -d.z) + game.player.yaw, -PI, PI)
		diamond(at + Vector2(clampf(rad_to_deg(turn) * 4.6, -240, 240), -20), 6, GOLD, true)


func _clock_line() -> String:
	return "Day %d    %s%s" % [game.state.day, clock(game.state.hour), "    CURFEW" if game.curfew() else ""]


## The marker over the place to go to. When that is out of the picture it waits
## at the edge, with an arrow that says which way to turn.
func _tracked() -> void:
	var to: Dictionary = game.guide.target()
	if to.is_empty() or game.player.gone: return
	var at: Vector3 = to.at + Vector3(0, 2.1, 0)
	var far: float = game.player.global_position.distance_to(to.at)
	var way: float = maxf(far, game.guide.metres)
	var view: Camera3D = game.view
	var behind: bool = view.is_position_behind(at)
	var p: Vector2 = view.unproject_position(at) if not behind else Vector2.ZERO
	var mid := size * 0.5
	var room := Rect2(70, 150, size.x - 140, size.y - 400)
	var words := "%d m" % roundi(way)
	if behind or not room.has_point(p):
		var d: Vector3 = view.global_basis.inverse() * (at - view.global_position)
		var dir := Vector2(d.x, -d.y * 0.35)
		if behind and absf(dir.x) < 0.2 * absf(d.z): dir.x = (1.0 if d.x >= 0.0 else -1.0) * absf(d.z)
		dir = dir.normalized()
		var half := Vector2(size.x * 0.5 - 96, size.y * 0.5 - 215)
		p = mid + dir * minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
		var tip := p + dir * 27
		var side := dir.orthogonal() * 9
		draw_colored_polygon(PackedVector2Array([tip, p + dir * 15 + side, p + dir * 15 - side]), GOLD)
	elif far < 2.5: return
	var pulse := 1.0 + 0.10 * sin(_time * 3.2)
	diamond(p, 13 * pulse, Color(INK, 0.85), true)
	diamond(p, 9.5 * pulse, GOLD, true)
	diamond(p, 4, INK, true)
	txt(p + Vector2(0, 32), words, 17, PAPER, BOLD, 1, true)
	if to.name != "" and far < 60.0: txt(p - Vector2(0, 21), to.name, 17, PAPER, BOLD, 1, true)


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


## A curve towards each watcher, filled by how sure he is.
func _arcs(mid: Vector2) -> void:
	var at: Vector3 = game.player.global_position
	for g: Node3D in game.watch.watchers:
		if not is_instance_valid(g) or not g.up(): continue
		var hunting: bool = g.mind == g.Mind.HUNT
		if g.meter < 0.06 and not hunting: continue
		# In a fight only those behind him need pointing out.
		if game.fight.on() and not game.view.is_position_behind(g.eye()): continue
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
	var left := CHART.position.x
	var foot := size.y - CHART.position.y
	var at := Vector2(left + 24, foot - (CHART.size.y + 44 if _with_map() else 42.0))
	var d: RefCounted = game.disguise
	var line := ""
	var c := MUTE
	var watch: Node3D = game.watch
	if watch.hunted():
		line = "They see you" if watch.guards.any(func(g: Node3D) -> bool: return g.up() and g.seen) else "They have lost sight of you"
		c = RED
	elif p.hidden: line = "Hidden"
	elif d.blended: line = "Blending in"
	elif d.offence > 0.15:
		line = d.why
		c = GOLD if d.offence < 0.7 else RED
	elif watch.searched():
		line = "They are looking"
		c = GOLD
	elif watch.alarmed(game.ward):
		line = "Alarm in this district"
		c = GOLD
	_touch("line", line)
	var a := 1.0 if line != "" else 0.0
	if p.hidden or d.blended: c = JADE
	txt(at, line, 16, Color(c, a), BOLD, 0, true)
	# How much light falls on the player, as a moon that fills.
	var dark: float = 1.0 - game.light_on_player
	var moon := at + Vector2(-10, -5)
	Icons.draw(self, "heart", Vector2(left - 13, foot + 12), 8, RED if state.health < 35 else Color("8fc98a"))
	Icons.draw(self, "bolt", Vector2(left - 13, foot + 28), 8, Color("7fb4d8"))
	var health := 1.0
	if health > 0.0:
		var bar := Rect2(left, foot + 7, CHART.size.x * (0.63 if state.know("has.vest") else 1.0), 10)
		draw_rect(bar, Color(INK, 0.7 * health))
		bar.size.x *= state.health / 100.0
		draw_rect(bar, Color(RED if state.health < 35 else Color("8fc98a"), health))
	# The plates, as a second bar on the end of the first, as in any such game.
	if state.know("has.vest"):
		var plates := Rect2(left + CHART.size.x * 0.64, foot + 7, CHART.size.x * 0.36, 10)
		draw_rect(plates, Color(INK, 0.8))
		plates.position.x += 2
		plates.size.x = (plates.size.x - 2) * state.armor / 100.0
		draw_rect(plates, Color("8aa0c8"))
	draw_rect(Rect2(left, foot + 24, CHART.size.x, 7), Color(INK, 0.6))
	draw_rect(Rect2(left, foot + 24, CHART.size.x * p.stamina, 7), Color("7fb4d8"))
	if state.health < 70 and not p.gone and p.doing == "":
		var with: String = game.healing.best()
		if with != "": rich(Vector2(left + CHART.size.x + 14, foot - 30), "{heal} %s (+%d)" % [{"bun": "Eat a bun", "ration": "Eat a ration", "medicine": "Use medicine", "medkit": "Use a med kit"}[with], minf(game.healing.USE[with][0], 100.0 - state.health)], 320, 16, PAPER)
	var goods := _show("bag", 5.0)
	if goods > 0.0:
		var s := "      ".join(GOODS.map(func(i: String) -> String: return "%d  %s" % [state.bag.get(i, 0), game.story.goods.items[i].name.to_lower()]))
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
	if not reach.use.is_empty(): rows.append([Controls.hint("use"), reach.use.label])
	if not reach.grip.is_empty():
		if reach.grip.has("who"):
			# Nobody at a kitchen table wants to be reminded that they could.
			if p.crouched or reach.grip.who.is_in_group("watch"):
				rows.append([Controls.hint("takedown"), reach.grip.label])
				rows.append([Controls.hint("kill"), "Kill"])
		else: rows.append([Controls.hint("takedown"), reach.grip.label])
		if p.holding: rows.append_array([[Controls.hint("kill"), "Kill"], [Controls.hint("jump"), "Let go"]])
	if p.doing == "ladder": rows = [[Controls.hint("forward"), "Up"], [Controls.hint("back"), "Down"]]
	if game.fight.on() and not p.armed and reach.grip.is_empty():
		rows = [[Controls.hint("takedown"), "Counter!"]] if reach.coming() else []
	if reach.next and is_instance_valid(reach.next) and not reach.grip.has("who"): rows = [[Controls.hint("takedown"), "Next guard: knock out"]] + ([[Controls.hint("kill"), "Next guard: kill"]] if game.state.know("has.knife") else [])
	if game.throwing.aiming: rows = [[Controls.hint("fire"), "Let go to throw"], [Controls.hint("aim"), "Cancel"]]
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


## The mission that is followed, what to do now, how, and how far it is.
func _objective() -> void:
	if not game.settings.of("tracker") or game.player.scoped or game.player.gone: return
	var row: Dictionary = game.missions.followed()
	var pinned: bool = game.state.tracked != ""
	if row.is_empty() and not pinned: return
	var fresh := clampf((float(_until.get("objective", -99.0)) + 6.0 - _time) / 1.5, 0.0, 1.0)
	var wide := 336.0
	var x := size.x - 40 - wide
	var y := 40.0
	var step: Dictionary = game.missions.step_of(row.id) if not row.is_empty() else {}
	var help: String = step.get("help", "")
	var text: String = step.get("text", "")
	text = game.missions.said(text)
	help = game.missions.said(help)
	var clock_: Array = game.missions.clock(row.id) if not row.is_empty() else []
	var others: int = game.missions.under_way().size() - 1
	var high: float = 14.0 + pt(13) + 8 + (passage_high(text, wide - 32, 19, BOLD) + 6 if text else 0.0) + (rich_high(help, wide - 32, 15) + 6 if help else 0.0) + (pt(14) + 10 if pinned else 0.0) + clock_.size() * (pt(14) + 8) + (pt(12) + 10 if others > 0 else 0.0) + 8
	draw_rect(Rect2(x, y, wide, high), Color(INK, 0.74))
	draw_rect(Rect2(x, y, 4, high), GOLD.lerp(Color.WHITE, 0.5 * fresh * (0.5 + 0.5 * sin(_time * 7.0))))
	y += 14 + pt(13) * 0.8
	if not row.is_empty():
		txt(Vector2(x + 18, y), row.title.to_upper(), 13, GOLD, BOLD)
		y += 10
		y += passage(Vector2(x + 18, y), text, wide - 32, 19, Color.WHITE, BOLD) + 6
		if help: y += rich(Vector2(x + 18, y), help, wide - 32, 15, Color("d5dcda")) + 6
	for c: Array in clock_:
		txt(Vector2(x + 18, y + pt(14)), c[0], 14, RED if c[1] else GOLD, BOLD)
		y += pt(14) + 8
	if pinned:
		txt(Vector2(x + 18, y + pt(14)), "Going to: %s" % game.guide.target().get("name", "nobody there now"), 14, GOLD, BOLD)
		y += pt(14) + 10
	if others > 0: rich(Vector2(x + 18, y), "{missions} %d other mission%s" % [others, "" if others == 1 else "s"], wide - 32, 13, MUTE)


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
	txt(Vector2(mid.x, y + 36), head, 16, Color(JADE if c.kind == "done" else GOLD, a), BOLD, 1)
	txt(Vector2(mid.x, y + 90), c.title, 46, Color(PAPER, a), SERIF, 1)
	draw_line(Vector2(mid.x - 90 * a, y + 108), Vector2(mid.x + 90 * a, y + 108), Color(GOLD, a), 1.4)
	if c.text: draw_multiline_string(SANS, Vector2(mid.x - 300, y + 122 + SANS.get_ascent(pt(19))), c.text, HORIZONTAL_ALIGNMENT_CENTER, 600, pt(19), -1, Color(Color.WHITE, a))


## One thing to learn, with its keys, at the top left.
func _lesson() -> void:
	var l: RefCounted = game.lessons
	if l.row.is_empty() or game.player.gone: return
	var a := clampf(l.age / 0.3, 0.0, 1.0) * (1.0 if l.over < 0.0 else clampf(l.over / 0.4, 0.0, 1.0))
	var wide := 372.0
	var at := Vector2(40, 118)
	var high := rich_high(l.row.text, wide - 40, 20) + 32
	var done: bool = l.over >= 0.0
	draw_rect(Rect2(at, Vector2(wide, high)), Color(0.02, 0.03, 0.04, 0.88 * a))
	draw_rect(Rect2(at, Vector2(wide, 3)), Color(JADE if done else GOLD, a))
	rich(at + Vector2(20, 17), l.row.text, wide - 40, 20, Color(JADE if done else Color.WHITE, a))


## The keys that matter now, along the bottom, and the one that shows them all.
func _strip(mid: Vector2, p: Node3D) -> void:
	if not game.settings.of("strip") or p.gone: return
	var rows: Array = _keys_now(p)
	var wide := -22.0
	for r: Array in rows: wide += caps_wide(r[0], 13) + 8 + width(r[1], 14, BOLD) + 22
	var x := maxf(mid.x - wide * 0.5, CHART.end.x + 40.0)
	var y := size.y - 44.0
	draw_rect(Rect2(x - 16, y - 6, wide + 32, pt(13) + 24), Color(INK, 0.55))
	for r: Array in rows:
		x += caps(Vector2(x, y), r[0], 13) + 8
		txt(Vector2(x, y + pt(13) * 0.5 + 6 + pt(14) * 0.36), r[1], 14, PAPER, BOLD, 0, true)
		x += width(r[1], 14, BOLD) + 22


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
		txt(q + Vector2(0, -14), "%d m" % int(g.away), 12, PAPER, BOLD, 1, true)
	var f: Node = game.fight
	var shown: Array = []
	if f.locked: shown.append(f.foe)
	if game.state.elapsed - f.hit_at < 4.0 and not f.last in shown: shown.append(f.last)
	for g: Variant in shown:
		if g == null or not is_instance_valid(g) or not g.up(): continue
		var at: Vector3 = g.eye() + Vector3(0, 0.42, 0)
		if view.is_position_behind(at): continue
		var q := view.unproject_position(at)
		draw_rect(Rect2(q.x - 42, q.y - 5, 84, 9), Color(INK, 0.85))
		draw_rect(Rect2(q.x - 40, q.y - 3, 80.0 * clampf(g.grit / g.full_grit(), 0.0, 1.0), 5), RED if g.staggered <= 0.0 else GOLD)
		if g.staggered > 0.0: txt(q - Vector2(0, 12), "STUNNED", 13, GOLD, BOLD, 1, true)
		if f.locked and g == f.foe:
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
	var far := "---" if hit.is_empty() else "%d m" % roundi(game.view.global_position.distance_to(hit.position))
	txt(mid + Vector2(0, r * 0.62), far, 25, GOLD, BOLD, 1, true)
	txt(mid + Vector2(0, r * 0.62 + 26), "%d x" % roundi(tan(deg_to_rad(32.0)) / tan(deg_to_rad(game.GLASS[game.glass_up - 1] * 0.5))), 14, PAPER, BOLD, 1, true)
	if game._marked_who:
		draw_arc(mid, 26, -PI * 0.5, -PI * 0.5 + TAU * game._marking / game.MARKING, 32, GOLD, 4.0, true)
		txt(mid + Vector2(0, -42), "Marking", 14, GOLD, BOLD, 1, true)
	_foes()
	_strip(mid, game.player)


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
	if p.scoped: out = [[["fire"], "Fire"], [["scope"], "Zoom"], [["run"], "Hold breath"], [["aim"], "Leave scope"]]
	elif p.armed: out = [[["aim"], "Aim"], [["scope"], "Scope"], [["fire"], "Fire"], [["reload"], "Reload"], [["draw"], "Put away"]]
	elif game.glass_up > 0: out = [[["glass"], "Closer, then put away"], [["forward", "left", "back", "right"], "Walk"]]
	elif p.wields == "crossbow": out = [[["aim"], "Aim"], [["fire"], "Shoot" if game.state.wound else "Load"], [["reload"], "Load"], [["wheel"], "Weapons"]]
	elif game.fight.on(): out = [[["fire"], {"knife": "Stab", "sword": "Slash", "spear": "Stab"}.get(p.wields, "Punch")], [["takedown"], "Kick, counter"], [["aim"], "Hold: lock on, block"], [["jump"], "Dodge"], [["wheel"], "Weapons"]]
	elif game.throwing.held: out = [[["fire"], "Hold to aim, let go to throw"], [["wheel"], "Weapons"]]
	elif p.holding: out = [[["takedown"], "Knock out"], [["kill"], "Kill"], [["jump"], "Let go"]]
	elif p.carrying: out = [[["forward", "left", "back", "right"], "Walk"], [["use"], "Put body down"]]
	elif p.doing == "ladder": out = [[["forward"], "Up"], [["back"], "Down"]]
	elif p.crouched: out = [[["crouch"], "Stand up"], [["whistle"], "Whistle"], [["throw"], "Throw"], [["map"], "Map"]]
	else:
		out = [[["forward", "left", "back", "right"], "Walk"], [["run"], "Run"], [["jump"], "Jump, climb"], [["crouch"], "Crouch"]]
		if game.state.know("has.rifle"): out.append([["wheel"], "Weapons"])
		out.append_array([[["bag"], "Inventory"], [["map"], "Map"]])
	out.append(all)
	return out.map(func(r: Array) -> Array: return [r[0].map(h), r[1]])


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
		txt(Vector2(mid.x, mid.y + r * 0.4), who.title.left(1).to_upper() + who.title.substr(1), 24, Color(PAPER, a), SERIF, 1, true)
		if who.is_in_group("figures") and who.row.has("office"): txt(Vector2(mid.x, mid.y + r * 0.4 + 25), who.row.office, 15, Color(GOLD, a), BOLD, 1, true)
