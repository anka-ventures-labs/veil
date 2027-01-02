extends Control
## Pen and paper for everything on the screen: gold and paper on ink, a serif
## for names and a plain face for the rest. Sizes are for a page 810 high and
## grow with the text size the player chose.

const SERIF := preload("res://fonts/NotoSerifDisplay-Regular.ttf")
const SANS := preload("res://fonts/NotoSans-Regular.ttf")
const BOLD := preload("res://fonts/NotoSans-Bold.ttf")
const Keys := preload("res://game/controls.gd")
const SEAL := preload("res://seal.svg")
## The name of the game, its o a rifle scope. Drawn by tools/title.py.
const NAME := preload("res://ui/ghost.svg")

const PAPER := Color("fff1d2")
const GOLD := Color("f4c676")
const JADE := Color("84dfbe")
const RED := Color("ff7861")
const INK := Color("0e161c")
const MUTE := Color("b4bfc0")
const RULE := Color("48504e")

var game: Node3D

static var _diam4 := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _diam5 := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _fade_pts := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _fade_cols := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
static var _hide_unit := PackedVector2Array()
static var _hide_lid := PackedVector2Array()
static var _house_bg := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _house_roof := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


func scale_text() -> float:
	return maxf(1.2, game.settings.of("text")) if Keys.touch else game.settings.of("text")


func pt(size_: float) -> int:
	# Headings are large enough already and have less room to grow.
	return maxi(25 if phone_hub() else 12, roundi(size_ * lerpf(scale_text(), 1.0, clampf((size_ - 24.0) / 16.0, 0.0, 1.0))))


func width(s: String, size_: float, font: Font = SANS) -> float:
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, pt(size_)).x


## `align` 0 left, 1 middle, 2 right.
func txt(at: Vector2, s: String, size_ := 16.0, c := PAPER, font: Font = SANS, align := 0, shade := false) -> void:
	var p := at - Vector2(width(s, size_, font) * align * 0.5, 0)
	if shade: draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, pt(size_), 5, Color(0.02, 0.03, 0.04, 0.6 * c.a))
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, pt(size_), c)


## The name of the game on the line at `at`, as `txt` would write it. `align` 0 left, 1 middle.
func logo(at: Vector2, size_: float, alpha := 1.0, align := 0) -> void:
	# tools/title.py, BOX: where the picture lies round the start of the line.
	var em := pt(size_) / 1000.0
	var box := Rect2(at + Vector2(40., -780.) * em, Vector2(2764., 890.) * em)
	if align == 1: box.position.x = at.x - box.size.x * .5
	draw_texture_rect(NAME, box, false, Color(1, 1, 1, alpha))


## Text that breaks into lines. Returns how high it came out.
func passage(at: Vector2, s: String, wide: float, size_ := 17.0, c := PAPER, font: Font = SANS) -> float:
	draw_multiline_string(font, at + Vector2(0, font.get_ascent(pt(size_))), s, HORIZONTAL_ALIGNMENT_LEFT, wide, pt(size_), -1, c)
	return passage_high(s, wide, size_, font)


func passage_high(s: String, wide: float, size_ := 17.0, font: Font = SANS) -> float:
	return font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, wide, pt(size_)).y


func diamond(at: Vector2, r: float, c: Color, fill := false) -> void:
	if fill:
		_diam4[0] = Vector2(at.x, at.y - r)
		_diam4[1] = Vector2(at.x + r, at.y)
		_diam4[2] = Vector2(at.x, at.y + r)
		_diam4[3] = Vector2(at.x - r, at.y)
		draw_colored_polygon(_diam4, c)
	else:
		_diam5[0] = Vector2(at.x, at.y - r)
		_diam5[1] = Vector2(at.x + r, at.y)
		_diam5[2] = Vector2(at.x, at.y + r)
		_diam5[3] = Vector2(at.x - r, at.y)
		_diam5[4] = _diam5[0]
		draw_polyline(_diam5, c, 1.6, true)


