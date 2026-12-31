extends "res://ui/ink.gd"
## The road between the places: a chart of those he may go to, what the journey
## takes, and the button for it. And the card that stands on the screen while
## one is taken down and the next is put up.

const Places := preload("res://places/places.gd")
const Controls := preload("res://game/controls.gd")

var at := 0
## "places" or "journey".
var what := "places"
var _boxes: Array[Rect2] = []
var _go := Rect2()
var _time := 0.0
var _shown := 0.0
var _dirty := true
var _draw_what := ""
var _draw_at := -1
var _draw_shown := -1.0
var _draw_size := Vector2.ZERO
var _draw_pad := false
var _draw_to := ""


func _ready() -> void:
	set_process(visible)


func _notification(what_: int) -> void:
	if what_ == NOTIFICATION_VISIBILITY_CHANGED:
		set_process(visible)
		if visible:
			_dirty = true
			queue_redraw()
	elif what_ == NOTIFICATION_RESIZED:
		_dirty = true
		if visible: queue_redraw()


func open(to: String) -> void:
	what = to
	_time = 0.0
	_shown = 0.0
	if to == "places":
		var all: Array = game.travel.known()
		# The destination of the tracked job comes first, even on the
		# second journey out of Lingzhou when both roads are open.
		var job: Dictionary = game.missions.followed()
		var destination := Places.of(job) if not job.is_empty() else ""
		at = all.find(destination)
		if at < 0 or destination == game.travel.here():
			at = 0
			for i in all.size(): if all[i] != game.travel.here():
				at = i
				break
	_dirty = true
	queue_redraw()


func _process(dt: float) -> void:
	if not visible: return
	_time += dt
	if what == "journey":
		_shown = move_toward(_shown, float(game.travel.trip.get("done", 1.0)), dt * 0.7)
	var trip_to: String = game.travel.trip.get("to", "") if what == "journey" else ""
	if _dirty or what != _draw_what or at != _draw_at or _shown != _draw_shown or size != _draw_size or Controls.pad != _draw_pad or trip_to != _draw_to:
		_dirty = false
		_draw_what = what
		_draw_at = at
		_draw_shown = _shown
		_draw_size = size
		_draw_pad = Controls.pad
		_draw_to = trip_to
		queue_redraw()


# ------------------------------------------------------------------- the hands

func move(way: Vector2i) -> void:
	if what != "places": return
	at = posmod(at + (way.y if way.y != 0 else way.x), game.travel.known().size())
	_dirty = true
	if visible: queue_redraw()
	game.cues.play("focus")


func number(i: int) -> void:
	if what == "places" and i < game.travel.known().size():
		at = i
		_dirty = true
		if visible: queue_redraw()


func choose() -> void:
	if what != "places": return
	var to: String = game.travel.known()[at]
	if game.travel.refuses(to) != "" or to == game.travel.here():
		game.cues.play("refuse")
		return
	game.cues.play("choose")
	game.travel.go(to)


func back() -> void:
	if what == "places":
		if game.ui.travel_from_map: game.open_book(0)
		else: game.open("")


## What is said of the work he would leave behind here, or "".
func waiting() -> String:
	var left: bool = game.missions.under_way().any(func(r: Dictionary) -> bool: return game.missions.here(r.id))
	return "Active missions wait here until you return." if left else ""


func turn_leaf(_way: int) -> void: pass
func let_go() -> void: pass


func wheel(way: int) -> void: move(Vector2i(0, way))


func point(p: Vector2, _by: Vector2, _held: bool) -> void:
	for i in _boxes.size():
		if _boxes[i].has_point(p):
			if i != at:
				at = i
				_dirty = true
				if visible: queue_redraw()
			return


func click(p: Vector2) -> void:
	if what != "places": return
	if _go.has_point(p):
		choose()
		return
	for i in _boxes.size():
		if _boxes[i].has_point(p):
			if i != at:
				at = i
				_dirty = true
				if visible: queue_redraw()
			return


# --------------------------------------------------------------------- drawing

func _draw() -> void:
	if what == "journey": _card()
	else: _choice()


## Where a place lies on a chart drawn in `c`.
func _on(id: String, c: Rect2) -> Vector2:
	var q: Array = Places.row(id).travel.at
	return c.position + Vector2(q[0], q[1]) * c.size


