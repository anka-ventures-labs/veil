extends "res://ui/ink.gd"
## Any page that is a list of choices with something to read beside it. What
## the choices are is in pages.gd; here they are laid out, moved through,
## slid, and scrolled when there are more than fit.

const Pages := preload("res://ui/pages.gd")
const Controls := preload("res://game/controls.gd")
const Icons := preload("res://ui/icons.gd")
const ActCard := preload("res://ui/act_card.gd")
const Practice := preload("res://ui/practice.gd")
const Artifact := preload("res://ui/artifact.gd")
## Shorter words than those of the settings, where there is less room.
const SAID := {"reload": "Reload / heavy strike", "use": "Interact / finish / hold to carry", "run": "Run / steady aim", "takedown": "Grab / throw", "kill": "Quick knife cut", "zoom_in": "Zoom in / previous weapon", "zoom_out": "Zoom out / next weapon", "draw": "Draw / put away gun", "throw": "Quick throw (hold)", "aim": "Aim / guard", "counter": "Counter / hold guard", "fire": "Fire / throw / strike", "jump": "Jump / climb / dodge", "glass": "Binoculars / zoom"}

var kind := ""
var pages: RefCounted
var rows: Array[Dictionary] = []
var at := 0
var top := 0
## The action whose new key is awaited.
var catching := ""
var pending := ""
var _conflict := ""
var _buttons: Array[Rect2] = []
var _reset_notice := ""

var _boxes: Array[Rect2] = []
var _fits := 9
var _age := 0.0
var _side_high := 0.0
var _left := {}
var _dirty := true
var _draw_kind := ""
var _draw_at := -1
var _draw_top := -1
var _draw_catching := ""
var _draw_rows := -1
var _draw_size := Vector2.ZERO
var _draw_pad := false
var _draw_say := ""
var _draw_leaf := -1
var _talk_box := Rect2()
## The paper that is being read.
var art: Control = Artifact.new()


func pt(size_: float) -> int:
	if Controls.touch: return maxi(25, super.pt(size_))
	return super.pt(size_)


func _ready() -> void:
	# The name is drawn larger than any screen shows it.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.game = game
	art.hide()
	add_child(art)
	set_process(visible)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		set_process(visible)
		if visible:
			_dirty = true
			queue_redraw()
	elif what == NOTIFICATION_RESIZED:
		_dirty = true
		if visible: queue_redraw()


func open(what: String, was: String) -> void:
	if pages == null: pages = Pages.new(game)
	if kind != "": _left[kind] = at
	kind = what
	catching = ""
	pending = ""
	_reset_notice = ""
	pages.came_from(was)
	at = 0
	top = 0
	_age = 0.0
	_dirty = true
	art.top = 0.0
	refresh()
	# Ma points out the goods he promised. Do this once when the tray
	# opens, so buying or browsing never pulls the cursor away.
	if what == "trade":
		for i in rows.size():
			if rows[i].get("reserved", false):
				at = i
				top = maxi(0, i - 3)
				break
	if what in ["pause", "settings", "title", "practice", "controls", "keys"] and _left.has(what): at = clampi(_left[what], 0, rows.size() - 1)
	_step_to_live(1)


func refresh() -> void:
	rows = pages.rows(kind)
	at = clampi(at, 0, maxi(0, rows.size() - 1))
	_dirty = true
	queue_redraw()


func _process(dt: float) -> void:
	if not visible: return
	var before := _age
	_age += dt
	var animate := kind == "scene"
	if not animate and kind == "tale":
		if not game.telling.is_empty() and game.story.tales[game.telling.id].look == "storm":
			animate = true
		elif before < 0.9:
			animate = true
	elif not animate and kind == "epilogue" and before < 1.2:
		animate = true
	if animate:
		_dirty = false
		queue_redraw()
		return
	var say: String = game.talking.get("say", "") if kind == "talk" else ""
	var pleaf: int = pages.leaf if (kind == "epilogue" and pages != null) else -1
	if _dirty or kind != _draw_kind or at != _draw_at or top != _draw_top or catching != _draw_catching or rows.size() != _draw_rows or size != _draw_size or Controls.pad != _draw_pad or say != _draw_say or pleaf != _draw_leaf:
		_dirty = false
		_draw_kind = kind
		_draw_at = at
		_draw_top = top
		_draw_catching = catching
		_draw_rows = rows.size()
		_draw_size = size
		_draw_pad = Controls.pad
		_draw_say = say
		_draw_leaf = pleaf
		queue_redraw()


func live(i: int) -> bool:
	return i >= 0 and i < rows.size() and not rows[i].get("head", false)


func _step_to_live(way: int) -> void:
	for i in rows.size():
		if live(at): return
		at = posmod(at + way, rows.size())


