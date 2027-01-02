extends "res://ui/ink.gd"
## What is on the screen while playing. Each thing shows when it changes or
## matters and then goes.

const Book := preload("res://people/v25/repertoire.gd")
const Controls := preload("res://game/controls.gd")
const Stealth := preload("res://ui/stealth.gd")
const Icons := preload("res://ui/icons.gd")
const ActCard := preload("res://ui/act_card.gd")
const Trouble := preload("res://ui/trouble.gd")
const Minimap := preload("res://ui/minimap.gd")
const Beacon := preload("res://game/beacon.gd")
const Mobile := preload("res://game/mobile.gd")
const Batch := preload("res://ui/canvas_batch.gd")
## The small map: how far from the edges, and how large.
var chart := Rect2(40, 62, 248, 168)
var _prompt_top := 0.
var _scale_seen := -1.
var _touch_seen := false
## How far the touch buttons reach in from the right edge, from ui/touch.gd.
var _thumbs := 0.
## Where the prompts stand now, so that a finger can press them: [Rect2, action].
var prompts: Array = []
const POINTS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const GOODS := ["coin", "timber", "salvage", "medicine"]
## Lessons that belong in a fight. Any other waits until it is over.
const FOR_FIGHT := ["fight", "grab", "block", "counter", "finish", "saddle_fight", "drag", "reload", "hurt"]
## What the strip along the bottom gives up first where it is too long.
const LESSER := ["Lessons", "Walk", "Finish", "Weapons", "Cut", "Run", "Inventory"]
const _WHEEL_NAMES := {"": "Empty hands", "rifle": "Rifle", "pistol": "Pistol", "knife": "Knife", "sword": "Sword", "spear": "Spear", "crossbow": "Crossbow", "flash": "Flashbangs", "smoke": "Smoke grenades", "stone": "Stones", "cracker": "Firecrackers", "thunder": "Powder charge"}
const _HEAL_NAMES := {"bun": "Eat a bun", "ration": "Eat a ration", "medicine": "Use medicine", "medkit": "Use a med kit"}

var _until := {}
var _was := {}
var _time := 0.0
var _ward := ""
var _hits: Array[Dictionary] = []
var _fallen := 0.0
var _meter := 0.0
var _chart := Minimap.new()
var _goods_text := ""
## How white the flash has left everything.
var _white := 0.0
## Somebody is after him, close by: as it was when this picture was begun.
var _hot := false
## How far down the middle of the top is taken. One thing under the other, in this
## order: the boss, the time that runs out, the compass, a notice, what he overhears.
## With a boss or a clock there is no compass.
var _slot := 0.0
## How much of the bottom right corner the weapon in his hands takes.
var _corner := 0.0
# Per-session text & layout caches (zero visual difference).
var _w_cache := {}
var _w_scale := 1.0
var _text_seen := -1.
var _ph_cache := {}
var _rh_cache := {}
var _rh_pad := false
var _rh_ch_hash := 0
var _clock_day := -1
var _clock_min := -1
var _clock_curfew := false
var _clock_text := ""
var _strip_raw: Array = []
var _strip_left := -1.0
var _strip_right := -1.0
var _strip_mid_x := -1.0
var _strip_ts := -1.0
var _strip_rows: Array = []
var _strip_lbl_w: PackedFloat32Array = PackedFloat32Array()
var _strip_x := 0.0
var _strip_w := 0.0
var _strip_gap := 22.0
var _bino_size := Vector2.ZERO
var _bino_halves := PackedFloat32Array()
var _shown_foes: Array = []
var _tri3 := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _last_r_which := ""
var _last_r_cnt := -1
var _last_r_spare := -1
var _last_r_armed := false
var _last_t_kind := ""
var _last_t_cnt := -1
var _frame_target: Dictionary = {}
var _frame_objects: Array = []
var _idle_accum := 0.0
var _anim_accum := 0.0
var _hud_pos := Vector3.INF
var _hud_yaw := INF
var _hud_pitch := INF
var _hud_size := Vector2.ZERO
var _hit_poly := PackedVector2Array()
var _wheel_ring := PackedVector2Array()
var _throw_pts := PackedVector2Array()
var _throw_chev := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _obj_cache_time := -9.0
var _obj_cache_key := ""
var _obj_cache: Dictionary = {}
var _b := Batch.new()
var _batching := false
var _q_txt: Array = []
var _q_mtxt: Array = []


func _ready() -> void:
	_chart.game = game
	add_child(_chart)
	resized.connect(_layout)
	_layout()
	set_process(visible)


func pt(size_: float) -> int:
	return maxi(25, super.pt(size_)) if Controls.touch else super.pt(size_)


func scale_text() -> float:
	return _w_scale


func _layout() -> void:
	_scale_seen = game.settings.of("hud_size")
	_touch_seen = Controls.touch
	_text_seen = game.settings.of("text")
	_w_scale = clampf(super.scale_text() * _scale_seen, .85, 1.35)
	_w_cache.clear()
	_ph_cache.clear()
	_rh_cache.clear()
	_obj_cache_key = ""
	var span := (Vector2(248, 168) * _scale_seen).round()
	var inset := Controls.side(size.x, 40.) if Controls.touch else 40.
	var bottom := size.y - 26. - span.y if Controls.touch else 66.
	chart = Rect2(Vector2(inset, bottom), span)
	_chart.position = Vector2(inset, size.y - bottom - span.y)
	_chart.size = span


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		set_process(visible)
		if visible:
			var want_map := _with_map()
			if _chart.visible != want_map: _chart.visible = want_map
			queue_redraw()
		elif _chart.visible:
			_chart.visible = false


func width(s: String, size_: float, font: Font = SANS) -> float:
	var ps := pt(size_)
	var fid := 0 if font == SANS else (1 if font == BOLD else (2 if font == SERIF else -1))
	if fid < 0:
		return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, ps).x
	var bucket_key := (fid << 10) | ps
	var bucket: Dictionary
	if _w_cache.has(bucket_key):
		bucket = _w_cache[bucket_key]
		if bucket.has(s):
			return bucket[s]
	else:
		bucket = {}
		_w_cache[bucket_key] = bucket
	if bucket.size() > 512:
		bucket.clear()
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, ps).x
	bucket[s] = w
	return w


func txt(at: Vector2, s: String, size_ := 16.0, c := PAPER, font: Font = SANS, align := 0, shade := false) -> void:
	if s.is_empty(): return
	var ps := pt(size_)
	var p := at if align == 0 else at - Vector2(width(s, size_, font) * align * 0.5, 0.0)
	if _batching:
		_q_txt.append([font, p, s, ps, c, shade])
		return
	if shade: draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, ps, 5, Color(0.02, 0.03, 0.04, 0.6 * c.a))
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, ps, c)


func passage(at: Vector2, s: String, wide: float, size_ := 17.0, c := PAPER, font: Font = SANS) -> float:
	if not s.is_empty():
		var ps := pt(size_)
		var p := at + Vector2(0, font.get_ascent(ps))
		if _batching: _q_mtxt.append([font, p, s, HORIZONTAL_ALIGNMENT_LEFT, wide, ps, c])
		else: draw_multiline_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, wide, ps, -1, c)
	return passage_high(s, wide, size_, font)


func _mtxt(font: Font, pos: Vector2, s: String, align: HorizontalAlignment, wide: float, ps: int, c: Color) -> void:
	if s.is_empty(): return
	if _batching: _q_mtxt.append([font, pos, s, align, wide, ps, c])
	else: draw_multiline_string(font, pos, s, align, wide, ps, -1, c)


func _fill_rect(r: Rect2, c: Color) -> void:
	if _batching: _b.rect(r, c)
	else: draw_rect(r, c)


func _rect_out(r: Rect2, c: Color, w := 2.0) -> void:
	if _batching: _b.rect_outline(r, c, w)
	else: draw_rect(r, c, false, w)


func fade(area: Rect2, from: Color, to: Color, across := true) -> void:
	if area.size.x <= 0.0 or area.size.y <= 0.0: return
	if _batching: _b.fade(area, from, to, across)
	else: super.fade(area, from, to, across)


func diamond(at: Vector2, r: float, c: Color, fill := false) -> void:
	if _batching: _b.diamond(at, r, c, fill, 1.6)
	else: super.diamond(at, r, c, fill)


func horseshoe(at: Vector2, r: float, c: Color) -> void:
	if _batching: _b.horseshoe(at, r, c, INK)
	else: super.horseshoe(at, r, c)


func _circ(at: Vector2, r: float, c: Color, segs := 16) -> void:
	if _batching: _b.circle(at, r, c, segs)
	else: draw_circle(at, r, c)


func _arc(at: Vector2, r: float, a0: float, a1: float, segs: int, c: Color, w := 2.0) -> void:
	if _batching: _b.arc(at, r, a0, a1, segs, c, w)
	else: draw_arc(at, r, a0, a1, segs, c, w, true)


func _line(a: Vector2, b: Vector2, c: Color, w := 2.0) -> void:
	if _batching: _b.line(a, b, c, w)
	else: draw_line(a, b, c, w, true)


func _pline(pts: PackedVector2Array, c: Color, w := 2.0) -> void:
	if _batching: _b.polyline(pts, c, w)
	else: draw_polyline(pts, c, w, true)


func _tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	if _batching: _b.tri(a, b, c, col)
	else:
		_tri3[0] = a; _tri3[1] = b; _tri3[2] = c
		draw_colored_polygon(_tri3, col)


func _status_icon(id: String, at: Vector2, r: float, c: Color) -> void:
	if not _batching:
		Icons.draw(self, id, at, r, c)
		return
	match id:
		"heart":
			const H := [Vector2(0.0, 0.72), Vector2(-0.72, 0.0), Vector2(-0.72, -0.32), Vector2(-0.52, -0.56), Vector2(-0.24, -0.56),
				Vector2(0.0, -0.30), Vector2(0.24, -0.56), Vector2(0.52, -0.56), Vector2(0.72, -0.32), Vector2(0.72, 0.0)]
			var mid := at + Vector2(0.0, -0.05) * r
			for i in H.size(): _b.tri(mid, at + H[i] * r, at + H[(i + 1) % H.size()] * r, c)
		"bolt":
			var p0 := at + Vector2(0.12, -0.85) * r
			var p1 := at + Vector2(-0.52, 0.12) * r
			var p2 := at + Vector2(-0.06, 0.12) * r
			var p3 := at + Vector2(-0.16, 0.85) * r
			var p4 := at + Vector2(0.52, -0.18) * r
			var p5 := at + Vector2(0.06, -0.18) * r
			_b.tri(p0, p1, p5, c); _b.tri(p1, p2, p5, c); _b.tri(p2, p4, p5, c); _b.tri(p2, p3, p4, c)
		"energy":
			_b.circle(at, 0.44 * r, c, 16)
			for i in 8:
				var dir := Vector2.from_angle(i * TAU / 8.0)
				_b.line(at + dir * 0.62 * r, at + dir * 0.90 * r, c, 0.14 * r)


func _flush() -> void:
	_b.flush(get_canvas_item())
	if _q_txt.is_empty() and _q_mtxt.is_empty(): return
	var fonts := [BOLD, SERIF, SANS]
	for f: Font in fonts:
		for row: Array in _q_txt:
			if row[0] == f and row[5]:
				draw_string_outline(f, row[1], row[2], HORIZONTAL_ALIGNMENT_LEFT, -1, row[3], 5, Color(0.02, 0.03, 0.04, 0.6 * row[4].a))
	for row: Array in _q_txt:
		if not (row[0] in fonts) and row[5]:
			draw_string_outline(row[0], row[1], row[2], HORIZONTAL_ALIGNMENT_LEFT, -1, row[3], 5, Color(0.02, 0.03, 0.04, 0.6 * row[4].a))
	for f: Font in fonts:
		for row: Array in _q_txt:
			if row[0] == f:
				draw_string(f, row[1], row[2], HORIZONTAL_ALIGNMENT_LEFT, -1, row[3], row[4])
		for row: Array in _q_mtxt:
			if row[0] == f:
				draw_multiline_string(f, row[1], row[2], row[3], row[4], row[5], -1, row[6])
	for row: Array in _q_txt:
		if not (row[0] in fonts):
			draw_string(row[0], row[1], row[2], HORIZONTAL_ALIGNMENT_LEFT, -1, row[3], row[4])
	for row: Array in _q_mtxt:
		if not (row[0] in fonts):
			draw_multiline_string(row[0], row[1], row[2], row[3], row[4], row[5], -1, row[6])
	_q_txt.clear()
	_q_mtxt.clear()


func passage_high(s: String, wide: float, size_ := 17.0, font: Font = SANS) -> float:
	var ps := pt(size_)
	var fid := 0 if font == SANS else (1 if font == BOLD else (2 if font == SERIF else -1))
	if fid < 0:
		return font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, wide, ps).y
	var bkey := (fid << 20) | (ps << 11) | clampi(roundi(wide), 0, 2047)
	var bucket: Dictionary
	if _ph_cache.has(bkey):
		bucket = _ph_cache[bkey]
		if bucket.has(s):
			return bucket[s]
	else:
		if _ph_cache.size() > 64: _ph_cache.clear()
		bucket = {}
		_ph_cache[bkey] = bucket
	if bucket.size() > 128: bucket.clear()
	var h := font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, wide, ps).y
	bucket[s] = h
	return h


func rich_high(s: String, wide: float, size_ := 18.0) -> float:
	var ch_hash := 0 if Controls.changed.is_empty() else Controls.changed.hash()
	if Controls.pad != _rh_pad or ch_hash != _rh_ch_hash:
		_rh_pad = Controls.pad
		_rh_ch_hash = ch_hash
		_rh_cache.clear()
	var ps := pt(size_)
	var bkey := (ps << 12) | clampi(roundi(wide), 0, 4095)
	var bucket: Dictionary
	if _rh_cache.has(bkey):
		bucket = _rh_cache[bkey]
		if bucket.has(s):
			return bucket[s]
	else:
		if _rh_cache.size() > 64: _rh_cache.clear()
		bucket = {}
		_rh_cache[bkey] = bucket
	if bucket.size() > 128: bucket.clear()
	var h := rich(Vector2.ZERO, s, wide, size_, PAPER, false)
	bucket[s] = h
	return h


## How strongly to draw something that was last touched at some time.
func _show(what: String, hold := 4.0) -> float:
	return clampf((float(_until.get(what, -9.0)) + hold - _time) / 0.8, 0.0, 1.0)


func _touch(what: String, value: Variant) -> void:
	if not _was.has(what) or _was[what] != value: _until[what] = _time
	_was[what] = value


func enter(ward: String) -> void:
	_ward = ward
	_until.ward = _time


func objective() -> void:
	_until.objective = _time


## A few words in the middle, for a moment, about what has just happened to him.
func tell(words: String, bad := true) -> void:
	_until.tell = _time
	_was.tell = words
	_was.tell_bad = bad


func whistled(heard: int) -> void:
	_until.whistle = _time
	_was.whistle = heard


func dazzle(much: float) -> void:
	_white = maxf(_white, much * 1.6)


## Seconds that a hit is shown for.
const HIT_SHOWN := 2.2


func struck(from: Vector3) -> void:
	var by: Node3D = null
	if from != Vector3.INF:
		for g: Node3D in game.watch.guards:
			if is_instance_valid(g) and g.up() and g.global_position.distance_to(from) < 1.4: by = g
	_hits.append({"from": from, "at": _time, "much": game.player.hurt_by, "who": by})


