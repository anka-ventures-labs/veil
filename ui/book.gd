extends "res://ui/ink.gd"
## The map and the notes: the land as far as it has been walked, the missions
## under way and done, people, the six as far as they are known, and every paper
## that has been read.

const Controls := preload("res://game/controls.gd")
const LEAVES := ["Map", "Missions", "People", "The six", "Papers"]
const SIZE_OF := {"shop_a": [10.5, 8], "shop_b": [10.5, 9], "shop_c": [17, 10], "shop_d": [5, 9], "house_main": [11, 7.5], "house_wing": [9, 5], "house_gate": [4, 4],
	"house_poor": [8, 5]}
const HUE := {"water": Color("2f5663"), "pond": Color("2f5663"), "garden": Color("2b3d33"), "court": Color("33403f"), "yard": Color("2c393b"), "drill": Color("3c3a30")}

var leaf := 0
var at := 0
var top := 0
var zoom := 1.0
var middle := Vector2.ZERO

var _places: Array[Dictionary] = []
var _boxes: Array[Rect2] = []
var _tabs: Array[Rect2] = []
var _papers: Array = []
var _pen := Vector2.ZERO
## Where the button went down on the map, and how far the hand has gone since.
var _down := Vector2.INF
var _dragged := 0.0


func open() -> void:
	at = 0
	top = 0
	# The town, or all the land where the player is out in it.
	var me: Vector3 = game.player.global_position
	var out := absf(me.x) > 175.0 or absf(me.z) > 195.0
	zoom = 0.36 if out else 1.0
	middle = Vector2(110, -40) if out else Vector2.ZERO
	if _places.is_empty():
		for b: Dictionary in game.world.plan.buildings:
			var p: Dictionary = game.world.place(b.id)
			if p.is_empty(): continue
			var h := Vector2(p.size.x, p.size.z) * 0.5
			var pts := PackedVector2Array()
			for c: Vector2 in [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)]:
				var q: Vector3 = p.at + Basis(Vector3.UP, p.yaw) * Vector3(c.x, 0, c.y)
				pts.append(Vector2(q.x, q.z))
			_places.append({"pts": pts, "ward": game.world.district(p.at), "wall": p.kind in ["yard_wall", "palace_wall", "city_wall", "city_bastion", "city_corner", "yard_corner", "palace_corner", "yard_wall_end"],
				"great": p.kind in ["hall_yamen", "hall_temple", "pagoda", "hall_throne", "library", "barracks", "mansion", "market_tower", "palace_gate", "city_gate"]})
	game.guide.look()
	queue_redraw()


func _process(_dt: float) -> void:
	if visible: queue_redraw()


func _count() -> int:
	return [8, maxi(1, _journal().size()), maxi(1, _friends().size()), 6, maxi(1, game.state.papers.size())][leaf]


func move(way: Vector2i) -> void:
	if leaf == 0 and zoom > 1.0 and Controls.pad: _pan(Vector2(way) * -24.0)
	elif way.y != 0: at = posmod(at + way.y, _count())
	elif way.x != 0: turn_leaf(way.x)
	game.cues.play("focus")


func turn_leaf(way: int) -> void:
	leaf = posmod(leaf + way, LEAVES.size())
	at = 0
	top = 0
	game.cues.play("paper")


func choose() -> void:
	if leaf == 1:
		var rows := _journal()
		if at < rows.size() and game.missions.doing(rows[at].id):
			game.missions.follow(rows[at].id)
			game.state.tracked = ""
			game.cues.play("choose")
		return
	if leaf == 2: return
	if leaf == 4:
		if not game.state.papers.is_empty():
			game.reading = _papers[at]
			game.open("read")
		return
	var id: String = _ids()[at]
	if id in ["trader", "hideout"] or not game.state.fates.has(id): game.state.tracked = "" if game.state.tracked == id else id
	game.cues.play("choose")


func number(i: int) -> void:
	if i < _count(): at = i


func back() -> void:
	game.open("")


func wheel(way: int) -> void:
	if leaf == 0: zoom = clampf(zoom * (1.2 if way < 0 else 1.0 / 1.2), 0.34, 5.0)
	else: at = clampi(at + way, 0, _count() - 1)
	_pan(Vector2.ZERO)