func move(way: Vector2i) -> void:
	if rows.is_empty(): return
	if kind == "read":
		art.scroll(way.y)
	elif kind == "practice":
		at = Practice.beside(at, way)
		_dirty = true
		if visible: queue_redraw()
		game.cues.play("focus")
	elif way.y != 0:
		at = posmod(at + way.y, rows.size())
		_step_to_live(way.y)
		_dirty = true
		if visible: queue_redraw()
		game.cues.play("focus")
	elif way.x != 0 and rows[at].has("slide"):
		rows[at].slide.call(way.x)
		game.cues.play("focus")
		refresh()


func choose() -> void:
	if not live(at): return
	var row := rows[at]
	if row.get("off", false):
		game.cues.play("refuse")
		return
	game.cues.play("choose")
	if row.has("act"): row.act.call()
	elif row.has("slide"): row.slide.call(1)
	if visible: refresh()


func number(i: int) -> void:
	var n := -1
	for k in rows.size():
		if live(k): n += 1
		if n == i and live(k):
			at = k
			choose()
			return


func back() -> void:
	if catching != "":
		catching = ""
		pending = ""
		refresh()
		return
	pages.back(kind)


## The words on a sheet have just changed.
func aged() -> void:
	_age = 0.0
	refresh()


func turn_leaf(_way: int) -> void:
	pass


func let_go() -> void:
	pass


func wheel(way: int) -> void:
	if kind == "read":
		art.scroll(way)
		return
	if rows.size() <= _fits: return
	var next := clampi(at + way, 0, rows.size() - 1)
	while next >= 0 and next < rows.size() and not live(next): next += way
	if live(next):
		at = next
		top = clampi(top + way, 0, maxi(0, rows.size() - _fits))
		_dirty = true


func _hit(p: Vector2) -> int:
	for i in _boxes.size():
		if _boxes[i].has_point(p): return i + top
	return -1


func point(p: Vector2, _by: Vector2, held: bool) -> void:
	if catching != "": return
	var i := _hit(p)
	if live(i) and i != at:
		at = i
		_dirty = true
		if visible: queue_redraw()
		game.cues.play("focus")
	if held and live(i) and rows[i].has("level"): _slide_to(i, p)


func click(p: Vector2) -> void:
	if kind in ["keys", "controls"]:
		for k in _buttons.size():
			if not _buttons[k].has_point(p): continue
			if catching != "":
				if not pending.is_empty() and k == 0: _commit_key()
				else: back()
			elif k == 0: choose()
			else: reset_key(k == 2)
			return
		if catching != "": return
	var i := _hit(p)
	if not live(i): return
	at = i
	if rows[i].has("level"): _slide_to(i, p)
	else: choose()


func _slide_to(i: int, p: Vector2) -> void:
	var box := _boxes[i - top]
	rows[i].set_level.call(clampf(inverse_lerp(box.end.x - 190, box.end.x - 24, p.x), 0.0, 1.0))
	refresh()


func listen(action: String) -> void:
	catching = action
	_reset_notice = ""
	pending = ""
	_dirty = true


func reset_key(all: bool) -> void:
	if all:
		Controls.restore()
		_reset_notice = "All controls restored."
	else:
		var id: String = rows[at].id
		var moved := PackedStringArray()
		for word: String in Controls.ACTIONS[id][1] + Controls.ACTIONS[id][2]:
			for other: String in Controls.conflicts(id, word):
				moved.append("%s from %s" % [Controls.name_of(word), SAID.get(other, Controls.ACTIONS[other][0])])
		Controls.reset_action(id)
		_reset_notice = "Default controls restored for this action." if moved.is_empty() else "Restored. Moved " + ", ".join(moved) + "."
	game.settings.write(Controls)
	refresh()


func _commit_key() -> void:
	Controls.rebind(catching, Controls.event(pending))
	game.settings.write(Controls)
	pending = ""
	catching = ""
	refresh()


func catch(e: InputEvent) -> void:
	if e is InputEventMouseMotion or e.is_echo(): return
	var word := Controls.word_of(e)
	if word == "" or (not e.is_pressed() and not e is InputEventJoypadMotion): return
	if word in [Controls.ESCAPE, "pad:1", "pad:4"]:
		back()
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if _buttons.any(func(box: Rect2) -> bool: return box.has_point(e.position)):
			click(e.position)
			return
		if game.ui.close_box.has_point(e.position):
			back()
			return
	if pending != "":
		if word in ["pad:0", "key:4194309", "key:4194310"]: _commit_key()
		return
	pending = word
	var others := Controls.conflicts(catching, word)
	if others.is_empty(): _commit_key()
	else:
		_conflict = "%s is used for %s. Move it here? The old action will lose this binding." % [Controls.name_of(word), " and ".join(others.map(func(id: String) -> String: return SAID.get(id, Controls.ACTIONS[id][0])))]
		_dirty = true


# ------------------------------------------------------------------- drawing