## Which way somebody is on the screen: up is ahead of the camera, right is right.
func way_to(at: Vector3) -> float:
	var d: Vector3 = at - game.player.global_position
	return atan2(d.z, d.x) + game.view.global_basis.get_euler().y


## A blow or a bolt has told, and from there: the edge of the picture on that
## side goes red, and a broad mark with a point stands round the middle until he
## has had time to turn. It turns with the camera.
func _hit(mid: Vector2, h: Dictionary, k: float) -> void:
	var angle := way_to(h.from)
	var way := Vector2.from_angle(angle)
	var much := clampf(h.much / 30.0, 0.45, 1.3)
	var a := smoothstep(0.0, 0.45, k)
	var red := Color(0.75, 0.05, 0.03, 0.62 * a * k * much)
	var none := Color(red, 0.0)
	var deep := Vector2(size.x * 0.26, size.y * 0.34)
	if way.x > 0.38: fade(Rect2(size.x - deep.x, 0, deep.x, size.y), none, Color(red, red.a * way.x))
	if way.x < -0.38: fade(Rect2(0, 0, deep.x, size.y), Color(red, -red.a * way.x), none)
	if way.y > 0.38: fade(Rect2(0, size.y - deep.y, size.x, deep.y), none, Color(red, red.a * way.y), false)
	if way.y < -0.38: fade(Rect2(0, 0, size.x, deep.y), Color(red, -red.a * way.y), none, false)
	var r := 196.0 + 26.0 * smoothstep(0.86, 1.0, k)
	var half := 0.42 * much
	# Thick in the middle and thin at the ends, on black, so that it reads on any ground.
	if _hit_poly.size() != 50: _hit_poly.resize(50)
	for pass_: Array in [[Color(0, 0, 0, 0.5 * a), 7.0], [Color(1.0, 0.20, 0.12, a), 0.0]]:
		var pad: float = pass_[1]
		var span: float = half + pad * 0.004
		for i in 25:
			var t := i / 24.0 * 2.0 - 1.0
			var thick: float = (20.0 * much * (1.0 - t * t) + 2.0 + pad) * 0.5
			var dir := Vector2.from_angle(angle + t * span)
			_hit_poly[i] = mid + dir * (r + thick)
			_hit_poly[49 - i] = mid + dir * (r - thick)
		if _batching:
			for i in 24:
				_b.tri(_hit_poly[i], _hit_poly[i + 1], _hit_poly[49 - i], pass_[0])
				_b.tri(_hit_poly[i + 1], _hit_poly[48 - i], _hit_poly[49 - i], pass_[0])
		else:
			draw_colored_polygon(_hit_poly, pass_[0])
	var tip := mid + way * (r + 34.0 * much)
	var side := way.orthogonal() * 13.0 * much
	_tri(tip, mid + way * (r + 12.0 * much) + side, mid + way * (r + 12.0 * much) - side, Color(1.0, 0.20, 0.12, a))
	# Who it was, if he stands in the picture.
	if is_instance_valid(h.who) and h.who.is_inside_tree() and h.who.up():
		# In a close fight the marker can cross the camera before the attacker does.
		var head: Vector3 = h.who.eye() + Vector3.UP * 0.62
		if game.view.is_position_behind(head): return
		var q: Vector2 = game.view.unproject_position(head)
		if not q.is_finite() or not Rect2(Vector2.ZERO, size).grow(20.0).has_point(q): return
		_tri(q + Vector2(-15, -20), q + Vector2(15, -20), q + Vector2(0, 2), Color(INK, 0.8 * a))
		_tri(q + Vector2(-11, -17), q + Vector2(11, -17), q + Vector2(0, -2), Color(1.0, 0.20, 0.12, a))


## Those who are about to strike or shoot and cannot be seen: at the edge of the
## picture, before it lands.
func _behind() -> void:
	if game.player.gone: return
	var frame := Rect2(Vector2(40, 40), size - Vector2(80, 80))
	for g: Node3D in game.watch.guards:
		_behind_one(g, frame)
	for g: Node3D in game.brawls.fighters:
		_behind_one(g, frame)


func _behind_one(g: Node3D, frame: Rect2) -> void:
	if not is_instance_valid(g) or not g.up() or g.striking < 0.0 or g.away > 80.0: return
	var at: Vector3 = g.eye()
	if not game.view.is_position_behind(at) and frame.has_point(game.view.unproject_position(at)): return
	var whole: float = g.tell_length()
	var near := clampf(1.0 - g.striking / whole, 0.0, 1.0)
	var way := Vector2.from_angle(way_to(g.global_position))
	var room := size * 0.5 - Vector2(120, 130)
	var q := beside(size * 0.5 + way * minf(room.x / maxf(absf(way.x), 0.001), room.y / maxf(absf(way.y), 0.001)), 60.0)
	var big := 24.0 + 7.0 * near
	_circ(q, big + 4.0, Color(INK, 0.8), 24)
	var warning := Color(1.0, 0.20, 0.12) if g.using_bow() else _tell_colour(g)
	_circ(q, big, Color(warning, 0.55 + 0.45 * near), 24)
	_arc(q, big + 5.0, -PI * 0.5, -PI * 0.5 + TAU * near, 32, PAPER, 3.0)
	var side := way.orthogonal() * 10.0
	_tri(q + way * (big + 20.0), q + way * (big + 6.0) + side, q + way * (big + 6.0) - side, warning)
	txt(q + Vector2(0, 10), "!", 28, INK, BOLD, 1)
	var prompt := "Dodge" if g.red else ("Counter" if game.fight.can_counter() else "Hold")
	if g == game.fight.cue:
		prompt += "  " + Controls.hint("jump" if g.red else "counter")
		_press(Rect2(q - Vector2(70., 60.), Vector2(140., 140.)), "jump" if g.red else "counter")
	txt(q + Vector2(0, big + 24.0), "Crossbow, %d m" % roundi(g.away) if g.using_bow() else prompt, 15, PAPER, BOLD, 1, true)


func fall() -> void:
	_fallen = _time


func reset() -> void:
	_hits.clear()
	_was.clear()
	_until.clear()
	_fallen = 0.0
	_white = 0.0
	_meter = 0.0
	_ward = ""
	boxes.clear()
	_boxes_now.clear()
	_labels.clear()
	_strip_raw.clear()
	_clock_day = -1
	_last_r_cnt = -1
	_last_t_cnt = -1
	_hud_pos = Vector3.INF
	_hud_yaw = INF
	_hud_pitch = INF
	_obj_cache_time = -9.0
	_obj_cache_key = ""


func _hud_animated() -> bool:
	if not _hits.is_empty() or _white > 0.0: return true
	var p: Node3D = game.player
	if p.gone or p.armed or p.scoped or p.holding or p.drawn or p.doing != "" or game.glass_up > 0 or game.wheel_up: return true
	if game.sparring or game.yard.live() or game.bolts.lesson.live() or _studying(): return true
	var f: Node = game.fight
	if f.hot() or f.on() or f.busy() or f.strain > 0.02 or f.flow >= 2 or f.charge > 0 or f.cue != null or f.clinched(): return true
	if game.throwing.aiming or game.watch.heat().level > 0 or game.ford.clock() >= 0.0: return true
	if not game.guide.cards.is_empty(): return true
	if not game.notices.is_empty() and game.notices[0].left <= 0.55: return true
	if not game.spoken.is_empty():
		for s: Dictionary in game.spoken:
			if s.left <= 0.55: return true
	if not game.lessons.row.is_empty() and (game.lessons.age < 0.35 or game.lessons.over >= 0.0): return true
	if game.state.health < game.state.full() * 0.3: return true
	var ward_age := _time - float(_until.get("ward", -99.0))
	if (ward_age >= 0.0 and ward_age < 0.95) or (ward_age >= 4.15 and ward_age <= 5.1): return true
	var tell_age := _time - float(_until.get("tell", -99.0))
	if tell_age >= 0.45 and tell_age <= 1.4: return true
	var bag_age := _time - float(_until.get("bag", -99.0))
	if bag_age >= 4.15 and bag_age <= 5.1: return true
	if _time - float(_until.get("whistle", -99.0)) < 1.45: return true
	if _time - float(_until.get("objective", -99.0)) < 6.05: return true
	if not game.brawls.fighters.is_empty() or game.brawls.marked != null: return true
	return false


func _process(dt: float) -> void:
	if not visible: return
	if _scale_seen != game.settings.of("hud_size") or _text_seen != game.settings.of("text") or Controls.touch != _touch_seen:
		_layout()
		queue_redraw()
	_time += dt
	# A lesson that is held back does not grow old, or it would count as learnt
	# without ever having been seen.
	if not _teaches() and game.lessons.over < 0.0: game.lessons.age = 0.0
	if _white > 0.0: _white = maxf(0.0, _white - dt * 0.38)
	var want_map := _with_map()
	if _chart.visible != want_map: _chart.visible = want_map
	if _hud_animated():
		_idle_accum = 0.0
		if Mobile.on() and _white <= 0.0 and _hits.is_empty():
			_anim_accum += dt
			if _anim_accum < 0.04: return
			_anim_accum = 0.0
		queue_redraw()
		return
	var p: Node3D = game.player
	var pos: Vector3 = p.global_position
	var yaw: float = p.yaw
	var pitch: float = p.pitch
	if size != _hud_size or pos.distance_squared_to(_hud_pos) > 0.0001 or absf(yaw - _hud_yaw) > 0.0004 or absf(pitch - _hud_pitch) > 0.0004:
		_hud_size = size
		_hud_pos = pos
		_hud_yaw = yaw
		_hud_pitch = pitch
		_idle_accum = 0.0
		queue_redraw()
		return
	_idle_accum += dt
	if _idle_accum >= 0.10:
		_idle_accum = 0.0
		# Text, nearby actors and prompt availability can change while standing still.
		queue_redraw()


# First seconds of play. Let the offer of a bowl and the first
# conversation share the room. Moving away, danger, or another
# interaction restores every navigational aid immediately.
func _at_table() -> bool:
	if not game.missions or game.missions.step_of("warm_room").get("id","") != "rise": return false
	if game.fight.locked or game.watch.hunted() or game.wheel_up: return false
	var p: Node3D = game.player
	if p.armed or p.drawn or p.crouched or p.holding or p.gone or game.glass_up > 0: return false
	if game.throwing.aiming or game.fight.striking() or game.fight.clinched(): return false
	var use: Dictionary = game.reach.use
	return not use.is_empty() and use.get("label","").begins_with("Speak to") and game.reach.wanted(use)


func _with_map() -> bool:
	return visible and not _at_table() and not game.sparring and not game.yard.live() and not game.bolts.lesson.live() and not _studying() and game.settings.of("minimap") and not game.player.gone and game.rifle.glass() <= 0.5 and game.glass_up == 0


## The boxes on the screen, as they stood in the last picture. A marker at the edge
## keeps out of them.
var boxes: Array[Rect2] = []
var _boxes_now: Array[Rect2] = []


func box(r: Rect2) -> void:
	_boxes_now.append(r)


## The words beside markers that are in this picture already.
var _labels: Array[Rect2] = []


## The nearest place for a marker that no box covers, towards the middle, and
## clear of the words of every other marker. It is taken from then on.
func beside(p: Vector2, room := 46.0) -> Vector2:
	if Controls.touch:
		# Off-screen witnesses carry a two-line label below the pointer.
		# Keep the entire callout on the inside of the thumb controls.
		var safe := Controls.side(size.x, 20.)
		if p.y > size.y - 500.:
			p.x = clampf(p.x, safe + 370., size.x - safe - maxf(480., _thumbs))
	for r: Rect2 in boxes:
		if r.grow(room).has_point(p): p.x = r.end.x + room if r.get_center().x < size.x * 0.5 else r.position.x - room
	# A marker, its arrow, and the words over or under it.
	var ts := scale_text()
	var own := Rect2(-66.0 * ts, -34.0, 132.0 * ts, 74.0 + pt(17))
	var way := 1.0 if p.y < size.y * 0.5 else -1.0
	var n := _labels.size()
	for i in 6:
		var cand := Rect2(p + own.position, own.size)
		var hit := -1
		for j in n:
			if _labels[j].intersects(cand):
				hit = j
				break
		if hit < 0: break
		p.y = _labels[hit].end.y - own.position.y + 2.0 if way > 0.0 else _labels[hit].position.y - own.end.y - 2.0
	_labels.append(Rect2(p + own.position, own.size))
	return p


## The nearest place for words over or under a marker in the picture, moved by so much at a time.
func _spare(r: Rect2, step: float) -> Rect2:
	var n := _labels.size()
	for i in 5:
		var overlaps := false
		for j in n:
			if _labels[j].intersects(r):
				overlaps = true
				break
		if not overlaps: break
		r.position.y += step
	_labels.append(r)
	return r


## The names that trouble.gd will write over people in the picture, so that the
## distance to the goal is not written across them.
func _name_labels() -> void:
	_labels.clear()
	var room := Rect2(80, 150, size.x - 160, size.y - 420)
	var view: Camera3D = game.view
	var line_h := float(pt(15))
	for w: Node3D in game.watch.tellers():
		if w.away < 70.0: _push_name_label(w, "Witness", room, view, line_h)
	var one: Dictionary = game.encounters.marked()
	if not one.is_empty(): _push_name_label(one.who, one.name, room, view, line_h)
	for o: Node3D in _frame_objects:
		if o.get("away") != null and o.away < 160.0: _push_name_label(o, "", room, view, line_h)


func _push_name_label(who: Node3D, label: String, room: Rect2, view: Camera3D, line_h: float) -> void:
	var at: Vector3 = who.eye() + Vector3(0, 0.75, 0)
	if view.is_position_behind(at): return
	var q: Vector2 = view.unproject_position(at)
	if not room.has_point(q): return
	var w := width("%s  %d m" % [label, roundi(who.away)], 15, BOLD) + 12.0
	_labels.append(Rect2(q.x - w * 0.5, q.y - 34.0 - line_h, w, line_h + 40.0))


## How far it is, and how much higher or lower when that is another floor.
## `at` is the middle of the line the words stand on.
func _distance(at: Vector2, metres: float, up: float, size_: float) -> void:
	var words := "%d m" % roundi(metres)
	var way := Beacon.storey(up)
	if way == 0:
		txt(at, words, size_, PAPER, BOLD, 1, true)
		return
	var more := "%d m %s" % [roundi(absf(up)), "up" if way > 0 else "down"]
	var r := pt(size_) * 0.36
	var a := width(words, size_, BOLD)
	var wide := a + r * 2.0 + 20.0 + width(more, size_, BOLD)
	var x := clampf(at.x - wide * 0.5, 10.0, size.x - wide - 10.0)
	var hue: Color = Beacon.ABOVE if way > 0 else Beacon.BELOW
	txt(Vector2(x, at.y), words, size_, PAPER, BOLD, 0, true)
	var c := Vector2(x + a + 13.0 + r, at.y - pt(size_) * 0.36)
	var k0 := r + 3.0
	_tri(c + Vector2(0, -k0 * way), c + Vector2(k0, k0 * 0.8 * way), c + Vector2(-k0, k0 * 0.8 * way), INK)
	_tri(c + Vector2(0, -r * way), c + Vector2(r, r * 0.8 * way), c + Vector2(-r, r * 0.8 * way), hue)
	txt(Vector2(c.x + r + 7.0, at.y), more, size_, hue, BOLD, 0, true)


