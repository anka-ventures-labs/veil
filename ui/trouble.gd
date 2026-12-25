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


static func hue(hud: Control, how: int) -> Color:
	return [hud.JADE, Color("e9dfa6"), Color("f0a24a"), hud.RED][how]


static func star(hud: Control, mid: Vector2, r: float, c: Color, full := true) -> void:
	var pts := PackedVector2Array()
	for i in 10: pts.append(mid + Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * (r if i % 2 == 0 else r * 0.44))
	if full: hud.draw_colored_polygon(pts, c)
	else:
		pts.append(pts[0])
		hud.draw_polyline(pts, c, 1.4, true)


# ------------------------------------------------------------------- stars

## Draws them and returns how far down they reach, for what stands below.
static func stars(hud: Control, game: Node3D, at: Vector2, wide: float, time: float, fresh: float) -> float:
	var heat: Dictionary = game.watch.heat()
	if heat.level == 0: return 0.0
	var high := 74.0 + (14.0 if heat.left > 0.0 else 0.0)
	var c: Color = Color("f2c14e") if heat.level < 2 else (hud.GOLD if heat.level < 4 else Color("ff7a52"))
	hud.draw_rect(Rect2(at, Vector2(wide, high)), Color(hud.INK, 0.78))
	# Out of their sight the stars blink: now is the time to get away.
	var lit := 1.0 if heat.seen or heat.level == 1 else (1.0 if fmod(time, 0.8) < 0.45 else 0.25)
	for i in STARS:
		var mid := at + Vector2(wide - 28 - (STARS - 1 - i) * 36, 27)
		if i < heat.level: star(hud, mid, 15.0 * (1.0 + 0.3 * fresh), Color(c, lit))
		else: star(hud, mid, 14.0, Color(hud.PAPER, 0.28), false)
	hud.txt(at + Vector2(16, 33), "WANTED" if heat.level > 1 else "SUSPECTED", 17, c, hud.BOLD)
	hud.txt(at + Vector2(16, 60), heat.words, 15, hud.PAPER, hud.BOLD)
	if heat.left > 0.0:
		var bar := Rect2(at + Vector2(16, 72), Vector2(wide - 32, 5))
		hud.draw_rect(bar, Color(1, 1, 1, 0.14))
		bar.size.x *= clampf(heat.left / heat.most, 0.0, 1.0)
		hud.draw_rect(bar, c)
	return high + 10.0


# --------------------------------------------------------- if a guard sees him

static func panel(hud: Control, game: Node3D) -> void:
	var p: Node3D = game.player
	if p.gone or p.scoped: return
	var d: RefCounted = game.disguise
	var foot: float = hud.size.y - hud.CHART.position.y - (hud.CHART.size.y + 12 if hud._with_map() else 12.0)
	var how: int = d.verdict()
	var c := hue(hud, how)
	var title: String = WOULD[how]
	var why: Array = d.reasons.slice(0, 3)
	if p.hidden:
		title = "Hidden: nobody can see you"
		why = []
		c = hud.JADE
	elif d.blended and how < 3:
		title = "Blending in with the crowd"
		c = hud.JADE
	var lines := why.size()
	var high := 62.0 + lines * 24.0
	var at := Vector2(hud.CHART.position.x, foot - high)
	hud.draw_rect(Rect2(at, Vector2(WIDE, high)), Color(hud.INK, 0.74))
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
	# How far off he is seen, and how far his last step was heard.
	var light: float = game.light_on_player
	var now: int = Stealth.step(light)
	for i in 3:
		var mid := Vector2(at.x + 24 + i * 15, y + 8)
		if i <= now: hud.draw_circle(mid, 5.0, [hud.JADE, hud.GOLD, hud.PAPER][now])
		else: hud.draw_arc(mid, 4.5, 0, TAU, 18, Color(hud.MUTE, 0.6), 1.2, true)
	hud.txt(Vector2(at.x + 76, y + 13), "%s: seen from %d m" % [["Dark", "Half light", "In the light"][now], roundi(Stealth.seen_from(light, p.low(), p.speed()))], 14, hud.MUTE, hud.BOLD)
	var age: float = game.state.elapsed - game.watch.step_at
	var a := clampf(1.6 - age, 0.0, 1.0)
	if a > 0.0:
		var loud: float = game.watch.step_loud
		hud.txt(Vector2(at.x + WIDE - 12, y + 13), "heard %d m" % roundi(loud), 14, Color(hud.JADE if loud < 3.0 else (hud.GOLD if loud < 7.0 else hud.RED), a), hud.BOLD, 2)


## {action} becomes the name of its key.
static func keyed(text: String) -> String:
	for action: String in ["slot1", "crouch", "dress", "use"]: text = text.replace("{%s}" % action, Controls.hint(action))
	return text


# ------------------------------------------------------------- over their heads

## ? for one who wonders or looks for him, ! for one who is after him.
static func heads(hud: Control, game: Node3D) -> void:
	var view: Camera3D = game.view
	for g: Node3D in game.around(game.player.global_position, 45.0):
		if not g.is_in_group("watch") or not g.up() or not g.visible: continue
		var after: bool = g.mind == g.Mind.HUNT
		var looks: bool = g.mind in [g.Mind.CURIOUS, g.Mind.SEARCH, g.Mind.CHALLENGE]
		if not after and not looks or g.staggered > 0.0: continue
		# A blow is on its way: what to press, where the eyes are.
		if g.striking >= 0.0 and not g.ranged and g.away < 4.0:
			var by: Vector3 = g.eye() + Vector3(0, 0.55, 0)
			if view.is_position_behind(by): continue
			var on := view.unproject_position(by)
			var open: bool = g.striking <= g.PARRY
			var words: String = Controls.hint("jump")
			var w: float = hud.width(words, 18, hud.BOLD) + 26
			hud.draw_rect(Rect2(on - Vector2(w * 0.5, 17), Vector2(w, 32)), hud.GOLD if open else Color(hud.INK, 0.8))
			hud.txt(on + Vector2(0, 6), words, 18, hud.INK if open else hud.PAPER, hud.BOLD, 1)
			continue
		var at: Vector3 = g.eye() + Vector3(0, 0.62, 0)
		if view.is_position_behind(at) or not game.clear(view.global_position, at): continue
		var q := view.unproject_position(at)
		var s := clampf(30.0 - g.away * 0.35, 16.0, 28.0)
		hud.draw_circle(q, s * 0.62, Color(hud.INK, 0.72))
		hud.txt(q + Vector2(0, s * 0.36), "!" if after else "?", s, hud.RED if after else Color("f0a24a"), hud.BOLD, 1)