func _draw() -> void:
	art.visible = kind == "read"
	if kind == "title": _title()
	elif kind in ["epilogue", "read"]: _sheet()
	elif kind == "tale": _tale()
	elif kind == "scene": _scene()
	elif kind == "talk": _talk()
	elif kind in ["controls", "keys"]: _controls()
	else: _panel()


## `tight`: rather than scroll, the rows stand closer, as far as they can.
func _list(x: float, y: float, wide: float, high: float, dark := false, tight := false) -> void:
	_boxes.clear()
	if kind == "talk":
		var gap := 6.0
		var heights: Array[float] = []
		for r: Dictionary in rows:
			var th := passage_high(r.label, wide - 38.0, 17, BOLD)
			heights.append(maxf(94. if Controls.touch else pt(17) + 22.0, th + 16.0))
		top = clampi(top, 0, maxi(0, rows.size() - 1))
		if at < top: top = at
		var cy := y
		_fits = 0
		for k in range(top, rows.size()):
			if _fits > 0 and cy + heights[k] > y + high: break
			_boxes.append(Rect2(x, cy, wide, heights[k]))
			_row(k, _boxes[-1], dark)
			cy += heights[k] + gap
			_fits += 1
		if at >= top + _fits and _fits > 0:
			top = clampi(at - _fits + 1, 0, maxi(0, rows.size() - 1))
			_dirty = true
		return
	var row_h := 94. if Controls.touch else pt(17) + 22.0
	var gap := 5.0
	if tight and rows.size() * (row_h + gap) > high:
		gap = 3.0
		row_h = maxf(pt(17) + 11.0, floorf(high / rows.size()) - gap)
	_fits = maxi(1, int(high / (row_h + gap)))
	if at < top: top = at
	if at >= top + _fits: top = at - _fits + 1
	top = clampi(top, 0, maxi(0, rows.size() - _fits))
	for k in mini(_fits, rows.size() - top):
		_boxes.append(Rect2(x, y + k * (row_h + gap), wide, row_h))
		_row(k + top, _boxes[k], dark)
	if rows.size() > _fits:
		var full := _fits * (row_h + gap) - gap
		var part := full * _fits / rows.size()
		draw_rect(Rect2(x + wide + 8, y, 2, full), Color(1, 1, 1, 0.08))
		draw_rect(Rect2(x + wide + 8, y + full * top / rows.size(), 2, part), GOLD)


## Every row at once, in columns, each high enough for a fingertip.
func _grid(from: int, many: int, across: int, box: Rect2, dark := false) -> void:
	var lines := ceili(float(many) / across)
	var high := minf(94., (box.size.y + 5.) / lines - 5.)
	var wide := (box.size.x - 14. * (across - 1)) / across
	for k in many:
		@warning_ignore("integer_division")
		_boxes[from + k] = Rect2(box.position + Vector2(k % across * (wide + 14.), k / across * (high + 5.)), Vector2(wide, high))
		# The picture runs behind the columns on the right.
		if dark: draw_rect(_boxes[from + k], Color(INK, 0.5))
		_row(from + k, _boxes[from + k], dark)


func _row(i: int, box: Rect2, dark := false) -> void:
	var row := rows[i]
	var x := box.position.x
	var base := box.position.y + box.size.y * 0.5 + pt(17) * 0.36
	if row.get("head", false):
		txt(Vector2(x + 2, base + 4), row.label, 14, GOLD, BOLD)
		rule(Vector2(x, box.end.y), box.end)
		return
	var on := i == at
	var off: bool = row.get("off", false)
	if on:
		draw_rect(box, Color("ecc47f") if not off else Color("5a564b"))
		draw_rect(Rect2(x - 6, box.position.y, 3, box.size.y), Color("da553a"))
	elif not dark: draw_rect(box, Color(1, 1, 1, 0.045))
	var ink := INK if on and not off else (Color(PAPER, 0.4) if off else PAPER)
	var in_by := 20.0
	if row.has("icon"):
		in_by = 58.0
		var where := Vector2(x + 32, box.position.y + box.size.y * 0.5)
		if row.icon in ["rounds", "pistol"]: Icons.rounds(self, where, 12, ink, row.icon == "pistol")
		else: Icons.draw(self, "bolt_ammo" if row.icon == "bolt" else row.icon, where, 12, ink)
	var avail := box.size.x - in_by - 18.0
	var note: String = row.get("note", "")
	# In half a line there may be no room for it. The side says it too.
	if Controls.touch and kind == "practice" and row.has("id"): note = ""
	elif (kind in ["practice", "credits"] or Controls.touch and kind == "title") and width(row.label, 17, BOLD) + width(note, 14, BOLD) + 16.0 > avail: note = ""
	if kind == "talk" or (not row.has("level") and note == "" and width(row.label, 17, BOLD) > avail):
		var th := passage_high(row.label, avail, 17, BOLD)
		passage(Vector2(x + in_by, box.position.y + maxf(6.0, (box.size.y - th) * 0.5)), row.label, avail, 17, ink, BOLD)
	else:
		txt(Vector2(x + in_by, base), row.label, 17, ink, BOLD)
	if row.has("level"):
		var a := Vector2(box.end.x - 190, box.position.y + box.size.y * 0.5)
		var b := Vector2(box.end.x - 24, a.y)
		draw_line(a, b, Color(ink, 0.35), 3.0)
		draw_line(a, a.lerp(b, row.level), ink, 3.0)
		draw_circle(a.lerp(b, row.level), 6, ink)
	elif note != "":
		if on and row.has("slide"): note = "‹  " + note + "  ›"
		txt(Vector2(box.end.x - 18, base), note, 14, ink if on else (Color(GOLD, 0.45) if off else GOLD), BOLD, 2)