func rule(a: Vector2, b: Vector2, c := RULE) -> void:
	draw_line(a, b, c, 1.0)


## Ink that thins out from one side to the other.
func fade(area: Rect2, from: Color, to: Color, across := true) -> void:
	if area.size.x <= 0.0 or area.size.y <= 0.0: return
	var a := area.position
	var b := area.end
	_fade_pts[0] = a
	_fade_pts[1] = Vector2(b.x, a.y)
	_fade_pts[2] = b
	_fade_pts[3] = Vector2(a.x, b.y)
	if across:
		_fade_cols[0] = from; _fade_cols[1] = to; _fade_cols[2] = to; _fade_cols[3] = from
	else:
		_fade_cols[0] = from; _fade_cols[1] = from; _fade_cols[2] = to; _fade_cols[3] = to
	draw_polygon(_fade_pts, _fade_cols)


func _fill_rect(r: Rect2, c: Color) -> void:
	draw_rect(r, c)


## A key and what it does, one after another. Returns the width drawn.
func keycap(at: Vector2, key: String, label: String, alpha := 1.0) -> float:
	var w := maxf(26.0, width(key, 14, BOLD) + 14.0)
	var h := pt(14) + 12.0
	_fill_rect(Rect2(at, Vector2(w, h)), Color(GOLD, alpha))
	txt(at + Vector2(w * 0.5, h * 0.5 + pt(14) * 0.36), key, 14, Color(INK, alpha), BOLD, 1)
	txt(at + Vector2(w + 12, h * 0.5 + pt(16) * 0.36), label, 16, Color(PAPER, alpha), BOLD, 0, true)
	return w + 12 + width(label, 16, BOLD)


func keycap_wide(key: String, label: String) -> float:
	return maxf(26.0, width(key, 14, BOLD) + 14.0) + 12 + width(label, 16, BOLD)


## Some caps side by side, for one meaning. Returns the width drawn.
func caps(at: Vector2, keys: Array, size_ := 13.0, alpha := 1.0) -> float:
	var x := at.x
	var ps := float(pt(size_))
	var h := ps + 11.0
	var ty := at.y + ps * 0.86 + 5.0
	var col_bg := Color(GOLD, alpha)
	var col_fg := Color(INK, alpha)
	for k: String in keys:
		var w := maxf(h, width(k, size_, BOLD) + 12.0)
		_fill_rect(Rect2(x, at.y, w, h), col_bg)
		txt(Vector2(x + w * 0.5, ty), k, size_, col_fg, BOLD, 1)
		x += w + 3.0
	return x - at.x - 3.0


func caps_wide(keys: Array, size_ := 13.0) -> float:
	var h := float(pt(size_)) + 11.0
	var x := 0.0
	for k: String in keys: x += maxf(h, width(k, size_, BOLD) + 12.0) + 3.0
	return x - 3.0


## Words in which {action} is drawn as its key. Returns how high it came out.
func rich(at: Vector2, s: String, wide: float, size_ := 18.0, c := PAPER, ink := true, measure_line := false) -> float:
	s = Keys.instructions(s)
	var ps := float(pt(size_))
	var line := ps * 1.5
	var cap_size := size_ * 0.8
	var cap_ps := float(pt(cap_size))
	var cap_h := cap_ps + 11.0
	var cap_y_off := (line - cap_h) * 0.5
	var text_y_off := line * 0.5 + ps * 0.36
	var x := 0.0
	var y := 0.0
	var gap := width(" ", size_)
	for word: String in s.split(" ", false):
		var a := word.find("{")
		var b := word.find("}")
		var cap: bool = a == 0 and b > 0
		var key: String = Keys.hint(word.substr(1, b - 1)) if cap else ""
		var rest := word.substr(b + 1) if cap else word
		var cap_w := maxf(cap_h, width(key, cap_size, BOLD) + 12.0) if cap else 0.0
		var w := cap_w + (width(rest, size_) if rest else 0.0)
		if x > 0.0 and x + w > wide:
			x = 0.0
			y += line
		if ink:
			if cap:
				var cx := at.x + x
				var cy := at.y + y + cap_y_off
				_fill_rect(Rect2(cx, cy, cap_w, cap_h), Color(GOLD, c.a))
				txt(Vector2(cx + cap_w * 0.5, cy + cap_ps * 0.86 + 5.0), key, cap_size, Color(INK, c.a), BOLD, 1)
			if rest: txt(Vector2(at.x + x + (cap_w + 1.0 if cap else 0.0), at.y + y + text_y_off), rest, size_, c)
		x += w + gap
	return maxf(.0, x - gap) if measure_line else y + line