func let_go() -> void:
	# Pressed and let go in one place: a waypoint. Dragged: only the map moved.
	if _down != Vector2.INF and _dragged < 7.0:
		var w := middle + (_down - _chart().get_center()) / _scale()
		game.guide.pin(w.x, w.y)
		game.cues.play("choose")
	_down = Vector2.INF


func point(p: Vector2, by: Vector2, held: bool) -> void:
	if held and leaf == 0 and _chart().has_point(p):
		_dragged += by.length()
		_pan(by)
		return
	for i in _boxes.size():
		if _boxes[i].has_point(p): at = i + top


func click(p: Vector2) -> void:
	_down = p if leaf == 0 and _chart().has_point(p) else Vector2.INF
	_dragged = 0.0
	for i in _tabs.size():
		if _tabs[i].has_point(p): turn_leaf(i - leaf)
	for i in _boxes.size():
		if _boxes[i].has_point(p):
			at = i + top
			choose()


func _pan(by: Vector2) -> void:
	middle -= by / _scale()
	middle = middle.clamp(Vector2(-300, -380), Vector2(520, 300))


func _ids() -> Array:
	return game.story.court.map(func(n: Dictionary) -> String: return n.id) + ["trader", "hideout"]


# ------------------------------------------------------------------- drawing

func _frame() -> Rect2:
	var wide := minf(1240.0, size.x - 60)
	var high := minf(740.0, size.y - 44)
	return Rect2(((size - Vector2(wide, high)) * 0.5).round(), Vector2(wide, high))


func _chart() -> Rect2:
	var f := _frame()
	var side := f.size.y - 154
	return Rect2(f.position + Vector2(36, 94), Vector2(side, side))


func _scale() -> float:
	return _chart().size.x / 366.0 * zoom


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.027, 0.055, 0.086, 0.8))
	var f := _frame()
	draw_rect(f, Color("0c151b"))
	draw_rect(Rect2(f.position, Vector2(f.size.x, 2)), GOLD)
	_tabs.clear()
	var x := f.position.x + 36
	for i in LEAVES.size():
		var w := width(LEAVES[i], 27, SERIF)
		txt(Vector2(x, f.position.y + 58), LEAVES[i], 27, PAPER if i == leaf else Color(PAPER, 0.42), SERIF)
		if i == leaf: draw_line(Vector2(x, f.position.y + 72), Vector2(x + w, f.position.y + 72), GOLD, 2)
		_tabs.append(Rect2(x - 8, f.position.y + 22, w + 16, 56))
		x += w + 40
	txt(Vector2(f.end.x - 36, f.position.y + 54), "Day %d    %s    %s" % [game.state.day, clock(game.state.hour), game.ward], 14, GOLD, BOLD, 2)
	_boxes.clear()
	match leaf:
		0: _city(f)
		1: _journal_leaf(f)
		2: _people(f)
		3: _six(f)
		4: _paper_list(f)
	var words: String = "LB, RB to turn the page     A to choose     B to close" if Controls.pad else ["Q, E  other pages     Click the map to set a waypoint     Wheel  zoom     Drag  move     Escape  close", "Q, E  other pages     Enter  track this mission     Escape  close"][mini(leaf, 1)]
	txt(Vector2(f.position.x + 36, f.end.y - 22), words, 13, MUTE, BOLD)


func _to(p: Vector2, c: Rect2) -> Vector2:
	return c.get_center() + (p - middle) * _scale()