## The practice rooms, all of them at once: how long a fight goes on and the
## moves on top, and the rooms below in two columns.
func _rooms(x: float, y: float, wide: float) -> void:
	top = 0
	_fits = rows.size()
	_boxes.resize(rows.size())
	if Controls.touch:
		_grid(12, 2, 2, Rect2(x, y, wide, 94.))
		txt(Vector2(x + 2, y + 94. + pt(14) + 9), "CHOOSE A ROOM", 14, GOLD, BOLD)
		_grid(0, 12, 3, Rect2(x, y + 94. + pt(14) + 22., wide, 391.))
		return
	var row_h := pt(17) + 22.0
	var half := (wide - 14.0) * 0.5
	for line in Practice.LINES.size():
		if line == 1:
			txt(Vector2(x + 2, y + pt(14) + 9), "CHOOSE A ROOM", 14, GOLD, BOLD)
			y += pt(14) + 22.0
		for column in 2:
			var i: int = Practice.LINES[line][column]
			_boxes[i] = Rect2(x + column * (half + 14.0), y, half, row_h)
			_row(i, _boxes[i])
		y += row_h + 5.0


func _title() -> void:
	fade(Rect2(0, 0, size.x * 0.72, size.y), Color(INK, 0.95), Color(INK, 0.0))
	fade(Rect2(0, size.y - 170, size.x, 170), Color(INK, 0.0), Color(INK, 0.8), false)
	var x := size.x * 0.073
	# Nothing is ever below the fold: with many rows the name moves up to make
	# room, and after that the rows stand closer together.
	var foot := size.y - 62.0
	var across := maxi(2, ceili(rows.size() / 4.))
	var up := clampf(ceili(float(rows.size()) / across) * 99. - (size.y - 504.), 0., 92.) if Controls.touch else clampf(rows.size() * (pt(17) + 27.0) - (foot - 458.0), 0.0, 76.0)
	draw_texture_rect(SEAL, Rect2(x, 104 - up, 38, 38), false)
	txt(Vector2(x + 54, 129 - up), "STONE FORD", 15, GOLD, BOLD)
	logo(Vector2(x - 6, 262 - up), 138)
	txt(Vector2(x, 326 - up), "in the Twelfth Year of Zhao", 46, PAPER, SERIF)
	draw_line(Vector2(x, 356 - up), Vector2(x + 175, 356 - up), GOLD)
	diamond(Vector2(x + 189, 356 - up), 6, GOLD, true)
	draw_line(Vector2(x + 203, 356 - up), Vector2(x + 378, 356 - up), GOLD)
	txt(Vector2(x, 398 - up), "Elite Delta Force sniper.", 18)
	txt(Vector2(x, 398 - up + pt(18) + 8), "Eleven centuries through time.", 18)
	var from := 458.0 - up + maxf(0.0, pt(18) - 18.0)
	if Controls.touch:
		top = 0
		_fits = rows.size()
		_boxes.resize(_fits)
		_grid(0, _fits, across, Rect2(x, from, across * 424. - 14., size.y - from - 42.), true)
		return
	_list(x, from, 390.0 * lerpf(1.0, scale_text(), 0.5), foot - from, true, true)
	_foot(Vector2(x, size.y - 34))


