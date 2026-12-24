extends RefCounted
## How well hidden the player is, in the corner under his state: three steps of
## light, from how far that is seen, and how far his last step was heard.

const Senses := preload("res://game/watch/senses.gd")
const STEPS := [[0.22, "Dark"], [0.5, "Dim"], [9.0, "Lit"]]


## 0 dark, 1 dim, 2 lit.
static func step(light: float) -> int:
	for i in 3:
		if light < STEPS[i][0]: return i
	return 2


## As far as a calm guard who looks straight at him makes him out.
static func seen_from(light: float, low: bool, speed: float) -> float:
	var reach := Senses.RANGE * lerpf(0.14, 1.0, clampf(light, 0.0, 1.0)) * (0.62 if low else 1.0)
	return reach * (0.8 if speed < 0.3 else (1.25 if speed > 4.0 else 1.0))


static func draw(hud: Control, game: Node3D) -> void:
	var p: Node3D = game.player
	if p.gone or p.scoped or p.hidden: return
	var light: float = game.light_on_player
	var now := step(light)
	var at := Vector2(hud.CHART.position.x, hud.size.y - hud.CHART.position.y - (hud.CHART.size.y + 16 if hud._with_map() else 14.0))
	# Three lamps, as many alight as there is light on him.
	for i in 3:
		var mid := at + Vector2(7 + i * 19, 0)
		hud.draw_circle(mid, 7.5, Color(hud.INK, 0.7))
		if i <= now: hud.draw_circle(mid, 5.5, [hud.JADE, hud.GOLD, hud.PAPER][now])
		else: hud.draw_arc(mid, 5.0, 0, TAU, 20, Color(hud.MUTE, 0.6), 1.2, true)
	var words := "%s: guards see you from %d m" % [["In the dark", "Half light", "In the light"][now], roundi(seen_from(light, p.low(), p.speed()))]
	hud.txt(at + Vector2(64, 5), words, 14, [hud.JADE, hud.GOLD, hud.PAPER][now], hud.BOLD, 0, true)
	# The last step, fading. A line as long as it carries, six metres to the notch.
	var age: float = game.state.elapsed - game.watch.step_at
	var a := clampf(1.6 - age, 0.0, 1.0)
	if a > 0.0:
		var loud: float = game.watch.step_loud
		var row := at + Vector2(356, 0)
		var c: Color = hud.JADE if loud < 3.0 else (hud.GOLD if loud < 7.0 else hud.RED)
		hud.draw_rect(Rect2(row, Vector2(120, 4)), Color(hud.INK, 0.7 * a))
		hud.draw_rect(Rect2(row, Vector2(minf(loud, 20.0) * 6.0, 4)), Color(c, a))
		for k in 3: hud.draw_rect(Rect2(row + Vector2(36 * (k + 1), 0), Vector2(1, 4)), Color(hud.INK, a))
		hud.txt(row + Vector2(130, 8), "noise: %d m" % roundi(loud), 13, Color(c, a), hud.BOLD, 0, true)
	if p.holding:
		var k: float = clampf(game.reach.grab.left / game.reach.grab.LONG, 0.0, 1.0)
		hud.draw_arc(hud.size * 0.5, 30, -PI * 0.5, -PI * 0.5 + TAU * k, 40, Color(hud.GOLD if k > 0.3 else hud.RED, 0.9), 3, true)