func rich_wide(s: String, size_ := 18.0) -> float:
	return rich(Vector2.ZERO, s, INF, size_, PAPER, false, true)


func rich_high(s: String, wide: float, size_ := 18.0) -> float:
	return rich(Vector2.ZERO, s, wide, size_, PAPER, false)


static func clock(hour: float) -> String:
	return "%02d:%02d" % [int(hour), int(fposmod(hour, 1.0) * 60.0)]


## A lid with a gap under it, and somebody in there: here he can hide.
func hideaway(at: Vector2, r: float) -> void:
	if _hide_unit.is_empty():
		_hide_unit.resize(13)
		_hide_lid.resize(13)
		for i in 13:
			_hide_unit[i] = Vector2(-1.0, -0.05).rotated(PI * i / 12.0)
	const c := Color("8fe0c2")
	draw_circle(at, r + 1.8, INK)
	for i in 13:
		_hide_lid[i] = at + _hide_unit[i] * r
	draw_colored_polygon(_hide_lid, c)
	draw_circle(Vector2(at.x, at.y + r * 0.48), r * 0.34, c)


## A small green house: a place of his own.
func house(at: Vector2, r: float) -> void:
	var r135 := r * 1.35
	var r12 := r * 1.2
	_house_bg[0] = Vector2(at.x - r135, at.y)
	_house_bg[1] = Vector2(at.x, at.y - r135)
	_house_bg[2] = Vector2(at.x + r135, at.y)
	_house_bg[3] = Vector2(at.x + r, at.y)
	_house_bg[4] = Vector2(at.x + r, at.y + r12)
	_house_bg[5] = Vector2(at.x - r, at.y + r12)
	_house_bg[6] = Vector2(at.x - r, at.y)
	draw_colored_polygon(_house_bg, INK)
	r *= 0.72
	r135 = r * 1.35
	_house_roof[0] = Vector2(at.x - r135, at.y)
	_house_roof[1] = Vector2(at.x, at.y - r135)
	_house_roof[2] = Vector2(at.x + r135, at.y)
	draw_colored_polygon(_house_roof, JADE)
	draw_rect(Rect2(at.x - r, at.y, r * 2.0, r * 1.2), JADE)


## A horseshoe: a stable, or a horse of his own.
func horseshoe(at: Vector2, r: float, c: Color) -> void:
	draw_circle(at, r + 4.0, Color(INK, 0.9))
	draw_arc(at, r * 0.78, PI * 0.5 + 0.62, PI * 2.5 - 0.62, 22, c, maxf(2.2, r * 0.42), true)
	for x: float in [-1.0, 1.0]: draw_line(at + Vector2(x * r * 0.46, r * 0.62), at + Vector2(x * r * 0.40, r * 0.98), c, maxf(2.0, r * 0.40), true)


# ----------------------------------------------------- old paper and red ink