func _panel() -> void:
	if game.ui.tab >= 0:
		var frame := hub_frame()
		hub_header(frame)
		var o := frame.position + Vector2(38, 118)
		var left := frame.size.x * .53
		var high := frame.size.y - 188.
		_list(o.x, o.y, left, high)
		rule(o + Vector2(left + 32, 0), o + Vector2(left + 32, high))
		_side(o + Vector2(left + 64, 0), frame.size.x - left - 142)
		hub_foot(frame, "A   Select     B   Back" if Controls.pad else ("Tap to choose     Swipe to scroll" if Controls.touch else "Arrows   Move or adjust     Enter   Choose     Escape   Back"))
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.027, 0.055, 0.086, 0.62))
	# Under a thumb there is more to fit, and Back stands beside it.
	var wide := minf(1250., size.x - 2. * (maxf(0., Controls.notch) + 130.)) if Controls.touch else minf(1130.0, size.x - 80)
	# As tall as what is on it. The side is measured as it is drawn.
	var need := maxf(rows.size() * (99. if Controls.touch else pt(17) + 27.0) if kind != "practice" else Practice.LINES.size() * (pt(17) + 27.0) + pt(14) + 22.0, _side_high)
	var high := clampf(need + 216.0, 400.0, minf(750. if Controls.touch else 690.0, size.y - 60))
	if Controls.touch and kind == "practice": high = 750.
	var o := ((size - Vector2(wide, high)) * 0.5).round()
	draw_rect(Rect2(o, Vector2(wide, high)), Color(0.05, 0.085, 0.11, 0.97))
	draw_rect(Rect2(o, Vector2(wide, 2)), GOLD)
	draw_texture_rect(SEAL, Rect2(o + Vector2(44, 40), Vector2(36, 36)), false)
	txt(o + Vector2(98, 73), pages.title(kind), 38, PAPER, SERIF)
	txt(o + Vector2(wide - 44, 68), pages.corner(kind), 14, GOLD, BOLD, 2)
	rule(o + Vector2(44, 100), o + Vector2(wide - 44, 100))
	var side := wide * (0.3 if Controls.touch and kind == "practice" else 0.36)
	var body := Rect2(o + Vector2(44, 126), Vector2(wide - side - 128, high - 126 - 74))
	if kind == "practice": _rooms(body.position.x, body.position.y, body.size.x)
	else: _list(body.position.x, body.position.y, body.size.x, body.size.y)
	var x := o.x + wide - side - 44
	rule(Vector2(x - 22, o.y + 126), Vector2(x - 22, o.y + high - 70))
	var next_side := _side(Vector2(x, o.y + 126), side)
	if absf(next_side - _side_high) > 0.5:
		_side_high = next_side
		_dirty = true
	rule(o + Vector2(44, high - 58), o + Vector2(wide - 44, high - 58))
	_foot(o + Vector2(44, high - 26))


## Returns how far down it went.
func _side(p: Vector2, wide: float) -> float:
	var from := p.y
	for part: Dictionary in pages.side(kind, rows[at] if at < rows.size() else {}):
		if part.has("head"):
			txt(p + Vector2(0, pt(14)), part.head, 14, GOLD, BOLD)
			p.y += pt(14) + 16
		elif part.has("big"):
			p.y += passage(p, part.big, wide, 24, PAPER, SERIF) + 12
		elif part.has("text"):
			p.y += passage(p, part.text, wide, part.get("size", 17), part.get("ink", PAPER)) + 14
		elif part.has("pair"):
			txt(p + Vector2(0, pt(15)), part.pair[0], 15, MUTE)
			txt(p + Vector2(wide, pt(15)), part.pair[1], 15, PAPER, BOLD, 2)
			p.y += pt(15) + 12
	return p.y - from