func _distance_wide(metres: float, up: float, size_: float) -> float:
	var wide := width("%d m" % roundi(metres), size_, BOLD)
	if Beacon.storey(up) != 0: wide += pt(size_) * 0.72 + 20.0 + width("%d m down" % roundi(absf(up)), size_, BOLD)
	return wide


## Something as wide as this at the usual size of the words, a little wider with larger ones.
func _grown(wide: float) -> float:
	return maxf(wide * lerpf(1.0, scale_text(), 0.35), 468. if Controls.touch else 0.)


## How far from the sides things stand. Past the notch of a phone.
func _rim() -> float:
	return Controls.side(size.x, 40.) if Controls.touch else 40.


## How wide a thing in the middle may be and still stand clear of the tracker.
func _aisle() -> float:
	return size.x - 2.0 * (_rim() + _grown(336.0) + 16.0)


## Keep the street visible in the endurance round. A circle means a
## counter, a diamond means a dodge. Neither depends on colour alone.
func _pressure_round() -> void:
	var f: Node = game.fight
	var rim := _rim()
	var remaining: int = game.round_left()
	var skip_tells: bool = f._finisher and f.safe()
	if not skip_tells:
		for g: Node3D in game.watch.guards:
			_pressure_tell(f, g)
		for g: Node3D in game.brawls.fighters:
			_pressure_tell(f, g)
	fade(Rect2(0, 0, size.x, 122), Color(INK, 0.66), Color(INK, 0.0), false)
	txt(Vector2(rim, 63), "%02d" % f.flow, 42, PAPER, SERIF, 0, true)
	txt(Vector2(rim + 13 + width("%02d" % f.flow, 42, SERIF), 58), "COMBO", 15, GOLD, BOLD, 0, true)
	var count := "%02d" % (game.ring.beaten if game.ring else remaining)
	var label := "ENDLESS   ·   BEATEN" if game.ring else ("PARTNER" if game._duel else ("BRAWLERS" if game._pub else "GUARDS"))
	txt(Vector2(size.x - rim, 63), count, 42, PAPER, SERIF, 2, true)
	txt(Vector2(size.x - rim - 13 - width(count, 42, SERIF), 58), label, 15, PAPER, BOLD, 2, true)
	for i in f.FULL:
		_fill_rect(Rect2(rim + 1 + i * 15.5, 75, 12, 4), GOLD if i < f.charge else Color(INK, 0.52))
	fade(Rect2(0, size.y - 114, size.x, 114), Color(INK, 0.0), Color(INK, 0.57), false)
	var health: float = game.state.health / game.state.full()
	_fill_rect(Rect2(rim, size.y - 44, 124, 5), Color(INK, 0.52))
	_fill_rect(Rect2(rim, size.y - 44, 124 * health, 5), JADE if health > 0.3 else RED)
	_fill_rect(Rect2(rim, size.y - 36, 124 * game.player.stamina, 3), PAPER)
	_harm(size * 0.5)
	if game.wheel_up:
		_flush()
		_batching = false
		_wheel(size * 0.5)
		_batching = true
		return
	var shown := _show("tell", 1.1)
	if remaining == 0 and not game.ring:
		if not game.view.showing_finish():
			txt(Vector2(size.x * 0.5, 62), "%s   Fight again      %s   Results" % [("A" if Controls.pad else ("Restart" if Controls.touch else "Enter")), Controls.hint("pause")], 22, PAPER, BOLD, 1, true)
			_press(Rect2(size.x * .5 - 330., 20., 330., 70.), "_again")
			_press(Rect2(size.x * .5, 20., 330., 70.), "pause")
	elif shown > 0.0 and _was.has("tell") and (_was.tell_bad or _was.tell in ["Perfect", "Counter", "Perfect counter", "Perfect dodge", "Slipped the bolt", "Riposte"] or _was.tell.begins_with("Guard up")):
		txt(Vector2(size.x * 0.5, 62), _was.tell, 24, Color(PAPER, shown), BOLD, 1, true)
	elif game._weapon_room != "" and game.settings.of("strip") and remaining > 0:
		var prompt := _weapon_hint(f)
		if prompt != "":
			var points := 19
			while points > 12 and width(prompt, points, BOLD) > size.x - 532.: points -= 1
			txt(Vector2(size.x * .5, 62), prompt, points, GOLD, BOLD, 1, true)
	if game.player.armed: return
	if game.settings.of("strip"):
		if not Controls.touch: _practice_keys()
		# Keep move names out of the fight itself. Only a confirmed hit
		# can change this label, including when the next action is queued.
		if f.flow > 0 and Book.TITLES.has(f.landed_form):
			var alpha := 1.0 - smoothstep(.71, 1.2, game.state.elapsed - f.hit_at)
			txt(Vector2(rim + 1, 88 + pt(18)), Book.TITLES[f.landed_form], 18, Color(PAPER, alpha), BOLD, 0, true)
	if not _defence_prompt() and remaining > 0:
		if f.clinched():
			_throw_hint()
		elif f.reply_to():
			_combat_key("fire", "Riposte", JADE)
		else:
			var ready: Node3D = f.open()
			if ready: _combat_key("use", _ending(ready), GOLD)


func _ending(target: Node3D) -> String:
	var arm: String = game.player.wields
	if Book.ARMED.has(arm): return arm.capitalize() + " finish"
	if game.blade(): return "Kill" if game.sparring else "Kill him"
	if not game.player.person._flow: return "Finish"
	return Book.TITLES[game.fight.finish_form(target)]


func _pressure_tell(f: Node, g: Node3D) -> void:
	if not is_instance_valid(g) or not g.up(): return
	if g.striking < 0.0 or g.using_bow() or g.away > 3.25: return
	var head: Vector3 = (g.person.head() if g.person._flow else g.eye()) + Vector3.UP * .416
	if g.person._flow and g._attack_form in ["hammer", "overhand", "cut", "cleave", "high_lance"]:
		head.y = maxf(head.y, g.person.limb("R Hand").y + .287)
	var q: Vector2 = game.view.unproject_position(head)
	var half := size * 0.5
	var margin := half - Vector2(88, 113)
	var edge: bool = game.view.is_position_behind(head) or not Rect2(half - margin, margin * 2.0).has_point(q)
	var colour := _tell_colour(g)
	if edge:
		var way := Vector2.from_angle(way_to(g.global_position))
		q = half + way * minf(margin.x / maxf(absf(way.x), 0.001), margin.y / maxf(absf(way.y), 0.001))
		var side := way.orthogonal() * 7.0
		_tri(q + way * 40.0, q + way * 29.0 + side, q + way * 29.0 - side, colour)
	var left := clampf(g.striking / g.tell_length(), 0.0, 1.0)
	# The small tell only forecasts an attack. Reveal the bound key on
	# the first actionable frame, next to the person who owns the turn.
	var ready: bool = g == f.cue
	var radius := 15.0 + 9.0 * left
	if ready:
		var key := Controls.hint("jump" if g.red else "counter")
		var w := maxf(36., width(key, 20, BOLD) + 22.)
		var h := pt(20) + 14.
		q.x = clampf(q.x, w * .5 + 7., size.x - w * .5 - 7.)
		var cap := Rect2(q - Vector2(w, h) * .5, Vector2(w, h))
		_press(cap.grow(30.), "jump" if g.red else "counter")
		_fill_rect(cap.grow(3.), INK)
		_fill_rect(cap, colour)
		txt(q + Vector2(0., pt(20) * .356), key, 20, INK, BOLD, 1)
		var tip := Vector2(q.x, cap.end.y + 13.)
		_tri(tip, tip + Vector2(-8, -9), tip + Vector2(8, -9), colour)
	elif g.red:
		diamond(q, radius + 5, Color(INK, 0.88), true)
		diamond(q, radius + 2, colour)
		txt(q + Vector2(0, 7), "!", 20, colour, BOLD, 1)
	else:
		_circ(q, radius + 2.0, Color(INK, 0.82), 24)
		_arc(q, radius, -PI * 0.5, TAU * left - PI * 0.5, 32, colour, 3.0)
		diamond(q, 6.0, colour, true)


## Keep the input in one place even if the attacker crosses the camera.
## Count down only the part of the wind-up where the button works.
func _defence_prompt() -> bool:
	if game.bolts.can_slip():
		_combat_key("jump","Slip bolt",GOLD,clampf(game.bolts.eta/game.bolts.cue.first,.0,1.))
		return true
	var g: Node3D = game.fight.cue
	if not is_instance_valid(g) or not g.up() or g.striking < 0.0: return false
	var duration: float = game.fight.EVADE_WINDOW if g.red else g.PARRY
	_combat_key("jump" if g.red else "counter", "Dodge" if g.red else ("Counter" if game.fight.can_counter() else "Hold to guard"), RED if g.red else _tell_colour(g), clampf(g.striking / duration, 0.0, 1.0))
	return true


func _combat_key(action: String, verb: String, colour: Color, left := -1.0) -> void:
	var key := Controls.hint(action)
	var cap := maxf(58.0, width(key, 24, BOLD) + 32.0)
	var wide := cap + width(verb, 25, BOLD) + 58.0
	var high := pt(25) + 41.0
	var at := Vector2((size.x - wide) * 0.5, size.y * 0.78 - high * 0.5).round()
	if game.sparring and not Controls.touch:
		var safe := size.y - (77.0 if game.settings.of("strip") else 34.0)
		if left < 0.0:
			# A finisher is optional. Keep its invitation at the side so
			# the planted foot remains visible in a low two-shot.
			at = Vector2(size.x - wide - 36., safe - high).round()
		else:
			at.y = roundf(safe - high)
	var plate := Rect2(at, Vector2(wide, high))
	_press(plate.grow(14.), action)
	_fill_rect(plate.grow(2), Color(INK, 0.55))
	_fill_rect(plate, Color(INK, 0.94))
	_fill_rect(Rect2(at + Vector2(10, 9), Vector2(cap, high - 22)), colour)
	var y := at.y + high * 0.5 - 2.0
	txt(Vector2(at.x + 10 + cap * 0.5, y + pt(24) * 0.36), key, 24, INK, BOLD, 1)
	txt(Vector2(at.x + cap + 29, y + pt(25) * 0.36), verb, 25, PAPER, BOLD)
	if left >= 0.0:
		_fill_rect(Rect2(at + Vector2(0, high - 4), Vector2(wide, 4)), RULE)
		_fill_rect(Rect2(at + Vector2(0, high - 4), Vector2(wide * left, 4)), colour)


## Only the weapon rooms coach the opening sequence. Actions in the
## guide and here use the same binding as a live fight.
func _weapon_hint(f: Node) -> String:
	var light := Controls.hint("fire")
	var heavy := Controls.hint("reload")
	if f.clinched() or f.cue or f._finisher: return ""
	if game._weapon_room=="bolts":
		if game.bolts.can_slip(): return ""
		for g:Node3D in game.watch.guards:
			if not is_instance_valid(g) or not g.up():continue
			if g.away<3.4:return "%s   Strike" % light
			if g._reload>0. and game.bolts.slips>0:return "Move in   ·   %s   Strike" % light
			return "Wait for release   ·   %s   Slip" % Controls.hint("jump")
		return ""
	if game._weapon_room == "disarm":
		for g in game.watch.guards:
			if not is_instance_valid(g) or not g.up(): continue
			if not g._bare: return "%s   Grab his wrist" % Controls.hint("takedown")
			if g.weapon_taken and game.blade(): return "%s   Strike with the %s" % [light, game.in_hand()]
			return ("A   Try again" if Controls.pad else ("Restart   Try again" if Controls.touch else "Enter   Try again")) if not game.ring else "Beat him to try again"
		return ""
	if game.in_hand() != game._weapon_room:
		return "%s   Choose %s" % [Controls.hint("wheel"), game._weapon_room]
	match game._weapon_room:
		"knife": return "%s  then  %s    Short elbow" % [light, heavy]
		"sword": return "%s  ×2  then  %s    Two swords" % [light, heavy]
		"spear": return "%s   Thrust far, shaft up close" % light
	return ""


## The same grip timer drives the planted stance, input and prompt.
## A short arc ends at the first wall, person or edge in the throw.
func _throw_hint() -> void:
	var f: Node = game.fight
	var trace: Dictionary = f.throw_preview
	var tone := GOLD
	var label := "Throw"
	if not trace.is_empty():
		var start: Vector3 = trace.start + Vector3.UP * .13
		var end: Vector3 = trace.end + Vector3.UP * .13
		var view: Camera3D = game.view
		if is_instance_valid(trace.actor):
			tone = JADE
			label = "Throw into fighter"
		elif trace.wall:
			label = "Throw at barrier"
		var points := PackedVector2Array()
		for i in 13:
			var u := i / 12.0
			var point := start.lerp(end, u) + Vector3.UP * (.79 * u * (1.0 - u))
			if view.is_position_behind(point): break
			points.append(view.unproject_position(point))
		if points.size() == 13:
			var tip := points[-1]
			var forward := (tip - points[0]).normalized()
			if tip.distance_to(points[0]) > 25.:
				_pline(points, Color(INK, .75), 7.)
				_pline(points, tone, 3.)
				var wings := forward.orthogonal() * 10.
				var chevron := PackedVector2Array([tip - forward * 14. + wings, tip, tip - forward * 14. - wings])
				_pline(chevron, INK, 9.)
				_pline(chevron, tone, 4.)
			_circ(tip, 5., INK)
			_circ(tip, 3., tone)
	if f.snatch.ready(f):
		_combat_key("use", "Catch " + f.snatch.item, JADE, f.snatch.left / f.snatch.WINDOW)
		return
	if f.release_to_throw(): label = "Release to throw"
	_combat_key("takedown", label + "   ·   " + Controls.movement() + " to aim", tone, f._grip_left / f.GRIP_WINDOW)


func _practice_keys() -> void:
	var trapped: bool = game.fight.clinched()
	var pairs := [[Controls.hint("fire"), "Elbow" if trapped else ("Hip throw" if game.fight.hip_ready() else "Strike")], [Controls.hint("reload"), "Knee" if trapped else "Heavy"],
		[Controls.hint("kill"), "Cut"], [Controls.hint("takedown"), ("Release to throw" if game.fight.release_to_throw() else "Throw") if trapped else "Grab"],
		[Controls.hint("counter"), "Counter / hold guard"], [Controls.hint("jump"), "Dodge"]]
	if game.blade() and not trapped:
		pairs[0][1] = {"knife": "Knife", "sword": "Sword", "spear": "Spear"}[game.in_hand()]
		pairs[3][1] = "Stow + grab"
	if game.reach.grab.on():
		pairs = [[Controls.hint("fire"), "Knock out"], [Controls.hint("kill"), "Kill"], [Controls.hint("takedown"), "Throw"], [Controls.hint("jump"), "Release"]]
	var wide := 0.0
	for pair: Array in pairs: wide += keycap_wide(pair[0], pair[1])
	var gap := clampf((size.x - 365.0 - wide) / (pairs.size() - 1), 8.0, 24.0)
	wide += gap * (pairs.size() - 1)
	var x := (size.x - wide) * 0.5
	var y := size.y - 62.0
	var scale_row := clampf((size.x - 374.)/(wide + 26.), .62, 1.)
	if scale_row < 1.:
		_flush()
		draw_set_transform(Vector2(size.x*.5, y) * (1.-scale_row), 0., Vector2.ONE * scale_row)
	_fill_rect(Rect2(x - 13, y - 5, wide + 26, pt(14) + 22), Color(INK, 0.72))
	for pair: Array in pairs:
		x += keycap(Vector2(x, y), pair[0], pair[1]) + gap
	if scale_row < 1.:
		_flush()
		draw_set_transform(Vector2.ZERO, 0., Vector2.ONE)