## The road between two of them, never quite straight.
func _road(a: Vector2, b: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var side := (b - a).orthogonal() * 0.07
	for i in 41:
		var t := i / 40.0
		out.append(a.lerp(b, t) + side * (sin(t * PI * 2.0) + 0.35 * sin(t * PI * 5.0)))
	return out


func _chart(c: Rect2, ids: Array) -> void:
	draw_rect(c, Color("d9c7a0"))
	fade(Rect2(c.position, Vector2(c.size.x * 0.5, c.size.y)), Color(0.72, 0.55, 0.33, 0.5), Color(0.72, 0.55, 0.33, 0.0))
	# Hills in the east and north, as a brush would set them down, and dunes in the west.
	var brown := Color(0.32, 0.25, 0.18, 0.55)
	var inner := c.grow(-34)
	var spots := PackedVector2Array()
	spots.resize(ids.size())
	for k in ids.size(): spots[k] = _on(ids[k], c)
	for i in 26:
		var u := fposmod(i * 0.381966, 1.0)
		var v := fposmod(i * 0.754877, 1.0)
		var q := c.position + Vector2(u, v) * c.size
		if not inner.has_point(q): continue
		var too_close := false
		for sp: Vector2 in spots:
			if sp.distance_squared_to(q) < 4096.0:
				too_close = true
				break
		if too_close: continue
		if u > 0.5: draw_polyline(PackedVector2Array([q + Vector2(-15, 9), q + Vector2(-4, -9), q + Vector2(2, -2), q + Vector2(8, -13), q + Vector2(20, 9)]), brown, 2.0, true)
		else:
			draw_arc(q, 15, PI * 1.12, PI * 1.88, 12, brown, 1.8, true)
			draw_arc(q + Vector2(17, 5), 12, PI * 1.12, PI * 1.88, 12, Color(brown, 0.35), 1.6, true)
	draw_rect(c, Color(0.24, 0.18, 0.12), false, 3.0)
	draw_rect(c.grow(-7), Color(0.24, 0.18, 0.12, 0.6), false, 1.0)


func _dots(way: PackedVector2Array, hue: Color, share := 1.0) -> void:
	for i in range(0, int((way.size() - 1) * share), 2): draw_line(way[i], way[i + 1], hue, 3.0, true)


func _spot(q: Vector2, name_: String, hue: Color, big: bool) -> void:
	draw_rect(Rect2(q - Vector2(9, 9), Vector2(18, 18)), hue)
	draw_rect(Rect2(q - Vector2(9, 9), Vector2(18, 18)), Color(0.16, 0.11, 0.07), false, 2.0)
	for k in 3: draw_rect(Rect2(q + Vector2(-9 + k * 7, -13), Vector2(4, 4)), Color(0.16, 0.11, 0.07))
	if big: draw_arc(q, 21, 0, TAU, 32, Color("8f2f1c"), 3.0, true)
	txt(q + Vector2(0, 34), name_, 17, Color(0.14, 0.10, 0.06), BOLD, 1)


func _choice() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.027, 0.055, 0.086, 0.8))
	var wide := minf(1180.0, size.x - 60)
	var high := minf(660.0, size.y - 60)
	var f := Rect2(((size - Vector2(wide, high)) * 0.5).round(), Vector2(wide, high))
	draw_rect(f, Color("0c151b"))
	draw_rect(Rect2(f.position, Vector2(f.size.x, 2)), GOLD)
	txt(f.position + Vector2(36, 54), "Travel", 30, PAPER, SERIF)
	txt(Vector2(f.end.x - 36, f.position.y + 52), "Day %d    %s    %s" % [game.state.day, clock(game.state.hour), game.ward], 14, GOLD, BOLD, 2)
	var c := Rect2(f.position + Vector2(36, 82), Vector2(f.size.x * 0.6, f.size.y - 140))
	var ids: Array = game.travel.known()
	var here_: String = game.travel.here()
	at = clampi(at, 0, ids.size() - 1)
	_chart(c, ids)
	for i in range(1, ids.size()): _dots(_road(_on(ids[i - 1], c), _on(ids[i], c)), Color(0.45, 0.20, 0.12))
	_boxes.clear()
	for i in ids.size():
		var q := _on(ids[i], c)
		_spot(q, Places.row(ids[i]).name, Color("8f2f1c") if ids[i] == here_ else Color("b98a4a"), i == at)
		if ids[i] == here_: txt(q + Vector2(0, -22), "You are here", 13, Color("8f2f1c"), BOLD, 1)
		_boxes.append(Rect2(q - Vector2(70, 36), Vector2(140, 80)))
	var to: String = ids[at]
	var row: Dictionary = Places.row(to)
	var p := Vector2(c.end.x + 34, c.position.y)
	var room := f.end.x - 36 - p.x
	txt(p + Vector2(0, 28), row.name, 28, PAPER, SERIF)
	p.y += 46
	p.y += passage(p, row.words, room, 17, MUTE) + 18
	_go = Rect2()
	if to == here_:
		txt(p + Vector2(0, 20), "You are here.", 18, GOLD, BOLD)
	else:
		var long: float = game.travel.hours(to)
		var then: float = fposmod(game.state.hour + long, 24.0)
		var days := int((game.state.hour + long) / 24.0)
		txt(p + Vector2(0, 18), ("%d hours by boat" if game.travel.voyage(here_,to) else "%d hours by road") % roundi(long), 18, PAPER, BOLD)
		txt(p + Vector2(0, 44), "You arrive at %s%s" % [clock(then + 0.001), "" if days == 0 else ", tomorrow" if days == 1 else ", in %d days" % days], 16, MUTE)
		p.y += 60
		var left: String = waiting()
		if left != "": p.y += passage(p, left, room, 15, PAPER) + 14
		var horses: String = game.travel.leaving()
		if horses != "": p.y += passage(p, horses, room, 15, PAPER) + 14
		var why: String = game.travel.refuses(to)
		if why != "": p.y += passage(p, why, room, 17, RED, BOLD) + 14
		_go = Rect2(p, Vector2(room, 48))
		draw_rect(_go, Color(GOLD, 0.95) if why == "" else Color(1, 1, 1, 0.07))
		txt(_go.get_center() + Vector2(0, 7), "Travel to " + row.name, 19, INK if why == "" else MUTE, BOLD, 1)
	var more: String = "A  travel     B  close" if Controls.pad else "Arrow keys or click  choose     Enter  travel     Escape  close"
	txt(Vector2(f.position.x + 36, f.end.y - 24), more, 13, MUTE, BOLD)