## The editor and reference share one list, including the camera directions.
func _controls() -> void:
	var f := hub_frame()
	if Controls.touch and game.ui.tab < 0:
		var rim := maxf(0., Controls.notch)
		f = Rect2(rim + 124., 20., size.x - 2. * rim - 148., size.y - 40.)
	if game.ui.tab == 6: hub_header(f)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color("091017e5"))
		draw_rect(f, INK)
		txt(f.position + Vector2(38, 62), "Controls", 36, PAPER, SERIF)
	var o := f.position + Vector2(34, 164 if Controls.touch else 124)
	var w := f.size.x * .645
	var h := 98. if Controls.touch else maxf(47., pt(16) + 28.)
	var x := o.x + w + 48
	var side := f.end.x - x - 36
	_fits = maxi(1, int((f.size.y - 186.) / h))
	top = clampi(top, maxi(0, at - _fits + 1), mini(at, maxi(0, rows.size() - _fits)))
	_boxes.clear()
	_buttons.clear()
	for col in 3:
		txt(o + Vector2([16., w * .56, w * .825][col], -16), ["Action", "Keyboard" if Controls.touch and game.ui.tab < 0 else "Keyboard / mouse", "Gamepad"][col], 14, GOLD, BOLD)
	for i in range(top, mini(rows.size(), top + _fits)):
		var rect := Rect2(o + Vector2(0, (i - top) * h), Vector2(w, h - 4))
		_boxes.append(rect)
		var id: String = rows[i].id
		var ink := INK if i == at else PAPER
		draw_rect(rect, GOLD if i == at else Color("1a2a31"))
		var label: String = SAID.get(id, rows[i].label)
		for col in 3:
			var value := label
			if col > 0:
				value = " / ".join(Controls.words(id, col - 1).map(Controls.name_of))
				if value == "": value = "—"
			var sz := 16.
			var room: float = [w * .56 - 28, w * .265 - 12, w * .175 - 10][col]
			while sz > 10 and width(value, sz, BOLD) > room: sz -= 1
			txt(rect.position + Vector2([16., w * .56, w * .825][col], rect.size.y * .5 + pt(sz) * .34), fit_label(value, room, sz), sz, ink, BOLD)
	var span := h * _fits
	draw_rect(Rect2(o.x + w + 9, o.y, 3, span), RULE)
	draw_rect(Rect2(o.x + w + 9, o.y + span * top / rows.size(), 3, span * _fits / rows.size()), GOLD)
	var y := o.y
	txt(Vector2(x, y), "%d   /   %d" % [at + 1, rows.size()], 15, GOLD, BOLD)
	y += 22
	y += passage(Vector2(x, y), rows[at].label, side, 28, PAPER, SERIF) + 18
	var message := "Tap an action, then use a keyboard, mouse or gamepad." if Controls.touch else "Choose an action, then press a key, mouse button or gamepad control. Escape always opens the menu."
	var buttons := ["Change binding", "Reset action", "Reset all"]
	if catching != "":
		message = _conflict if pending != "" else "Press the new key, mouse button or gamepad control. Escape or B cancels."
		buttons = ["Move binding", "Cancel"] if pending != "" else ["Cancel"]
	y += passage(Vector2(x, y), message, side, 17, RED if pending != "" else MUTE) + 24
	for i in buttons.size():
		var rect := Rect2(x, y, side, 94 if Controls.touch else 48)
		_buttons.append(rect)
		draw_rect(rect, GOLD if i == 0 else Color("304247"))
		txt(rect.get_center() + Vector2(0, 6), buttons[i], 17, INK if i == 0 else PAPER, BOLD, 1)
		y += rect.size.y + 10
	if _reset_notice != "": passage(Vector2(x, y), _reset_notice, side, 15, JADE)
	var help := "A   Change     X   Reset action     Y   Reset all     B   Back" if Controls.pad else "Enter   Change     Delete   Reset action     Home   Reset all     Escape   Back"
	if Controls.touch and not Controls.pad: help = "Tap an action to change it     Swipe to scroll"
	if catching != "":
		help = "B   Cancel" if Controls.pad else "Escape   Cancel"
		if pending != "": help = ("A   Move binding     " if Controls.pad else "Enter   Move binding     ") + help
	if game.ui.tab == 6: hub_foot(f, help)
	else: txt(Vector2(o.x, f.end.y - 24), help, 15, MUTE, BOLD)


## Talk keeps to the lower part, so that the face stays in view.
func _talk() -> void:
	var said := Controls.expand(game.talking.get("say", ""))
	var speech := 21. * float(game.settings.of("subtitle_size"))
	var wide := minf(1130.0, size.x - 80)
	var half := wide * 0.5 - 66
	var list_h := 0.0
	for r: Dictionary in rows:
		list_h += maxf(94. if Controls.touch else pt(17) + 22.0, passage_high(r.label, half - 38.0, 17, BOLD) + 16.0) + 6.0
		while speech > 16. and passage_high(said, half, speech) > 390.: speech -= 1.
	var need := maxf(passage_high(said, half, speech), list_h)
	var high := clampf(need + 128.0, 230.0, minf(528.0, size.y - 120.0))
	var o := Vector2((size.x - wide) * 0.5, size.y - high - 26).round()
	_talk_box = Rect2(o, Vector2(wide, high))
	fade(Rect2(0, o.y - 120, size.x, size.y - o.y + 120), Color(INK, 0.0), Color(INK, 0.75), false)
	draw_rect(Rect2(o, Vector2(wide, high)), Color(0.05, 0.085, 0.11, 0.95))
	draw_rect(Rect2(o, Vector2(wide, 2)), GOLD)
	txt(o + Vector2(40, 52), pages.title(kind), 29, PAPER, SERIF)
	passage(o + Vector2(40, 74), said, half, speech, PAPER)
	_list(o.x + wide * 0.5 + 26, o.y + 34, half, high - 84)
	_foot(o + Vector2(40, high - 20))


func _foot(p: Vector2) -> void:
	var words := "Up and down to move     A to choose     B to go back" if Controls.pad else "Arrows or mouse to move     Enter to choose     Escape to go back"
	if kind in ["settings", "sound"]: words = words.replace("move  ", "move     Left and right to change  ")
	if Controls.touch and not Controls.pad:
		words = "Tap to choose     Swipe to scroll" if rows.size() > _fits else "Tap to choose"
		if kind in ["settings", "sound"]: words = "Tap or drag to adjust     Swipe to scroll"
	txt(p, words, 13, MUTE, BOLD)