func _tell_colour(g: Node3D) -> Color:
	if g.red: return Color("ff563f")
	return GOLD if g.striking <= game.fight.PERFECT else Color("86dafb")


# A safe lesson has one instruction and one partner. No map, notices,
# wanted level, weapon offers or mission cards across the actors.
func _spar_lesson() -> void:
	var y: RefCounted = game.yard
	var mid := size * .5
	fade(Rect2(0,0,size.x,160),Color(INK,.62),Color(INK,0.),false)
	fade(Rect2(0,size.y-170,size.x,170),Color(INK,0.),Color(INK,.64),false)
	var range_lesson:bool=game.bolts.lesson.live()
	var info: Array = game.bolts.lesson.hint() if range_lesson else y.coach()
	var origin := Vector2(42,40)
	var line := 19.
	var w := minf(size.x*.47,maxf(width(info[0],16,BOLD),width(info[1],line)) + 46.)
	var wide := w-42.
	var h := rich_high(info[1],wide,line)+75.
	_fill_rect(Rect2(origin,Vector2(w,h)),Color(INK,.91))
	txt(origin+Vector2(20,31),info[0],16,GOLD,BOLD)
	rich(origin+Vector2(20,46),info[1],wide,line,PAPER)
	var n := maxi(1,int(info[3]))
	var span := w / n
	for i in n:
		_fill_rect(Rect2(origin.x+span*i,origin.y+h-4.,span-2.,4.),GOLD if i==int(info[2]) else (JADE if i<int(info[2]) else RULE))
	if range_lesson:
		_defence_prompt()
		return
	if y.topic in ["guard","balance","break","close","elbow"] and y._exit<=0.:
		var top:Vector2=origin+Vector2(0,h+9.)
		var them:bool=y.topic in ["break","close"]
		var full:float=(1. if y.topic=="close" or y.partner.staggered>0. else y.partner.sway) if them else game.fight.strain
		var words: String="Wei’s balance" if them else "Your balance"
		if y.topic=="elbow":
			words="Connected strikes"
			full=clampf(float(game.fight.flow)/2.,0.,1.)
		_fill_rect(Rect2(top,Vector2(w,49)),Color(INK,.89))
		txt(top+Vector2(16,23),words,16,PAPER,BOLD)
		_fill_rect(Rect2(top+Vector2(16,31),Vector2(w-32.,6)),RULE)
		_fill_rect(Rect2(top+Vector2(16,31),Vector2((w-32.)*full,6)),GOLD if full<=.66 else (JADE if them or y.topic=="elbow" else RED))
	var response:float=_show("tell",.92)
	if response>.0 and _was.get("tell","") not in ["","Perfect","Riposte"]:
		txt(Vector2(mid.x,size.y-65.),_was.tell,20,Color(GOLD,response),BOLD,1,true)
	_behind()
	if _defence_prompt(): return
	if game.fight.clinched() or game.fight.snatch.ready(game.fight):
		_throw_hint()
	elif y._exit<=.0:
		var next:Array=y.cue()
		if not next.is_empty(): _combat_key(next[0],next[1],PAPER if next[0]=="fire" else GOLD)


func _studying() -> bool:
	return game.training.on() or not game.fight.drill.is_empty() and not game.watch.hunted() and game.brawls.fighters.is_empty()


func _draw() -> void:
	prompts.clear()
	_hot = false
	_prompt_top = size.y - 104.
	_corner = 0.0
	_slot = 40.0
	_batching = true
	_b.clear()
	_q_txt.clear()
	_q_mtxt.clear()
	if game.training and not game.player.gone and _studying():
		boxes.clear()
		_boxes_now.clear()
		if game.training.on(): _breath()
		else: _drill(size*.5)
		_flush()
		_batching = false
		return
	if game.yard and (game.yard.live() or game.bolts.lesson.live()) and not game.player.gone:
		boxes.clear()
		_boxes_now.clear()
		_spar_lesson()
		_flush()
		_batching = false
		return
	if game.sparring and not game.player.gone:
		_pressure_round()
		_flush()
		_batching = false
		return
	if _at_table():
		boxes.clear()
		_boxes_now.clear()
		var centre := size * .5
		fade(Rect2(0, size.y - 264, size.x, 264), Color(INK, 0.), Color(INK, .66), false)
		_prompts(centre, game.player)
		var lesson: RefCounted = game.lessons
		if not lesson.row.is_empty() and lesson.row.id in ["look","walk"] and game.settings.of("lessons"):
			var wide := minf(size.x - 96., rich_wide(lesson.words(), 16))
			rich(Vector2(centre.x - wide * .5, size.y - 91.), lesson.words(), wide + 8., 16, PAPER)
		_notice(centre, false)
		_lines(centre, false)
		_flush()
		_batching = false
		return
	var prev_boxes := boxes
	boxes = _boxes_now
	prev_boxes.clear()
	_boxes_now = prev_boxes
	if _chart.visible: box(_chart.get_rect().grow(8.))
	_hot = game.fight.hot()
	_slot = 24.0
	_frame_target = game.guide.target()
	_frame_objects = game.guide.objects()
	_name_labels()
	var p: Node3D = game.player
	var state: RefCounted = game.state
	var mid := size * 0.5
	_touch("health", int(state.health))
	var goods := Vector4i(state.bag.get("coin", 0), state.bag.get("timber", 0), state.bag.get("salvage", 0), state.bag.get("medicine", 0))
	if _was.get("bag") != goods:
		if _was.has("bag"): _touch("bag", goods)
		else: _was.bag = goods
		var items_dict: Dictionary = game.story.goods.items
		_goods_text = "%d  %s      %d  %s      %d  %s      %d  %s" % [
			goods.x, items_dict.coin.name.to_lower(),
			goods.y, items_dict.timber.name.to_lower(),
			goods.z, items_dict.salvage.name.to_lower(),
			goods.w, items_dict.medicine.name.to_lower()]
	var r_which: String = game.rifle.which
	var r_cnt: int = game.rifle.gun.count()
	var r_spare: int = game.rifle.spare()
	var r_armed: bool = p.armed
	if r_cnt != _last_r_cnt or r_spare != _last_r_spare or r_armed != _last_r_armed or r_which != _last_r_which:
		_last_r_which = r_which
		_last_r_cnt = r_cnt
		_last_r_spare = r_spare
		_last_r_armed = r_armed
		_until["rounds"] = _time
	var t_kind: String = game.throwing.kind
	var t_cnt: int = state.bag.get(t_kind, 0)
	if t_cnt != _last_t_cnt or t_kind != _last_t_kind:
		_last_t_kind = t_kind
		_last_t_cnt = t_cnt
		_until["throw"] = _time
	_touch("clothes", state.worn)
	var glass: bool = game.rifle.glass() > 0.5
	if glass:
		if Controls.touch: _slot = 132.
		_scope(mid)
		_tracked(size.y * 0.43)
		_aimed(size.y * 0.44)
		Trouble.marks(self, game, _frame_objects)
	elif game.glass_up > 0:
		_binoculars(mid)
		_tracked(size.y * 0.42)
		_aimed(size.y * 0.44)
		Trouble.marks(self, game, _frame_objects)
		_flush()
		_batching = false
		return
	else:
		fade(Rect2(0, size.y - 150, size.x, 150), Color(INK, 0.0), Color(INK, 0.55), false)
		fade(Rect2(0, 0, size.x, 110), Color(INK, 0.5), Color(INK, 0.0), false)
		_tracked()
		_aimed()
		_foes()
		if p.armed: _cross(mid)
		elif p.wields == "crossbow": _bow_cross(mid)
		elif not game.throwing.aiming: _circ(mid, 1.8, Color(1, 1, 1, 0.55), 16)
		Trouble.heads(self, game)
		Trouble.marks(self, game, _frame_objects)
		Trouble.whistle(self, game, _time - float(_until.get("whistle", -9.0)), int(_was.get("whistle", 0)))
	_arcs(mid)
	_behind()
	Stealth.draw(self, game)
	# Flush Pass 1 only if world markers emitted text, so HUD panel backdrops cover them cleanly.
	if not _q_txt.is_empty() or not _q_mtxt.is_empty():
		_flush()
	if not glass:
		_slot = ActCard.strength(self, game, _slot)
		if _slot <= 24.0 and game.ford.clock() < 0.0:
			if not Controls.touch:
				_compass(Vector2(mid.x, 44))
				_slot = 60.0 + pt(13) + 24.0
			else: _slot = 132.
	_farm_signal(mid, glass)
	if not glass:
		_status(state, p)
		_things(state, p)
		_horse()
		_prompts(mid, p)
		_strip(mid, p)
		_notice(mid)
		_hearing(mid)
		if not game.watch.hunted(): _card(mid)
		_flow(mid)
		var told := _show("tell", 1.3)
		if told > 0.0: txt(mid + Vector2(0, -130), str(_was.get("tell", "")), 22 if _was.get("tell_bad", true) else 30, Color(RED if _was.get("tell_bad", true) else GOLD, told), BOLD if _was.get("tell_bad", true) else SERIF, 1, true)
		_drill(mid)
		Trouble.panel(self, game)
	if glass: _notice(mid)
	_lesson()
	_ward_name()
	_lines(mid)
	_harm(mid)
	if game.wheel_up:
		_flush()
		_batching = false
		_wheel(mid)
		_batching = true
	elif not glass:
		if not _defence_prompt() and (game.fight.clinched() or game.fight.snatch.ready(game.fight)):
			_throw_hint()
	if _white > 0.0 or (_fallen > 0.0 and p.gone):
		_flush()
		if _white > 0.0: _fill_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, clampf(_white, 0.0, 1.0)))
		if _fallen > 0.0 and p.gone:
			var k := clampf((_time - _fallen) / 1.6, 0.0, 1.0)
			_fill_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.03, k))
			txt(mid, "Taken", 58, Color(PAPER, k), SERIF, 1)
	_flush()
	_batching = false


func _compass(at: Vector2) -> void:
	# A soft dark ground, or it is lost on a bright sky.
	var p13 := float(pt(13))
	var high := 62.0 + p13
	var c_mid := Color(INK, 0.42)
	var c_zero := Color(INK, 0.0)
	_fill_rect(Rect2(at.x - 170.0, at.y - 30.0, 340.0, high), c_mid)
	fade(Rect2(at.x - 300.0, at.y - 30.0, 130.0, high), c_zero, c_mid)
	fade(Rect2(at.x + 170.0, at.y - 30.0, 130.0, high), c_mid, c_zero)
	var base := rad_to_deg(-game.player.yaw)
	var first := roundi(base / 5.0)
	for i in range(first - 11, first + 12):
		var off := (i * 5.0 - base) * 4.6
		var a := sqrt(clampf(1.0 - absf(off) / 255.0, 0.0, 1.0)) * 0.95
		if i % 9 == 0: txt(at + Vector2(off, 4), POINTS[posmod(int(i / 9.0), 8)], 15, Color(PAPER, a), BOLD, 1, true)
		else: _line(at + Vector2(off, -5), at + Vector2(off, 1), Color(PAPER, a * 0.6), 1.2)
	diamond(at + Vector2(0, 15), 3.5, GOLD, true)
	txt(at + Vector2(0, 27 + p13 * 0.86), _clock_line(), 13, PAPER, BOLD, 1, true)
	var to: Dictionary = _frame_target
	if not to.is_empty():
		var d: Vector3 = to.at - game.player.global_position
		var turn := wrapf(atan2(d.x, -d.z) + game.player.yaw, -PI, PI)
		diamond(at + Vector2(clampf(rad_to_deg(turn) * 4.6, -240, 240), -20), 6, GOLD, true)


func _clock_line() -> String:
	var day: int = game.state.day
	var h: float = game.state.hour
	var minute := int(h) * 60 + int(fposmod(h, 1.0) * 60.0)
	var curfew: bool = game.curfew()
	if day != _clock_day or minute != _clock_min or curfew != _clock_curfew:
		_clock_day = day
		_clock_min = minute
		_clock_curfew = curfew
		_clock_text = "Day %d    %s%s" % [day, clock(h), "    CURFEW" if curfew else ""]
	return _clock_text


## Brackets round what the mission is about, never so small that they cannot be
## seen, with how far it is.
func _aimed(round_ := 0.0) -> void:
	var objs: Array = _frame_objects
	if objs.is_empty(): return
	var view: Camera3D = game.view
	var view_pos: Vector3 = view.global_position
	var player_pos: Vector3 = game.player.global_position
	var mid := size * 0.5
	var round_sq := round_ * round_
	var pulse := 13.0 + 2.0 * sin(_time * 4.0)
	var ink_col := Color(INK, 0.8)
	for o: Node3D in objs:
		var tall := 0.42 if o is StaticBody3D else 1.75
		var op := o.global_position
		var far_sq: float = view_pos.distance_squared_to(op)
		if far_sq > 176400.0 or (o.get("away") != null and far_sq > 3600.0 and round_ <= 0.0): continue
		var at: Vector3 = op + Vector3(0, tall * 0.5, 0)
		if view.is_position_behind(at): continue
		var q := view.unproject_position(at)
		if round_ > 0.0 and q.distance_squared_to(mid) > round_sq: continue
		var half := maxf(absf(view.unproject_position(at + Vector3(0, tall * 0.5, 0)).y - q.y) + 6.0, pulse)
		var wide := half * (1.0 if tall < 1.0 else 0.62)
		var hw := wide * 0.5
		var hh := half * 0.5
		for k in 4:
			var sx := -1.0 if (k & 1) == 0 else 1.0
			var sy := -1.0 if (k & 2) == 0 else 1.0
			var corner := q + Vector2(sx * wide, sy * half)
			var dx := Vector2(sx * hw, 0.0)
			var dy := Vector2(0.0, sy * hh)
			_line(corner, corner - dx, ink_col, 4.5)
			_line(corner, corner - dy, ink_col, 4.5)
			_line(corner, corner - dx, GOLD, 2.2)
			_line(corner, corner - dy, GOLD, 2.2)
		_distance(q + Vector2(0, half + 4 + pt(14)), player_pos.distance_to(op), op.y - player_pos.y, 14)


