extends RefCounted
## How well hidden the player is, as numbers for the panel in trouble.gd, and
## how long somebody whom he holds will stand it.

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
	if p.holding:
		var k: float = clampf(game.reach.grab.left / game.reach.grab.LONG, 0.0, 1.0)
		hud.draw_arc(hud.size * 0.5, 30, -PI * 0.5, -PI * 0.5 + TAU * k, 40, Color(hud.GOLD if k > 0.3 else hud.RED, 0.9), 3, true)