func _city(f: Rect2) -> void:
	var c := _chart()
	draw_rect(c, Color("18242a"))
	var state: RefCounted = game.state
	for a: Dictionary in game.world.plan.areas:
		if not HUE.has(a.kind): continue
		var known: bool = state.found.has(game.world.district(Vector3((a.box[0] + a.box[2]) * 0.5, 0, (a.box[1] + a.box[3]) * 0.5)))
		var r := Rect2(_to(Vector2(a.box[0], a.box[1]), c), Vector2(a.box[2] - a.box[0], a.box[3] - a.box[1]) * _scale()).intersection(c)
		if r.has_area(): draw_rect(r, Color(HUE[a.kind], 1.0 if known or a.kind == "water" else 0.35))
	for p: Dictionary in _places:
		var known: bool = state.found.has(p.ward)
		var pts := PackedVector2Array()
		var out := false
		for q: Vector2 in p.pts:
			pts.append(_to(q, c))
			out = out or not c.has_point(pts[-1])
		if out: continue
		var hue := Color("8d9089") if p.wall else (Color("a5543c") if p.great else Color("6d6a5f"))
		if known: draw_colored_polygon(pts, hue)
		else: draw_polyline(pts, Color(hue, 0.28), 1.0)
	_marks(c)
	for d: Dictionary in game.world.plan.districts:
		var at_ := _to(Vector2((d.box[0] + d.box[2]) * 0.5, d.box[1] + 9.0), c)
		if d.name != "Old Quarter" and c.grow(-30).has_point(at_): txt(at_, d.name, 15, Color(PAPER, 1.0 if state.found.has(d.name) else 0.75), BOLD, 1, true)
	txt(c.position + Vector2(12, 24), "N", 15, PAPER, BOLD)
	_choices(Vector2(c.end.x + 34, c.position.y), f.end.x - c.end.x - 70)


func _marks(c: Rect2) -> void:
	var state: RefCounted = game.state
	var dot := func(p: Vector3, draw: Callable) -> void:
		var q := _to(Vector2(p.x, p.z), c)
		if c.grow(-4).has_point(q): draw.call(q)
	for kind: Array in [["chest", GOLD], ["hide", Color("b89d5c")], ["drum", RED], ["ladder", PAPER], ["notice", PAPER]]:
		var list: Array = game.marks.of(kind[0])
		for i in list.size():
			if not state.found.has("%s %d" % [kind[0], i]): continue
			if kind[0] == "chest" and state.emptied.get(i, 0.0) > state.elapsed: continue
			dot.call(list[i].at, func(q: Vector2) -> void:
				if kind[0] == "drum": draw_arc(q, 5, 0, TAU, 16, RED, 2.0, true)
				elif kind[0] == "ladder": draw_rect(Rect2(q - Vector2(4, 4), Vector2(8, 8)), PAPER, false, 1.5)
				elif kind[0] == "hide": draw_line(q - Vector2(4, 0), q + Vector2(4, 0), kind[1], 3.0)
				else: draw_circle(q, 2.4, kind[1]))
	var shelters: Array = game.marks.of("hideout")
	for i in shelters.size():
		if state.base == i or (state.base < 0 and state.found.has("hideout %d" % i)): dot.call(shelters[i].at, func(q: Vector2) -> void: diamond(q, 6, JADE, state.base >= 0))
	var ids := _ids()
	for i in 7:
		var p: Vector3
		if i == 6: p = game.marks.of("trader")[0].at
		else:
			var who: Node3D = game.court.who(ids[i])
			if not state.know("seen." + ids[i]) or not who.up() or who.gone_away: continue
			p = who.global_position
		dot.call(p, func(q: Vector2) -> void:
			draw_circle(q, 10, Color("ab3927") if i < 6 else Color("27735b"))
			if state.tracked == ids[i]: draw_arc(q, 14, 0, TAU, 24, GOLD, 2.0, true)
			txt(q + Vector2(0, 5), str(i + 1), 13, PAPER, BOLD, 1))
	for m: Dictionary in game.marks.of("perch"):
		if state.found.has("perch " + str(m.id)): dot.call(m.at, func(q: Vector2) -> void:
			draw_polyline(PackedVector2Array([q + Vector2(-6, 5), q + Vector2(0, -6), q + Vector2(6, 5)]), GOLD, 2.0, true)
			txt(q + Vector2(9, 5), m.name, 12, PAPER, SANS, 0, true))
	for id: String in ["farm_house", "hermitage", "hamlet", "levy_post", "ferry", "roadside_shrine", "graves"]:
		var p: Dictionary = game.world.place(id)
		if not p.is_empty() and state.found.has("place " + id): dot.call(p.at, func(q: Vector2) -> void:
			draw_circle(q, 3, JADE)
			txt(q + Vector2(8, 5), {"farm_house": "The Tians", "hermitage": "The broken shrine", "hamlet": "Stone Ford", "levy_post": "Levy post", "ferry": "Ferry", "roadside_shrine": "Roadside shrine", "graves": "Graves"}[id], 12, PAPER, SANS, 0, true))
	var way: PackedVector3Array = game.guide.route
	for i in range(1, way.size()):
		var a := _to(Vector2(way[i - 1].x, way[i - 1].z), c)
		var b := _to(Vector2(way[i].x, way[i].z), c)
		if c.has_point(a) and c.has_point(b): draw_line(a, b, GOLD, 3.0, true)
	var to: Dictionary = game.guide.target()
	if not to.is_empty(): dot.call(to.at, func(q: Vector2) -> void:
		diamond(q, 12, INK, true)
		diamond(q, 9, GOLD, true)
		txt(q + Vector2(15, 5), to.name if to.name else "Mission", 14, GOLD, BOLD, 0, true))
	var me: Vector3 = game.player.global_position
	var q := _to(Vector2(me.x, me.z), c)
	if c.has_point(q):
		draw_set_transform(q, -game.player.yaw)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -12), Vector2(8, 9), Vector2(0, 5), Vector2(-8, 9)]), Color.WHITE)
		draw_set_transform(Vector2.ZERO)