const CINNABAR := Color("b22a1b")
## Characters as strokes on a field ten wide and ten high. The fonts here have
## none, and a cut seal should not depend on what the machine has installed.
const GLYPHS := {
	"印": [[4.4, 0.9, 1.3, 2.0, 1.3, 8.6, 4.5, 7.8], [1.3, 4.9, 4.3, 4.9], [5.8, 1.6, 8.8, 1.6, 8.8, 6.8, 7.3, 6.8], [5.8, 1.6, 5.8, 9.4]],
	"州": [[2.4, 1.0, 2.4, 7.6, 1.2, 9.2], [5.3, 1.0, 5.3, 9.0], [8.4, 1.0, 8.4, 9.3], [0.7, 3.6, 1.1, 5.4], [3.7, 3.4, 4.1, 5.2], [6.6, 3.4, 7.0, 5.2]],
	"司": [[1.0, 1.4, 9.0, 1.4, 9.0, 9.2, 7.2, 9.2], [1.4, 3.8, 6.8, 3.8], [1.8, 5.8, 6.4, 5.8, 6.4, 8.6, 1.8, 8.6, 1.8, 5.8]],
	"之": [[4.8, 0.8, 5.4, 2.2], [1.6, 3.4, 8.0, 3.4, 2.4, 8.0], [1.0, 7.2, 2.6, 8.4, 9.2, 9.0]],
	"天": [[2.0, 1.6, 8.0, 1.6], [1.0, 4.6, 9.0, 4.6], [5.0, 1.6, 5.0, 4.6, 1.2, 9.2], [5.0, 4.6, 8.8, 9.2]],
	"下": [[1.0, 1.6, 9.0, 1.6], [5.0, 1.6, 5.0, 9.4], [5.4, 4.2, 8.0, 5.8]],
	"軍": [[1.0, 2.6, 1.0, 1.0, 9.0, 1.0, 9.0, 2.6], [2.2, 2.6, 7.8, 2.6], [2.4, 4.0, 7.6, 4.0, 7.6, 6.6, 2.4, 6.6, 2.4, 4.0], [2.4, 5.3, 7.6, 5.3], [0.8, 8.0, 9.2, 8.0], [5.0, 1.8, 5.0, 9.7]],
	"行": [[3.6, 0.8, 1.0, 3.2], [3.9, 3.2, 1.0, 5.8], [2.6, 4.8, 2.6, 9.4], [5.2, 1.8, 9.0, 1.8], [4.6, 4.6, 9.4, 4.6], [7.4, 4.6, 7.4, 9.2, 6.0, 8.6]],
	"公": [[3.8, 1.0, 1.0, 4.6], [6.0, 1.0, 9.0, 4.4], [4.8, 4.6, 2.2, 8.6, 7.8, 8.2], [6.4, 6.4, 8.4, 9.2]],
	"文": [[4.8, 0.6, 5.4, 2.0], [1.0, 3.0, 9.0, 3.0], [7.0, 3.0, 5.4, 6.6, 1.0, 9.4], [3.0, 3.0, 4.8, 6.6, 9.0, 9.4]],
	"告": [[3.0, 0.8, 2.0, 3.0], [2.4, 2.4, 8.0, 2.4], [5.2, 0.6, 5.2, 4.6], [0.8, 4.6, 9.2, 4.6], [2.4, 6.2, 7.8, 6.2, 7.8, 9.4, 2.4, 9.4, 2.4, 6.2]],
	"示": [[2.4, 1.4, 7.6, 1.4], [0.9, 4.0, 9.1, 4.0], [5.0, 4.0, 5.0, 9.4, 3.8, 8.7], [3.0, 5.6, 1.2, 8.2], [7.0, 5.6, 8.9, 8.2]],
}
## What is cut into each seal, column by column from the right as it is read.
const SEALS := {"official": ["州司", "之印"], "palace": ["天下", "之印"], "army": ["軍印"], "guild": ["行印"], "personal": ["印"], "broken": ["州司", "之印"], "forged": ["州司", "之印"]}

static var _slant: FontVariation


