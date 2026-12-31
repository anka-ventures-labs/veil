extends "res://ui/ink.gd"
## A thing that is read, as it is: the sheet, book or object by itself, drawn
## inside this control and scrolled when it is longer. What it is called, where
## it was found and what Eli makes of it are drawn round it by page.gd and
## book.gd, never on it.
##
## A row of papers.json may say (all optional but id, title and text):
##   kind        "notebook"  Eli's own waterproof field book
##               "edict"     official sheet, red frame ("official" is the same)
##               "ledger"    thread-bound account book
##               "contract"  hemp sheet, always with a line to sign on
##               "diagram"   a drawing or an object, words beside it ("map", "rubbing")
##               "letter"    folded rice paper ("note" is the same)
##   heading     words written large at the top of the sheet itself
##   text        ONLY what is written on the thing
##   about       where it was found and what it is: shown above it, off the sheet
##   eli         what Eli says or thinks of it: his own box below ("musing" is the same)
##   visual      a drawing on it, one of VISUALS; any kind may have one
##   labels      words in that drawing: crate_mark 3, dog_tag 3, brass_case 3, ridge_map 3
##   seal        "official", "palace", "army", "guild", "personal", "broken", "forged"
##   thumbprint  true: a red thumbprint beside the signature
##   sign        name on the line at the foot; "" leaves the line empty
##   columns     ["Ward", "Paid"]: heads of a table (ledger)
##   rows        [["South", "110"], {"cells": ["Old", "74"], "struck": true, "mark": true}]
##               struck: crossed out with a brush. mark: a red hook in the margin
##   stock       "red_silk": a strip of silk in place of paper
##   ribbon      true: tied with red thread
##   burnt       true: a corner has been in the fire
## A row without `kind` is dressed by GUESS below. A row without `eli` has the
## words after "What this proves:" or "Note (Eli):" taken for his, and one
## without `about` has a first line that ends in a colon taken for that.

const KINDS := ["notebook", "edict", "ledger", "contract", "diagram", "letter"]
const ALSO := {"official": "edict", "note": "letter", "map": "diagram", "rubbing": "diagram"}
## Each drawing, and how high it is for its width.
const VISUALS := {"crate_mark": 0.72, "ridge_map": 0.70, "brass_case": 0.52, "poster": 1.34, "mechanism": 0.66, "knot": 0.56, "seal_compare": 0.56,
	"dog_tag": 0.66, "knotted_cord": 0.34, "belt": 0.62, "tally_stick": 0.36, "stitches": 0.62, "duck": 0.56, "wall_sketch": 0.62}
## What the papers written before any of this look like.
const GUESS := {
	"field_note": {"kind": "notebook", "visual": "ridge_map"},
	"order_of_day": {"kind": "edict", "seal": "official"},
	"tax_roll": {"kind": "ledger", "seal": "official"},
	"second_ledger": {"kind": "ledger", "visual": "stitches"},
	"petition_form": {"kind": "edict", "seal": "official"},
	"debt_note": {"kind": "contract", "seal": "personal"},
	"debt_receipt": {"kind": "letter", "seal": "personal"},
	"road_pay": {"kind": "ledger", "seal": "personal"},
	"abbess_letter": {"kind": "letter"},
	"hospice_book": {"kind": "ledger"},
	"silver_receipt": {"kind": "letter", "seal": "personal"},
	"arrest_list": {"kind": "edict", "seal": "palace", "sign": ""},
	"salt_sample": {"kind": "letter"},
	"porter_tally": {"kind": "ledger"},
	"guild_rules": {"kind": "edict", "seal": "guild"},
	"jin_keys": {"kind": "ledger"},
	"seizure": {"kind": "edict", "seal": "guild"},
	"contract": {"kind": "contract", "thumbprint": true},
	"muster": {"kind": "ledger"},
	"pay_letter": {"kind": "letter", "seal": "army"},
	"captains_note": {"kind": "contract"},
	"drill_order": {"kind": "edict", "seal": "army"},
	"held_letters": {"kind": "letter", "ribbon": true},
	"pei_order": {"kind": "edict", "seal": "palace", "sign": ""},
	"ghost_poster": {"kind": "diagram", "visual": "poster", "seal": "army"},
	"wu_tally": {"kind": "diagram", "visual": "tally_stick"},
	"library_index": {"kind": "ledger"},
	"burnt_list": {"kind": "letter", "burnt": true},
	"ash_note": {"kind": "letter"},
	"arrest_order": {"kind": "edict", "seal": "palace", "sign": ""},
	"clan_letters": {"kind": "letter", "ribbon": true},
	"physician_note": {"kind": "letter"},
	"granary_count": {"kind": "ledger", "seal": "palace"},
	"zhao_poem": {"kind": "letter", "stock": "red_silk"},
	"levy_order": {"kind": "edict", "seal": "broken", "visual": "stitches"},
	"owens_tag": {"kind": "diagram", "visual": "dog_tag"},
	"steward_note": {"kind": "letter", "seal": "personal"},
	"brass_case": {"kind": "diagram", "visual": "brass_case"},
	"cao_letter": {"kind": "letter", "seal": "personal"},
	"guild_book": {"kind": "ledger", "seal": "guild"},
	"cao_ledger": {"kind": "ledger", "seal": "palace"},
	"team_list": {"kind": "notebook"},
	"ford_date": {"kind": "edict", "seal": "official"},
	"torn_webbing": {"kind": "diagram", "visual": "belt"},
	"seed_count": {"kind": "diagram", "visual": "knotted_cord"},
	"crossing_one": {"kind": "notebook"},
	"radio_log": {"kind": "notebook"},
	"lookout": {"kind": "notebook"},
	"watch_card": {"kind": "notebook", "visual": "wall_sketch"},
	"wolf_pass": {"kind": "letter", "stock": "red_silk", "thumbprint": true},
	"toll_list": {"kind": "ledger"},
	"wagon_names": {"kind": "ledger", "visual": "seal_compare"},
	"silver_slip": {"kind": "contract", "seal": "personal"},
	"freight_stub": {"kind": "letter", "seal": "personal"},
	"tea_bill": {"kind": "letter", "seal": "personal"},
	"shipping_slip": {"kind": "letter"},
	"lu_receipt": {"kind": "edict", "seal": "official"},
	"tea_slip": {"kind": "letter"},
	"letter_west": {"kind": "letter", "ribbon": true},
	"cart_seventeen": {"kind": "ledger", "visual": "duck"},
}
## Words in the title that say as much, for a paper nobody has dressed.
const SAID := [["eli", "notebook"], ["ledger", "ledger"], ["account", "ledger"], ["register", "ledger"], ["roll", "ledger"], ["tally", "ledger"], ["contract", "contract"], ["indenture", "contract"],
	["order", "edict"], ["notice", "edict"], ["edict", "edict"], ["warrant", "edict"], ["seizure", "edict"], ["poster", "diagram"], ["map", "diagram"], ["drawing", "diagram"], ["rubbing", "diagram"]]
## Paper, ink, the size of the words, the width it likes, how square it is at
## least, and the margins: left, top, right, bottom.
const LOOK := {
	"notebook": {"paper": Color("d3cfae"), "ink": Color("1d2a45"), "size": 17.0, "wide": 660.0, "least": 0.58, "pad": [80, 38, 40, 34]},
	"edict": {"paper": Color("f1e7cb"), "ink": Color("231813"), "size": 18.0, "wide": 720.0, "least": 0.56, "pad": [56, 48, 118, 44]},
	"ledger": {"paper": Color("e8dbb9"), "ink": Color("2a1f18"), "size": 17.0, "wide": 860.0, "least": 0.46, "pad": [84, 40, 44, 36]},
	"contract": {"paper": Color("d6c193"), "ink": Color("251a12"), "size": 18.0, "wide": 640.0, "least": 0.62, "pad": [58, 52, 58, 46]},
	"diagram": {"paper": Color("e3d6b4"), "ink": Color("2a211b"), "size": 17.0, "wide": 900.0, "least": 0.36, "pad": [40, 38, 44, 38]},
	"letter": {"paper": Color("eee0c1"), "ink": Color("33261d"), "size": 18.0, "wide": 640.0, "least": 0.60, "pad": [64, 50, 64, 44]},
}
const SILK := Color("8a2a21")
const SILK_INK := Color("f4e0b8")
const FOOT := 104.0
## Stands in a ledger cell where goods go from one place to another.
const ARROW := "→"

## How far down it has been read, in points, and how far there is to go.
var top := 0.0
var most := 0.0

var _v := {}
var _z := 1.0
var _card := Rect2()
## Where a drawing is put, and how large one hundredth of its width is.
var _o := Vector2.ZERO
var _u := 1.0


func _init() -> void:
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE


## A row of papers.json with everything filled in and the voices taken apart.
static func view(doc: Dictionary) -> Dictionary:
	var by: Dictionary = {} if doc.has("kind") else GUESS.get(doc.get("id", ""), {})
	var of := func(what: String, none: Variant) -> Variant: return doc.get(what, by.get(what, none))
	var kind: String = of.call("kind", "")
	if kind == "":
		var name_: String = str(doc.get("title", "")).to_lower()
		for s: Array in SAID:
			if name_.contains(s[0]):
				kind = s[1]
				break
	kind = ALSO.get(kind, kind)
	if not kind in KINDS: kind = "letter"
	var text: String = doc.get("text", "")
	var eli: String = doc.get("eli", doc.get("musing", ""))
	if not (doc.has("eli") or doc.has("musing")):
		for mark: String in ["What this proves:", "Note (Eli):"]:
			var i := text.find(mark)
			if i < 0: continue
			eli = (text.substr(i + mark.length()).strip_edges() + "\n" + eli).strip_edges()
			text = text.left(i).strip_edges()
	var about: String = doc.get("about", "")
	if not doc.has("about"):
		var i := text.find(":\n\n")
		if i > 0 and not text.left(i).contains("\n"):
			about = text.left(i) + "."
			text = text.substr(i + 3).strip_edges()
	var seal: Variant = of.call("seal", "")
	if seal is bool: seal = "official" if seal else ""
	if seal != "" and not SEALS.has(seal): seal = "official"
	var visual: String = of.call("visual", "")
	return {"id": doc.get("id", ""), "kind": kind, "title": doc.get("title", ""), "heading": doc.get("heading", ""), "text": text, "about": about, "eli": eli,
		"visual": visual if VISUALS.has(visual) else "", "labels": doc.get("labels", []), "seal": seal, "thumbprint": bool(of.call("thumbprint", false)),
		"sign": of.call("sign", null), "columns": doc.get("columns", []), "rows": doc.get("rows", []),
		"stock": of.call("stock", ""), "ribbon": bool(of.call("ribbon", false)), "burnt": bool(of.call("burnt", false))}


## Puts `v`, from view(), into `area`: as large as it likes to be, then wider,
## then smaller, and past that it scrolls. `from` is the largest size of words.
func show_in(v: Dictionary, area: Rect2, from := 1.2) -> void:
	if v.id != _v.get("id", ""): top = 0.0
	_v = v
	position = area.position.round()
	size = area.size.round()
	var room := size - Vector2(40, 30)
	var look: Dictionary = LOOK[v.kind]
	var wide := 0.0
	var high := 0.0
	for step: Array in [[1.10, 1.0], [1.14, 0.92], [1.2, 0.84], [1.3, 0.78], [1.36, 0.71]]:
		_z = maxf(from * step[1], 0.82)
		wide = minf(minf(look.wide * step[0], room.x), 1060.0)
		high = _high(wide)
		if high <= room.y: break
	high = maxf(high, minf(room.y, wide * look.least))
	most = maxf(0.0, high - room.y)
	top = clampf(top, 0.0, most)
	_card = Rect2(((size.x - wide) * 0.5 - 2.0), 11.0 + maxf(0.0, (room.y - high) * 0.5), wide, high)
	_card.position = _card.position.round()
	show()
	queue_redraw()


## Down with 1, up with -1. False if there is nothing more that way.
func scroll(way: int) -> bool:
	var next := clampf(top + way * 70.0, 0.0, most)
	if is_equal_approx(next, top): return false
	top = next
	queue_redraw()
	return true


func _draw() -> void:
	if _v.is_empty(): return
	var box := Rect2(_card.position - Vector2(0, top), _card.size)
	_sheet(box)
	var look: Dictionary = LOOK[_v.kind]
	var pad: Array = look.pad
	_flow(box.position + Vector2(pad[0], pad[1]), box.size.x - pad[0] - pad[2], true)
	if _footed(): _foot(Rect2(box.position.x + pad[0], box.end.y - pad[3] - FOOT + 14.0, box.size.x - pad[0] - pad[2], FOOT - 14.0))
	if _v.ribbon: _ribbon(box)
	if most <= 0.0: return
	# More of it above or below.
	var dark := Color(0.02, 0.035, 0.05, 0.92)
	var from := maxf(0.0, box.position.x - 8.0)
	var wide := minf(size.x, box.end.x + 12.0) - from
	if top > 1.0: fade(Rect2(from, 0, wide, 34), dark, Color(dark, 0.0), false)
	if top < most - 1.0: fade(Rect2(from, size.y - 46, wide, 46), Color(dark, 0.0), dark, false)
	var x := minf(size.x - 6.0, box.end.x + 16.0)
	var part := size.y * size.y / (size.y + most)
	draw_rect(Rect2(x, 0, 3, size.y), Color(1, 1, 1, 0.10))
	draw_rect(Rect2(x, (size.y - part) * top / most, 3, part), GOLD)


func _high(wide: float) -> float:
	var pad: Array = LOOK[_v.kind].pad
	return pad[1] + _flow(Vector2.ZERO, wide - pad[0] - pad[2], false) + (FOOT if _footed() else 0.0) + (56.0 if _v.burnt else 0.0) + pad[3]


func _footed() -> bool:
	if _v.visual == "poster": return _v.thumbprint or _v.sign != null
	return _v.seal != "" or _v.thumbprint or _v.sign != null or _v.kind == "contract"


func _ground() -> Color:
	return SILK if _v.stock == "red_silk" else LOOK[_v.kind].paper


func _dark() -> Color:
	return SILK_INK if _v.stock == "red_silk" else LOOK[_v.kind].ink


func _face() -> Font:
	return slant() if _v.kind == "notebook" else SANS


# ----------------------------------------------------------------- the sheet