func _row(i: int, box: Rect2, label: String, note: String, dead := false) -> void:
	_boxes.append(box)
	var on := i == at
	if on:
		draw_rect(box, Color("ecc47f"))
		draw_rect(Rect2(box.position.x - 6, box.position.y, 3, box.size.y), Color("da553a"))
	else: draw_rect(box, Color(1, 1, 1, 0.04))
	var base := box.position.y + box.size.y * 0.5 + pt(16) * 0.36
	txt(Vector2(box.position.x + 14, base), label, 16, INK if on else Color(PAPER, 0.45 if dead else 1.0), BOLD)
	txt(Vector2(box.end.x - 12, base), note, 13, INK if on else GOLD, BOLD, 2)


func _choices(p: Vector2, wide: float) -> void:
	var ids := _ids()
	var h := pt(16) + 18.0
	for i in 8:
		var name_: String = game.story.court[i].name if i < 6 else ["Ma Kuan, trader", "A place to hide"][i - 6]
		var fate: String = game.state.fates.get(ids[i], "")
		var note: String = fate if fate != "" else ("tracked" if game.state.tracked == ids[i] else (game.story.court[i].office if i < 6 else ""))
		_row(i, Rect2(p.x, p.y + i * (h + 4), wide, h), "%d   %s" % [i + 1, name_], note, fate != "")
	var y := p.y + 8 * (h + 4) + 16
	var words := ""
	if at < 6:
		words = "You have not seen this face yet. Find it through the scope and it will show here." if not game.state.know("seen." + ids[at]) else game.story.known(ids[at])[-1].text
	elif at == 6: words = "At the east end of the market by day. At the inn once the drum has gone."
	else: words = "Three empty places would do. You can keep only one of them."
	passage(Vector2(p.x, y), words, wide, 16, PAPER)
	var key := y + 96
	for row: Array in [["Chest", GOLD], ["Hay cart", Color("b89d5c")], ["War drum", RED], ["Ladder", PAPER], ["Shelter", JADE]]:
		draw_circle(Vector2(p.x + 6, key), 4, row[1])
		txt(Vector2(p.x + 20, key + 5), row[0], 13, MUTE, BOLD)
		key += 21


## Under way first, then what is done, the latest first.
func _journal() -> Array:
	var past: Array = game.state.missions.done.duplicate()
	past.reverse()
	# The story first, then what else is open, then what is done.
	var on: Array = rows_of(false) + rows_of(true)
	return on + past.map(func(id: String) -> Dictionary: return game.missions.row(id))


func rows_of(side: bool) -> Array:
	return game.missions.rows.filter(func(r: Dictionary) -> bool: return game.missions.doing(r.id) and bool(r.get("side", false)) == side)


func _hurry(id: String) -> String:
	var left: float = game.missions.time_left(id)
	return "  %s" % game.missions.span(left) if left >= 0.0 else ""