## The marker over the place to go to. When that is out of the picture it waits
## at the edge, with an arrow that says which way to turn.
## Through a glass it keeps within the round of it: `round_` pixels from the middle.
func _tracked(round_ := 0.0) -> void:
	var to: Dictionary = _frame_target
	if to.is_empty() or game.player.gone or (ActCard.boss(game) and not game.player.armed): return
	var at: Vector3 = to.at + Vector3(0, 2.1, 0)
	var far: float = game.player.global_position.distance_to(to.at)
	var way: float = maxf(far, game.guide.metres)
	var view: Camera3D = game.view
	var behind: bool = view.is_position_behind(at)
	var p: Vector2 = view.unproject_position(at) if not behind else Vector2.ZERO
	var mid := size * 0.5
	var room := Rect2(70, 150, size.x - 140, size.y - 400)
	# Through a glass, and with what he will shoot before him, it is the straight line that counts.
	var aims: Array = _frame_objects
	var metres: float = far if round_ > 0.0 or not aims.is_empty() else way
	var up: float = to.at.y - game.player.global_position.y
	var out: bool = behind or (p.distance_squared_to(mid) > round_ * round_ if round_ > 0.0 else not room.has_point(p))
	if out:
		var d: Vector3 = view.global_basis.inverse() * (at - view.global_position)
		var dir := Vector2(d.x, -d.y * 0.35)
		if behind and absf(dir.x) < 0.2 * absf(d.z): dir.x = (1.0 if d.x >= 0.0 else -1.0) * absf(d.z)
		dir = dir.normalized()
		var half := Vector2(size.x * 0.5 - 96, size.y * 0.5 - 215)
		p = mid + dir * (round_ if round_ > 0.0 else minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001)))
		if round_ <= 0.0: p = beside(p)
		var tip := p + dir * 27
		var side := dir.orthogonal() * 9
		_tri(tip, p + dir * 15 + side, p + dir * 15 - side, GOLD)
	elif far < 2.5: return
	# The brackets are round it already.
	elif not aims.is_empty() and (round_ > 0.0 or aims[0] is StaticBody3D):
		for o: Node3D in aims:
			if o.global_position.distance_squared_to(to.at) < 9.0: return
	# On whom he aims at it is only a ring, or it would hide him.
	elif round_ > 0.0 and p.distance_to(mid) < 70.0:
		diamond(p - Vector2(0, 46), 9, INK, true)
		diamond(p - Vector2(0, 46), 6.5, GOLD, true)
		return
	var pulse := 1.0 + 0.10 * sin(_time * 3.2)
	diamond(p, 13 * pulse, Color(INK, 0.85), true)
	diamond(p, 9.5 * pulse, GOLD, true)
	diamond(p, 4, INK, true)
	var wide := _distance_wide(metres, up, 17)
	var line := Rect2(p.x - wide * 0.5 - 4.0, p.y + 32.0 - 17.0, wide + 8.0, pt(17) + 4.0)
	if not out: line = _spare(line, 18.0)
	_distance(Vector2(p.x, line.position.y + pt(17)), metres, up, 17)
	var goal: Dictionary = game.beacon.goal
	var does: String = goal.get("does", to.name) if goal.get("kind", "") in ["use", "paper", "talk", "listen", "chest", "board", "shelter"] or goal.has("sleep") else to.name
	if goal.get("kind", "") == "paper": does = "Read: " + does
	if does == "" or far >= 60.0: return
	wide = width(does, 17, BOLD)
	line = Rect2(p.x - wide * 0.5 - 4.0, p.y - 19.0 - pt(17), wide + 8.0, pt(17) + 4.0)
	if not out: line = _spare(line, -18.0)
	txt(Vector2(clampf(p.x, wide * 0.5 + 12.0, size.x - wide * 0.5 - 12.0), line.position.y + pt(17) - 2.0), does, 17, PAPER, BOLD, 1, true)


## For the crossbow: a ring that closes as it comes to the shoulder, and fills while it is wound.
func _bow_cross(mid: Vector2) -> void:
	var bow: Node3D = game.bow
	if bow.winding >= 0.0:
		_arc(mid, 20, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - bow.winding / bow.WIND), 32, GOLD, 3.0)
		txt(mid + Vector2(0, 46), "Loading", 14, PAPER, BOLD, 1, true)
		return
	var r := lerpf(22.0, 8.0, bow.up)
	_arc(mid, r, 0, TAU, 32, Color(PAPER, 0.85 if game.state.wound else 0.35), 1.6)
	_circ(mid, 1.8, PAPER if game.state.wound else MUTE, 16)
	if not game.state.wound: rich(mid + Vector2(-60, 32), "{reload} to load", 200, 15, PAPER)


func _cross(mid: Vector2) -> void:
	# Gives way to the gun's own sights as they come up.
	var a: float = 0.85 * (1.0 - smoothstep(0.2, 0.8, game.rifle.aim.ready))
	if a <= 0.0: return
	for i in 4:
		var v := Vector2.RIGHT.rotated(i * PI * 0.5)
		_line(mid + v * 9, mid + v * 17, Color(PAPER, a), 1.5)


## The horse under him, over the bars: its name, its breath and its health, and
## what it would not do just now.
func _horse() -> void:
	var s: Node3D = game.riding.on
	if s == null or not is_instance_valid(s): return
	var at := Vector2(chart.end.x + 16, size.y - chart.position.y - 66)
	_fill_rect(Rect2(at, Vector2(196, 74)), Color(INK, 0.74))
	horseshoe(at + Vector2(20, 20), 8.0, GOLD)
	txt(at + Vector2(36, 26), s.title, 17, PAPER, BOLD)
	var said: String = {"wall": "No way through", "spears": "Afraid of the spears"}.get(s.refuses, "") if absf(s.speed) < 1.6 else ""
	if s.wild > 0.0: said = "Frightened"
	elif s.blown: said = "Out of breath"
	elif said == "" and game.riding.walks: said = "Walking"
	txt(at + Vector2(186, 26), said if said else "%d%% trust" % roundi(s.trust * 100), 13, Color("f0a24a") if said else MUTE, BOLD, 2)
	for row: Array in [[38, s.wind, Color("7fb4d8") if not s.blown else Color("d98a5b")], [54, s.health / s.full(), RED if s.health < s.full() * 0.35 else Color("8fc98a")]]:
		_fill_rect(Rect2(at + Vector2(12, row[0]), Vector2(172, 8)), Color(1, 1, 1, 0.13))
		_fill_rect(Rect2(at + Vector2(12, row[0]), Vector2(172 * clampf(row[1], 0.0, 1.0), 8)), row[2])


## A curve towards each watcher, filled by how sure he is.
func _arcs(mid: Vector2) -> void:
	for g: Node3D in game.watch.watchers:
		if not is_instance_valid(g) or not g.up(): continue
		var hunting: bool = g.mind == g.Mind.HUNT
		if g.meter < 0.06 and not hunting: continue
		# In a fight only those behind him need pointing out.
		if game.fight.on() and not game.view.is_position_behind(g.eye()): continue
		var angle := way_to(g.global_position)
		var c := RED if hunting else (GOLD if g.meter > 0.35 else PAPER)
		var a := clampf(g.meter * 2.0, 0.25, 1.0)
		var r := 128.0
		_arc(mid, r, angle - 0.2, angle + 0.2, 20, Color(0, 0, 0, 0.35 * a), 8)
		var half := 0.2 * clampf(g.meter, 0.05, 1.0)
		_arc(mid, r, angle - half, angle + half, 20, Color(c, a), 5)
		if g.striking >= 0.0:
			var near: float = 1.0 - g.striking / g.tell_length()
			_arc(mid, r + 12 + 26 * (1.0 - near), angle - 0.1, angle + 0.1, 12, RED, 3)
			if g == game.fight.cue:
				txt(mid + Vector2.from_angle(angle) * (r + 40), Controls.hint("jump" if g.red else "counter"), 18, PAPER, BOLD, 1, true)


func _status(state: RefCounted, p: Node3D) -> void:
	var left := chart.position.x
	var foot := size.y - chart.position.y
	_fill_rect(Rect2(left - 26, foot, chart.size.x + 34, 51), Color("08141bc7"))
	_status_icon("heart", Vector2(left - 13, foot + 12), 8, RED if state.health < state.full() * 0.3 else Color("8fc98a"))
	_status_icon("bolt", Vector2(left - 13, foot + 28), 8, Color("7fb4d8"))
	var health := 1.0
	if health > 0.0:
		var bar := Rect2(left, foot + 7, chart.size.x * (0.63 if state.know("has.vest") else 1.0), 10)
		_fill_rect(bar, Color(INK, 0.7 * health))
		bar.size.x *= state.health / state.full()
		_fill_rect(bar, Color(RED if state.health < state.full() * 0.3 else Color("8fc98a"), health))
	# The plates, as a second bar on the end of the first, as in any such game.
	if state.know("has.vest"):
		var plates := Rect2(left + chart.size.x * 0.64, foot + 7, chart.size.x * 0.36, 10)
		_fill_rect(plates, Color(INK, 0.8))
		plates.position.x += 2
		plates.size.x = (plates.size.x - 2) * state.armor / 100.0
		_fill_rect(plates, Color("8aa0c8"))
	_fill_rect(Rect2(left, foot + 24, chart.size.x, 7), Color(INK, 0.6))
	_fill_rect(Rect2(left, foot + 24, chart.size.x * p.stamina, 7), Color("7fb4d8") if not p.winded else Color("d98a5b"))
	if p.winded: txt(Vector2(left + chart.size.x + 14, foot + 32), "Out of breath", 13, Color("d98a5b"), BOLD, 0, true)
	var en: float = clampf(state.energy / 100.0, 0.0, 1.0)
	var en_col := RED if game.healing.exhausted() else (Color("d98a5b") if game.healing.tired() else Color("e5be6b"))
	_status_icon("energy", Vector2(left - 13, foot + 40), 7, en_col)
	_fill_rect(Rect2(left, foot + 37, chart.size.x, 6), Color(INK, 0.6))
	_fill_rect(Rect2(left, foot + 37, chart.size.x * en, 6), en_col)
	if game.healing.exhausted(): txt(Vector2(left + chart.size.x + 14, foot + 44), "Exhausted", 13, RED, BOLD, 0, true)
	elif game.healing.tired(): txt(Vector2(left + chart.size.x + 14, foot + 44), "Tired", 13, Color("d98a5b"), BOLD, 0, true)
	if state.health < state.full() * 0.7 and not p.gone and p.able() and not Controls.touch:
		var with: String = game.healing.best()
		if with != "": rich(Vector2(left + chart.size.x + 14, foot - 30), "{heal} %s (+%d)" % [_HEAL_NAMES[with], minf(game.healing.USE[with][0], state.full() - state.health)], 320, 16, PAPER)
	var goods := _show("bag", 5.0)
	if goods > 0.0 and not _hot and not Controls.touch:
		var s := _goods_text
		txt(Vector2(size.x - 40, size.y - 112), s, 14, Color(GOLD, goods), BOLD, 2, true)


func _things(state: RefCounted, p: Node3D) -> void:
	var rifle: Node3D = game.rifle
	var hand: String = game.in_hand()
	if hand == "" and not game.throwing.aiming: return
	var title: String = _WHEEL_NAMES.get(hand, hand.capitalize())
	var label := ""
	var count := ""
	if p.armed:
		var gun: RefCounted = rifle.gun
		var n: int = gun.count() - gun.coming
		count = "%d  /  %d" % [n, rifle.spare()]
		if gun.doing == "reload": label = "Loading"
		elif n == 0: label = "%s   Reload" % Controls.hint("reload") if rifle.spare() > 0 else "Empty"
	elif p.wields == "crossbow":
		count = "Practice bolts" if game.missions.frontier.padded() else "%d bolts" % maxi(0, int(state.bag.get("bolt",0)) - int(state.wound))
		label = "Winding" if game.bow.winding >= 0 else ("Loaded" if state.wound else "Empty")
	elif game.throwing.aiming or game.throwing.held:
		title = _WHEEL_NAMES.get(game.throwing.kind, game.throwing.kind)
		count = "× %d" % state.bag.get(game.throwing.kind, 0)
	elif p.knife: label = Controls.hint("throw") + "   Throw"
	var right := size.x - (Controls.side(size.x, 20.) + (_thumbs if _thumbs > 0. else 410.) if Controls.touch else 40.)
	var wide := maxf(width(title, 17, BOLD) + width(count, 22, BOLD) + 64., width(label, 15, BOLD) + 34.)
	var r := Rect2(right - wide, size.y - 82, wide, 54)
	_corner = wide + 28
	_fill_rect(r, Color("08141be6"))
	_fill_rect(Rect2(r.end.x - 4, r.position.y, 4, 54), GOLD)
	if p.armed: _press(r.grow(10.), "reload")
	txt(r.position + Vector2(16, 34), title, 17, PAPER, BOLD)
	txt(r.end - Vector2(19, 18), count, 22, GOLD, BOLD, 2)
	if label != "":
		_fill_rect(Rect2(r.position.x, r.position.y - 34, wide, 34), Color("08141be6"))
		txt(Vector2(right - 16, r.position.y - 10), label, 15, PAPER, BOLD, 2)
	box(r)


## What is written here with the name of a button can be pressed like that button.
func _press(rect: Rect2, action: String) -> void:
	if Controls.touch: prompts.append([rect, action])


func _prompts(mid: Vector2, p: Node3D) -> void:
	if p.gone or game.yard.live() or game.fight.snatch.ready(game.fight) or game.fight.snatch.recovering(): return
	var rows: Array = []
	var reach: Node = game.reach
	var ends: Node3D = game.fight.open()
	if ends: rows.append([Controls.hint("use"), _ending(ends), true])
	elif game.healing.at_patient():
		if p.doing=="": rows.append([Controls.hint("heal"), "Bandage Luo’s arm", true])
	# In the saddle it is on the strip below: here only while the horse stands.
	elif not reach.use.is_empty() and (game.riding.on == null or absf(game.riding.on.speed) < 1.6):
		if reach.use.has("hold"): rows.append(["Hold " + Controls.hint("use"), reach.use.hold[0]])
		rows.append([Controls.hint("use"), reach.use.label, reach.wanted(reach.use)])
	if p.holding:
		rows.append([Controls.hint("takedown"), "Throw him"])
		rows.append([Controls.hint("kill"), "Kill him: " + ("cut his throat" if game.has_hand("knife") else "break his neck")])
		rows.append([Controls.hint("fire"), "Knock him out"])
	# Nobody at a kitchen table wants to be reminded that they could.
	elif reach.grip.has("who") and (p.crouched or reach.grip.how == "saddle" or reach.grip.who.is_in_group("watch")):
		var reels: bool = reach.grip.who.get("staggered") != null and reach.grip.who.staggered > 0.0
		if reach.grip.how == "ladder": rows.append([Controls.hint("fire"), reach.grip.label])
		if not reels or reach.grip.how == "": rows.append([Controls.hint("takedown"), {"ladder": "Haul him up"}.get(reach.grip.how, reach.grip.label if reach.grip.label != "" else "Grab him")])
	elif reach.next and is_instance_valid(reach.next): rows.append([Controls.hint("takedown"), "Chain takedown: " + ("kill" if game.blade() else "knock out")])
	if game.riding.jump_hint() != "": rows.append([Controls.hint("jump"), game.riding.jump_hint()])
	var calls: String = game.riding.hint()
	if calls != "": rows.append([Controls.hint("horse"), calls])
	if p.doing == "ladder": rows = [[Controls.hint("forward"), "Up"], [Controls.hint("back"), "Down"]]
	if game.throwing.aiming: rows = [[Controls.hint("fire"), "Let go to throw"], [Controls.hint("aim"), "Cancel"]]
	var target: Variant = game.brawls.marked
	if is_instance_valid(target):
		var head: Vector3 = target.eye() + Vector3.UP * 0.45
		if not game.view.is_position_behind(head):
			var q: Vector2 = game.view.unproject_position(head)
			diamond(q, 10, Color(INK, 0.9), true)
			diamond(q, 7, GOLD, true)
		rows = [[Controls.hint("fire") + " / " + Controls.hint("reload"), game.brawls.preview()]]
	elif is_instance_valid(game.brawls.warning):
		rows = [[Controls.hint("back"), "Walk away before they swing"]]
	var y := size.y - 161.0
	for row: Array in rows:
		var w := keycap_wide(row[0], row[1])
		var goal_: bool = row.size() > 2 and row[2]
		if Controls.touch and game.fingers: mid.x = minf(size.x * .5, game.fingers.clear_to(y - 12., y + pt(14) + 24.) - w * .5 - 24.)
		_fill_rect(Rect2(mid.x - w * 0.5 - 12, y - 5, w + 26, pt(14) + 22), Color(INK, 0.88 if goal_ else 0.72))
		# This is what the mission waits for.
		if goal_: _rect_out(Rect2(mid.x - w * 0.5 - 15, y - 8, w + 32, pt(14) + 28), GOLD.lerp(Color.WHITE, 0.35 + 0.35 * sin(_time * 6.0)), 3.0)
		keycap(Vector2(mid.x - w * 0.5, y), row[0], row[1])
		if Controls.touch:
			for action: String in ["use", "takedown", "heal", "horse", "jump", "fire", "kill", "forward", "back", "aim"]:
				if row[0] == Controls.hint(action) or row[0] == "Hold " + Controls.hint(action): _press(Rect2(mid.x - w * .5 - 20., y - 12., w + 42., pt(14) + 36.), action if row[0] == Controls.hint(action) else "_hold")
		_prompt_top = y - 12.
		y -= pt(14) + 28


