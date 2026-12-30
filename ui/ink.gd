extends Control
## Pen and paper for everything on the screen: gold and paper on ink, a serif
## for names and a plain face for the rest. Sizes are for a page 810 high and
## grow with the text size the player chose.

const SERIF := preload("res://fonts/NotoSerifDisplay-Regular.ttf")
const SANS := preload("res://fonts/NotoSans-Regular.ttf")
const BOLD := preload("res://fonts/NotoSans-Bold.ttf")
const Keys := preload("res://game/controls.gd")
const SEAL := preload("res://seal.svg")

const PAPER := Color("fff1d2")
const GOLD := Color("f4c676")
const JADE := Color("84dfbe")
const RED := Color("ff7861")
const INK := Color("0e161c")
const MUTE := Color("b4bfc0")
const RULE := Color("48504e")

var game: Node3D


func scale_text() -> float:
	return game.settings.of("text")


func pt(size_: float) -> int:
	# Headings are large enough already and have less room to grow.
	return maxi(12, roundi(size_ * lerpf(scale_text(), 1.0, clampf((size_ - 24.0) / 16.0, 0.0, 1.0))))


func width(s: String, size_: float, font: Font = SANS) -> float:
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, pt(size_)).x


## `align` 0 left, 1 middle, 2 right.
func txt(at: Vector2, s: String, size_ := 16.0, c := PAPER, font: Font = SANS, align := 0, shade := false) -> void:
	var p := at - Vector2(width(s, size_, font) * align * 0.5, 0)
	if shade: draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, pt(size_), 5, Color(0.02, 0.03, 0.04, 0.6 * c.a))
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, pt(size_), c)


## Text that breaks into lines. Returns how high it came out.
func passage(at: Vector2, s: String, wide: float, size_ := 17.0, c := PAPER, font: Font = SANS) -> float:
	draw_multiline_string(font, at + Vector2(0, font.get_ascent(pt(size_))), s, HORIZONTAL_ALIGNMENT_LEFT, wide, pt(size_), -1, c)
	return passage_high(s, wide, size_, font)


func passage_high(s: String, wide: float, size_ := 17.0, font: Font = SANS) -> float:
	return font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, wide, pt(size_)).y


func diamond(at: Vector2, r: float, c: Color, fill := false) -> void:
	var p := PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)])
	if fill: draw_colored_polygon(p, c)
	else:
		p.append(p[0])
		draw_polyline(p, c, 1.6, true)


func rule(a: Vector2, b: Vector2, c := RULE) -> void:
	draw_line(a, b, c, 1.0)


## Ink that thins out from one side to the other.
func fade(area: Rect2, from: Color, to: Color, across := true) -> void:
	if area.size.x <= 0.0 or area.size.y <= 0.0: return
	var a := area.position
	var b := area.end
	var corners := PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
	draw_polygon(corners, PackedColorArray([from, to, to, from] if across else [from, from, to, to]))


## A key and what it does, one after another. Returns the width drawn.
func keycap(at: Vector2, key: String, label: String, alpha := 1.0) -> float:
	var w := maxf(26.0, width(key, 14, BOLD) + 14.0)
	var h := pt(14) + 12.0
	draw_rect(Rect2(at, Vector2(w, h)), Color(GOLD, alpha))
	txt(at + Vector2(w * 0.5, h * 0.5 + pt(14) * 0.36), key, 14, Color(INK, alpha), BOLD, 1)
	txt(at + Vector2(w + 12, h * 0.5 + pt(16) * 0.36), label, 16, Color(PAPER, alpha), BOLD, 0, true)
	return w + 12 + width(label, 16, BOLD)


func keycap_wide(key: String, label: String) -> float:
	return maxf(26.0, width(key, 14, BOLD) + 14.0) + 12 + width(label, 16, BOLD)


## Some caps side by side, for one meaning. Returns the width drawn.
func caps(at: Vector2, keys: Array, size_ := 13.0, alpha := 1.0) -> float:
	var x := at.x
	for k: String in keys:
		var w := maxf(pt(size_) + 11.0, width(k, size_, BOLD) + 12.0)
		draw_rect(Rect2(x, at.y, w, pt(size_) + 11.0), Color(GOLD, alpha))
		txt(Vector2(x + w * 0.5, at.y + pt(size_) * 0.86 + 5.0), k, size_, Color(INK, alpha), BOLD, 1)
		x += w + 3
	return x - at.x - 3


func caps_wide(keys: Array, size_ := 13.0) -> float:
	var x := 0.0
	for k: String in keys: x += maxf(pt(size_) + 11.0, width(k, size_, BOLD) + 12.0) + 3
	return x - 3


## Words in which {action} is drawn as its key. Returns how high it came out.
func rich(at: Vector2, s: String, wide: float, size_ := 18.0, c := PAPER, ink := true, measure_line := false) -> float:
	var line := pt(size_) * 1.5
	var x := 0.0
	var y := 0.0
	var gap := width(" ", size_)
	for word: String in s.split(" ", false):
		var a := word.find("{")
		var b := word.find("}")
		var cap: bool = a == 0 and b > 0
		var key: String = Keys.hint(word.substr(1, b - 1)) if cap else ""
		var rest := word.substr(b + 1) if cap else word
		var w := (caps_wide([key], size_ * 0.8) if cap else 0.0) + (width(rest, size_) if rest else 0.0)
		if x > 0.0 and x + w > wide:
			x = 0.0
			y += line
		if ink:
			if cap: caps(at + Vector2(x, y + (line - pt(size_ * 0.8) - 11.0) * 0.5), [key], size_ * 0.8, c.a)
			if rest: txt(at + Vector2(x + (caps_wide([key], size_ * 0.8) + 1.0 if cap else 0.0), y + line * 0.5 + pt(size_) * 0.36), rest, size_, c)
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
	var c := Color("8fe0c2")
	draw_circle(at, r + 1.8, INK)
	var lid := PackedVector2Array()
	for i in 13: lid.append(at + Vector2(-r, -r * 0.05).rotated(PI * i / 12.0))
	draw_colored_polygon(lid, c)
	draw_circle(at + Vector2(0, r * 0.48), r * 0.34, c)


## A small green house: a place of his own.
func house(at: Vector2, r: float) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(-r * 1.35, 0), at + Vector2(0, -r * 1.35), at + Vector2(r * 1.35, 0), at + Vector2(r, 0), at + Vector2(r, r * 1.2), at + Vector2(-r, r * 1.2), at + Vector2(-r, 0)]), INK)
	r *= 0.72
	draw_colored_polygon(PackedVector2Array([at + Vector2(-r * 1.35, 0), at + Vector2(0, -r * 1.35), at + Vector2(r * 1.35, 0)]), JADE)
	draw_rect(Rect2(at + Vector2(-r, 0), Vector2(r * 2, r * 1.2)), JADE)


## A horseshoe: a stable, or a horse of his own.
func horseshoe(at: Vector2, r: float, c: Color) -> void:
	draw_circle(at, r + 4.0, Color(INK, 0.9))
	draw_arc(at, r * 0.78, PI * 0.5 + 0.62, PI * 2.5 - 0.62, 22, c, maxf(2.2, r * 0.42), true)
	for x: float in [-1.0, 1.0]: draw_line(at + Vector2(x * r * 0.46, r * 0.62), at + Vector2(x * r * 0.40, r * 0.98), c, maxf(2.0, r * 0.40), true)
