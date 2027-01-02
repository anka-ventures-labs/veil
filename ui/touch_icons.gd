extends RefCounted
## What a touch button does, drawn with a few strokes like ui/icons.gd. `at` is
## the middle, `r` half the height.
const Icons := preload("res://ui/icons.gd")
## Things that have a picture already.
const SAME := {"kill": "knife", "draw": "pistol", "glass": "glass", "goggles": "goggles", "heal": "medkit",
	"slot1": "", "slot2": "knife", "slot3": "pistol", "slot4": "rifle", "slot5": "sword", "slot6": "crossbow", "slot7": "thunder", "slot8": "stone"}


static func draw(on: CanvasItem, id: String, at: Vector2, r: float, c: Color) -> void:
	if SAME.has(id):
		Icons.draw(on, SAME[id], at, r * (.62 if id in ["slot4", "draw", "slot3"] else .9), c)
		return
	var w := maxf(3., r * .17)
	var line := func(pts: Array) -> void: on.draw_polyline(PackedVector2Array(pts.map(func(v: Array) -> Vector2: return at + Vector2(v[0], v[1]) * r)), c, w, true)
	var fill := func(pts: Array) -> void: on.draw_colored_polygon(PackedVector2Array(pts.map(func(v: Array) -> Vector2: return at + Vector2(v[0], v[1]) * r)), c)
	match id:
		"strike":
			# A fist from the side, and the air it moves.
			fill.call([[-.28, -.52], [.52, -.52], [.78, -.24], [.78, .28], [.50, .54], [-.28, .54]])
			fill.call([[-.95, -.26], [-.36, -.34], [-.36, .36], [-.95, .30]])
			for i in 3: on.draw_line(at + Vector2(.18, -.24 + i * .26) * r, at + Vector2(.72, -.24 + i * .26) * r, Color(0, 0, 0, .55 * c.a), w * .55, true)
		"heavy":
			fill.call([[-.45, -.34], [.20, -.34], [.42, -.12], [.42, .30], [.18, .52], [-.45, .52]])
			for a: float in [-1.25, -.55, .15, .85]:
				var v := Vector2.from_angle(a)
				on.draw_line(at + (Vector2(.12, .05) + v * .62) * r, at + (Vector2(.12, .05) + v * 1.0) * r, c, w, true)
		"fire":
			# A round, its case and its nose.
			fill.call([[-.95, -.34], [.20, -.34], [.20, .34], [-.95, .34]])
			fill.call([[.30, -.34], [.66, -.24], [.98, 0.], [.66, .24], [.30, .34]])
		"throw":
			on.draw_circle(at + Vector2(.45, -.35) * r, .32 * r, c)
			line.call([[-.9, .65], [-.55, .12], [-.1, -.18]])
			line.call([[-.35, .75], [-.12, .35], [.22, .08]])
		"aim":
			on.draw_arc(at, .62 * r, 0., TAU, 40, c, w, true)
			for v: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: on.draw_line(at + v * .38 * r, at + v * r, c, w, true)
		"scope":
			on.draw_arc(at, .88 * r, 0., TAU, 44, c, w, true)
			line.call([[-.88, 0.], [.88, 0.]])
			line.call([[0., -.88], [0., .88]])
		"counter": fill.call([[0., -.95], [.74, -.66], [.70, .18], [.42, .64], [0., .95], [-.42, .64], [-.70, .18], [-.74, -.66]])
		"dodge":
			line.call([[-.15, -.62], [-.78, 0.], [-.15, .62]])
			line.call([[.68, -.62], [.05, 0.], [.68, .62]])
		"jump":
			line.call([[-.62, .05], [0., -.62], [.62, .05]])
			line.call([[-.62, .68], [0., .02], [.62, .68]])
		"takedown":
			# An open hand that closes.
			for i in 4: on.draw_line(at + Vector2(-.42 + i * .27, .1) * r, at + Vector2(-.50 + i * .32, -.72 + absf(i - 1.4) * .14) * r, c, w * 1.25, true)
			fill.call([[-.52, .0], [.50, .0], [.40, .62], [.14, .9], [-.24, .9], [-.46, .6]])
			on.draw_line(at + Vector2(.42, .48) * r, at + Vector2(.86, .02) * r, c, w * 1.25, true)
		"use":
			on.draw_line(at + Vector2(-.08, .25) * r, at + Vector2(-.08, -.80) * r, c, w * 1.5, true)
			fill.call([[-.20, -.06], [.50, .10], [.62, .30], [.50, .92], [-.22, .92], [-.66, .34], [-.50, .18], [-.20, .40]])
		"wheel":
			for i in 6: on.draw_arc(at, .68 * r, TAU * i / 6. + .12, TAU * (i + 1) / 6. - .12, 8, c, w * 2.1, true)
			on.draw_circle(at, .2 * r, c)
		"reload":
			on.draw_arc(at, .68 * r, -.9, 3.9, 32, c, w, true)
			fill.call([[.02, -.98], [.82, -.78], [.34, -.18]])
		"adjust":
			for i in 3:
				var y := -.6 + i * .6
				on.draw_line(at + Vector2(-.9, y) * r, at + Vector2(.9, y) * r, c, w, true)
				on.draw_circle(at + Vector2([.35, -.4, .1][i], y) * r, .24 * r, c)
		"swap":
			line.call([[-.8, -.32], [.72, -.32], [.38, -.68]])
			line.call([[.8, .32], [-.72, .32], [-.38, .68]])
		"run", "gallop":
			for q: float in [-.55, 0., .55]: line.call([[q - .30, -.55], [q + .18, 0.], [q - .30, .55]])
		"breath":
			for q: float in [-.45, 0., .45]: line.call([[-.8, q], [-.4, q - .18], [0., q], [.4, q + .18], [.8, q]])
		"crouch":
			line.call([[-.62, -.50], [0., .12], [.62, -.50]])
			line.call([[-.72, .62], [.72, .62]])
		"lean_left": line.call([[.55, .75], [.05, .1], [-.35, -.7], [-.75, -.25]]); line.call([[-.35, -.7], [.12, -.45]])
		"lean_right": line.call([[-.55, .75], [-.05, .1], [.35, -.7], [.75, -.25]]); line.call([[.35, -.7], [-.12, -.45]])
		"zoom_in", "zoom_out":
			on.draw_arc(at + Vector2(-.12, -.12) * r, .62 * r, 0., TAU, 40, c, w, true)
			line.call([[.36, .36], [.9, .9]])
			line.call([[-.42, -.12], [.18, -.12]])
			if id == "zoom_in": line.call([[-.12, -.42], [-.12, .18]])
		"zero_up": line.call([[-.5, -.2], [0., -.75], [.5, -.2]]); line.call([[0., -.7], [0., .75]])
		"zero_down": line.call([[-.5, .2], [0., .75], [.5, .2]]); line.call([[0., .7], [0., -.75]])
		"look":
			line.call([[-1., 0.], [-.5, -.48], [0., -.62], [.5, -.48], [1., 0.], [.5, .48], [0., .62], [-.5, .48], [-1., 0.]])
			on.draw_circle(at, .26 * r, c)


static func has(id: String) -> bool:
	return SAME.has(id) or id in ["strike", "heavy", "fire", "throw", "aim", "scope", "counter", "dodge", "jump", "takedown", "use", "wheel", "reload", "swap", "adjust",
		"run", "gallop", "breath", "crouch", "lean_left", "lean_right", "zoom_in", "zoom_out", "zero_up", "zero_down", "look"]