func _sheet(box: Rect2) -> void:
	var c := _ground()
	var seed_: int = absi(hash(_v.id)) % 997
	var red := Color(CINNABAR, 0.85)
	match _v.kind:
		"notebook":
			# A cover of olive cloth, and rounded pages on a wire.
			draw_rect(Rect2(box.position + Vector2(5, 8), box.size), Color(0, 0, 0, 0.38))
			draw_rect(box, Color("454c2f"))
			draw_rect(box, Color("2c3120"), false, 2.0)
			var leaf := Rect2(box.position + Vector2(16, 7), box.size - Vector2(25, 15))
			draw_rect(Rect2(leaf.position + Vector2(3, 4), leaf.size), Color("a9a688"))
			paper(leaf, c, seed_, 0.0)
			var line := SANS.get_height(pt(LOOK.notebook.size * _z))
			var y := box.position.y + LOOK.notebook.pad[1] + _heading_high(box.size.x - 120.0) + SANS.get_ascent(pt(LOOK.notebook.size * _z)) + 4.0
			while y - line > leaf.position.y + 14.0: y -= line
			var across := PackedVector2Array()
			while y < leaf.end.y - 10.0:
				across.append_array([Vector2(leaf.position.x + 40, y), Vector2(leaf.end.x - 8, y)])
				y += line
			var x := leaf.position.x + 54.0 + line
			while x < leaf.end.x - 8.0:
				across.append_array([Vector2(x, leaf.position.y + 10), Vector2(x, leaf.end.y - 10)])
				x += line
			draw_multiline(across, Color("5c7a5a", 0.24), 1.3)
			draw_line(Vector2(leaf.position.x + 52, leaf.position.y + 6), Vector2(leaf.position.x + 52, leaf.end.y - 6), Color("a4503f", 0.45), 1.2)
			y = leaf.position.y + 20.0
			while y < leaf.end.y - 12.0:
				draw_circle(Vector2(leaf.position.x + 19, y), 4.2, Color("23271a"), true, -1.0, true)
				draw_arc(Vector2(leaf.position.x + 5, y - 1), 14.0, PI * 1.02, TAU + 0.12, 14, Color("30332e"), 3.6, true)
				draw_arc(Vector2(leaf.position.x + 5, y - 2), 14.0, PI * 1.05, TAU, 14, Color("a7aca4"), 1.3, true)
				y += 25.0
			# A corner that has been turned down, and a wet ring.
			var e := leaf.end
			draw_colored_polygon(PackedVector2Array([e + Vector2(1, -30), e + Vector2(1, 1), e + Vector2(-30, 1)]), Color("454c2f"))
			draw_colored_polygon(PackedVector2Array([e + Vector2(0, -30), e + Vector2(-30, 0), e + Vector2(-26, -26)]), c.darkened(0.16))
			draw_arc(Vector2(leaf.end.x - 96, leaf.end.y - 62), 44, 0.5, 4.4, 40, Color("7d6f45", 0.16), 4.0, true)
		"edict":
			paper(box, c, seed_, 0.8)
			var frame := box.grow(-16)
			draw_rect(frame, red, false, 3.0)
			draw_rect(frame.grow(-6), red, false, 1.3)
			# The band down the right side, where such a sheet begins.
			var x := frame.end.x - 6.0 - 62.0
			draw_line(Vector2(x, frame.position.y + 6), Vector2(x, frame.end.y - 6), red, 1.3)
			draw_rect(Rect2(x, frame.position.y + 6, 62, frame.size.y - 12), Color(CINNABAR, 0.05))
			var m := x + 31.0
			var y := frame.position.y + 14.0
			draw_colored_polygon(PackedVector2Array([Vector2(m - 24, y), Vector2(m + 24, y), Vector2(m + 24, y + 26), Vector2(m, y + 10), Vector2(m - 24, y + 26)]), Color("2a1a14"))
			glyph("公", Rect2(m - 19, y + 42, 38, 38), 3.6, Color("231813"))
			glyph("文", Rect2(m - 19, y + 92, 38, 38), 3.6, Color("231813"))
			var end := frame.end.y - 14.0
			draw_colored_polygon(PackedVector2Array([Vector2(m - 24, end), Vector2(m + 24, end), Vector2(m + 24, end - 26), Vector2(m, end - 10), Vector2(m - 24, end - 26)]), Color("2a1a14"))
		"ledger":
			# Leaves under it, and thread through the back.
			draw_rect(Rect2(box.position + Vector2(5, 8), box.size + Vector2(4, 3)), Color(0, 0, 0, 0.38))
			for i in [2, 1]: draw_rect(Rect2(box.position + Vector2(i * 2.5, i * 2.5), box.size), c.darkened(0.12 + 0.10 * i))
			paper(box, c, seed_, 0.0)
			draw_rect(Rect2(box.position, Vector2(44, box.size.y)), Color("2f3f49"))
			fade(Rect2(box.position.x + 44, box.position.y, 26, box.size.y), Color(0, 0, 0, 0.26), Color(0, 0, 0, 0.0))
			var thread := Color("e9dfc4")
			var x := box.position.x + 27.0
			draw_line(Vector2(x, box.position.y + 4), Vector2(x, box.end.y - 4), thread, 2.0, true)
			for i in 6:
				var y := lerpf(box.position.y + 24, box.end.y - 24, i / 5.0)
				draw_line(Vector2(box.position.x, y), Vector2(x, y), thread, 2.0, true)
				draw_circle(Vector2(x, y), 3.0, Color("141c21"), true, -1.0, true)
			var frame := Rect2(box.position + Vector2(62, 18), box.size - Vector2(80, 36))
			draw_rect(frame, Color(CINNABAR, 0.70), false, 2.0)
		"contract":
			paper(box, c, seed_, 3.2)
			crease(Vector2(box.position.x + 3, box.position.y + box.size.y * 0.5), Vector2(box.end.x - 3, box.position.y + box.size.y * 0.5), c)
			var frame := box.grow(-22)
			var ink := Color(_dark(), 0.72)
			draw_rect(frame, ink, false, 2.2)
			draw_rect(frame.grow(-5), Color(ink, 0.45), false, 1.3)
			for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var at := frame.position + frame.size * k
				var in_ := Vector2(1 - 2 * k.x, 1 - 2 * k.y)
				draw_polyline(PackedVector2Array([at + in_ * Vector2(5, 20), at + in_ * Vector2(14, 20), at + in_ * Vector2(14, 14), at + in_ * Vector2(20, 14), at + in_ * Vector2(20, 5)]), ink, 1.4)
		"diagram":
			paper(box, c, seed_, 1.4)
			draw_rect(box.grow(-14), Color(_dark(), 0.30), false, 1.3)
		"letter":
			paper(box, c, seed_, 1.8, _v.burnt)
			var folds := [0.333, 0.667] if box.size.y > 330.0 else [0.5]
			for f: float in folds: crease(box.position + Vector2(3, box.size.y * f), box.position + Vector2(box.size.x - 3, box.size.y * f), c)
			crease(box.position + Vector2(box.size.x * 0.5, 3), box.position + Vector2(box.size.x * 0.5, box.size.y - 3), c)
			if _v.stock == "red_silk":
				var gold := Color("dba957", 0.55)
				for y: float in [16.0, 20.0, box.size.y - 20.0, box.size.y - 16.0]: draw_line(box.position + Vector2(8, y), box.position + Vector2(box.size.x - 8, y), gold, 1.3)
				var weave := PackedVector2Array()
				for i in int(box.size.y / 5.0): weave.append_array([box.position + Vector2(2, i * 5.0 + 3), box.position + Vector2(box.size.x - 2, i * 5.0 + 3)])
				draw_multiline(weave, Color(1, 0.75, 0.6, 0.05), 1.0)
			else:
				var a := box.position + Vector2(64, 32)
				draw_line(a, a + Vector2(52, 0), Color(CINNABAR, 0.75), 2.0)
				draw_line(a + Vector2(58, 0), a + Vector2(66, 0), Color(CINNABAR, 0.75), 2.0)


## Red thread round the left side, with its knot.
func _ribbon(box: Rect2) -> void:
	var c := Color("a3271c")
	var x := box.position.x + 25.0
	for i in 2: draw_polyline(smooth(PackedVector2Array([Vector2(x + i * 4, box.position.y - 1), Vector2(x + i * 4 + 2, box.position.y + box.size.y * 0.4), Vector2(x + i * 4 - 1, box.end.y + 1)])), c.lightened(0.12 * i), 2.2, true)
	var k := Vector2(x + 2, box.position.y + minf(130.0, box.size.y * 0.42))
	for way: float in [-1.0, 1.0]:
		draw_polyline(smooth(PackedVector2Array([k, k + Vector2(way * 15, -13), k + Vector2(way * 23, 0), k + Vector2(way * 12, 6), k])), c, 2.4, true)
		draw_polyline(smooth(PackedVector2Array([k, k + Vector2(way * 6, 16), k + Vector2(way * 9, 40)])), c, 2.2, true)
	draw_circle(k, 5.0, c.darkened(0.15), true, -1.0, true)


## The line to sign on, a thumb, and the seal at the end of it.
func _foot(box: Rect2) -> void:
	var x := box.end.x
	if _v.burnt: x -= 120.0
	var r := 41.0
	if _v.seal != "" and _v.visual != "poster":
		var half := r * (1.0 if SEALS[_v.seal].size() > 1 else 0.72)
		stamp(Vector2(x - half - 4, box.get_center().y), r, _v.seal, _ground())
		x -= half * 2.0 + 30.0
	if _v.thumbprint:
		var c := Color("241310") if _v.stock == "red_silk" else CINNABAR
		thumb(Vector2(x - 34, box.get_center().y - 2), 40.0, c, absi(hash(_v.id)) % 89)
		x -= 88.0
	if _v.sign == null and _v.kind != "contract": return
	var y := box.end.y - 16.0
	# As long as the name on it, up to the thumb or the seal; a name that is
	# longer still is written smaller.
	var most := x - 10.0
	var hand := 19.0 * _z
	while _v.sign and hand > 12.0 and box.position.x + width(str(_v.sign), hand, slant()) + 24.0 > most: hand -= 0.5
	var end := minf(most, box.position.x + maxf(300.0, width(str(_v.sign), hand, slant()) + 32.0 if _v.sign else 0.0))
	draw_line(Vector2(box.position.x, y), Vector2(end, y), Color(_dark(), 0.75), 1.4)
	if _v.sign: txt(Vector2(box.position.x + 8, y - 8), str(_v.sign), hand, _dark(), slant())
	else:
		var a := Vector2(box.position.x + 4, y - 7)
		for d: float in [-1.0, 1.0]: draw_line(a + Vector2(0, -5 * d), a + Vector2(9, 5 * d), Color(_dark(), 0.6), 1.3, true)


# ------------------------------------------------------------ what is on it

func _heading_high(wide: float) -> float:
	return passage_high(_v.heading, wide, 25 * _z, SERIF) + 16.0 if _v.heading else 0.0