func _ward_name() -> void:
	if Controls.touch or _hot: return
	var a := _show("ward", 5.0)
	if a <= 0.0: return
	var rise := 1.0 - clampf((_time - float(_until.ward)) / 0.9, 0.0, 1.0)
	var shade := Color(INK, .85 * a * (1. - rise))
	fade(Rect2(0, 0, width(_ward, 40, SERIF) + 195., 108.), shade, Color(INK, 0.))
	txt(Vector2(46, 72 + rise * 8), _ward, 40, Color(PAPER, a * (1.0 - rise)), SERIF, 0, true)
	_line(Vector2(48, 88), Vector2(48 + 130 * (1.0 - rise), 88), Color(GOLD, a), 1.4)


## What has happened, in a line or two under whatever else stands at the top.
func _notice(mid: Vector2, beside := true) -> void:
	if game.notices.is_empty(): return
	if Controls.touch and not game.lessons.row.is_empty() and _teaches(): return
	var n: Dictionary = game.notices[0]
	if _hot or game.watch.hunted():
		# Don't hide live combat feedback (reload, damage or the last round).
		if "waypoint" in n.text.to_lower() or "on your map" in n.text.to_lower() or "Saved " in n.text: return
	var a := clampf(n.left * 2.0, 0.0, 1.0)
	var room := _aisle() - 40.0
	var w := minf(width(n.text, 16, BOLD) + 2.0, room)
	var high := passage_high(n.text, w, 16, BOLD)
	# The lesson at the left has its place already. What is said goes beside it,
	# in more lines if need be, and under it where even that leaves no room.
	var card := _lesson_box() if beside else Rect2()
	if card.has_area() and card.grow(12.0).intersects(Rect2(mid.x - w * 0.5 - 20.0, _slot, w + 40.0, high + 12.0)):
		var from := card.end.x + 14.0
		var clear := mid.x + _aisle() * 0.5 - from - 40.0
		if clear >= 260.0:
			w = minf(w, clear)
			high = passage_high(n.text, w, 16, BOLD)
			mid.x = maxf(mid.x, from + 20.0 + w * 0.5)
		else: _slot = card.end.y + 14.0
	_fill_rect(Rect2(mid.x - w * 0.5 - 20.0, _slot, w + 40.0, high + 12.0), Color(INK, 0.82 * a))
	_mtxt(BOLD, Vector2(mid.x - w * 0.5, _slot + 6.0 + BOLD.get_ascent(pt(16))), n.text, HORIZONTAL_ALIGNMENT_CENTER, w, pt(16), Color(GOLD, a))
	_slot += high + 22.0


## What is said, and what to do next. In a fight only those who are in it are
## heard, or the words of the street would stand across their legs.
func _lines(mid: Vector2, tracking := true) -> void:
	var y := _prompt_top - 18.
	if game.settings.of("subtitles") and not game.spoken.is_empty():
		var speech := 20. * float(game.settings.of("subtitle_size"))
		var wide := minf(_aisle() - 48., 840.)
		for i in range(game.spoken.size() - 1, -1, -1):
			var s: Dictionary = game.spoken[i]
			if not is_instance_valid(s.who) or _hot and not game.fight.after(s.who): continue
			var who: String = s.who.title if not game.guide.masked(s.who) else "one of the three"
			var line := "%s   ·   %s" % [who.left(1).to_upper() + who.substr(1), s.text]
			var a := clampf(s.left * 2., 0., 1.)
			var w := minf(wide, width(line, speech) + 2.)
			var high := passage_high(line, w, speech)
			var plate := Rect2(mid.x - w * .5 - 16., y - high - 16., w + 32., high + 16.)
			if plate.position.y < _slot: break
			_fill_rect(plate, Color(INK, .91 * a))
			box(plate)
			_mtxt(SANS, plate.position + Vector2(16, 8 + SANS.get_ascent(pt(speech))), line, HORIZONTAL_ALIGNMENT_CENTER, w, pt(speech), Color(PAPER, a))
			y = plate.position.y - 7.
			if _hot or y < size.y * .60: break
	if tracking: _objective()


## The mission that is followed, what to do now, how, and how far it is.
func _objective() -> void:
	if game.player.scoped or game.player.gone: return
	var heat: int = game.watch.heat().level
	if heat > int(_was.get("heat", 0)): _until.heat = _time
	_was.heat = heat
	var y := 40.0
	var wide := _grown(336.0)
	y += Trouble.stars(self, game, Vector2(size.x - _rim() - wide, y), wide, _time, clampf((float(_until.get("heat", -9.0)) + 0.5 - _time) / 0.5, 0.0, 1.0))
	if not game.settings.of("tracker"): return
	var row: Dictionary = game.missions.followed()
	var pinned: bool = game.state.tracked != ""
	if row.is_empty() and not pinned: return
	var fresh := clampf((float(_until.get("objective", -99.0)) + 6.0 - _time) / 1.5, 0.0, 1.0)
	var x := size.x - _rim() - wide
	var foe := ActCard.boss(game) if not game.player.armed else null
	var row_id: String = row.id if not row.is_empty() else ""
	var step: Dictionary = game.missions.now(row_id) if row_id != "" else {}
	var step_id: String = step.get("id", "")
	var obj_key := "%s|%s|%s|%d|%d|%.2f|%s|%d" % [row_id, step_id, game.state.tracked, 1 if foe else 0, 1 if (foe and game.fight.open() == foe) else 0, scale_text(), str(heat * 8 + int(Controls.pad) * 4 + int(Controls.touch) * 2 + int(_hot)), roundi(wide)]
	if foe or obj_key != _obj_cache_key or _time - _obj_cache_time >= 0.20:
		_obj_cache_key = obj_key
		_obj_cache_time = _time
		var way: String = "%s   (step %d of %d)" % [step.way, step.n, step.of] if step.has("way") else ""
		var ways: int = game.missions.options(row_id).size() if way != "" else 0
		var help: String = step.get("help", "")
		var text: String = step.get("text", "")
		if foe:
			text = "Beat %s." % foe.get_meta("boss")
			help = "Press {use} to finish." if game.fight.open() == foe else (("Counter with {counter}" if game.fight.can_counter() else "Hold {counter} to block") + " or break his guard with {reload}. Press {use} when he staggers." if foe.rallied else "Strike with {fire}. Dodge red attacks with {jump}. At half health he calls for help.")
			way = ""
			ways = 0
		text = game.missions.said(text)
		help = game.missions.said(help)
		if heat > 1 or _hot or (Controls.touch and not game.lessons.row.is_empty()): help = ""
		text = Controls.expand(text)
		var clock_: Array = game.missions.clock(row_id) if row_id != "" else []
		var under_way_n: int = game.missions.under_way().size()
		var early: bool = row_id != "" and game.missions.opens_in(row_id) > 0.0
		if early: help = "{wait} Wait until %s" % clock(step.open[0]) + (". Or do another mission first." if under_way_n > 1 else "")
		var others: int = 0 if Controls.touch else under_way_n - 1
		var left: Array = game.scenes.standing(step.mark.stage) if step.get("mark", {}).has("stage") and not step.mark.has("tag") else [0, 0]
		var high: float = 14.0 + pt(13) + 8 + (24.0 if left[1] > 1 else 0.0) + (pt(14) + 8 if way != "" else 0.0) + (pt(13) + 10 if ways > 1 else 0.0) + (passage_high(text, wide - 32, 19, BOLD) + 6 if text else 0.0) + (rich_high(help, wide - 32, 15) + 6 if help else 0.0) + (pt(14) + 10 if pinned else 0.0) + clock_.size() * (pt(14) + 8) + (pt(12) + 10 if others > 0 else 0.0) + 8
		_obj_cache = {"way": way, "ways": ways, "help": help, "text": text, "clock": clock_, "early": early, "others": others, "left": left, "high": high, "title": row.title.to_upper() if row_id != "" else ""}
	var way: String = _obj_cache.way
	var ways: int = _obj_cache.ways
	var help: String = _obj_cache.help
	var text: String = _obj_cache.text
	var clock_: Array = _obj_cache.clock
	var early: bool = _obj_cache.early
	var others: int = _obj_cache.others
	var left: Array = _obj_cache.left
	var high: float = _obj_cache.high
	var marker := ""
	if pinned:
		var person: Node3D = game.court.who(game.state.tracked)
		marker = _frame_target.get("name", "")
		if _frame_target.has("at"): marker += "   ·   %d m" % roundi(game.player.global_position.distance_to(_frame_target.at))
		elif person: marker = person.title + "   ·   " + game.guide.absent(game.state.tracked)
		else: marker = "Nobody there now"
		high += passage_high(marker, wide - 32, 14, BOLD) - pt(14)
	_fill_rect(Rect2(x, y, wide, high), Color(INK, 0.74))
	box(Rect2(x, y, wide, high))
	_fill_rect(Rect2(x, y, 4, high), GOLD.lerp(Color.WHITE, 0.5 * fresh * (0.5 + 0.5 * sin(_time * 7.0))))
	y += 14 + pt(13) * 0.8
	if row_id != "":
		txt(Vector2(x + 18, y), fit_label(_obj_cache.title, wide - 34, 13) if Controls.touch else _obj_cache.title, 13, GOLD, BOLD)
		y += 10
		if way != "":
			txt(Vector2(x + 18, y + pt(14)), way, 14, JADE, BOLD)
			y += pt(14) + 8
		y += passage(Vector2(x + 18, y), text, wide - 32, 19, Color.WHITE if not early else MUTE, BOLD) + 6
		if help: y += rich(Vector2(x + 18, y), help, wide - 32, 15, Color("d5dcda")) + 6
		if left[1] > 1:
			for i: int in left[1]: _fill_rect(Rect2(x + 18 + i * 22, y + 6, 18, 8), Color(1, 1, 1, 0.2) if i >= left[0] else RED)
			txt(Vector2(x + 26 + left[1] * 22, y + 15), "%d of %d left" % left, 14, PAPER, BOLD)
			y += 24
	if ways > 1:
		rich(Vector2(x + 18, y), "{missions} %d other way%s to do this" % [ways - 1, "" if ways == 2 else "s"], wide - 32, 14, JADE)
		y += pt(13) + 10
	for c: Array in clock_:
		txt(Vector2(x + 18, y + pt(14)), c[0], 14, RED if c[1] else GOLD, BOLD)
		y += pt(14) + 8
	if pinned:
		y += passage(Vector2(x + 18, y), marker, wide - 32, 14, GOLD, BOLD) + 10
	if others > 0: rich(Vector2(x + 18, y), "{missions} %d other mission%s" % [others, "" if others == 1 else "s"], wide - 32, 13, MUTE)


## The keys of a move, as they are pressed one after the other.
func keys_of(m: Dictionary) -> Array:
	var out: Array = [Controls.hint("run")] if m.get("run", false) else []
	for c: String in m.keys: out.append(Controls.hint("fire" if c == "L" else "reload"))
	return out


## The breath of an exercise: a ring that fills, and what to do now.
func _breath() -> void:
	var t: RefCounted = game.training
	if not t.on(): return
	var at := Vector2(size.x - 271., size.y * .49)
	fade(Rect2(size.x-602,0,602,size.y),Color(INK,0.),Color(INK,.58),true)
	_fill_rect(Rect2(at - Vector2(222, 139), Vector2(444, 351)), Color(INK, .93))
	_fill_rect(Rect2(at - Vector2(222, 139), Vector2(444, 3)), GOLD)
	txt(at+Vector2(0,-101), "QIGONG    /    LEVEL %d" % (t.level(t.now.row.id)+1),16,GOLD,BOLD,1)
	txt(at+Vector2(0,-63), t.now.row.name,30,PAPER,SERIF,1)
	txt(at+Vector2(0,-33), t.now.row.gain + "   ·   Permanent",18,JADE,BOLD,1)
	var c := at + Vector2(0, 40)
	_arc(c, 50, 0, TAU, 48, Color(1, 1, 1, 0.16), 8)
	var full: float = t.breath()
	var now: bool = t.now.phase == "in" and t.now.time >= t.IN - t.EASY
	_circ(c, 12.0 + 30.0 * full, Color(JADE if now else Color("7fb4d8"), 0.55), 32)
	if full > 0.0: _arc(c, 50, -PI * 0.5, -PI * 0.5 + TAU * full, 48, JADE if now else GOLD, 8)
	var w: float = width(t.says().replace("{use}", Controls.hint("use")), 20) + (16.0 if "{" in t.says() else 0.0)
	rich(at + Vector2(-w * 0.5, 108), t.says(), 440, 20, JADE if now else PAPER)
	for i in t.ROUNDS: diamond(at + Vector2((i - (t.ROUNDS - 1) * 0.5) * 24, 152), 6, JADE if i < t.now.done else MUTE, i < t.now.done)
	txt(at + Vector2(0, 189), t.now.says if t.now.says != "" else "%s to stop" % Controls.hint("jump"), 16, MUTE, BOLD, 1)


func _drill(mid: Vector2) -> void:
	var d: Dictionary = game.fight.drill
	if d.is_empty(): return
	for m: Dictionary in game.fight.moves:
		if m.id != d.id: continue
		var at := Vector2(mid.x - 230, size.y * 0.62)
		_fill_rect(Rect2(at, Vector2(460, 104)), Color(INK, 0.88))
		_fill_rect(Rect2(at, Vector2(460, 3)), GOLD)
		txt(at + Vector2(230, 34), m.name, 24, GOLD, SERIF, 1)
		var keys := keys_of(m)
		caps(Vector2(mid.x - caps_wide(keys, 16) * 0.5, at.y + 46), keys, 16)
		var cue:String="Sprint forward, then tap %s" % Controls.hint("reload") if m.get("run",false) else "Press the keys in order"
		txt(at + Vector2(230,92), "%s    /    %d left" % [cue,d.left], 15, PAPER, BOLD, 1)