## The plain face, leaning: what somebody thinks, or writes by hand.
static func slant() -> Font:
	if _slant == null:
		_slant = FontVariation.new()
		_slant.base_font = SANS
		_slant.variation_transform = Transform2D(Vector2(1.0, 0.18), Vector2(0.0, 1.0), Vector2.ZERO)
	return _slant


## Chance that is the same at every drawing: 0 to 1.
static func grain(n: int) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)


static func smooth(p: PackedVector2Array, parts := 8) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size() - 1:
		for k in parts: out.append(p[i].cubic_interpolate(p[i + 1], p[maxi(0, i - 1)], p[mini(p.size() - 1, i + 2)], float(k) / parts))
	out.append(p[-1])
	return out


## One stroke with round ends.
func stroke(p: PackedVector2Array, wide: float, c: Color) -> void:
	draw_polyline(p, c, wide, true)
	if wide > 2.5 and c.a > 0.95:
		draw_circle(p[0], wide * 0.5, c, true, -1.0, true)
		draw_circle(p[-1], wide * 0.5, c, true, -1.0, true)


func glyph(which: String, box: Rect2, wide: float, c: Color) -> void:
	for s: Array in GLYPHS[which]:
		var p := PackedVector2Array()
		for i in range(0, s.size(), 2): p.append(box.position + Vector2(s[i], s[i + 1]) * 0.1 * box.size)
		stroke(p, wide, c)


## A red seal pressed on `ground`. `r` is half of its height.
func stamp(at: Vector2, r: float, style := "official", ground := Color("f1e6c8"), tilt := -0.04) -> void:
	if style == "forged":
		# Pressed twice, and the hand slipped.
		_impression(at + Vector2(r * 0.13, r * 0.09), r, style, ground, tilt + 0.07, Color(CINNABAR, 0.30))
	_impression(at, r, style, ground, tilt, CINNABAR)


func _impression(at: Vector2, r: float, style: String, ground: Color, tilt: float, c: Color) -> void:
	var cut: Array = SEALS.get(style, SEALS.official)
	var many: int = cut[0].length()
	var half := Vector2(r * (float(cut.size()) / many if many > 1 else 0.72), r)
	draw_set_transform(at, tilt)
	var line := maxf(1.4, r * 0.085)
	if style == "personal":
		var oval := PackedVector2Array()
		for i in 37: oval.append(Vector2.from_angle(TAU * i / 36.0) * half)
		draw_colored_polygon(oval.slice(0, 36), Color(c, 0.08 * c.a))
		draw_polyline(oval, c, line, true)
		glyph("印", Rect2(-half * 0.56, half * 1.12), line, c)
	else:
		draw_rect(Rect2(-half, half * 2.0), Color(c, 0.07 * c.a))
		draw_rect(Rect2(-half, half * 2.0), c, false, line * (1.25 if style != "forged" else 0.8))
		if style == "palace": draw_rect(Rect2(-half * 1.13, half * 2.26), c, false, maxf(1.0, line * 0.45))
		var inside := Rect2(-half * 0.86, half * 1.72)
		var cell := Vector2(inside.size.x / cut.size(), inside.size.y / many)
		for x in cut.size():
			for y in many:
				var box := Rect2(inside.position + cell * Vector2(cut.size() - 1 - x, y), cell).grow(-r * 0.045)
				glyph(cut[x][y], box, line * 0.92, c)
	# Where the paste did not take.
	for i in 46:
		var p := Vector2(grain(i * 3 + 1) * 2.0 - 1.0, grain(i * 7 + 2) * 2.0 - 1.0) * half
		draw_circle(p, r * (0.012 + 0.024 * grain(i * 5 + 3)), Color(ground, 0.75))
	if style == "broken":
		# A corner of the block is gone.
		var a := Vector2(-half.x, half.y)
		var chip := PackedVector2Array([a + Vector2(-3, 3), a + Vector2(-3, -r * 0.62), a + Vector2(r * 0.12, -r * 0.50), a + Vector2(r * 0.20, -r * 0.30), a + Vector2(r * 0.44, -r * 0.22), a + Vector2(r * 0.60, 3)])
		draw_colored_polygon(chip, ground)
	elif style == "forged":
		# The last stroke of the copy is split, and the edge has cracked.
		var foot := Vector2(-half.x * 0.86, half.y * 0.86) + Vector2(half.x * 0.50, -r * 0.05)
		draw_line(foot + Vector2(-r * 0.12, -r * 0.20), foot + Vector2(r * 0.14, -r * 0.30), ground, line * 0.9)
		draw_line(Vector2(half.x * 0.30, -half.y * 1.06), Vector2(half.x * 0.42, -half.y * 0.72), ground, line * 0.8)
	draw_set_transform(Vector2.ZERO)


