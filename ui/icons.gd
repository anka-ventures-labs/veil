extends RefCounted
## Small pictures of what can be carried, drawn with a few strokes so that they
## stay sharp at any size. `at` is the middle, `r` half the height.

static func draw(on: CanvasItem, id: String, at: Vector2, r: float, c: Color) -> void:
	var p := func(x: float, y: float) -> Vector2: return at + Vector2(x, y) * r
	var fill := func(pts: Array, hue: Color) -> void: on.draw_colored_polygon(PackedVector2Array(pts.map(func(v: Array) -> Vector2: return p.call(v[0], v[1]))), hue)
	var line := func(pts: Array, wide: float) -> void: on.draw_polyline(PackedVector2Array(pts.map(func(v: Array) -> Vector2: return p.call(v[0], v[1]))), c, wide * r, true)
	var dark := Color(c.darkened(0.45), c.a)
	match id:
		"":
			for i in 4: fill.call([[-0.42 + i * 0.22, -0.72 + absf(i - 1.4) * 0.12], [-0.25 + i * 0.22, -0.72 + absf(i - 1.4) * 0.12], [-0.25 + i * 0.22, 0.1], [-0.42 + i * 0.22, 0.1]], c)
			fill.call([[-0.42, 0.0], [0.41, 0.0], [0.36, 0.7], [-0.30, 0.7]], c)
			fill.call([[0.36, 0.25], [0.68, -0.22], [0.82, -0.10], [0.40, 0.62]], c)
		"rifle":
			fill.call([[-1.5, 0.05], [-1.45, 0.42], [-0.85, 0.22], [-0.60, 0.20], [-0.60, -0.06]], c)
			fill.call([[-0.62, -0.08], [0.45, -0.08], [0.45, 0.12], [-0.62, 0.16]], c)
			fill.call([[0.40, -0.05], [1.55, -0.03], [1.55, 0.04], [0.40, 0.07]], c)
			fill.call([[-0.50, 0.14], [-0.32, 0.14], [-0.44, 0.52], [-0.62, 0.50]], c)
			fill.call([[-0.10, 0.12], [0.14, 0.12], [0.10, 0.40], [-0.10, 0.40]], dark)
			fill.call([[-0.45, -0.36], [0.42, -0.36], [0.50, -0.20], [-0.52, -0.20]], c)
			fill.call([[-0.25, -0.22], [-0.17, -0.22], [-0.17, -0.06], [-0.25, -0.06]], c)
			fill.call([[0.15, -0.22], [0.23, -0.22], [0.23, -0.06], [0.15, -0.06]], c)
		"pistol":
			fill.call([[-0.72, -0.42], [0.55, -0.42], [0.55, -0.10], [-0.72, -0.10]], c)
			fill.call([[0.55, -0.38], [1.25, -0.38], [1.25, -0.14], [0.55, -0.14]], dark)
			fill.call([[-0.68, -0.12], [-0.22, -0.12], [-0.38, 0.72], [-0.86, 0.66]], c)
			line.call([[-0.24, 0.0], [-0.20, 0.24], [0.08, 0.20], [0.10, -0.08]], 0.08)
		"stone": fill.call([[-0.7, 0.15], [-0.45, -0.42], [0.1, -0.55], [0.62, -0.25], [0.72, 0.25], [0.25, 0.55], [-0.4, 0.52]], c)
		"cracker":
			for i in 3: fill.call([[-0.55 + i * 0.4, -0.30 + i * 0.12], [-0.27 + i * 0.4, -0.30 + i * 0.12], [-0.27 + i * 0.4, 0.55 + i * 0.06], [-0.55 + i * 0.4, 0.55 + i * 0.06]], c)
			line.call([[-0.41, -0.3], [-0.2, -0.6], [0.2, -0.55], [0.6, -0.8]], 0.07)
		"thunder":
			on.draw_circle(p.call(-0.05, 0.18), 0.56 * r, c)
			fill.call([[-0.20, -0.55], [0.10, -0.55], [0.10, -0.30], [-0.20, -0.30]], dark)
			line.call([[-0.05, -0.55], [0.12, -0.80], [0.42, -0.72], [0.60, -0.92]], 0.07)
		"medicine":
			fill.call([[-0.62, -0.35], [0.62, -0.35], [0.62, 0.62], [-0.62, 0.62]], c)
			line.call([[-0.28, -0.35], [-0.28, -0.58], [0.28, -0.58], [0.28, -0.35]], 0.10)
			fill.call([[-0.10, -0.18], [0.10, -0.18], [0.10, 0.46], [-0.10, 0.46]], dark)
			fill.call([[-0.32, 0.04], [0.32, 0.04], [0.32, 0.24], [-0.32, 0.24]], dark)
		"coin":
			on.draw_circle(at, 0.62 * r, c)
			fill.call([[-0.18, -0.18], [0.18, -0.18], [0.18, 0.18], [-0.18, 0.18]], dark)
		"timber":
			for i in 3: fill.call([[-0.85, -0.42 + i * 0.32], [0.70, -0.62 + i * 0.32], [0.78, -0.40 + i * 0.32], [-0.78, -0.18 + i * 0.32]], c if i % 2 == 0 else dark)
		"salvage":
			on.draw_arc(p.call(-0.1, 0.05), 0.42 * r, 0, TAU, 24, c, 0.22 * r, true)
			for i in 6: on.draw_line(p.call(-0.1, 0.05) + Vector2.from_angle(i * TAU / 6) * 0.5 * r, p.call(-0.1, 0.05) + Vector2.from_angle(i * TAU / 6) * 0.72 * r, c, 0.2 * r, true)
		"hook":
			line.call([[-0.6, 0.7], [-0.2, 0.2], [-0.5, -0.1], [0.1, -0.2]], 0.10)
			line.call([[0.1, -0.2], [0.45, -0.45], [0.75, -0.2], [0.6, 0.1]], 0.12)
			line.call([[0.45, -0.45], [0.5, -0.8], [0.2, -0.85]], 0.12)
		"haws":
			line.call([[-0.55, 0.8], [0.5, -0.85]], 0.06)
			for i in 4: on.draw_circle(p.call(-0.28 + i * 0.24, 0.38 - i * 0.37), 0.21 * r, c)
		"strings":
			for i in 4: on.draw_arc(at, (0.25 + i * 0.13) * r, -2.6, 2.6, 28, c, 0.05 * r, true)
		"ribbon":
			fill.call([[0.0, 0.0], [-0.75, -0.42], [-0.70, 0.30]], c)
			fill.call([[0.0, 0.0], [0.75, -0.42], [0.70, 0.30]], c)
			line.call([[0.0, 0.0], [-0.25, 0.75]], 0.12)
			line.call([[0.0, 0.0], [0.25, 0.75]], 0.12)
		"heart":
			fill.call([[0.0, 0.72], [-0.72, 0.0], [-0.72, -0.32], [-0.52, -0.56], [-0.24, -0.56], [0.0, -0.30], [0.24, -0.56], [0.52, -0.56], [0.72, -0.32], [0.72, 0.0]], c)
		"bolt": fill.call([[0.12, -0.85], [-0.52, 0.12], [-0.06, 0.12], [-0.16, 0.85], [0.52, -0.18], [0.06, -0.18]], c)
		_:
			# Clothes: a coat, crossed at the breast.
			fill.call([[-0.30, -0.70], [0.30, -0.70], [0.95, -0.35], [0.80, 0.05], [0.50, -0.10], [0.56, 0.78], [-0.56, 0.78], [-0.50, -0.10], [-0.80, 0.05], [-0.95, -0.35]], c)
			on.draw_polyline(PackedVector2Array([p.call(-0.26, -0.70), p.call(0.14, 0.02), p.call(0.14, 0.78)]), dark, 0.09 * r, true)
			on.draw_line(p.call(0.26, -0.70), p.call(0.02, -0.20), dark, 0.09 * r, true)
			on.draw_line(p.call(-0.52, 0.12), p.call(0.52, 0.12), dark, 0.11 * r, true)


## Cartridges, for the two kinds of rounds.
static func rounds(on: CanvasItem, at: Vector2, r: float, c: Color, small: bool) -> void:
	for i in 3:
		var x := at.x + (i - 1) * 0.46 * r
		var top := at.y - (0.25 if small else 0.75) * r
		on.draw_rect(Rect2(x - 0.14 * r, top + 0.32 * r, 0.28 * r, at.y + 0.68 * r - top - 0.32 * r), c)
		on.draw_colored_polygon(PackedVector2Array([Vector2(x - 0.11 * r, top + 0.30 * r), Vector2(x, top - (0.0 if small else 0.12) * r), Vector2(x + 0.11 * r, top + 0.30 * r)]), c.darkened(0.4))