## Everything between the margins, top to bottom. Without `on` it is only
## measured. Returns how high it came out.
func _flow(at: Vector2, wide: float, on: bool) -> float:
	var y := 0.0
	if _v.heading:
		y = _heading_high(wide)
		if on:
			passage(at, _v.heading, wide, 25 * _z, _dark(), SERIF)
			draw_line(at + Vector2(0, y - 10), at + Vector2(wide, y - 10), Color(CINNABAR, 0.7), 1.2)
	if _v.visual == "": return y + _body(at + Vector2(0, y), wide, on)
	var ratio: float = VISUALS[_v.visual]
	var shown: bool = _v.kind == "diagram"
	var gap := 34.0
	# A map with names on it has to be large enough to read them.
	var share := (0.40 if ratio > 1.0 else 0.50) if shown else (0.42 if _v.visual == "ridge_map" else 0.32)
	if wide >= (560.0 if shown else (470.0 if _v.rows.is_empty() else 720.0)):
		# A tall drawing is seen whole.
		var fig := minf(wide * share, maxf(260.0, size.y - 120.0 - y) / ratio)
		var words := wide - fig - gap
		var left := at + Vector2(0, y) if shown else at + Vector2(words + gap, y)
		var beside := _body(at + Vector2(fig + gap if shown else 0.0, y + (8.0 if shown else 0.0)), words, on) + (8.0 if shown else 0.0)
		if on: _figure(Rect2(left, Vector2(fig, fig * ratio)), shown)
		return y + maxf(beside, fig * ratio + 4.0)
	var fig := minf(wide * (1.0 if shown else 0.42), 300.0 / maxf(ratio, 0.75))
	var box := Rect2(at + Vector2((wide - fig) * 0.5, y), Vector2(fig, fig * ratio))
	if shown:
		if on: _figure(box, true)
		return y + box.size.y + 22.0 + _body(at + Vector2(0, y + box.size.y + 22.0), wide, on)
	var body := _body(at + Vector2(0, y), wide, on)
	box.position.y += body + 18.0
	if on: _figure(box, false)
	return y + body + 18.0 + box.size.y


func _body(at: Vector2, wide: float, on: bool) -> float:
	var s: float = LOOK[_v.kind].size * _z
	var y := 0.0
	if not _v.rows.is_empty() or not _v.columns.is_empty(): y = _table(at, wide, s, on)
	elif _v.kind == "ledger": return _entries(at, wide, s, on)
	if _v.text == "": return y
	if y > 0.0: y += 18.0
	if on: passage(at + Vector2(0, y), _v.text, wide, s, _dark(), _face())
	return y + passage_high(_v.text, wide, s, _face())


## Words in an account book that nobody has put into columns: a line across
## for each paragraph, and the narrow columns left and right.
func _entries(at: Vector2, wide: float, s: float, on: bool) -> float:
	var y := 0.0
	var red := Color(CINNABAR, 0.45)
	var words := wide - 34.0 - 24.0
	var n := 0
	var far := wide + (24.0 if _v.visual == "" else 0.0)
	for part: String in str(_v.text).split("\n", false):
		var h := passage_high(part, words, s) + 18.0
		if on:
			var ink := _dark()
			passage(at + Vector2(34, y + 8), part, words, s, ink)
			var m := at + Vector2(10, y + 8 + pt(s) * 0.72)
			stroke(PackedVector2Array([m + Vector2(-4, 2), m + Vector2(5, -2 + 2 * grain(n))]), 2.6, Color(ink, 0.8))
			draw_line(at + Vector2(-20, y + h), at + Vector2(far, y + h), Color(CINNABAR, 0.32), 1.3)
		y += h
		n += 1
	if on:
		var end := _empty_rows(at.y + y, at.x - 20, at.x + far, s)
		for x: float in [24.0, wide - 8.0]: draw_line(at + Vector2(x, -20), Vector2(at.x + x, end), red, 1.3)
	return y


func _table(at: Vector2, wide: float, s: float, on: bool) -> float:
	var rows: Array = _v.rows.map(func(r: Variant) -> Dictionary: return r if r is Dictionary else {"cells": r if r is Array else [r]})
	var many: int = _v.columns.size()
	for r: Dictionary in rows: many = maxi(many, r.get("cells", []).size())
	if many == 0: return 0.0
	# A row that somebody ticked is ticked in a margin of its own.
	var full := wide
	if rows.any(func(r: Dictionary) -> bool: return r.get("mark", false)): wide -= 30.0
	# Sums stand at the right of their column, and its name over them. A column
	# with words in it as well keeps to the left all the way down.
	var sums: Array[bool] = []
	for i in many:
		var said: Array = rows.map(func(r: Dictionary) -> String: return str(r.get("cells", [])[i]).strip_edges() if i < r.get("cells", []).size() else "").filter(func(c: String) -> bool: return c not in ["", "-", "–", "—"])
		sums.append(i > 0 and not said.is_empty() and said.all(func(c: String) -> bool: return c.left(1).is_valid_int()))
	# Every column as wide as its longest cell. Where there is no room for that
	# they give way in proportion, but no word is broken.
	var w: Array[float] = []
	var least: Array[float] = []
	var sum := 0.0
	var tight := 0.0
	for i in many:
		var need := 0.0
		var word := 0.0
		if i < _v.columns.size():
			need = width(str(_v.columns[i]), s * 0.85, BOLD)
			for part: String in str(_v.columns[i]).split(" "): word = maxf(word, width(part, s * 0.85, BOLD))
		for r: Dictionary in rows: if i < r.get("cells", []).size():
			need = maxf(need, minf(width(_room(str(r.cells[i])), s), wide * 0.45))
			for part: String in _room(str(r.cells[i])).split(" "): word = maxf(word, width(part, s))
		least.append(word + 27.0)
		w.append(maxf(need, word) + 27.0)
		sum += w[i]
		tight += least[i]
	var give := clampf((wide - tight) / maxf(1.0, sum - tight), 0.0, 1.0)
	sum = 0.0
	for i in many:
		w[i] = lerpf(least[i], w[i], give)
		sum += w[i]
	for i in many: w[i] *= wide / sum
	var ink := _dark()
	var red := Color(CINNABAR, 0.45)
	var y := 0.0
	if not _v.columns.is_empty():
		for i in many: if i < _v.columns.size(): y = maxf(y, passage_high(str(_v.columns[i]), w[i] - 22.0, s * 0.85, BOLD) + 12.0)
		if on:
			var x := 0.0
			for i in many:
				if i < _v.columns.size(): _cell(at + Vector2(x, 2), str(_v.columns[i]), w[i], s * 0.85, Color("8c2a1c"), BOLD, sums[i])
				x += w[i]
			for d: float in [0.0, 3.0]: draw_line(at + Vector2(0, y + d), at + Vector2(full, y + d), Color(CINNABAR, 0.7), 1.2)
		y += 3.0
	var k := 0
	for r: Dictionary in rows:
		var cells: Array = r.get("cells", [])
		var h := 0.0
		for i in cells.size(): h = maxf(h, passage_high(_room(str(cells[i])), w[i] - 22.0, s))
		h += 16.0
		if on:
			var x := 0.0
			for i in cells.size():
				var said := str(cells[i])
				var alone := width(_room(said), s)
				var from := at + Vector2(x + (maxf(12.0, w[i] - 12.0 - alone) if sums[i] else 12.0), y + 8.0)
				_cell(at + Vector2(x, y + 8.0), said, w[i], s, Color(ink, 0.72) if r.get("struck", false) else ink, SANS, sums[i])
				if r.get("struck", false) and said != "":
					var line := SANS.get_height(pt(s))
					for l in maxi(1, roundi(passage_high(_room(said), w[i] - 22.0, s) / line)): _scratch(from + Vector2(-5, line * (l + 0.55)), minf(alone, w[i] - 22.0) + 10.0, k * 31 + i * 7 + l)
				x += w[i]
			if r.get("mark", false):
				var m := at + Vector2(full - 15.0, y + h * 0.5 - 1.0)
				stroke(smooth(PackedVector2Array([m + Vector2(-13, 5), m + Vector2(-7, 14), m + Vector2(3, -5), m + Vector2(14, -13)])), 3.6, CINNABAR)
			draw_line(at + Vector2(0, y + h), at + Vector2(full, y + h), Color(CINNABAR, 0.32), 1.3)
		y += h
		k += 1
	if on:
		var end := _empty_rows(at.y + y, at.x, at.x + full, s) if _v.text == "" else at.y + y
		var x := 0.0
		for i in many - 1:
			x += w[i]
			draw_line(at + Vector2(x, -4), Vector2(at.x + x, end), red, 1.3)
	return y


## What stands in one box of a table, twelve in from the line it keeps to.
func _cell(at: Vector2, s: String, wide: float, size_: float, c: Color, font: Font, right: bool) -> void:
	if ARROW in s: _arrowed(at + Vector2(10 if right else 12, 0), s, wide - 22.0, size_, c, font, right)
	elif not right: passage(at + Vector2(12, 0), s, wide - 22.0, size_, c, font)
	else: draw_multiline_string(font, at + Vector2(10, font.get_ascent(pt(size_))), s, HORIZONTAL_ALIGNMENT_RIGHT, wide - 22.0, pt(size_), -1, c)


## What a cell is measured as: its arrow takes the room of a long dash.
func _room(s: String) -> String:
	return s.replace(ARROW, "—")