## The ball of a thumb in red paste: ridges round a core, worn through in places.
func thumb(at: Vector2, r: float, c := CINNABAR, seed_ := 1) -> void:
	draw_set_transform(at, 0.16)
	var pad := PackedVector2Array()
	for i in 32: pad.append(Vector2.from_angle(TAU * i / 32.0) * Vector2(r * 0.76, r * 1.02))
	draw_colored_polygon(pad, Color(c, 0.13))
	var line := maxf(1.2, r * 0.058)
	for ring in range(1, 11):
		var t := ring / 10.0
		var core := Vector2(r * 0.05 * (1.0 - t), -r * 0.16 * (1.0 - t))
		var part := PackedVector2Array()
		var n := 14 + ring * 4
		for i in n + 1:
			var a := TAU * i / n + 1.1
			var bump := 1.0 + 0.035 * sin(a * 3.0 + ring) + 0.02 * sin(a * 7.0 + seed_)
			# Below the core the ridges flatten out into arches.
			var p := core + Vector2(cos(a) * r * 0.74 * t, sin(a) * r * t) * bump
			if sin(a) > 0.0: p.y -= r * 0.10 * sin(a) * (1.0 - t)
			part.append(p)
			if grain(seed_ * 97 + ring * 41 + i) > 0.90 or i == n:
				if part.size() > 1: draw_polyline(part, Color(c, c.a * (0.62 + 0.36 * grain(ring * 13 + i))), line, true)
				part = PackedVector2Array()
	draw_set_transform(Vector2.ZERO)