## The journey, or the loading of a save that lies elsewhere.
func _card() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0c151b"))
	var trip: Dictionary = game.travel.trip
	if trip.is_empty(): return
	var c := Rect2(Vector2(size.x * 0.5 - minf(520.0, size.x * 0.4), size.y * 0.16), Vector2(minf(1040.0, size.x * 0.8), size.y * 0.52))
	var ids: Array = [trip.from, trip.to] if trip.from != "" else [trip.to]
	_chart(c, ids)
	if ids.size() > 1:
		var way := _road(_on(trip.from, c), _on(trip.to, c))
		_dots(way, Color(0.45, 0.20, 0.12, 0.35))
		_dots(way, Color(0.55, 0.16, 0.09), _shown)
		var q := way[clampi(int(_shown * (way.size() - 1)), 0, way.size() - 1)]
		draw_circle(q, 7.0, Color("8f2f1c"))
		draw_circle(q, 7.0, Color(0.14, 0.08, 0.05), false, 2.0, true)
	for id: String in ids: _spot(_on(id, c), Places.row(id).name, Color("b98a4a"), id == trip.to)
	var to: Dictionary = Places.row(trip.to)
	var y := c.end.y + 62
	var direction := "Sailing to " if game.travel.voyage(trip.from, trip.to) else "On the road to "
	txt(Vector2(size.x * 0.5, y), direction + to.name if trip.from != "" else to.name, 32, PAPER, SERIF, 1)
	if trip.from != "": txt(Vector2(size.x * 0.5, y + 34), "%d hours" % roundi(trip.hours), 18, MUTE, BOLD, 1)
	var bar := Rect2(size.x * 0.5 - 170, y + 58, 340, 4)
	draw_rect(bar, Color(PAPER, 0.18))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _shown, 4)), GOLD)