func _journal_leaf(f: Rect2) -> void:
	var o := f.position + Vector2(36, 98)
	var rows := _journal()
	if rows.is_empty():
		passage(o, "No missions right now.", 520, 18, MUTE)
		return
	var h := pt(16) + 18.0
	var fits := int((f.size.y - 170) / (h + 4))
	at = clampi(at, 0, rows.size() - 1)
	top = clampi(top, maxi(0, at - fits + 1), at)
	var first: String = game.missions.followed().get("id", "")
	for i in mini(fits, rows.size() - top):
		var r: Dictionary = rows[i + top]
		var done: bool = game.missions.done(r.id)
		_row(i + top, Rect2(o.x, o.y + i * (h + 4), 390, h), r.title, "done" if done else (("TRACKED" if r.id == first else ("side" if r.get("side", false) else "main")) + _hurry(r.id)), done)
	var row: Dictionary = rows[at]
	var x := o.x + 432
	var wide := f.end.x - x - 40
	txt(Vector2(x, o.y + 28), row.title, 32, PAPER, SERIF)
	txt(Vector2(x, o.y + 54), "%s" % game.missions.acts[int(row.act) - 1].title, 14, GOLD, BOLD)
	var y := o.y + 74
	y += passage(Vector2(x, y), game.missions.said(row.why), wide, 17, PAPER) + 14
	if game.missions.doing(row.id):
		for c: Array in game.missions.clock(row.id):
			txt(Vector2(x, y + 14), c[0], 16, RED if c[1] else GOLD, BOLD)
			y += 26
		var to: Variant = game.find(game.missions.step_of(row.id).get("mark", {}))
		if to != null:
			txt(Vector2(x, y + 14), "%d m away" % int(game.player.global_position.distance_to(to)), 16, MUTE, BOLD)
			y += 26
		if row.id == first: txt(Vector2(x, y + 14), "Tracked: the map, the arrows and the marker lead you there.", 15, JADE, BOLD)
		else: rich(Vector2(x, y - 4), "Click or press Enter to track this mission.", wide, 15, JADE)
		y += 34
	var now := int(game.state.missions.at.get(row.id, 999))
	for i in row.steps.size():
		if i > now: break
		var s: Dictionary = row.steps[i]
		var past: bool = i < now
		diamond(Vector2(x + 6, y + 11), 4, JADE if past else GOLD, past)
		y += passage(Vector2(x + 22, y), game.missions.said(s.text), wide - 22, 16, MUTE if past else PAPER) + 6
		if not past and s.has("help"): y += rich(Vector2(x + 22, y), game.missions.said(s.help), wide - 22, 15, Color("d5dcda")) + 6


## Everybody with a name whom the player has met, and how things are between them.
func _friends() -> Array:
	return game.story.folk.filter(func(p: Dictionary) -> bool: return game.state.know(p.id + ".met") or game.state.bonds.has(p.id))


func _people(f: Rect2) -> void:
	var o := f.position + Vector2(36, 98)
	var rows := _friends()
	txt(Vector2(o.x, o.y + 24), game.legend.title(), 28, GOLD, SERIF)
	var words := ["Nobody here has a word for you.", "Something happened at Stone Ford that nobody can explain.", "They lower their voices for it, and then they smile.", "Nobody in office sleeps well under that mountain."]
	passage(Vector2(o.x, o.y + 36), words[game.legend.stage()], 390, 15, MUTE)
	for i in 2:
		var y := o.y + 96 + i * 26
		txt(Vector2(o.x, y), ["Feared", "Known"][i], 14, MUTE, BOLD)
		draw_rect(Rect2(o.x + 90, y - 9, 300, 6), Color(1, 1, 1, 0.08))
		draw_rect(Rect2(o.x + 90, y - 9, 300 * [game.legend.fear, game.legend.known][i], 6), [JADE, RED][i])
	var h := pt(16) + 18.0
	for i in rows.size():
		var p: Dictionary = rows[i]
		_row(i, Rect2(o.x, o.y + 150 + i * (h + 4), 390, h), p.name, _between(p.id), game.state.know(p.id + ".dead"))
	var x := o.x + 432
	var wide := f.end.x - x - 40
	txt(Vector2(x, o.y + 28), "How the wards think of you", 26, PAPER, SERIF)
	var y := o.y + 54
	for ward: String in game.state.trust:
		var t := int(game.state.trust[ward])
		txt(Vector2(x, y + 14), ward, 15, PAPER if state_known(ward) else Color(PAPER, 0.4), BOLD)
		for k in 7: diamond(Vector2(x + wide - 150 + k * 20, y + 9), 5, JADE if t > 0 else (RED if t < 0 else MUTE), k == t + 3)
		y += 28