## A sheet of paper: a document, or the last page of all.
func _sheet() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.035, 0.05, 0.98 if kind == "epilogue" else 0.72))
	_boxes.clear()
	if kind == "epilogue":
		var words: Array = pages.closing
		var k := clampi(pages.leaf, 0, words.size() - 1)
		var wide := minf(720.0, size.x - 120)
		var a := clampf(_age / 1.2, 0.0, 1.0)
		var high := passage_high(words[k], wide, 27, SERIF)
		passage(Vector2((size.x - wide) * 0.5, (size.y - high) * 0.45), words[k], wide, 27, Color(PAPER, a), SERIF)
		txt(Vector2(size.x * 0.5, size.y - 60), "%d of %d" % [k + 1, words.size()], 13, MUTE, BOLD, 1)
		_foot_middle("Go on")
		return
	# What it is called above, the thing itself, and below it what Eli thinks.
	var v := Artifact.view(game.story.papers[game.reading])
	var most := minf(980.0, size.x - 80)
	var y := 20.0
	txt(Vector2(size.x * 0.5, y + pt(27)), v.title, 27, PAPER, SERIF, 1)
	y += pt(27) + 12.0
	if v.about:
		draw_multiline_string(SANS, Vector2((size.x - most) * 0.5, y + SANS.get_ascent(pt(15))), v.about, HORIZONTAL_ALIGNMENT_CENTER, most, pt(15), -1, MUTE)
		y += passage_high(v.about, most, 15)
	y += 8.0
	var end := size.y - 60.0
	if v.eli:
		var s := 18.0
		while s > 14.0 and thought_high(v.eli, most, s) > size.y * 0.27: s -= 1.0
		var high := thought_high(v.eli, most, s)
		thought(Rect2((size.x - most) * 0.5, end - high, most, high), v.eli, s)
		end -= high + 6.0
	art.show_in(v, Rect2(20, y, size.x - 40, end - y))
	if art.most > 0.0: txt(Vector2(size.x - 40, size.y - 26), "Swipe to scroll" if Controls.touch and not Controls.pad else "Up and down to scroll", 13, MUTE, BOLD, 2)
	_foot_middle("Put it away")


## A page of the story: a voice in a storm, a line on black, the name of an act.
func _tale() -> void:
	_boxes.clear()
	if game.telling.is_empty(): return
	var tale: Dictionary = game.story.tales[game.telling.id]
	var line: Dictionary = tale.lines[mini(int(game.telling.at), tale.lines.size() - 1)]
	var a := clampf(_age / 0.9, 0.0, 1.0)
	if tale.look == "storm": _sand()
	else: draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.02, 0.028, 0.9 if tale.look == "act" else 1.0))
	var middle := Vector2(size.x * 0.5, size.y * 0.47)
	if tale.look == "act": ActCard.title(self, game.acts.row(tale.act), a)
	elif tale.look == "closed": ActCard.closed(self, game.acts.summary(tale.act), a)
	else:
		var wide := minf(760.0, size.x - 120)
		var high := passage_high(line.text, wide, 27, SERIF)
		if line.has("who"): txt(Vector2(middle.x - wide * 0.5, middle.y - high * 0.5 - 18), line.who, 16, Color(GOLD, a), BOLD)
		passage(Vector2(middle.x - wide * 0.5, middle.y - high * 0.5), line.text, wide, 27, Color(PAPER, a), SERIF)
	_foot_middle("Go on")


## Over a scene that is watched: bars, the words, and how to go on.
func _scene() -> void:
	var c: Node3D = game.cinema
	var bar: float = size.y * c.BAR * clampf(_age / 0.4, 0.0, 1.0)
	draw_rect(Rect2(0, 0, size.x, bar), Color.BLACK)
	draw_rect(Rect2(0, size.y - bar, size.x, bar), Color.BLACK)
	if c.black > 0.0: draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, clampf(c.black, 0.0, 1.0)))
	if c.title: _name_card()
	elif c.caption != "":
		var a := clampf(minf(c._time - 0.8, c._remaining(c.book[c.id].shots[c._shot]) - 0.4), 0.0, 1.0) if c.id != "" else 0.0
		var lines: PackedStringArray = c.caption.split("\n")
		var needed:float=width(lines[0],27,BOLD)
		if lines.size()>1: needed=maxf(needed,width(lines[1],19,BOLD))
		draw_rect(Rect2(55,bar+30,needed+54.,82.),Color(.012,.018,.023,.67*a))
		draw_rect(Rect2(64, bar + 42, 3, 56), Color(GOLD, a))
		txt(Vector2(82, bar + 66), lines[0], 27, Color(PAPER, a), BOLD, 0, true)
		if lines.size() > 1: txt(Vector2(82, bar + 92), lines[1], 19, Color(PAPER, a), BOLD, 0, true)
	_boxes.clear()
	_boxes.append(Rect2(Vector2.ZERO, size))
	if c.words != "" and game.settings.of("subtitles"):
		var wide := minf(1020.0, size.x - 124.)
		var speech := 25. * float(game.settings.of("subtitle_size"))
		var plate := _plate(c.words, c.speaker, bar)
		var y := plate.end.y - 9. - passage_high(c.words, wide, speech)
		draw_rect(plate, Color(.012,.018,.023,.81))
		if c.speaker != "": txt(Vector2(size.x*.5,y-7.),c.speaker,17,GOLD,BOLD,1)
		draw_multiline_string(SANS,Vector2((size.x-wide)*.5,y+SANS.get_ascent(pt(speech))), c.words, HORIZONTAL_ALIGNMENT_CENTER,wide,pt(speech),-1,PAPER)
	if Controls.touch and not Controls.pad:
		if c.asks() or _age < 8.:
			txt(Vector2(44, size.y - 23), "Tap Skip again to skip this scene" if c.asks() else "Tap to advance", 17, GOLD, BOLD)
		return
	var skip := "B" if Controls.pad else "Escape"
	if c.asks(): txt(Vector2(size.x - 40, size.y - bar * 0.4), "Press %s again to skip this scene" % skip, 15, GOLD, BOLD, 2)
	elif _age < 8.0: txt(Vector2(size.x - 40, size.y - bar * 0.4), "%s  next line      %s  skip scene" % ["A" if Controls.pad else "Enter", skip], 13, Color(MUTE, clampf(8.0 - _age, 0.0, 0.9)), BOLD, 2)