## A cell with an arrow in it. The fonts have none, and in a browser there is
## no other font to borrow one from, so the clerk's arrow is drawn in ink.
func _arrowed(at: Vector2, s: String, wide: float, size_: float, c: Color, font: Font, right: bool) -> void:
	var em := float(pt(size_))
	var lines := TextParagraph.new()
	lines.width = wide
	lines.alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	var parts := s.split(ARROW)
	for i in parts.size():
		if i: lines.add_object(i, Vector2(width("—", size_, font), em * 0.5))
		lines.add_string(parts[i], font, pt(size_))
	lines.draw(get_canvas_item(), at, c)
	var shaper := TextServerManager.get_primary_interface()
	var y := 0.0
	for l in lines.get_line_count():
		var from := at + Vector2(wide - lines.get_line_width(l) if right else 0.0, y + lines.get_line_ascent(l) - em * 0.31)
		for key: Variant in lines.get_line_objects(l):
			var box := shaper.shaped_text_get_object_rect(lines.get_line_rid(l), key)
			var tail := from + Vector2(box.position.x + em * 0.07, 0)
			var tip := from + Vector2(box.end.x - em * 0.07, 0)
			draw_line(tail, tip, c, em * 0.075, true)
			draw_polyline(PackedVector2Array([tip + Vector2(-em * 0.24, -em * 0.17), tip, tip + Vector2(-em * 0.24, em * 0.17)]), c, em * 0.075, true)
		y += lines.get_line_size(l).y


## The rest of the page is ruled and nothing has been entered. Returns where
## the last line is.
func _empty_rows(y: float, from: float, to: float, s: float) -> float:
	var end := _card.end.y - top - LOOK.ledger.pad[3] - (FOOT if _footed() else 0.0)
	var h := pt(s) * 1.36 + 16.0
	while y + h < end:
		y += h
		draw_line(Vector2(from, y), Vector2(to, y), Color(CINNABAR, 0.20), 1.3)
	return y


## Crossed out with a brush that was running dry.
func _scratch(at: Vector2, long: float, seed_: int) -> void:
	for pass_ in 2:
		var p := PackedVector2Array()
		var n := maxi(4, int(long / 22.0))
		for i in n + 1: p.append(at + Vector2(long * i / n, (grain(seed_ + i * 3 + pass_ * 50) - 0.5) * 5.0 + pass_ * 3.0 - 1.0 - 4.0 * float(i) / n))
		draw_polyline(smooth(p, 4), Color(_dark(), 0.92 if pass_ == 0 else 0.5), 3.4 if pass_ == 0 else 1.5, true)


# ---------------------------------------------------------------- drawings
# Each is drawn on a field one hundred wide. x and y go in pairs.

func _at(x: float, y: float) -> Vector2:
	return _o + Vector2(x, y) * _u


func _line_of(p: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, p.size(), 2): out.append(_at(p[i], p[i + 1]))
	return out


func _pen(p: Array, wide: float, c: Color, bent := false) -> void:
	var l := _line_of(p)
	stroke(smooth(l) if bent else l, maxf(1.25, wide * _u), c)


func _fill(p: Array, c: Color, bent := false) -> void:
	var l := _line_of(p)
	if bent:
		l = smooth(l)
		if l[0].is_equal_approx(l[-1]): l.remove_at(l.size() - 1)
	draw_colored_polygon(l, c)


func _box(x: float, y: float, w: float, h: float, c: Color, line := 0.0) -> void:
	if line > 0.0: draw_rect(Rect2(_at(x, y), Vector2(w, h) * _u), c, false, maxf(1.25, line * _u))
	else: draw_rect(Rect2(_at(x, y), Vector2(w, h) * _u), c)


func _dot(x: float, y: float, r: float, c: Color) -> void:
	draw_circle(_at(x, y), r * _u, c, true, -1.0, true)


func _ring(x: float, y: float, r: float, wide: float, c: Color) -> void:
	draw_arc(_at(x, y), r * _u, 0, TAU, 40, c, maxf(1.25, wide * _u), true)