func state_known(ward: String) -> bool:
	return game.state.found.has(ward)


func _between(id: String) -> String:
	if game.state.know(id + ".dead"): return "dead"
	if game.state.know("love." + id): return "together"
	var n := int(game.state.bonds.get(id, 0))
	return "" if n == 0 else ["knows you", "likes you", "trusts you", "close"][clampi(int((n - 1) / 2.0), 0, 3)]


func _six(f: Rect2) -> void:
	var o := f.position + Vector2(36, 98)
	var h := pt(16) + 26.0
	for i in 6:
		var n: Dictionary = game.story.court[i]
		var fate: String = game.state.fates.get(n.id, "")
		_row(i, Rect2(o.x, o.y + i * (h + 6), 330, h), n.name, fate if fate != "" else ("tracked" if game.state.tracked == n.id else ""), fate != "")
	at = clampi(at, 0, 5)
	var n: Dictionary = game.story.court[at]
	var x := o.x + 372
	var wide := f.end.x - x - 40
	var y := o.y
	txt(Vector2(x, y + 30), n.name, 37, PAPER, SERIF)
	txt(Vector2(x, y + 56), "%s,  %s" % [n.office, n.ward], 15, GOLD, BOLD)
	y += 78
	# All of it on one page: with much known and large text, a size smaller.
	var small := 1.0
	while small > 0.6 and y + _dossier(n, Vector2(x, y), wide, small, false) > f.end.y - 52: small -= 0.04
	_dossier(n, Vector2(x, y), wide, small, true)


## Writes what is known of someone, or only measures it.
func _dossier(n: Dictionary, p: Vector2, wide: float, small: float, ink: bool) -> float:
	_pen = p
	var put := func(text: String, size_: float, hue: Color, gap: float, font: Font = SANS) -> void:
		if ink: passage(_pen, text, wide, size_ * small, hue, font)
		_pen.y += passage_high(text, wide, size_ * small, font) + gap * small
	var fate: String = game.state.fates.get(n.id, "")
	if fate != "": put.call(n.fates[fate].city, 18, JADE, 16)
	for l: Dictionary in game.story.known(n.id): put.call(l.text, 16, PAPER, 7)
	if fate != "": return _pen.y - p.y
	_pen.y += 10
	if ink: rule(_pen, _pen + Vector2(wide, 0))
	_pen.y += 14
	var ways: Array = game.story.ways(n.id)
	for w: Dictionary in ways:
		put.call(w.title, 15, GOLD, 1, BOLD)
		put.call(w.text, 15, MUTE, 9)
	var left: int = n.ways.size() - ways.size()
	if left > 0: put.call("There %s." % ("is something you have not found out yet" if left == 1 else "are %d things you have not found out yet" % left), 14, Color(MUTE, 0.7), 0)
	return _pen.y - p.y


func _paper_list(f: Rect2) -> void:
	var o := f.position + Vector2(36, 98)
	_papers = game.state.papers.duplicate()
	_papers.reverse()
	if _papers.is_empty():
		passage(o, "Nothing yet. People here write everything down and leave it on desks.", 520, 18, MUTE)
		return
	var h := pt(16) + 18.0
	var fits := int((f.size.y - 170) / (h + 4))
	top = clampi(top, maxi(0, at - fits + 1), at)
	for i in mini(fits, _papers.size() - top): _row(i + top, Rect2(o.x, o.y + i * (h + 4), 390, h), game.story.papers[_papers[i + top]].title, "")
	var x := o.x + 432
	var wide := f.end.x - x - 40
	var doc: Dictionary = game.story.papers[_papers[clampi(at, 0, _papers.size() - 1)]]
	txt(Vector2(x, o.y + 28), doc.title, 30, PAPER, SERIF)
	passage(Vector2(x, o.y + 52), doc.text, wide, 17, PAPER)