## A sheet with its shadow, uneven edge, fibres and dirt. With `burnt` the lower
## right corner has been in the fire. Returns the outline.
func paper(box: Rect2, c: Color, seed_ := 1, rough := 1.2, burnt := false) -> PackedVector2Array:
	var p := PackedVector2Array()
	var corners := [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
	var bite := Vector2(minf(150.0, box.size.x * 0.27), minf(92.0, box.size.y * 0.28))
	var char_from := 0
	var char_to := 0
	for side in 4:
		var a: Vector2 = corners[side]
		var b: Vector2 = corners[(side + 1) % 4]
		if burnt and side == 1: b.y -= bite.y
		if burnt and side == 2:
			char_from = p.size()
			for i in 13:
				var t := i / 12.0
				var eaten := box.end - Vector2(bite.x * t, bite.y * (1.0 - t)) - Vector2(bite.x, bite.y) * 0.42 * sin(PI * t) * (0.8 + 0.2 * grain(i))
				p.append(eaten + Vector2(grain(i * 3 + 5) - 0.5, grain(i * 5 + 9) - 0.5) * 13.0 * sin(PI * t))
			char_to = p.size()
			a.x -= bite.x
		var n := maxi(4, int(a.distance_to(b) / 17.0))
		for i in range(1 if burnt and side == 2 else 0, n): p.append(a.lerp(b, float(i) / n) + Vector2(grain(seed_ + side * 101 + i) - 0.5, grain(seed_ * 3 + side * 57 + i) - 0.5) * 2.0 * rough)
	draw_set_transform(Vector2(5, 8))
	draw_colored_polygon(p, Color(0, 0, 0, 0.38))
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(p, c)
	var dirt := c.darkened(0.45)
	var hairs := PackedVector2Array()
	for i in int(box.get_area() / 3600.0):
		var at := box.position + Vector2(6, 6) + Vector2(grain(seed_ + i * 7), grain(seed_ + i * 11 + 3)) * (box.size - Vector2(24, 12))
		if burnt and at.x > box.end.x - bite.x * 1.5 and at.y > box.end.y - bite.y * 1.6: continue
		hairs.append(at)
		hairs.append(at + Vector2.from_angle((grain(i + seed_) - 0.5) * 2.2) * (4.0 + 11.0 * grain(i * 3)))
	if hairs.size() > 1: draw_multiline(hairs, Color(dirt, 0.13), 1.3)
	var d := 30.0
	var in_ := box.grow(-rough)
	fade(Rect2(in_.position, Vector2(in_.size.x, d)), Color(dirt, 0.18), Color(dirt, 0.0), false)
	fade(Rect2(in_.position, Vector2(d, in_.size.y)), Color(dirt, 0.18), Color(dirt, 0.0))
	# The very edge is a little darker, so that no light rim is left round it.
	var rim := p.slice(char_to) + p.slice(0, char_from) if burnt else p.duplicate()
	if not burnt: rim.append(p[0])
	draw_polyline(rim, c.darkened(0.26), 2.0, true)
	if burnt:
		var edge := p.slice(char_from, char_to)
		for w: Array in [[30.0, 0.10], [18.0, 0.22], [10.0, 0.45], [5.0, 0.95]]: draw_polyline(edge, Color(Color("1c0f08"), w[1]), w[0], true)
	else:
		fade(Rect2(in_.position.x, in_.end.y - d, in_.size.x, d), Color(dirt, 0.0), Color(dirt, 0.20), false)
		fade(Rect2(in_.end.x - d, in_.position.y, d, in_.size.y), Color(dirt, 0.0), Color(dirt, 0.18))
	return p


## Where a sheet has been folded: one side of the line takes the light.
func crease(a: Vector2, b: Vector2, c: Color) -> void:
	var off := Vector2(0, 1) if absf(a.y - b.y) < absf(a.x - b.x) else Vector2(1, 0)
	var dark := c.darkened(0.5)
	var d := 13.0
	if off.y > 0.0: fade(Rect2(a, Vector2(b.x - a.x, d)), Color(dark, 0.13), Color(dark, 0.0), false)
	else: fade(Rect2(a, Vector2(d, b.y - a.y)), Color(dark, 0.13), Color(dark, 0.0))
	draw_line(a, b, Color(dark, 0.24), 1.3)
	draw_line(a - off, b - off, Color(1, 1, 1, 0.30), 1.3)


# ---------------------------------------------------------- what Eli makes of it

## The words of Eli, apart from whatever he is reading. `thought_high` says how
## much room they need at a width.
func thought_high(words: String, wide: float, size_ := 18.0) -> float:
	return maxf(passage_high(words, wide - _thought_in(), size_, slant()), pt(14) + 12.0) + 26.0


func _thought_in() -> float:
	return width("Eli", 15, BOLD) + 22.0 + 22.0 + 18.0 + 24.0


func thought(box: Rect2, words: String, size_ := 18.0) -> void:
	draw_rect(box, Color(0.035, 0.062, 0.078, 0.95))
	draw_rect(box, Color(JADE, 0.20), false, 1.0)
	draw_rect(Rect2(box.position, Vector2(4, box.size.y)), JADE)
	var badge := Rect2(box.position + Vector2(22, 13), Vector2(width("Eli", 15, BOLD) + 22.0, pt(15) + 11.0))
	draw_rect(badge, JADE)
	txt(Vector2(badge.get_center().x, badge.position.y + badge.size.y * 0.5 + pt(15) * 0.36), "Eli", 15, INK, BOLD, 1)
	var x := box.position.x + _thought_in() - 24.0
	passage(Vector2(x, box.position.y + 13), words, box.end.x - 24.0 - x, size_, PAPER, slant())


## A single canvas in design points. The window's expand mode preserves
## the minimum width even on a phone. Touch has its own bottom rail.
func phone_hub() -> bool:
	return Keys.touch and game != null and game.ui != null and game.ui.tab >= 0 and self != game.ui.hud


func hub_frame() -> Rect2:
	if phone_hub() or game.ui.tab == 0: return Rect2(Vector2.ZERO, size)
	var wide := minf(1640., size.x - 88.)
	var high := minf(850., size.y - (112. if Keys.touch else 48.))
	return Rect2(Vector2(roundf((size.x - wide) * .5), 18. if Keys.touch else roundf((size.y - high) * .5)), Vector2(wide, high))


func hub_header(f: Rect2, backdrop := true) -> void:
	var nav: Control = game.ui
	if backdrop:
		draw_rect(Rect2(Vector2.ZERO, size), Color("070f16ce"))
		draw_rect(f, Color("101d23"))
	if nav.tab < 0:
		txt(f.position + Vector2(36, 52), "Combat practice", 28, GOLD, SERIF)
		return
	var h := 96. if phone_hub() else 80.
	fade(Rect2(f.position, Vector2(f.size.x, h)), Color("233334"), Color("101c24"))
	if not phone_hub() or f.size.x >= 1550.: draw_texture_rect(SEAL, Rect2(f.position + Vector2(22, h * .5 - 22), Vector2(44, 44)), false)
	nav.header_layout(f)
	for i in nav.TABS.size():
		var r: Rect2 = nav.tabs[i]
		var step := r.size.x
		var active: bool = nav.tab == i
		if active:
			draw_rect(r, Color("983929"))
			draw_rect(Rect2(r.position.x, r.end.y - 4, step, 4), GOLD)
		var label: String = nav.TABS[i]
		var sz := 27. if phone_hub() else 22.
		while sz > 12. and width(label, sz, SERIF) > step - 12.: sz -= 1.
		txt(r.get_center() + Vector2(0, pt(sz) * .34), label, sz, PAPER if active else Color("d6dcd6"), SERIF, 1)
	txt(nav.close_box.get_center() + Vector2(0, 6), "Back", 16, GOLD, BOLD, 1)
	rule(f.position + Vector2(0, h), Vector2(f.end.x, f.position.y + h))


func hub_foot(f: Rect2, help: String) -> void:
	if phone_hub(): return
	rule(Vector2(f.position.x + 30, f.end.y - 50), f.end - Vector2(30, 50))
	var device := "LB / RB   Tabs" if Keys.pad else "Q / E   Tabs"
	if Keys.touch and not Keys.pad: device = "Tap a tab"
	if game.ui.tab < 0: device = "Back" if Keys.touch else ("B   Back" if Keys.pad else "Escape   Back")
	txt(Vector2(f.position.x + 36, f.end.y - 19), device, 15, GOLD, BOLD)
	var info := "Day %d    %s" % [game.state.day, clock(game.state.hour)]
	txt(f.end - Vector2(36, 19), info, 15, GOLD, BOLD, 2)
	var sz := 15.
	while sz > 11. and width(help, sz, BOLD) > f.size.x - 390.: sz -= 1.
	txt(Vector2(f.get_center().x, f.end.y - 19), help, sz, MUTE, BOLD, 1)


func fit_label(label: String, wide: float, sz: float, face: Font = BOLD) -> String:
	if width(label, sz, face) <= wide: return label
	var n := label.length()
	while n > 0 and width(label.left(n) + "…", sz, face) > wide: n -= 1
	return label.left(n) + "…"