## Blows landed without one taken. At the end of it stands a finishing blow.
func _flow(mid: Vector2) -> void:
	var f: Node = game.fight
	# His own balance, low in the middle, while it is worn.
	if f.strain > 0.02:
		var bar := Rect2(mid.x - 110, size.y * 0.70, 220, 8)
		_fill_rect(bar.grow(2), Color(INK, 0.8))
		var wide: float = bar.size.x * f.strain
		_fill_rect(Rect2(mid.x - wide * 0.5, bar.position.y, wide, 8), RED if f.strain > 0.66 else GOLD)
		txt(Vector2(mid.x, bar.position.y - 8), "BALANCE", 12, PAPER, BOLD, 1, true)
	if game.yard.live(): return
	if f.flow < 2 and f.charge == 0 and not f.reply_to(): return
	var at := mid + Vector2(size.x * 0.27, -40)
	# Under the tracker, however far down that reaches.
	for r: Rect2 in boxes:
		if r.position.x > mid.x and r.position.x < at.x + 90.0: at.y = maxf(at.y, r.end.y + 59.0 + pt(16) + 8.0)
	var fresh := clampf(1.0 - (game.state.elapsed - f.flow_at) / 0.25, 0.0, 1.0)
	var c := GOLD if f.full() else PAPER
	if f.reply_to():
		txt(at + Vector2(0, -59), Controls.hint("fire") + "  Riposte", 16, GOLD, BOLD, 1, true)
	elif f.on_beat():
		txt(at + Vector2(0, -59), Controls.hint("fire") + "  Strike", 16, GOLD, BOLD, 1, true)
	if f.flow >= 2:
		txt(at, "%d" % f.flow, 46 + 18 * fresh, GOLD if f.flow >= f.FREE else PAPER, SERIF, 1, true)
		txt(at + Vector2(0, 24), "COMBO", 13, PAPER, BOLD, 1, true)
		# How long the string still holds.
		_fill_rect(Rect2(at + Vector2(-60, 32), Vector2(119.5 * clampf(1.0 - (game.state.elapsed - f.flow_at) / f.COOLS, 0.0, 1.0), 3)), Color(PAPER, 0.7))
	for i in f.FULL:
		var box := Rect2(at + Vector2(-60 + i * 15.2, 44), Vector2(12, 8))
		_fill_rect(box, Color(INK, 0.75))
		if i < f.charge: _fill_rect(box, c)
	if f.reply_to() or f.on_beat(): _press(Rect2(at + Vector2(-110, -99), Vector2(220, 60)), "fire")
	if f.full():
		txt(at + Vector2(0, 78), Controls.hint("use") + "  Finisher ready", 14, GOLD, BOLD, 1, true)
		_press(Rect2(at + Vector2(-130, 44), Vector2(260, 60)), "use")


## Overhearing somebody: how much of it he has, or how much nearer he must come.
func _hearing(mid: Vector2) -> void:
	var h: Dictionary = game.gossip.hearing()
	var wants: bool = game.beacon.goal.get("kind", "") == "listen"
	if h.is_empty() or not wants and h.away > h.reach: return
	var near: bool = h.away <= h.reach
	var words: String = "Listening   %d of %d" % [mini(h.line + 1, h.of), h.of] if near else "Come %d m closer to hear them" % ceili(h.away - h.reach)
	var wide := maxf(280.0, width(words, 18, BOLD) + 60)
	var high := pt(18) + 34.0
	var at := Vector2(mid.x - wide * 0.5, maxf(_slot, 118.0))
	_slot = at.y + high + 10.0
	_fill_rect(Rect2(at, Vector2(wide, high)), Color(INK, 0.86))
	_fill_rect(Rect2(at, Vector2(4, high)), JADE if near else GOLD)
	txt(Vector2(mid.x, at.y + 8 + pt(18)), words, 18, JADE if near else GOLD, BOLD, 1)
	_fill_rect(Rect2(at + Vector2(18, high - 14), Vector2(wide - 36, 5)), Color(1, 1, 1, 0.15))
	_fill_rect(Rect2(at + Vector2(18, high - 14), Vector2((wide - 36) * clampf((h.line + (1.0 if near else 0.0)) / float(h.of), 0.0, 1.0), 5)), JADE)


## What has just begun, moved on or been done, in the middle for a moment.
func _card(mid: Vector2) -> void:
	if game.guide.cards.is_empty() or game.player.gone: return
	var c: Dictionary = game.guide.cards[0]
	var a := clampf(minf((c.long - c.left) / 0.35, c.left / 0.6), 0.0, 1.0)
	var y := maxf(size.y * 0.23, _slot + 6.0)
	if Controls.touch and _lesson_box().has_area(): return
	if c.kind == "step":
		var w := width(c.title, 24, BOLD) + 64
		_fill_rect(Rect2(mid.x - w * 0.5, y, w, 58), Color(INK, 0.80 * a))
		_fill_rect(Rect2(mid.x - w * 0.5, y, 4, 58), Color(GOLD, a))
		txt(Vector2(mid.x + 2, y + 37), c.title, 24, Color(Color.WHITE, a), BOLD, 1)
		return
	var wide := 720.0
	var room := minf(600.0, _aisle())
	var high := 132.0 + (passage_high(c.text, room, 19) + 8 if c.text else 0.0)
	fade(Rect2(mid.x - wide * 0.5, y, wide * 0.5, high), Color(INK, 0.0), Color(INK, 0.88 * a))
	fade(Rect2(mid.x, y, wide * 0.5, high), Color(INK, 0.88 * a), Color(INK, 0.0))
	var head: String = "MISSION COMPLETE" if c.kind == "done" else ("NEW SIDE MISSION" if c.get("side", false) else "NEW MISSION")
	# The one with the boss of an Act, and how it went with him.
	if c.has("act"): head = c.act.to_upper()
	txt(Vector2(mid.x, y + 36), head, 16, Color(JADE if c.kind in ["done", "won"] else (RED if c.kind == "lost" else GOLD), a), BOLD, 1)
	txt(Vector2(mid.x, y + 90), c.title, 46, Color(PAPER, a), SERIF, 1)
	_line(Vector2(mid.x - 90 * a, y + 108), Vector2(mid.x + 90 * a, y + 108), Color(GOLD, a), 1.4)
	if c.text: _mtxt(SANS, Vector2(mid.x - room * 0.5, y + 122 + SANS.get_ascent(pt(19))), c.text, HORIZONTAL_ALIGNMENT_CENTER, room, pt(19), Color(Color.WHITE, a))


## Is there room and quiet for a lesson? Not with guards out for him in numbers,
## and in a fight only for what helps in it.
func _teaches() -> bool:
	if game.lessons.row.is_empty(): return true
	if game.watch.heat().level >= 2: return false
	return game.lessons.row.get("id", "") in FOR_FIGHT or not game.fight.hot()


## Where the lesson stands. Nothing while there is none.
func _lesson_box() -> Rect2:
	if game.lessons.row.is_empty() or game.player.gone or not _teaches(): return Rect2()
	var wide := _grown(372.0)
	if Controls.touch:
		wide = minf(590., _aisle() - 40.)
		return Rect2((size.x - wide) * .5, 124, wide, rich_high(game.lessons.words(), wide - 40, 20) + 32)
	return Rect2(40, 118, wide, rich_high(game.lessons.words(), wide - 40, 20) + 32)


## One thing to learn, with its keys, at the top left.
func _lesson() -> void:
	var l: RefCounted = game.lessons
	var card := _lesson_box()
	if not card.has_area(): return
	var a := clampf(l.age / 0.3, 0.0, 1.0) * (1.0 if l.over < 0.0 else clampf(l.over / 0.4, 0.0, 1.0))
	var at := card.position
	var wide := card.size.x
	var high := card.size.y
	var done: bool = l.over >= 0.0
	_fill_rect(Rect2(at, Vector2(wide, high)), Color(0.02, 0.03, 0.04, 0.88 * a))
	_fill_rect(Rect2(at, Vector2(wide, 3)), Color(JADE if done else GOLD, a))
	rich(at + Vector2(20, 17), l.words(), wide - 40, 20, Color(JADE if done else Color.WHITE, a))


## The keys that matter now, along the bottom, and the one that shows them all.
func _strip(mid: Vector2, p: Node3D) -> void:
	if not game.settings.of("strip") or p.gone or Controls.touch or game.watch.hunted(): return
	if _time > 9. and not _hot and game.in_hand() == "" and not p.hidden and not game.riding.mounted() and game.glass_up == 0 and p.doing == "" and game.lessons.row.is_empty(): return
	var raw: Array = _keys_now(p)
	# Between the small map, with the bars under it, and the edge or what the
	# weapon says. The last one, which shows all the others, always stays.
	var left := chart.end.x + 40.0 if game.glass_up == 0 else 56.0
	var right := size.x - 40.0 - _corner
	var ts := scale_text()
	if raw != _strip_raw or left != _strip_left or right != _strip_right or mid.x != _strip_mid_x or ts != _strip_ts:
		_strip_raw = raw
		_strip_left = left
		_strip_right = right
		_strip_mid_x = mid.x
		_strip_ts = ts
		var rows: Array = raw.duplicate()
		var gap := 22.0
		var wide := _strip_wide(rows, gap)
		if wide > right - left:
			gap = 14.0
			wide = _strip_wide(rows, gap)
		while wide > right - left and rows.size() > 1:
			rows.remove_at(_least(rows))
			wide = _strip_wide(rows, gap)
		_strip_rows = rows
		_strip_gap = gap
		_strip_w = wide
		_strip_x = clampf(mid.x - wide * 0.5, left, maxf(left, right - wide))
		_strip_lbl_w.resize(rows.size())
		for i in rows.size():
			_strip_lbl_w[i] = width(rows[i][1], 14, BOLD)
	var x := _strip_x
	var y := size.y - 44.0
	var p13 := float(pt(13))
	var text_y := y + p13 * 0.5 + 6.0 + pt(14) * 0.36
	var gap := _strip_gap
	_fill_rect(Rect2(x - 16.0, y - 6.0, _strip_w + 32.0, p13 + 24.0), Color(INK, 0.55))
	for i in _strip_rows.size():
		var r: Array = _strip_rows[i]
		x += caps(Vector2(x, y), r[0], 13) + 8.0
		txt(Vector2(x, text_y), r[1], 14, PAPER, BOLD, 0, true)
		x += _strip_lbl_w[i] + gap


func _strip_wide(rows: Array, gap: float) -> float:
	var wide := -gap
	for r: Array in rows: wide += caps_wide(r[0], 13) + 8 + width(r[1], 14, BOLD) + gap
	return wide


## Which of them can best be done without. Never the last.
func _least(rows: Array) -> int:
	for label: String in LESSER:
		for i in rows.size() - 1: if rows[i][1] == label: return i
	return rows.size() - 2


## Over whoever is fought: what is left in him, and whether the eyes are on
## him. And over whoever was marked with the binoculars, through any wall.
func _foes() -> void:
	var view: Camera3D = game.view
	if not game.marked.is_empty():
		var bounds := Rect2(Vector2.ZERO, size).grow(32.0)
		var ink_col := Color(INK, 0.8)
		for g: Variant in game.marked:
			if not is_instance_valid(g) or not g.up(): continue
			var at: Vector3 = g.global_position + Vector3(0, 2.15, 0)
			if view.is_position_behind(at): continue
			var q := view.unproject_position(at)
			if not q.is_finite() or not bounds.has_point(q): continue
			var hue := RED if g.mind == g.Mind.HUNT else GOLD
			_tri(q + Vector2(-7, -10), q + Vector2(7, -10), q, ink_col)
			_tri(q + Vector2(-5, -9), q + Vector2(5, -9), q + Vector2(0, -2), hue)
			txt(q + Vector2(0, -14), "%d m" % int(g.away), 12, PAPER, BOLD, 1, true)
	var f: Node = game.fight
	_shown_foes.clear()
	if f.locked: _shown_foes.append(f.foe)
	if f.before and not (f.locked and f.before == f.foe): _shown_foes.append(f.before)
	if game.state.elapsed - f.hit_at < 4.0 and f.last != null and not f.last in _shown_foes: _shown_foes.append(f.last)
	if _shown_foes.is_empty(): return
	var bar_ink := Color(INK, 0.85)
	for g: Variant in _shown_foes:
		if g == null or not is_instance_valid(g) or not g.up() or g.get("grit") == null: continue
		var at: Vector3 = g.eye() + Vector3(0, 0.42, 0)
		if view.is_position_behind(at): continue
		var q := view.unproject_position(at)
		_fill_rect(Rect2(q.x - 42, q.y - 5, 84, 9), bar_ink)
		_fill_rect(Rect2(q.x - 40, q.y - 3, 80.0 * clampf(g.grit / g.full_grit(), 0.0, 1.0), 5), RED if g.staggered <= 0.0 else GOLD)
		# His balance: full, he stands open.
		_fill_rect(Rect2(q.x - 40, q.y + 5, 80, 3), bar_ink)
		_fill_rect(Rect2(q.x - 40, q.y + 5, 80.0 * (1.0 if g.staggered > 0.0 else g.sway), 3), GOLD)
		if (f.locked and g == f.foe) or (not f.locked and g == f.before):
			var m := view.unproject_position(g.global_position + Vector3(0, 1.15, 0))
			_arc(m, 15, 0, TAU, 28, Color(PAPER, 0.75), 1.6)
			_circ(m, 2.2, PAPER, 16)


## Two round fields that run together, a scale, and how far it is.
func _binoculars(mid: Vector2) -> void:
	var r := size.y * 0.47
	var apart := r * 0.62
	# Black everywhere but in the two circles, in slices.
	var step := 4.0
	if size != _bino_size:
		_bino_size = size
		var count := ceili(size.y / step)
		_bino_halves.resize(count)
		var rr := r * r
		for idx in count:
			var h := absf(idx * step + step * 0.5 - mid.y)
			_bino_halves[idx] = sqrt(maxf(rr - h * h, 0.0)) + (apart if h < r else 0.0)
	var mask_col := Color(0.01, 0.012, 0.015)
	for idx in _bino_halves.size():
		var y := idx * step
		var half := _bino_halves[idx]
		_fill_rect(Rect2(0.0, y, mid.x - half, step + 0.5), mask_col)
		_fill_rect(Rect2(mid.x + half, y, size.x - mid.x - half, step + 0.5), mask_col)
	var rim_col := Color(0, 0, 0, 0.7)
	_arc(mid - Vector2(apart, 0), r - 2, PI * 0.5, PI * 1.5, 48, rim_col, 12)
	_arc(mid + Vector2(apart, 0), r - 2, -PI * 0.5, PI * 0.5, 48, rim_col, 12)
	# Pale on a dark edge: it reads by night, through the goggles and on a bright sky.
	var dark_edge := Color(INK, 0.8)
	_line(mid - Vector2(71.3, 0), mid + Vector2(71.3, 0), dark_edge, 4.2)
	_line(mid - Vector2(0, 41.3), mid + Vector2(0, 41.3), dark_edge, 4.2)
	for i in range(-3, 4): _line(mid + Vector2(i * 20, -6.3), mid + Vector2(i * 20, 6.3), dark_edge, 4.2)
	var pale_col := Color("f3f7ee")
	_line(mid - Vector2(70.0, 0), mid + Vector2(70.0, 0), pale_col, 1.6)
	_line(mid - Vector2(0, 40.0), mid + Vector2(0, 40.0), pale_col, 1.6)
	for i in range(-3, 4): _line(mid + Vector2(i * 20, -5.0), mid + Vector2(i * 20, 5.0), pale_col, 1.6)
	var hit: Dictionary = game.view.aim
	var far := "---" if hit.is_empty() else "%d m" % roundi(game.view.global_position.distance_to(hit.position))
	txt(mid + Vector2(0, r * 0.62), far, 25, GOLD, BOLD, 1, true)
	txt(mid + Vector2(0, r * 0.62 + 26), "%d x" % roundi(tan(deg_to_rad(32.0)) / tan(deg_to_rad(game.GLASS[game.glass_up - 1] * 0.5))), 14, PAPER, BOLD, 1, true)
	if game._marked_who:
		_arc(mid, 26, -PI * 0.5, -PI * 0.5 + TAU * game._marking / game.MARKING, 32, GOLD, 4.0)
		txt(mid + Vector2(0, -42), "Marking", 14, GOLD, BOLD, 1, true)
	_foes()
	_strip(mid, game.player)