## What stands behind the words of a scene. Keep the dialogue clear against
## bright sand as well as in a dark kitchen. It grows for larger text.
func _plate(said: String, by: String, bar: float) -> Rect2:
	var wide := minf(1020.0, size.x - 124.)
	var speech := 25. * float(game.settings.of("subtitle_size"))
	var high := passage_high(said, wide, speech)
	var across := maxf(width(by, 17, BOLD), minf(wide, width(said, speech))) + 38.
	var y := size.y - maxf(58., bar * .82) - high
	var who := float(pt(17) + 8) if by != "" else 0.
	return Rect2((size.x - across) * .5, y - who - 9., across, high + who + 18.)


## What is written on the picture, or will be before it changes, for whoever
## wants to write something else there (intro.gd).
func taken() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if kind == "talk" and _talk_box.size.y > 0.: out.append(_talk_box)
	var c: Node3D = game.cinema
	if kind != "scene" or c.id == "": return out
	var s: Dictionary = c.book[c.id].shots[c._shot]
	var bar: float = size.y * c.BAR
	if game.settings.of("subtitles"):
		for line: Array in s.get("says", []): out.append(_plate(line[1], c._cast[line[0]].name if c._cast.has(line[0]) else "", bar))
	if c.caption != "": out.append(Rect2(55., bar + 30., maxf(width(c.caption.get_slice("\n", 0), 27, BOLD), width(c.caption.get_slice("\n", 1), 19, BOLD)) + 54., 82.))
	return out


## The name of the game, once, when the story has begun.
func _name_card() -> void:
	var c: Node3D = game.cinema
	var a := clampf(minf((c._time - 0.5) / 1.2, (c._long - c._time) / 0.8), 0.0, 1.0)
	var m := size * 0.5
	draw_texture_rect(SEAL, Rect2(m.x - 24, m.y - 176, 48, 48), false, Color(1, 1, 1, a))
	logo(Vector2(m.x, m.y + 6), 132, a, 1)
	txt(Vector2(m.x, m.y + 70), "in the Twelfth Year of Zhao", 44, Color(PAPER, a), SERIF, 1)
	draw_line(m + Vector2(-270 * a, 104), m + Vector2(270 * a, 104), Color(GOLD, a), 1.4)


## Blown sand: streaks that never stop, thick and brown.
func _sand() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("2a1c10"))
	for i in 9:
		var y := size.y * (0.5 + 0.5 * sin(_age * 0.7 + i * 1.9))
		fade(Rect2(0, y - 160, size.x, 160), Color("8a5a2c", 0.0), Color("8a5a2c", 0.10), false)
		fade(Rect2(0, y, size.x, 160), Color("8a5a2c", 0.10), Color("8a5a2c", 0.0), false)
	if game.settings.of("shake") <= 0.0: return
	for i in 260:
		var fast := 900.0 + float((i * 7919) % 1100)
		var x := fposmod(float((i * 104729) % 4093) * 0.71 + _age * fast, size.x + 300.0) - 150.0
		var y := fposmod(float((i * 15485863) % 2039) * 0.63 + sin(_age * 2.0 + i) * 14.0, size.y)
		draw_line(Vector2(x, y), Vector2(x - 40 - fast * 0.05, y - 5), Color(0.93, 0.74, 0.48, 0.05 + 0.10 * float(i % 5) / 5.0), 1.0 + float(i % 3))


func _foot_middle(words: String) -> void:
	var key := "A" if Controls.pad else ("Tap" if Controls.touch else "Enter")
	var w := keycap_wide(key, words)
	keycap(Vector2((size.x - w) * 0.5, size.y - 46), key, words)
	_boxes.append(Rect2(Vector2.ZERO, size))