## Words in a drawing keep to it, whatever size of text the player likes.
func _word(x: float, y: float, s: String, high: float, c: Color, align := 0, font: Font = BOLD, most_wide := 100.0) -> void:
	var px := maxi(9, roundi(high * _u))
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if w > most_wide * _u:
		px = maxi(7, int(px * most_wide * _u / w))
		w = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(font, _at(x, y) - Vector2(w * align * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)


func _label(i: int, or_: String) -> String:
	return str(_v.labels[i]) if i < _v.labels.size() else or_


func _figure(box: Rect2, framed: bool) -> void:
	_o = box.position
	_u = box.size.x / 100.0
	if framed and _v.visual != "poster":
		draw_rect(box, Color(1, 0.98, 0.9, 0.28))
		draw_rect(box, Color(_dark(), 0.35), false, 1.3)
	var ink := _dark()
	match _v.visual:
		"crate_mark": _crate(ink)
		"ridge_map": _ridge(ink)
		"brass_case": _brass(ink)
		"poster": _poster()
		"mechanism": _crossbow(ink)
		"knot": _knot(ink)
		"seal_compare": _seals(ink)
		"dog_tag": _tags()
		"knotted_cord": _cord()
		"belt": _belt()
		"tally_stick": _stick()
		"stitches": _sack(ink)
		"duck": _duck(ink)
		"wall_sketch": _wall(ink)


func _crate(ink: Color) -> void:
	var wood := Color("bd9a66")
	for i in 4:
		_box(6, 7 + i * 14.7, 88, 13.9, wood.darkened(0.05 * grain(i + 3)))
		for k in 3:
			var y := 9.5 + i * 14.7 + k * 4.2
			_pen([8, y, 30, y + grain(i + k) * 1.6, 62, y - 0.6, 92, y + 0.8], 0.25, Color(ink, 0.22), true)
		_box(6, 7 + i * 14.7, 88, 13.9, Color(ink, 0.75), 0.5)
	for x: float in [10.0, 82.0]:
		_box(x, 5, 8, 62, wood.lightened(0.12))
		_box(x, 5, 8, 62, Color(ink, 0.85), 0.6)
		for i in 4: for d: float in [2.4, 5.6]: _dot(x + d, 14 + i * 14.7, 0.7, Color(ink, 0.9))
	var paint := Color("15181a", 0.88)
	_word(50, 26, _label(0, "U.S."), 17, paint, 1, BOLD, 40)
	_word(50, 42, _label(1, "M112"), 14, paint, 1, BOLD, 44)
	_word(50, 55.5, _label(2, "LOT 26-1017"), 8, paint, 1, BOLD, 38)
	# The bridges of the stencil.
	for i in 9: for y: float in [13.0, 31.4]: draw_line(_at(30.5 + i * 4.9, y), _at(30.5 + i * 4.9, y + (13.4 if y < 20.0 else 11.0)), wood.darkened(0.03), 0.75 * _u)
	for x: float in [24.5, 75.5]:
		_fill([x, 48, x + 3.6, 53, x + 1.3, 53, x + 1.3, 61, x - 1.3, 61, x - 1.3, 53, x - 3.6, 53], paint)
	_box(20.5, 62.4, 59, 1.0, paint)


func _ridge(ink: Color) -> void:
	var brown := Color("7a4d26", 0.80)
	for i in 6:
		var t := (i + 1) / 6.0
		var ring := PackedVector2Array()
		for k in 49:
			var a := TAU * k / 48.0
			var b := 1.0 + 0.10 * sin(a * 3.0 + 0.6) + 0.05 * sin(a * 5.0 + i * 0.35)
			ring.append(_at(65 + cos(a) * 30.0 * t * b - 5 * (1 - t), 24 + sin(a) * 18.5 * t * b - 3 * (1 - t)))
		draw_polyline(ring, brown, maxf(1.25, (0.7 if i % 3 == 2 else 0.35) * _u), true)
	for i in 3:
		var t := (i + 1) / 3.0
		var ring := PackedVector2Array()
		for k in 33:
			var a := TAU * k / 32.0
			ring.append(_at(16 + cos(a) * 11.0 * t * (1.0 + 0.12 * sin(a * 2.0)), 17 + sin(a) * 9.5 * t))
		draw_polyline(ring, brown, maxf(1.25, 0.35 * _u), true)
	var water := Color("33627a", 0.85)
	for d: float in [0.0, 4.0]: _pen([2, 46 + d, 14, 42 + d, 26, 49 + d, 38, 58 + d, 54, 56 + d, 70, 55 + d, 84, 60 + d, 98, 56 + d], 0.6, water, true)
	_pen([31, 55.5, 35, 58, 40, 59.5], 0.3, water, true)
	_pen([62, 57.5, 68, 57, 74, 58.5], 0.3, water, true)
	# The peak, a tower on the far hill, the farm by the river.
	_fill([60, 17.5, 63.4, 23.4, 56.6, 23.4], ink)
	_pen([13, 20, 13, 13, 19, 13, 19, 20, 13, 20], 0.8, ink)
	_pen([11.6, 13, 16, 9.4, 20.4, 13], 0.8, ink)
	_pen([31, 45, 31, 40.5, 35, 37, 39, 40.5, 39, 45, 31, 45], 0.8, ink)
	for i in 7:
		var a := Vector2(57, 25).lerp(Vector2(41, 38.5), i / 7.0)
		var b := Vector2(57, 25).lerp(Vector2(41, 38.5), (i + 0.55) / 7.0)
		_pen([a.x, a.y, b.x, b.y], 0.7, CINNABAR)
	_fill([39.8, 39.6, 44.2, 38.4, 41.6, 35.2], CINNABAR)
	_pen([92, 14, 92, 4], 0.7, ink)
	_fill([92, 1.4, 94, 6, 90, 6], ink)
	_word(92, 19.6, "N", 5, ink, 1)
	_name(65, 13.6, _label(0, ""), ink, 1)
	_name(16, 34.6, _label(1, ""), ink, 1)
	_name(43, 46.4, _label(2, ""), ink, 0)


## A name on a map, with the paper left bare round it.
func _name(x: float, y: float, s: String, c: Color, align: int) -> void:
	var px := maxi(13, roundi(6.4 * _u))
	var from := _at(x, y) - Vector2(BOLD.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * align * 0.5, 0)
	draw_string_outline(BOLD, from, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 7, Color(_ground(), 0.92))
	draw_string(BOLD, from, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)


func _brass(ink: Color) -> void:
	# 5.56 by 45, one and a half to the millimetre, lying on its side.
	var brass := Color("c79a45")
	var y := 26.0
	var outline := [6, y - 7.1, 7.8, y - 7.1, 8.4, y - 6.0, 10.2, y - 6.0, 11.2, y - 7.1, 61, y - 6.7, 65.4, y - 4.8, 73, y - 4.8, 73, y + 4.8, 65.4, y + 4.8, 61, y + 6.7, 11.2, y + 7.1, 10.2, y + 6.0, 8.4, y + 6.0, 7.8, y + 7.1, 6, y + 7.1]
	_fill(outline, brass)
	_fill([11.2, y - 4.6, 61, y - 4.4, 65.4, y - 3.2, 73, y - 3.2, 73, y - 1.6, 65, y - 1.6, 61, y - 2.2, 11.2, y - 2.2], Color("f3d99a", 0.75))
	_fill([11.2, y + 3.4, 61, y + 3.2, 65.4, y + 2.4, 73, y + 2.4, 73, y + 4.8, 65.4, y + 4.8, 61, y + 6.7, 11.2, y + 7.1], Color("6d4a1a", 0.40))
	var edge: Array = outline.duplicate()
	edge.append_array([6, y - 7.1])
	_pen(edge, 0.5, ink)
	for x: float in [61.0, 65.4]: _pen([x, y - (6.7 if x < 63 else 4.8), x, y + (6.7 if x < 63 else 4.8)], 0.3, Color(ink, 0.6))
	for i in 9: _pen([74 - i * 0.9, y - 4.4, 74 - i * 0.9 - 1.6, y - 2.6], 0.25, Color("3b2a16", 0.35))
	# Lengths.
	_pen([6, 11, 73, 11], 0.35, ink)
	for x: float in [6.0, 73.0]: _pen([x, 8.5, x, 17], 0.35, ink)
	_fill([6, 11, 9, 10, 9, 12], ink)
	_fill([73, 11, 70, 10, 70, 12], ink)
	_word(39.5, 9, _label(1, "44.7 mm"), 4.6, ink, 1, SANS, 40)
	_pen([76.5, y - 4.8, 79, y - 4.8], 0.35, ink)
	_pen([76.5, y + 4.8, 79, y + 4.8], 0.35, ink)
	_pen([77.8, y - 4.8, 77.8, y + 4.8], 0.35, ink)
	_word(39.5, 44.5, _label(0, "5.56 × 45"), 7, ink, 1, BOLD, 60)
	# The base, with the mark of the pin in the primer.
	_dot(89, y, 8.8, brass)
	_ring(89, y, 8.8, 0.6, ink)
	_ring(89, y, 7.2, 0.3, Color(ink, 0.6))
	_dot(89, y, 3.4, Color("dcb869"))
	_ring(89, y, 3.4, 0.4, ink)
	_dot(89.3, y + 0.2, 1.1, Color("3b2a16"))
	for i in 12:
		var a := TAU * i / 12.0
		if i % 6 == 0: continue
		_pen([89 + cos(a) * 4.8, y + sin(a) * 4.8, 89 + cos(a) * 6.2, y + sin(a) * 6.2], 0.35, Color(ink, 0.65))
	_word(89, 42, _label(2, "Ø 9.6 mm"), 4.2, ink, 1, SANS, 22)


func _poster() -> void:
	var sheet := Color("d9c08c")
	var ink := Color("17110e")
	_box(1.5, 2, 100, 134, Color(0, 0, 0, 0.25))
	_box(0, 0, 100, 134, sheet)
	_box(3, 3, 94, 128, Color(ink, 0.9), 1.3)
	_box(5.4, 5.4, 89.2, 123.2, Color(ink, 0.8), 0.4)
	for p: Array in [[6, 6], [94, 6], [6, 128], [94, 128]]: _dot(p[0], p[1], 1.0, Color("4a3a2a"))
	# Read from the right, as it would be.
	glyph("告", Rect2(_at(54, 11), Vector2(21, 21) * _u), 2.5 * _u, ink)
	glyph("示", Rect2(_at(25, 11), Vector2(21, 21) * _u), 2.5 * _u, ink)
	_box(9, 37, 82, 62, Color("cbb07a"))
	_box(9, 37, 82, 62, Color(ink, 0.85), 0.7)
	# A thing with horns under a hood, as told by somebody who ran.
	_fill([14, 98.6, 20, 86, 32, 80, 34, 66, 38, 54, 50, 47, 62, 54, 66, 66, 68, 80, 80, 86, 86, 98.6], ink)
	_fill([36, 58, 28, 52, 24, 41, 31, 48, 41, 52], ink)
	_fill([64, 58, 72, 52, 76, 41, 69, 48, 59, 52], ink)
	_fill([40, 66, 43, 58, 50, 55, 57, 58, 60, 66, 57, 77, 50, 82, 43, 77], Color("3a2c22"))
	for x: float in [45.2, 54.8]:
		_dot(x, 66, 3.9, Color("e9dcb4"))
		_ring(x, 66, 3.9, 0.9, ink)
		_dot(x, 66.4, 1.5, CINNABAR)
	_pen([43, 74, 46, 76.6, 48, 73.8, 50, 76.8, 52, 73.8, 54, 76.6, 57, 74], 0.8, Color("e9dcb4"))
	for i in 9:
		var x := 18.0 + i * 8.0
		_pen([x + 2, 88 + 3 * grain(i), x, 98], 0.7, Color("6b5a44", 0.8))
	for i in 6: _pen([11 + i * 2.2, 95 - i * 1.1, 15 + i * 2.0, 84 - i * 2.4], 0.5, Color(ink, 0.45))
	for i in 6: _pen([89 - i * 2.2, 95 - i * 1.1, 85 - i * 2.0, 84 - i * 2.4], 0.5, Color(ink, 0.45))
	# What is paid for it: strings of coin.
	for line in 2: for i in 5:
		var at := Vector2(15 + i * 9.4, 107.5 + line * 11.0)
		_dot(at.x, at.y, 4.3, Color("a87f3a"))
		_ring(at.x, at.y, 4.3, 0.6, ink)
		_box(at.x - 1.3, at.y - 1.3, 2.6, 2.6, sheet)
		_box(at.x - 1.3, at.y - 1.3, 2.6, 2.6, ink, 0.4)
	if _v.seal != "": stamp(_at(78, 113), 12.5 * _u, _v.seal, sheet, -0.07)


func _crossbow(ink: Color) -> void:
	var wood := Color("9b7342")
	_fill([8, 30, 70, 29, 74, 31, 74, 35, 70, 37, 8, 37, 5, 35, 5, 32], wood)
	_pen([8, 30, 70, 29, 74, 31, 74, 35, 70, 37, 8, 37, 5, 35, 5, 32, 8, 30], 0.6, ink)
	_pen([10, 33.4, 72, 33], 0.4, Color(ink, 0.7))
	_pen([58, 4, 67, 9, 71, 20, 71.5, 33, 71, 46, 67, 57, 58, 62], 2.4, Color("5b3b1f"), true)
	_pen([58, 4, 67, 9, 71, 20, 71.5, 33, 71, 46, 67, 57, 58, 62], 0.5, Color("caa066"), true)
	_pen([58, 4, 34, 33.4, 58, 62], 0.5, ink)
	_pen([34, 33.2, 84, 33.0], 0.9, Color("3b2a16"))
	_fill([84, 30.8, 92, 33, 84, 35.2], Color("444b4e"))
	for d: float in [-1.0, 1.0]: _fill([36, 33.2, 40, 33.2 + 3 * d, 46, 33.2 + 2.4 * d, 43, 33.2], Color("b14a34"))
	_box(29, 28.6, 8, 9, Color("6f7f78"))
	_box(29, 28.6, 8, 9, ink, 0.5)
	_dot(33, 33, 1.4, ink)
	# The lock by itself, larger.
	_ring(20, 53, 11.5, 0.5, ink)
	_pen([30, 38, 25, 42.5], 0.4, ink)
	_fill([14, 47, 20, 45.4, 21, 50, 26, 50, 26, 54, 20, 54, 18, 61, 15, 61, 16, 54, 13, 52], Color("6f7f78"))
	_pen([14, 47, 20, 45.4, 21, 50, 26, 50, 26, 54, 20, 54, 18, 61, 15, 61, 16, 54, 13, 52, 14, 47], 0.5, ink)
	for p: Array in [[17.6, 49.4], [22.6, 52]]: _ring(p[0], p[1], 1.2, 0.5, ink)
	_pen([86, 4, 86, 62], 0.35, Color(ink, 0.8))
	for i in 7: _pen([84.4 if i % 3 else 82.8, 4 + i * 9.67, 86, 4 + i * 9.67], 0.35, Color(ink, 0.8))


func _knot(ink: Color) -> void:
	var a := Color("efe6cd")
	var b := Color("d3bd92")
	var way := [0, 22, 14, 22, 30, 22, 42, 19, 54, 13, 66, 13, 73, 20, 74, 28, 73, 36, 66, 43, 54, 43, 42, 37, 30, 34, 14, 34, 0, 34]
	var back := way.duplicate()
	for i in range(0, back.size(), 2): back[i] = 100 - back[i]
	var one := smooth(_line_of(way))
	var two := smooth(_line_of(back))
	# One lies over the other, all but its ends: the far loop comes up over those.
	for part: Array in [[two, b], [one, a], [two.slice(38, 75), b]]:
		draw_polyline(part[0], ink, 7.2 * _u, true)
		draw_polyline(part[0], part[1], 5.8 * _u, true)
	for x: float in [3.0, 80.0]: for y: float in [22.0, 34.0]: for i in 4: _pen([x + i * 4.6, y - 2, x + 1 + i * 4.6, y + 2], 0.3, Color(ink, 0.35))
	for d: float in [-1.0, 1.0]:
		var x := 50 + 44 * d
		_pen([50 + 14 * d, 51.4, x, 51.4], 0.6, CINNABAR)
		_fill([x + 3 * d, 51.4, x - 1.6 * d, 49.6, x - 1.6 * d, 53.2], CINNABAR)


func _seals(ink: Color) -> void:
	stamp(_at(25, 25), 19 * _u, "official", _ground(), 0.0)
	stamp(_at(75, 25), 19 * _u, "forged", _ground(), 0.0)
	_pen([50, 5, 50, 51], 0.35, Color(ink, 0.45))
	# The stroke that is not the same.
	for x: float in [16.6, 66.6]:
		_ring(x, 33.6, 9.4, 0.6, ink)
		_pen([x, 43, x, 48], 0.6, ink)
	_pen([13.6, 50.4, 16, 53.4, 21, 47.6], 1.0, Color("2f6b4c"))
	_pen([64, 48.6, 69.2, 53.6], 1.0, CINNABAR)
	_pen([69.2, 48.6, 64, 53.6], 1.0, CINNABAR)


func _tags() -> void:
	# The post, the red thread round it, the chain and the two plates.
	_box(40, 0, 20, 66, Color("8a6a45"))
	for i in 5: _pen([43 + i * 3.6, 1, 42.4 + i * 3.6 + grain(i), 30, 43 + i * 3.6, 65], 0.3, Color("4a3420", 0.6), true)
	_box(40, 0, 20, 66, Color("3b2a1a"), 0.5)
	for i in 3: _pen([39.4, 9 + i * 2.2, 50, 10.4 + i * 2.2, 60.6, 9 + i * 2.2], 1.1, Color("a3271c"), true)
	_pen([50, 14, 46, 19, 47.4, 25], 0.9, Color("a3271c"), true)
	var chain := smooth(_line_of([50, 14, 34, 20, 21, 32, 19, 38, 24, 33, 40, 24, 50, 15]), 14)
	for i in range(0, chain.size(), 2): draw_circle(chain[i], 0.62 * _u, Color("6c7376"), true, -1.0, true)
	for t in 2:
		var turn := 0.16 if t == 0 else -0.05
		var mid := _at(53, 43) if t == 0 else _at(50, 41)
		draw_set_transform(mid, turn)
		var half := Vector2(33, 18) * _u
		var plate := PackedVector2Array()
		for k: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
			for i in 9: plate.append(k * (half - Vector2(half.y, half.y) * 0.85) + Vector2.from_angle(PI * 0.5 * i / 8.0 + [0.0, PI * 0.5, PI, PI * 1.5][[Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)].find(k)]) * half.y * 0.85)
		draw_colored_polygon(plate, Color("8d9598") if t == 0 else Color("b9c0c1"))
		plate.append(plate[0])
		draw_polyline(plate, Color("4b5254"), 0.7 * _u, true)
		if t == 1:
			draw_polyline(Transform2D(0.0, Vector2(0.93, 0.87), 0.0, Vector2.ZERO) * plate, Color(1, 1, 1, 0.55), 0.5 * _u, true)
			draw_circle(Vector2(-half.x * 0.86, 0), 1.7 * _u, Color("8a6a45"), true, -1.0, true)
			draw_arc(Vector2(-half.x * 0.86, 0), 1.7 * _u, 0, TAU, 20, Color("4b5254"), 0.5 * _u, true)
			var words := [_label(0, "OWENS"), _label(1, "DANIEL J."), _label(2, "O POS")]
			for i in 3:
				var px := roundi(8.0 * _u)
				while px > 7 and BOLD.get_string_size(words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > half.x * 1.62: px -= 1
				var p := Vector2(-half.x * 0.70, (-6.4 + i * 9.6) * _u)
				draw_string(BOLD, p + Vector2(1, 1.4), words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(1, 1, 1, 0.65))
				draw_string(BOLD, p, words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color("394042"))
		draw_set_transform(Vector2.ZERO)


func _cord() -> void:
	var line := [2, 20, 14, 15, 28, 18, 44, 14, 60, 18, 76, 15, 90, 17]
	_pen(line, 3.2, Color("4a3420"), true)
	_pen(line, 2.2, Color("b08d56"), true)
	var at := smooth(_line_of(line), 12)
	for i in range(1, at.size() - 2, 2): draw_line(at[i] + Vector2(-0.8, 1.0) * _u, at[i] + Vector2(0.8, -1.0) * _u, Color("4a3420", 0.6), 0.4 * _u, true)
	for i in 6:
		var p := (at[7 + i * 10] - _o) / _u
		for d: float in [-1.2, 1.2]:
			_dot(p.x + d, p.y - d * 0.5, 3.1, Color("4a3420"))
			_dot(p.x + d, p.y - d * 0.5, 2.5, Color("c3a066"))
		_pen([p.x - 2.4, p.y + 1.8, p.x, p.y - 0.4, p.x + 2.4, p.y - 1.8], 0.6, Color("4a3420"), true)
	_fill([86, 13, 91, 11.4, 97, 13, 98, 18, 95, 22, 89, 22.4, 85, 19], Color("8d3323"))
	_pen([88, 15, 91, 14, 94.6, 15], 0.7, Color("c4634e"), true)


## Pike's carabiner, shut for good, with his two keys on it and a stalk of rice through it.
func _belt() -> void:
	var line := Color("14181a")
	var steel := Color("8b9294")
	var ring := [16, 30, 17, 16, 27, 8, 42, 8.6, 58, 11, 68, 17, 71, 28, 67, 40, 56, 45, 40, 46, 24, 44, 16, 30]
	# The far side of the stalk goes in under the steel.
	var green := Color("5f7a35")
	_pen([46, 62, 46.6, 50, 46, 40, 47, 28], 1.7, green, true)
	_fill([46, 56, 36, 52, 29, 55, 37, 55.6], green)
	_pen(ring, 11.2, line, true)
	_pen(ring, 9.8, steel, true)
	_pen([17.6, 20, 21.4, 13.4, 28, 8.6], 0.8, Color("c9cfce"), true)
	_pen([62, 11.6, 67.4, 15.8, 70, 23], 0.8, Color("c9cfce"), true)
	_pen([19.6, 34, 26, 42, 40, 44, 54, 43], 0.7, Color("5a6264"), true)
	# The collar is run home on the gate and packed with sand.
	_fill([27, 38, 55, 37.4, 55.6, 52, 27, 52.4], line)
	_fill([27.8, 38.8, 54.3, 38.2, 54.8, 51.2, 27.8, 51.6], Color("6d7476"))
	for i in 12: _pen([29.4 + i * 2.15, 39.6, 29.5 + i * 2.15, 50.6], 0.45, Color("3a4042"))
	for i in 34:
		var x := 26.4 if i % 2 else 55.6
		_dot(x + 1.5 * sin(i * 2.7), 38.4 + i * 0.41, 0.55 + 0.35 * absf(sin(i * 1.9)), Color("c2a067") if i % 3 else Color("94733f"))
	for i in 9: _dot(30 + i * 2.8, 45 + 5.2 * sin(i * 1.7), 0.5, Color("b08d54"))
	# What the army stamped on it, along the back.
	_word(44.5, 7.9, "PIKE, R.", 3.3, line, 1, BOLD, 24)
	_word(44.5, 11.7, "SPC · CHALK 2", 2.9, line, 1, BOLD, 25)
	# The near side of the stalk, over the back of the ring, and the ear.
	_pen([47, 30, 42, 21, 32, 13, 21, 6, 11, 5, 6, 10], 1.7, green, true)
	_fill([41, 20, 47, 18, 55, 20.4, 60, 25, 52.6, 22.6], green)
	_pen([11, 5, 6, 8, 3.6, 14, 3, 22], 0.8, green, true)
	for i in 24:
		# Slim husks, that hang from the ear in two rows.
		var t := i / 23.0
		var x := 19 - 16.0 * sin(t * 1.5) + (1.7 if i % 2 else -1.2)
		var y := 5.2 + 17.0 * t * t + (0.8 if i % 2 else 0.0)
		_pen([x, y, x + (0.5 if i % 2 else -0.5), y + 2.7], 1.45, Color("c9a545") if i % 3 else Color("a8a040"), true)
	_key([69.4, 32], 0.12, Color("b98a35"), Color("e0ba66"), true)
	_key([70.6, 30], -0.42, Color("9ba0a0"), Color("d3d7d4"), false)


# A key on the steel at `at`, hanging down and `lean` to one side.
func _key(at: Array, lean: float, c: Color, light: Color, truck: bool) -> void:
	var line := Color("14181a")
	var p := func(x: float, y: float) -> Array: return [at[0] + x * cos(lean) - y * sin(lean), at[1] + x * sin(lean) + y * cos(lean)]
	var row := func(points: Array) -> Array:
		var out := []
		for q: Array in points: out.append_array(p.call(q[0], q[1]))
		return out
	var wide := 2.0 if truck else 1.6
	var long := 30.0 if truck else 25.0
	var teeth := [[-wide, 9]]
	teeth.append_array([[-wide, long - 2.4], [0, long], [wide, long - 2.4]])
	for i in 5: teeth.append_array([[wide, long - 4.2 - i * 2.7], [wide + (1.5 if i % 2 else 0.9), long - 5.0 - i * 2.7], [wide, long - 6.0 - i * 2.7]])
	teeth.append([wide, 9])
	var hole: Array = p.call(0, 1.2)
	var middle: Array = p.call(0, 4.6)
	var bow := 6.4 if truck else 5.4
	if truck: _fill(row.call([[-6.2, 4], [6.2, 4], [5.4, 11.4], [-5.4, 11.4]]), c)
	_dot(middle[0], middle[1], bow, line)
	_dot(middle[0], middle[1], bow - 0.6, c)
	_dot(hole[0], hole[1], 2.7, line)
	_fill(row.call(teeth), c)
	_pen(row.call(teeth), 0.5, line)
	_pen(row.call([[-0.4, 10.6], [-0.4, long - 3]]), 0.5, light)
	_pen(row.call([[-bow * 0.62, 7.4], [-bow * 0.2, 9.2]]), 0.6, light)


func _stick() -> void:
	var wood := Color("a77f4c")
	_fill([3, 11, 95, 9, 98, 13, 96, 17, 98, 21, 95, 26, 3, 25, 1.4, 18], wood)
	for i in 4: _pen([5, 13.4 + i * 3.2, 36, 13 + i * 3.2, 68, 14 + i * 3.0, 94, 12.6 + i * 3.4], 0.3, Color("4a3420", 0.5), true)
	_pen([3, 11, 95, 9, 98, 13, 96, 17, 98, 21, 95, 26, 3, 25, 1.4, 18, 3, 11], 0.7, Color("3b2a1a"))
	for i in 10:
		var x := 9.0 + i * 5.6
		_fill([x, 10.4, x + 3.0, 10.4, x + 1.5, 16.6], Color("2c1d10"))
	# Three that are fresh.
	for i in 3:
		var x := 73.0 + i * 5.6
		_fill([x, 25.8, x + 3.2, 25.8, x + 1.6, 18.4], Color("f0dcae"))
		_pen([x, 25.8, x + 1.6, 18.4, x + 3.2, 25.8], 0.4, Color("5a3d20"))


func _sack(ink: Color) -> void:
	_fill([22, 14, 34, 11, 50, 12, 66, 11, 78, 14, 86, 24, 88, 36, 84, 56, 70, 60, 50, 59, 30, 60, 16, 56, 12, 36, 14, 24, 22, 14], Color("b89c6c", 0.55), true)
	_pen([22, 14, 34, 11, 50, 12, 66, 11, 78, 14, 86, 24, 88, 36, 84, 56, 70, 60, 50, 59, 30, 60, 16, 56, 12, 36, 14, 24, 22, 14], 0.8, Color(ink, 0.85), true)
	for d: float in [0.0, 4.0]: _pen([19 - d * 0.6, 20 + d, 50, 23 + d, 81 + d * 0.6, 20 + d], 0.5, Color(ink, 0.7), true)
	for i in 7: _pen([24 + i * 8.6, 13, 25 + i * 8.4, 19], 0.35, Color(ink, 0.45))
	for i in 3:
		var x := 32.0 + i * 15.0
		_pen([x, 32, x + 7, 46], 2.2, CINNABAR)
	_pen([18, 52, 28, 55, 42, 56], 0.35, Color(ink, 0.4), true)
	_pen([60, 56, 72, 55, 80, 50], 0.35, Color(ink, 0.4), true)


## In three strokes, by a carter who cannot write.
func _duck(ink: Color) -> void:
	_pen([20, 20, 25, 11, 33, 12, 35, 20, 33, 29, 46, 33, 62, 30, 82, 21], 2.6, ink, true)
	_pen([33, 29, 30, 40, 42, 48, 60, 47, 74, 39, 82, 21], 2.2, ink, true)
	_pen([20, 20, 11, 21, 19, 24], 2.0, ink, true)


func _wall(ink: Color) -> void:
	var lead := Color(ink, 0.8)
	var top_: Array = [4, 14]
	for i in 11:
		var x := 4.0 + i * 8.4
		top_.append_array([x, 8, x + 4.6, 8, x + 4.6, 13, x + 8.4, 13])
	top_.append_array([96, 13])
	_pen(top_, 0.7, lead)
	_pen([4, 14, 3, 38], 0.7, lead)
	_pen([96, 13, 97, 38], 0.7, lead)
	_pen([1, 38.4, 40, 38, 60, 38.6, 99, 38], 0.7, lead, true)
	_pen([42, 38, 42, 27, 45, 22, 50, 20, 55, 22, 58, 27, 58, 38], 0.8, lead, true)
	for row in 3: for i in 8:
		var x := 7.0 + i * 11.4 + (row % 2) * 5.0
		if x > 34 and x < 60: continue
		_pen([x, 19 + row * 6.2, x + 7, 18.8 + row * 6.2], 0.3, Color(ink, 0.45))
	for i in 9: _pen([44 + i * 1.6, 37 - i, 46 + i * 1.3, 25], 0.25, Color(ink, 0.30))
	# Four candles.
	for i in 4:
		var x := 32.0 + i * 12.0
		_pen([x - 1.6, 60, x - 1.6, 50, x + 1.6, 50, x + 1.6, 60, x - 1.6, 60], 0.6, lead)
		_pen([x, 50, x, 48.6], 0.4, lead)
		_pen([x, 48.4, x - 1.5, 46, x, 42.6, x + 1.5, 46, x, 48.4], 0.5, lead, true)