## The weapon wheel: what the hands can take up, and what is pointed at.
func _wheel(mid: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 0.55))
	var all: Array = game.RACK
	var pointed: int = game.wheel_choice()
	if pointed < 0: for i in all.size(): if game.in_hand() in all[i]: pointed = i
	var part := TAU / all.size()
	var pointed_more := false
	if _wheel_ring.size() != 34: _wheel_ring.resize(34)
	for i in all.size():
		var id: String = game.wheel_item(i)
		var own: Array = all[i].filter(game.has_hand)
		var mine: bool = not own.is_empty()
		if i == pointed: pointed_more = own.size() > 1
		var a := i * part - PI * 0.5
		var on := i == pointed
		for k in 17: _wheel_ring[k] = mid + Vector2.from_angle(a - part * 0.48 + part * 0.96 * k / 16.0) * 262.0
		for k in 17: _wheel_ring[17 + k] = mid + Vector2.from_angle(a + part * 0.47 - part * 0.94 * k / 16.0) * 122.0
		draw_colored_polygon(_wheel_ring, Color(GOLD, 0.92) if on and mine else Color(INK, 0.86))
		var at := mid + Vector2.from_angle(a) * 194.0
		var hue := INK if on and mine else Color(PAPER, 1.0 if mine else 0.22)
		Icons.draw(self, id, at - Vector2(0, 8), 25, hue)
		var n := ""
		if id in ["rifle", "pistol"]: n = "%d / %d" % [game.rifle.arms[id].gun.count(), game.state.bag.get(game.rifle.GUNS[id].bag, 0)] if mine else ""
		elif id == "crossbow":
			n = "%d bolts" % game.state.bag.get("bolt",0) if mine else ""
			if game.missions.frontier.padded(): n="Practice bolts"
		elif not id in ["", "knife", "sword", "spear"]: n = "x%d" % game.state.bag.get(id, 0)
		txt(at + Vector2(0, 38), n, 14, hue, BOLD, 1)
		# More of the kind behind it.
		if own.size() > 1: for k in own.size(): draw_circle(at + Vector2((k - (own.size() - 1) * 0.5) * 11, 50), 3.2, Color(hue, 1.0 if own[k] == id else 0.35))
	var id: String = game.wheel_item(pointed)
	txt(mid + Vector2(0, 2), _WHEEL_NAMES[id], 21, PAPER, BOLD, 1, true)
	txt(mid + Vector2(0, 26), "" if game.has_hand(id) and not pointed_more else (Controls.hint("zoom_out") + "   Next" if pointed_more else "you have none"), 14, MUTE, BOLD, 1, true)


func _keys_now(p: Node3D) -> Array:
	var all: Array = [["help"], "All controls"] if not Controls.pad else [["pause"], "Menu"]
	var out: Array
	if p.hidden: out = [[["dress"],"Change clothes"], [["map"],"Map"]]
	elif p.scoped and game.riding.on: out = [[["fire"], "Fire"], [["aim"], "Stop aiming"], [["forward", "left", "back", "right"], "Ride"], [["reload"], "Reload"]]
	elif p.scoped: out = [[["fire"], "Fire"], [["scope"], "Zoom"], [["run"], "Hold breath"], [["aim"], "Leave scope"]]
	elif p.armed: out = [[["aim"], "Aim"], [["scope"], "Scope"], [["fire"], "Fire"], [["reload"], "Reload"], [["draw"], "Put away"]]
	elif game.riding.mounted(): out = game.riding.keys()
	elif game.glass_up > 0: out = [[["glass"], "Closer, then put away"], [["forward", "left", "back", "right"], "Walk"]]
	elif p.wields == "crossbow": out = [[["aim"], "Aim"], [["fire"], "Shoot" if game.state.wound else "Load"], [["scope"], "Zoom"], [["reload"], "Load"], [["wheel"], "Weapons"]]
	elif game.ford.at_cart():
		var stage: String = game.ford.step("bread_money")
		if not p.low(): out = [[["crouch"], "Get low"]]
		elif game.state.know("bread.alert"): out = [[["forward","left","back","right"], "Back to the cart"]]
		elif stage == "low": out = [[["forward","left","back","right"], "Crouch to the cart"]]
		elif stage == "stone" or (game.ford.by_cart() and game.ford._attention <= 0.0):
			out = [[["throw"], "Hold to aim, release to throw"]] if game.throwing.held else [[["slot8"], "Stone"]]
		elif stage == "purse": out = [[["forward","left","back","right"], "Stay low"], [["use"], "Take the purse"]]
		else: out = [[["forward","left","back","right"], "Stay low to the bend"]]
	elif game.throwing.held:
		out = [[["throw"], "Hold to aim, release to throw"], [["slot8"], "Switch"]]
		if game.state.know("has.rifle"): out.append([["wheel"], "Weapons"])
	elif p.holding: out = [[["forward", "left", "back", "right"], "Drag him"], [["fire"], "Knock out"], [["kill"], "Kill"], [["takedown"], "Throw"], [["use"], "Catch " + game.fight.snatch.item if game.fight.snatch.ready(game.fight) else "Talk or hide"], [["jump"], "Let go"]]
	elif game.fight.hot() and not p.carrying and not p.laden():
		var trapped: bool = game.fight.clinched()
		var light: String = {"knife": "Stab", "sword": "Slash", "spear": "Stab"}.get(p.wields, "Hit")
		out = [[["fire"], "Elbow" if trapped else light], [["reload"], "Knee" if trapped else "Heavy"],
			[["counter"], "Counter / guard" if game.fight.can_counter() else "Hold to guard"], [["jump"], "Dodge"], [["takedown"], ("Release to throw" if game.fight.release_to_throw() else "Throw") if trapped else "Grab"]]
		if game.has_hand("knife") and not game.yard.live(): out.append([["kill"], "Cut"])
		if game.blade() and not trapped: out[4][1] = "Stow + grab"
		var action: String = "Catch " + game.fight.snatch.item if game.fight.snatch.ready(game.fight) else "Finish"
		if not game.yard.live():
			if not game.fight.snatch.recovering() and (not game.ford.courtyard() or game.fight.open() or game.fight.snatch.ready(game.fight)): out.append([["use"], action])
			if not game.ford.courtyard(): out.append([["wheel"], "Weapons"])
	elif p.laden(): out = [[["forward", "left", "back", "right"], "Walk"], [["use"], "Put chest down"]]
	elif p.carrying: out = [[["forward", "left", "back", "right"], "Walk"], [["use"], "Put body down"]]
	elif p.doing == "ladder": out = [[["forward"], "Up"], [["back"], "Down"]]
	elif p.crouched and game.ford.step("red_thread") in ["down","knot","signal"]:
		match game.ford.step("red_thread"):
			"down": out = [[["forward","left","back","right"], "Stay low to the well"]]
			"knot": out = [[["use"], "Untie the thread"]]
			"signal": out = [[["whistle"], "Signal Lan"], [["use"], "Signal by hand"]]
	elif p.crouched: out = [[["crouch"], "Stand up"], [["whistle"], "Lure a guard"], [["throw"], "Throw"], [["map"], "Map"]]
	else:
		out = [[["forward", "left", "back", "right"], "Walk"], [["run"], "Run"], [["jump"], "Jump, climb"], [["crouch"], "Crouch"]]
		if game.reach.use.is_empty() and game.in_hand() == "" and not game.sparring and game.missions.done("open_hand") and game.brawls.prompt_nearby():
			out[3] = [["counter", "fire"], "Pick a fight"]
		if game.state.know("has.rifle"): out.append([["wheel"], "Weapons"])
		out.append([["bag"], "Inventory"])
		out.append([["map"], "Map"])
		if not Controls.pad: out.append([["manual"], "Lessons"])
	out.append(all)
	var resolved: Array = []
	resolved.resize(out.size())
	for i in out.size():
		var r: Array = out[i]
		var acts: Array = r[0]
		var keys: Array = []
		keys.resize(acts.size())
		for j in acts.size():
			keys[j] = Controls.hint(acts[j])
		resolved[i] = [keys, r[1]]
	return resolved


func _harm(mid: Vector2) -> void:
	var i := 0
	while i < _hits.size():
		var h: Dictionary = _hits[i]
		var k: float = 1.0 - (_time - h.at) / HIT_SHOWN
		if k <= 0.0:
			_hits.remove_at(i)
			continue
		i += 1
		if h.from == Vector3.INF:
			# From a fall: from everywhere.
			_fill_rect(Rect2(Vector2.ZERO, size), Color(0.6, 0.06, 0.03, 0.22 * k * k))
			continue
		_hit(mid, h, k)
	if game.state.health < game.state.full() * 0.3 and not game.player.gone:
		var pulse := 0.10 + 0.05 * sin(_time * 4.0)
		var c_edge := Color(0.5, 0.03, 0.02, pulse * 3.0)
		var c_zero := Color(0.5, 0.03, 0.02, 0.0)
		fade(Rect2(0, 0, size.x * 0.22, size.y), c_edge, c_zero)
		fade(Rect2(size.x, 0, -size.x * 0.22, size.y), c_edge, c_zero)


## What is written round the picture of the scope. The picture, the cross and its
## marks, one every milliradian, are anka_world/weapons/scope.gd. A man of 1.7 m
## fills 17 of them at a hundred metres.
## Keep the deadline and the warning-shot alternative in view even
## through the scope. Both are part of the shot, not an optional tip.
func _farm_signal(mid: Vector2, glass: bool) -> void:
	var left: float = game.ford.clock()
	if left < 0.0 or game.player.gone: return
	var hot := Color("ff8e70") if left < 7.0 else Color("ffdf98")
	var label := "KEEP KOU BACK     %02d" % ceili(left)
	var task := "{slot4} Rifle    {scope} Sight"
	if game.player.armed and game.rifle.which == "rifle":
		task = "{scope} Find Kou in the yard"
		if glass: task = "{run} Steady    {fire} Shoot the jar or Kou"
	var w := maxf(300.0, rich_wide(task, 16) + 44.0)
	var rect := Rect2(roundf(mid.x - w * 0.5), _slot, w, 36.0 + pt(20) + pt(16) * 1.5)
	_slot = rect.end.y + 10.0
	_fill_rect(rect, Color(INK, 0.9))
	txt(Vector2(mid.x, rect.position.y + 9 + pt(20)), label, 20, hot, BOLD, 1)
	rich(Vector2(mid.x - rich_wide(task, 16) * 0.5, rect.position.y + 22 + pt(20)), task, w, 16, PAPER)
	var full := 32.0 if game.state.difficulty == "traveller" else 20.0
	_fill_rect(Rect2(rect.position.x, rect.end.y - 3, rect.size.x * left / full, 3), hot)
	if not glass: return
	var jar: Variant = game.scenes.stages.get("levy", {}).get("things", {}).get("jar")
	if not is_instance_valid(jar): return
	var at: Vector3 = jar.global_position + Vector3.UP * 0.49
	if game.view.is_position_behind(at): return
	var q: Vector2 = game.view.unproject_position(at)
	if q.distance_to(mid) > size.y * 0.41: return
	var edge := Vector2(-1.0, -1.0)
	var mark := Color("ffdf98")
	_line(q + edge * 13, q + edge * 38, mark, 2.0)
	txt(q + Vector2(-42, -42), "Jar", 16, mark, BOLD, 2, true)


func _scope(mid: Vector2) -> void:
	var r := size.y * 0.465
	var p: Node3D = game.player
	var rifle: Node3D = game.rifle
	# The look stick of a touch screen lies where a mouse leaves room.
	var side := 2 if Controls.touch else 0
	var x := mid.x + r * (-0.36 if Controls.touch else 0.44)
	var row := pt(14) + 5. if Controls.touch else 23.
	var y := mid.y + r * 0.56 - (row - 23.)
	txt(Vector2(x, y), "%d×" % roundi(rifle.power()), 16, PAPER, BOLD, side, true)
	txt(Vector2(x, y + row + 1.), "zero " + rifle.zero_text(), 14, GOLD, BOLD, side, true)
	if game.state.difficulty != "ghost" and game.view.aim:
		var far: float = game.view.global_position.distance_to(game.view.aim.position)
		txt(Vector2(x, y + row * 2.), "about %d m" % (roundi(far / 10.0) * 10), 14, PAPER, BOLD, side, true)
	# Breath, as a line that runs out.
	_arc(mid, r - 34, PI * 0.5 - 0.5 * p.breath, PI * 0.5 + 0.5 * p.breath, 32, Color(JADE if p.breath > 0.35 else RED, 0.8), 3)
	var hint := "Hold Breath to steady your aim" if Controls.touch and not Controls.pad else "%s  hold breath" % Controls.hint("run")
	if rifle.gun.doing == "bolt": hint = "working the bolt"
	elif rifle.gun.chamber == 2: hint = "let go to work the bolt"
	elif p.holding_breath: hint = ""
	elif rifle.rested(): hint += "      rifle at rest"
	txt(Vector2(mid.x, mid.y + r - 48), hint, 13, Color(PAPER, 0.75), BOLD, 1, true)
	var n: int = rifle.gun.count() - rifle.gun.coming
	for i in 6: _fill_rect(Rect2(mid.x - 40 + i * 14, mid.y + r * 0.72, 5, 16), GOLD if i < n else Color(INK, 0.6))
	var who: Node3D = game.view.who_in_sight()
	if who and who.up():
		_touch("face", who.id)
		_meter = minf(1.0, _meter + 0.03) if _was.get("last", -1) == who.id else 0.0
		_was.last = who.id
		var a := clampf(_meter * 2.0 - 0.6, 0.0, 1.0)
		txt(Vector2(mid.x, mid.y + r * 0.4), who.title.left(1).to_upper() + who.title.substr(1), 24, Color(PAPER, a), SERIF, 1, true)
		if who.is_in_group("figures") and who.row.has("office"): txt(Vector2(mid.x, mid.y + r * 0.4 + 25), who.row.office, 15, Color(GOLD, a), BOLD, 1, true)
