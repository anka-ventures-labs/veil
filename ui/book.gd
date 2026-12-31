extends "res://ui/ink.gd"
## The map and the notes: the land as far as it has been walked, the missions
## of each Act, people, those who are to be dealt with as far as they are known,
## and every paper that has been read.

const Controls := preload("res://game/controls.gd")
const LEAVES := ["Map", "Missions", "People", "Targets", "Papers", "Lessons"]
const Manual := preload("res://game/fieldbook.gd")
const Artifact := preload("res://ui/artifact.gd")
var field: RefCounted
const SIZE_OF := {"shop_a": [10.5, 8], "shop_b": [10.5, 9], "shop_c": [17, 10], "shop_d": [5, 9], "house_main": [11, 7.5], "house_wing": [9, 5], "house_gate": [4, 4],
	"house_poor": [8, 5]}
## What stands where, in plain words, for the search.
const PLACES := [["The Tians' farm", "farm_house"], ["The well at the farm", "farm_well"], ["Broken shrine", "hermitage"], ["Stone Ford", "hamlet"], ["Tax post", "levy_post"], ["Ferry", "ferry"], ["Roadside shrine", "roadside_shrine"], ["Graves", "graves"],
	["Magistrate's hall", "yamen_hall"], ["Magistrate's gate", "yamen_gate"], ["Jin Luo's mansion", "mansion"], ["Middle salt store", "salt_store_111"], ["West salt store", "salt_store_90"], ["East salt store", "salt_store_132"],
	["Archive library", "library"], ["Archive gate", "archive_gate"], ["Lin Yue's house", "censor_house"], ["Pond pavilion", "pond_pavilion"], ["Command hall", "command_hall"], ["Armoury", "armoury"], ["Barracks gate", "barracks_gate"],
	["Temple hall", "temple_hall"], ["Temple gate", "temple_gate"], ["Temple hospital", "hospice_1"], ["Last sickroom", "hospice_3"], ["Great bell", "bell"], ["Gardener's house", "gardener"], ["Throne hall", "throne"], ["The Emperor's rooms", "residence"], ["Palace, west side hall", "palace_side_001"],
	["Market tower", "market_tower"], ["Great bridge", "great_bridge"]]
const HUE := {"water": Color("2f5663"), "pond": Color("2f5663"), "garden": Color("2b3d33"), "court": Color("33403f"), "yard": Color("2c393b"), "drill": Color("3c3a30")}

var leaf := 0
var at := 0
var top := 0
var zoom := 1.0
var middle := Vector2.ZERO

var _places: Array[Dictionary] = []
var _backdrop := Node2D.new()
var _clip := ColorRect.new()
var _ground := Node2D.new()
var _discovery := -1
var _search := LineEdit.new()
var _boxes: Array[Rect2] = []

var _papers: Array = []
## [box, mission, way] of the choices on the page of a mission.
var _ways: Array = []
## The map is being searched: what was typed, and which of the finds is chosen.
var seeking := false
var words := ""
var pick := 0
var _finds: Array = []
const FILTERS := ["All", "Places", "People", "Missions", "Services", "Field"]
var panel_open := true
var legend_open := false
var _panel := Rect2()
var _panel_button := Rect2()
var _legend_button := Rect2()
var _label_boxes: Array[Rect2] = []
var _last_me := Vector2.INF
var _detail_x := INF
var _detail_top := 0.
var _detail_max := 0.
var _detail_key := ""
var scroll_axis := 0.
var filter := 0
var _catalog: Array = []
var _contacts := {}
var _filters: Array[Rect2] = []
var _clear := Rect2()
var _first := 0
var _key_boxes: Array[Rect2] = []
var _letter := 0
var _zoom_goal := 0.
var _anchor := Vector2.ZERO
var _pan_keys := {}
var _stick_pan := Vector2.ZERO
var _trigger := Vector2.ZERO
var _return_leaf := -1
var _show_box := Rect2()
var _switch_box := Rect2()
var _mission_tabs: Array[Rect2] = []
var _section := 0
var _portrait: SubViewport
const SECTIONS := ["All", "Active", "Available", "Done"]
var _find_boxes: Array[Rect2] = []
var _go_box := Rect2()
var _seek_box := Rect2()
var _zooms: Array = []
var _pen := Vector2.ZERO
## Where the button went down on the map, and how far the hand has gone since.
var _down := Vector2.INF
## The button to the other places, once there are any.
var _road := Rect2()
var _of := ""
var _dragged := 0.0
var _dirty := true
var _draw_leaf := -1
var _draw_at := -1
var _draw_top := -1
var _draw_zoom := -1.0
var _draw_middle := Vector2.INF
var _draw_seeking := false
var _draw_words := ""
var _draw_pick := -1
var _draw_size := Vector2.ZERO
var _draw_pad := false
var _draw_tracked := ""
var _draw_fsec := -1
var _draw_fq := ""
var _draw_ftyping := false
## The paper that is chosen, on the leaf of papers.
var art: Control = Artifact.new()
## Names waiting for a place on the map, and what no name may be written over.
var _names: Array[Dictionary] = []
var _taken: Array[Rect2] = []


func _ready() -> void:
	_backdrop.show_behind_parent = true
	_backdrop.draw.connect(_draw_backdrop)
	add_child(_backdrop)
	_clip.show_behind_parent = true
	_clip.clip_contents = true
	_clip.color = Color("18242a")
	_clip.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_clip)
	_clip.add_child(_ground)
	_ground.draw.connect(_draw_ground)
	_clip.hide()
	_search.hide()
	_search.max_length = 36
	_search.virtual_keyboard_enabled = false
	_search.theme = Theme.new()
	_search.theme.default_font = BOLD
	_search.theme.default_font_size = 18
	_search.add_theme_color_override("font_color", PAPER)
	_search.add_theme_color_override("caret_color", GOLD)
	_search.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_search.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_search.text_changed.connect(_query)
	_search.text_submitted.connect(func(_text: String) -> void: _go_to(pick))
	_search.gui_input.connect(_search_key)
	add_child(_search)
	art.game = game
	art.hide()
	add_child(art)
	set_process(visible)


func _query(text: String) -> void:
	words = text
	pick = 0
	_look_up()


func _search_key(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode in [KEY_UP, KEY_DOWN, KEY_ESCAPE]:
		typed(e)
		_search.accept_event()


func _draw_backdrop() -> void:
	_backdrop.draw_rect(Rect2(Vector2.ZERO, size), Color("070f16ce"))
	_backdrop.draw_rect(_frame(), Color("101d23"))


# Geometry is recorded once per city/discovery state. While panning
# the renderer only changes the transform of this clipped canvas item.
func _draw_ground() -> void:
	for a: Dictionary in game.world.plan.areas:
		if not HUE.has(a.kind): continue
		var r := Rect2(a.box[0], a.box[1], a.box[2] - a.box[0], a.box[3] - a.box[1])
		var at_ := r.get_center()
		var known := state_known(game.world.district(Vector3(at_.x, 0, at_.y)))
		_ground.draw_rect(r, Color(HUE[a.kind], 1. if known or a.kind == "water" else .35))
	var known_count := 0
	var dim_lines := {}
	for building: Dictionary in _places:
		if state_known(building.ward):
			known_count += 1
		else:
			var col: Color = building.hue_dim
			var segs: PackedVector2Array = dim_lines.get(col, PackedVector2Array())
			var pts: PackedVector2Array = building.pts
			segs.append(pts[0]); segs.append(pts[1])
			segs.append(pts[1]); segs.append(pts[2])
			segs.append(pts[2]); segs.append(pts[3])
			dim_lines[col] = segs
	if known_count > 0:
		var vertices := PackedVector2Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		vertices.resize(4 * known_count)
		colors.resize(4 * known_count)
		indices.resize(6 * known_count)
		const ORDER := [0, 1, 2, 0, 2, 3]
		var idx := 0
		for building: Dictionary in _places:
			if not state_known(building.ward): continue
			var base := idx * 4
			var pts: PackedVector2Array = building.pts
			var hue: Color = building.hue
			for j in 4:
				vertices[base + j] = pts[j]
				colors[base + j] = hue
			for j in 6: indices[idx * 6 + j] = base + ORDER[j]
			idx += 1
		RenderingServer.canvas_item_add_triangle_array(_ground.get_canvas_item(), indices, vertices, colors)
	for col: Color in dim_lines:
		_ground.draw_multiline(dim_lines[col], col, -1.)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		set_process(visible)
		if visible:
			_dirty = true
			queue_redraw()
	elif what == NOTIFICATION_RESIZED:
		_backdrop.queue_redraw()
		_dirty = true
		if visible: queue_redraw()


func reset_view() -> void:
	_section = 0
	_of = ""
	filter = 0
	_return_leaf = -1


func open() -> void:
	at = 0
	top = 0
	_backdrop.queue_redraw()
	if _of != game.world.site.id:
		_last_me = Vector2.INF
		_of = game.world.site.id
		_discovery = -1
		_places.clear()
	if leaf == 0:
		var me: Vector3 = game.player.global_position
		var here := Vector2(me.x, me.z)
		if _last_me == Vector2.INF or _last_me.distance_to(here) > 3.:
			middle = here
			zoom = 3.65
			_last_me = here
			panel_open = true
			filter = 0
	if leaf in [0, 1] and _places.is_empty():
		var chart_walls: Array = game.world.site.chart.get("walls", [])
		var chart_great: Array = game.world.site.chart.get("great", [])
		for b: Dictionary in game.world.plan.buildings:
			var p: Dictionary = game.world.place(b.id)
			if p.is_empty(): continue
			var h := Vector2(p.size.x, p.size.z) * 0.5
			var pts := PackedVector2Array()
			pts.resize(4)
			var rot := Basis(Vector3.UP, p.yaw)
			var q0: Vector3 = p.at + rot * Vector3(-h.x, 0.0, -h.y)
			var q1: Vector3 = p.at + rot * Vector3(h.x, 0.0, -h.y)
			var q2: Vector3 = p.at + rot * Vector3(h.x, 0.0, h.y)
			var q3: Vector3 = p.at + rot * Vector3(-h.x, 0.0, h.y)
			pts[0] = Vector2(q0.x, q0.z)
			pts[1] = Vector2(q1.x, q1.z)
			pts[2] = Vector2(q2.x, q2.z)
			pts[3] = Vector2(q3.x, q3.z)
			var is_wall: bool = p.kind in ["yard_wall", "palace_wall", "city_wall", "city_bastion", "city_corner", "yard_corner", "palace_corner", "yard_wall_end"] or p.kind in chart_walls
			var is_great: bool = p.kind in ["hall_yamen", "hall_temple", "pagoda", "hall_throne", "library", "barracks", "mansion", "market_tower", "palace_gate", "city_gate"] or p.kind in chart_great
			var hue := Color("8d9089") if is_wall else (Color("a5543c") if is_great else Color("6d6a5f"))
			_places.append({"pts": pts, "ward": game.world.district(p.at), "wall": is_wall, "great": is_great, "hue": hue, "hue_dim": Color(hue, 0.28)})
	if leaf == 0: game.guide.look()
	_enter_leaf()


func _enter_leaf() -> void:
	_detail_key = ""
	scroll_axis = 0.
	_zoom_goal = 0.
	_stick_pan = Vector2.ZERO
	_trigger = Vector2.ZERO
	_pan_keys.clear()
	_return_leaf = -1
	seeking = false
	if leaf == 0:
		legend_open = false
		var discovery: int = game.state.found.hash()
		if discovery != _discovery:
			_discovery = discovery
			_ground.queue_redraw()
		_catalog = index()
		_contacts.clear()
		for row: Array in _catalog:
			if row[3] == 2 and not business(row[4], row[0]).is_empty(): _contacts[row[4]] = row
		seek(false)
	_down = Vector2.INF
	_boxes.clear()
	_ways.clear()
	_go_box = Rect2()
	_show_box = Rect2()
	_switch_box = Rect2()
	game.lessons.notes.view(leaf)
	if leaf == Manual.PAGE:
		if not field: field = preload("res://ui/lesson_page.gd").new(self)
		field.open()
	elif leaf == 4:
		_papers = game.state.papers.duplicate()
		_papers.reverse()
		if game.lessons.notes.learning_book(): at = maxi(0,_papers.find("team_list"))
	_dirty = true
	queue_redraw()


func _process(dt: float) -> void:
	if not visible: return
	if scroll_axis: scroll_detail(scroll_axis * dt * 540.)
	if leaf == 0:
		var dir := _stick_pan
		for key: int in _pan_keys: dir += _pan_keys[key]
		if not dir.is_zero_approx(): _pan(-dir.limit_length() * dt * 530.)
		if not _trigger.is_zero_approx(): _zoom_at(exp((_trigger.y - _trigger.x) * dt * 1.8), _chart().get_center())
		if _zoom_goal > 0.:
			var next := lerpf(zoom, _zoom_goal, 1. - exp(-dt * 21.))
			if absf(next - _zoom_goal) < .002:
				next = _zoom_goal
				_zoom_goal = 0.
			_zoom_at(next / zoom, _anchor)
	var tracked: String = game.state.tracked
	var fsec: int = field.section if (leaf == Manual.PAGE and field != null) else -1
	var fq: String = field.query if (leaf == Manual.PAGE and field != null) else ""
	var ftyping: bool = field.typing if (leaf == Manual.PAGE and field != null) else false
	if _dirty or leaf != _draw_leaf or at != _draw_at or top != _draw_top or zoom != _draw_zoom or middle != _draw_middle or seeking != _draw_seeking or words != _draw_words or pick != _draw_pick or size != _draw_size or Controls.pad != _draw_pad or tracked != _draw_tracked or fsec != _draw_fsec or fq != _draw_fq or ftyping != _draw_ftyping:
		_dirty = false
		_draw_leaf = leaf
		_draw_at = at
		_draw_top = top
		_draw_zoom = zoom
		_draw_middle = middle
		_draw_seeking = seeking
		_draw_words = words
		_draw_pick = pick
		_draw_size = size
		_draw_pad = Controls.pad
		_draw_tracked = tracked
		_draw_fsec = fsec
		_draw_fq = fq
		_draw_ftyping = ftyping
		queue_redraw()


func _count() -> int:
	match leaf:
		0: return maxi(1, _finds.size())
		1: return maxi(1, _journal().size())
		2: return maxi(1, _friends().size())
		3: return maxi(1, game.acts.targets().size())
		4: return maxi(1, game.state.papers.size())
		_: return maxi(1, field.rows.size())


func move(way: Vector2i) -> void:
	if keyboard():
		_letter = posmod(_letter + way.x + way.y * 10, 30)
		_dirty = true
	elif leaf == 0:
		panel_open = true
		legend_open = false
		_dirty = true
		if way.x: set_filter(posmod(filter + way.x, FILTERS.size()))
		else: pick = clampi(pick + way.y, 0, maxi(0, _finds.size() - 1))
	elif leaf == Manual.PAGE and way.x != 0: field.select(posmod(field.section+way.x,Manual.GROUPS.size()))
	elif way.y != 0: at = posmod(at + way.y, _count())
	elif way.x != 0 and leaf == 1: section(posmod(_section + way.x, SECTIONS.size()))
	elif way.x != 0 and leaf in [2, 3]: game.open_book(5 - leaf)
	elif way.x != 0: game.ui.cycle(way.x)
	game.cues.play("focus")


func turn_leaf(way: int) -> void:
	game.open_book(posmod(leaf + way, LEAVES.size()))
	game.cues.play("paper")


func choose() -> void:
	if keyboard():
		_type_letter(_letter)
		return
	if leaf == 0:
		if legend_open: toggle_legend()
		elif not panel_open: mark_centre()
		else: _go_to(pick)
		return
	if leaf == Manual.PAGE:
		field.choose()
		return
	if leaf == 1:
		var rows := _journal()
		if at < rows.size() and game.missions.doing(rows[at].id):
			_track(rows[at].id)
		return
	if leaf == 2:
		var friends := _friends()
		if at < friends.size() and _can_go_to(friends[at].id):
			var id_: String = friends[at].id
			game.state.tracked = "" if game.state.tracked == id_ else id_
			game.guide.look()
			game.cues.play("choose")
		return
	if leaf == 4:
		if not game.state.papers.is_empty():
			game.reading = _papers[at]
			game.open("read")
		return
	var all: Array = game.acts.targets().map(func(n: Dictionary) -> String: return n.id)
	if at >= all.size(): return
	var id: String = all[at]
	# He only stands where his mission puts him: to track him is to follow that.
	if game.court.who(id) == null and not id in ["trader", "hideout"]:
		for a: Dictionary in game.acts.rows: if a.get("dossier", {}).get("id", "") == id and game.missions.doing(a.boss.mission): _track(a.boss.mission)
		return
	if id in ["trader", "hideout"] or not game.state.fates.has(id): game.state.tracked = "" if game.state.tracked == id else id
	game.cues.play("choose")


func _track(mission: String) -> void:
	game.missions.follow(mission)
	game.state.tracked = ""
	_dirty = true
	if visible: queue_redraw()
	game.cues.play("choose")


func number(i: int) -> void:
	if leaf == Manual.PAGE:
		field.select(i)
		return
	if leaf == 1:
		var rows := _journal()
		if at < rows.size() and i < game.missions.options(rows[at].id).size(): _take_way(rows[at].id, game.missions.options(rows[at].id)[i].id)
		return
	if leaf == 0 and i < FILTERS.size(): set_filter(i)
	elif i < _count(): at = i


func back() -> void:
	if leaf == Manual.PAGE and field.cancel(): return
	if leaf == 0 and legend_open:
		toggle_legend()
		return
	if leaf == 0 and (seeking or words != ""):
		seek(false)
		return
	if leaf == 0 and _return_leaf >= 0:
		game.open_book(_return_leaf)
		return
	if leaf == 3:
		game.open_book(2)
		return
	game.open("")


# ------------------------------------------------------------------- finding

## Snapshot only what the campaign has disclosed. Rebuild on entry,
## never for each letter or frame of a pan.
func index() -> Array:
	var out: Array = []
	var found: Dictionary = game.state.found
	var put := func(label: String, kind: String, at_: Variant, group := 4, id := "") -> void:
		if at_ is Vector3: out.append([label, kind, at_, group, id])
	for row: Array in PLACES if game.world.site.chart.names.is_empty() else game.world.site.chart.names:
		var p: Dictionary = game.world.place(row[1])
		if p.is_empty(): continue
		if found.has("place " + row[1]) or (row[1] not in game.LEARN_PLACES and found.has(game.world.district(p.at))):
			put.call(row[0], "place", p.at, 1)
	var districts := {}
	for d: Dictionary in game.world.plan.districts:
		if not found.has(d.name) or districts.has(d.name): continue
		districts[d.name] = true
		put.call(d.name, "district", Vector3((d.box[0] + d.box[2]) * .5, 0, (d.box[1] + d.box[3]) * .5), 1)
	for m: Dictionary in game.marks.of("perch"):
		if found.has("perch " + str(m.id)): put.call(m.name, "lookout", m.at, 1)
	for f: Dictionary in _friends():
		if f.id != "self" and _can_go_to(f.id): put.call(f.name, "person", game.court.who(f.id).global_position, 2, f.id)
	for n: Dictionary in game.acts.known():
		if game.state.know("seen." + n.id) and _can_go_to(n.id):
			put.call(n.name, n.office, game.court.who(n.id).global_position, 2, n.id)
	if _city_spots():
		for t: Dictionary in game.marks.of("trader").slice(0, 1): put.call(game.world.site.trader.get_slice(",", 0), "trader", t.at)
	for kind: Array in [["notice", "Notice board"], ["hideout", "Shelter"], ["ladder", "Ladder"], ["hide", "Hay"], ["barrel", "Barrel"], ["drum", "War drum"]]:
		var marks: Array = game.marks.of(kind[0])
		for i in marks.size():
			if found.has("%s %d" % [kind[0], i]): put.call(kind[1], "hiding place" if kind[0] in ["hide", "barrel"] else "field", marks[i].at, 5 if kind[0] in ["hide", "barrel", "ladder", "drum"] else 1)
	for y: Dictionary in game.riding.stables():
		if y.found: put.call(y.name, "stable", y.at)
	if game.riding.fav(): put.call(game.riding.fav().title, "your horse", game.riding.fav().global_position)
	for i: int in game.state.stashes:
		if i < game.chests.rows.size(): put.call("Safehouse", "yours", game.chests.rows[i].at)
	if game.healing.su_closet_open(): put.call("Su Yin's safehouse", "hide · sleep · stash", game.healing.su_closet_at())
	if _services_known():
		put.call("Teahouse", "tea · energy", game.healing.tea_at())
		put.call("Inn", "sleep · food", game.healing.inn_at())
		put.call("Food store", "food · health", game.healing.food_store_at())
	if game.state.base >= 0: put.call("Hideout", "yours", game.home_at())
	for s: Dictionary in game.travel.stops() if game.travel.anywhere() else []: put.call(s.name, "travel", s.at)
	for r: Dictionary in game.missions.under_way():
		if game.missions.shut(r.id): continue
		if r.id == "weather" and game.missions.two_roads():
			for opt: Dictionary in game.missions.options("weather"):
				put.call(opt.name, "mission", game.find(opt.steps[0].mark), 3)
			continue
		put.call(r.title, "mission", game.find(game.missions.now(r.id).get("mark", {})), 3, r.id)
	return out


func _services_known() -> bool:
	if _city_spots() or game.zones.inside(game.world.site.inside, game.player.global_position, 18.): return true
	for d: Dictionary in game.world.plan.districts:
		if d.name != "Outside the walls" and game.state.found.has(d.name): return true
	return false


func toggle_panel() -> void:
	panel_open = not panel_open
	legend_open = false
	seek(false)


func toggle_legend() -> void:
	legend_open = not legend_open
	_dirty = true


func panel_at(p: Vector2) -> bool:
	return _panel.has_point(p) or _panel_button.has_point(p) or _legend_button.has_point(p) or keyboard()


func set_filter(i: int) -> void:
	panel_open = true
	legend_open = false
	filter = i
	pick = 0
	_look_up()
	_dirty = true


func seek(on := true) -> void:
	seeking = on
	if on:
		panel_open = true
		legend_open = false
	_search.text = ""
	_stick_pan = Vector2.ZERO
	_trigger = Vector2.ZERO
	if not on: _search.hide()
	_pan_keys.clear()
	_dirty = true
	words = ""
	pick = 0
	_look_up()


func _look_up() -> void:
	var ask := words.to_lower().strip_edges()
	var me: Vector3 = game.player.global_position
	var tracked: String = game.missions.followed().get("id", "")
	var best := {}
	var rank := {}
	for row: Array in _catalog:
		if filter and filter != row[3]: continue
		var title: String = row[0].to_lower()
		if ask == "" and row[3] == 5 and filter != 5: continue
		if ask != "" and ask not in title and ask not in row[1].to_lower(): continue
		var distance: float = row[2].distance_to(me)
		var priority := 6
		match row[3]:
			3: priority = 0 if row[4] == tracked else 1
			2: priority = 2 if _contacts.has(row[4]) else 6
			4: priority = 4 if row[1] == "travel" else 3
			1: priority = 5
		if ask != "": priority = 0 if title.begins_with(ask) else 1
		var score := priority * 100000. + distance
		if rank.has(title) and rank[title] <= score: continue
		best[title] = row
		rank[title] = score
	_finds = best.values()
	_finds.sort_custom(func(a: Array, b: Array) -> bool: return rank[a[0].to_lower()] < rank[b[0].to_lower()])
	pick = clampi(pick, 0, maxi(0, _finds.size() - 1))


## Letters while the map is searched. Returns whether the key was for that.
func typed(e: InputEventKey) -> bool:
	if leaf in [1, 2] and (e.physical_keycode == KEY_SPACE or e.keycode == KEY_SPACE):
		show_on_map()
		return true
	if leaf == Manual.PAGE: return field.key(e)
	if leaf != 0: return false
	var key := e.physical_keycode if e.physical_keycode else e.keycode
	if not seeking:
		if key in [KEY_W, KEY_A, KEY_S, KEY_D]:
			_pan_keys[key] = {KEY_W: Vector2.UP, KEY_S: Vector2.DOWN, KEY_A: Vector2.LEFT, KEY_D: Vector2.RIGHT}[key]
			return true
		if key == KEY_TAB:
			if not e.echo: toggle_panel()
			return true
		if key == KEY_L:
			if not e.echo: toggle_legend()
			return true
		if key == KEY_SPACE:
			mark_centre()
			return true
		if key == KEY_DELETE:
			clear_pin()
			return true
		if key == KEY_T and game.travel.anywhere():
			game.open("places")
			return true
		if key == KEY_SLASH or key == KEY_F:
			seek()
			return true
		if key in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD]:
			scroll_zoom(1.25, _chart().get_center())
			return true
		if key in [KEY_MINUS, KEY_KP_SUBTRACT]:
			scroll_zoom(0.8, _chart().get_center())
			return true
		return false
	match key:
		KEY_ESCAPE: seek(false)
		KEY_ENTER, KEY_KP_ENTER: _go_to(pick)
		KEY_UP: pick = maxi(0, pick - 1)
		KEY_DOWN: pick = mini(maxi(0, _finds.size() - 1), pick + 1)
		KEY_BACKSPACE:
			words = words.left(-1)
			_look_up()
		_:
			if e.unicode >= 32 and words.length() < 24:
				words += char(e.unicode)
				pick = 0
				_look_up()
	return true


## The map to it, and a waypoint on it.
func _go_to(i: int) -> void:
	if i < 0 or i >= _finds.size(): return
	var to: Vector3 = _finds[i][2]
	jump(to)
	seek(false)
	panel_open = false
	if _finds[i][4] != "":
		if _finds[i][3] == 2: game.state.tracked = _finds[i][4]
		else: _track(_finds[i][4])
		game.guide.look()
		return
	if not game.state.tracked.begins_with("@") or game.guide.target().is_empty() or Vector2(game.guide.target().at.x - to.x, game.guide.target().at.z - to.z).length() > 3.0:
		game.state.tracked = ""
		game.guide.pin(to.x, to.z)
	game.cues.play("choose")


func jump(to: Vector3) -> void:
	middle = Vector2(to.x, to.z)
	_zoom_goal = 0.
	zoom = maxf(zoom, 3.65)
	_dirty = true


func mark_centre() -> void:
	game.guide.pin(middle.x, middle.y)
	_dirty = true


func clear_pin() -> void:
	game.state.tracked = ""
	game.guide.look()
	_dirty = true


func scroll_zoom(by: float, on: Vector2) -> void:
	_anchor = on
	_zoom_goal = clampf((_zoom_goal if _zoom_goal > 0. else zoom) * by, .34, 6.)


func _zoom_at(by: float, on: Vector2) -> void:
	var c := _chart()
	var under := middle + (on - c.get_center()) / _scale()
	zoom = clampf(zoom * by, 0.34, 6.0)
	# What is under the hand stays under it.
	middle = under - (on - c.get_center()) / _scale()
	_pan(Vector2.ZERO)


## Two fingers on a trackpad: together they move the map, apart they bring it nearer.
func pinch(by: float, on: Vector2) -> void:
	if leaf == 0:
		_zoom_goal = 0.
		_zoom_at(by, on)


func swipe(by: Vector2) -> void:
	if leaf == 0: _pan(-by * 9.0)
	elif absf(by.y) > 0.35: at = clampi(at + int(signf(by.y)), 0, _count() - 1)


func detail_at(p: Vector2) -> bool:
	return _detail_max > 0. and p.x >= _detail_x


func scroll_detail(by: float) -> void:
	var next := clampf(_detail_top + by, 0., _detail_max)
	if next != _detail_top:
		_detail_top = next
		_dirty = true


func detail_start(id: String, p: Vector2) -> float:
	if _detail_key != id:
		_detail_key = id
		_detail_top = 0.
	_detail_x = p.x
	return p.y - _detail_top


func detail_end(y: float, bottom: float) -> void:
	_detail_max = maxf(0., y + _detail_top - bottom)
	if _detail_max > 0.:
		var f := hub_frame()
		var span := bottom - f.position.y - 120.
		var bar := span * span / (span + _detail_max)
		draw_rect(Rect2(f.end.x - 19, f.position.y + 120 + (span - bar) * _detail_top / _detail_max, 4, bar), GOLD)


func wheel(way: int) -> void:
	if not Controls.touch and detail_at(get_local_mouse_position()):
		scroll_detail(way * 68.)
		return
	if leaf == 0 and panel_at(get_local_mouse_position()): pick = clampi(pick + way, 0, maxi(0, _finds.size() - 1))
	elif leaf == 0: scroll_zoom(1.2 if way < 0 else 1.0 / 1.2, get_local_mouse_position() if _chart().has_point(get_local_mouse_position()) else _chart().get_center())
	elif leaf == 4 and art.visible and art.get_rect().has_point(get_local_mouse_position()) and art.most > 0.0: art.scroll(way)
	else: at = clampi(at + way, 0, _count() - 1)
	_pan(Vector2.ZERO)


func let_go() -> void:
	# Pressed and let go in one place: a waypoint. Dragged: only the map moved.
	if leaf == 0 and _down != Vector2.INF and _dragged < 7.0:
		var w := middle + (_down - _chart().get_center()) / _scale()
		game.guide.pin(w.x, w.y)
		_dirty = true
		if visible: queue_redraw()
		game.cues.play("choose")
	_down = Vector2.INF


func point(p: Vector2, by: Vector2, held: bool) -> void:
	if held and leaf == 0 and _chart().has_point(p) and (_down != Vector2.INF or Controls.touch):
		_dragged += by.length()
		_pan(by)
		return
	for i in _boxes.size():
		if _boxes[i].has_point(p):
			var next := i + top
			if next != at:
				at = next
				_dirty = true
				if visible: queue_redraw()
			return


func click(p: Vector2) -> void:
	if keyboard():
		for i in _key_boxes.size():
			if _key_boxes[i].has_point(p):
				_type_letter(i)
				return
	if leaf == Manual.PAGE:
		field.click(p)
		return
	if _switch_box.has_point(p):
		game.open_book(5 - leaf)
		return
	if _show_box.has_point(p):
		show_on_map()
		return
	if leaf == 1:
		for i in _mission_tabs.size():
			if _mission_tabs[i].has_point(p):
				section(i)
				return
		if _go_box.has_point(p):
			choose()
			return
	if leaf == 2:
		# One click shows somebody, the button leads there.
		for i in _boxes.size(): if _boxes[i].has_point(p): at = i + top
		if _go_box.has_point(p): choose()
		else: game.cues.play("focus")
		return
	if leaf == 0:
		if _panel_button.has_point(p):
			if legend_open: toggle_legend()
			else: toggle_panel()
			return
		if _legend_button.has_point(p):
			toggle_legend()
			return
		if _road.has_point(p):
			game.open("places")
			return
		if _seek_box.has_point(p):
			seek(not seeking and words.is_empty())
			return
		if _clear.has_point(p):
			clear_pin()
			return
		for i in _filters.size():
			if _filters[i].has_point(p):
				set_filter(i)
				return
		for i in _find_boxes.size():
			if _find_boxes[i].has_point(p):
				_go_to(i + _first)
				return
		if panel_at(p): return
		for z: Array in _zooms:
			if z[0].has_point(p):
				scroll_zoom(z[1], _chart().get_center())
				return
	if leaf == 1: for w: Array in _ways:
		if w[0].has_point(p):
			_take_way(w[1], w[2])
			return
	_down = p if leaf == 0 and _chart().has_point(p) else Vector2.INF
	_dragged = 0.0
	for i in _boxes.size():
		if _boxes[i].has_point(p):
			at = i + top
			if leaf != 1: choose()


func _pan(by: Vector2) -> void:
	middle -= by / _scale()
	var most: Array = game.world.site.chart.reach
	middle = middle.clamp(Vector2(most[0], most[1]), Vector2(most[2], most[3]))


func _city_spots() -> bool:
	return game.state.place != "lingzhou" or int(game.state.missions.get("act", 1)) >= 2 or game.state.know("ma.met") or game.state.base >= 0


func _ids() -> Array:
	var out: Array = game.acts.known().map(func(n: Dictionary) -> String: return n.id)
	if _city_spots(): out.append_array(["trader", "hideout"])
	return out


# ------------------------------------------------------------------- drawing

func _frame() -> Rect2:
	return hub_frame()


func _chart() -> Rect2:
	var f := _frame()
	return Rect2(0, 96 if phone_hub() else 80, size.x, size.y - (96 if phone_hub() else 130))


func _scale() -> float:
	return _chart().size.y / 366.0 * zoom


func _draw() -> void:
	art.visible = leaf == 4 and not game.state.papers.is_empty()
	var f := _frame()
	hub_header(f, false)
	_clip.visible = leaf == 0
	if leaf != 0 or not seeking or keyboard(): _search.hide()
	_boxes.clear()
	_ways.clear()
	_detail_max = 0.
	match leaf:
		0: _city(f)
		1: _journal_leaf(f)
		2: _people(f)
		3: _targets(f)
		4: _paper_list(f)
		Manual.PAGE: field.draw(f)
	if _detail_max > 0.:
		if _detail_top > 0.:
			draw_rect(Rect2(f.position.x, 0, f.size.x, f.position.y + 86.), Color("101d23"))
			hub_header(f, false)
		if not phone_hub(): draw_rect(Rect2(f.position.x, f.end.y - 55, f.size.x, size.y - f.end.y + 55), Color("101d23"))
	var help := ["Drag to move     Click to mark     + / –   Zoom     /   Search", "Enter   Track     1–4   Choose a way", "Enter   Track     Left / Right   Targets", "Left / Right   People", "Enter   Read paper", "Left / Right   Sections     /   Search"][leaf] as String
	if Controls.pad: help = "A   Select     B   Back"
	elif Controls.touch: help = "Tap to choose     Swipe to scroll"
	if leaf == 0:
		help = "Stick   Pan    LT / RT   Zoom    X   Search    D-pad   Browse    L3   List    R3   Mark    A   Go" if Controls.pad else "WASD   Pan     + / –   Zoom     /   Search     Tab   List     L   Legend     Space   Mark     Delete   Clear"
	if leaf == 1: help = "Left / Right   Status     Enter   Track     Space   Show on map     1–4   Choose a way"
	if leaf in [1, 2] and Controls.pad: help = "A   Track     X   Show on map     Left / Right   Browse" + ("     Y   Next way" if leaf == 1 else "")
	elif leaf in [1, 2] and Controls.touch: help = "Tap a name for details"
	elif leaf == 2: help = "Enter   Track     Space   Show on map     Left / Right   Targets"
	if keyboard(): _draw_keys(f)
	if game.lessons.notes.learning_book():
		var n := Manual.position(game.state)
		var tip := Manual.direction(game.state,true)
		var band := Rect2(f.position.x+16.,f.end.y-47.,f.size.x-32.,43.)
		draw_rect(band,Color("263533"))
		for i in 4: diamond(band.position+Vector2(20.+i*17.,21.),5.,JADE if i<n else PAPER,i<n)
		rich(band.position+Vector2(99.,8.),tip,band.size.x-109.,15)
	else: hub_foot(f, help)


func _to(p: Vector2, c: Rect2) -> Vector2:
	return c.get_center() + (p - middle) * _scale()


func _city(f: Rect2) -> void:
	var c := _chart()
	var s := _scale()
	var orig := c.get_center() - middle * s
	_clip.position = c.position
	_clip.size = c.size
	_ground.position = orig - c.position
	_ground.scale = Vector2.ONE * s
	_names.clear()
	var touch := phone_hub()
	var h := 94. if touch else 52.
	var gutter := 24.
	var wide := 658. if touch else 432.
	var o := c.position + Vector2(gutter, gutter)
	var max_y := c.end.y - gutter
	_panel = Rect2(o, Vector2(wide, minf(max_y - o.y, h * 9.4))) if panel_open or legend_open else Rect2()
	_panel_button = Rect2(o + Vector2(wide - h, 0), Vector2(h, h)) if panel_open else Rect2(o, Vector2(210, h))
	_legend_button = Rect2(c.end.x - gutter - 174., max_y - h, 174., h)
	_road = Rect2(_legend_button.position - Vector2(188, 0), Vector2(176, h)) if game.travel.anywhere() else Rect2()
	_clear = Rect2(c.end.x - gutter - 260, max_y - h * 2 - 10, 260, h) if game.state.tracked != "" else Rect2()
	_zooms = [[Rect2(c.end.x - h - gutter, o.y, h, h), 1.4], [Rect2(c.end.x - h - gutter, o.y + h + 8, h, h), 1. / 1.4]]
	_taken.clear()
	for rect: Rect2 in [_panel, _panel_button, _legend_button, _road, _clear, _zooms[0][0], _zooms[1][0], Rect2(c.get_center() - Vector2(18, 18), Vector2(36, 36))]:
		if rect.has_area(): _taken.append(rect.grow(8))
	_taken.append(Rect2(c.end.x - h - gutter - 80, o.y, 70, h))
	if filter == 0: _marks(c, s, orig)
	else:
		for row: Array in _finds:
			var q := orig + Vector2(row[2].x, row[2].z) * s
			if c.grow(-10).has_point(q):
				diamond(q, 6, JADE if filter == 2 else GOLD, true)
				_sign(q, 7)
				_name(2., q, row[0], 14, PAPER, BOLD)
		_player_mark(c, s, orig)
	if filter in [0, 1]: _wards(c, s, orig)
	_write_names(c)
	txt(Vector2(c.end.x - h - gutter - 40, o.y + h * .62), "N", 21, PAPER, BOLD, 1, true)
	for i in 2: _chip(_zooms[i][0], "+" if not i else "–")
	if _road.has_area(): _chip(_road, "Travel" if touch else ("Travel   Y" if Controls.pad else "Travel   T"), true)
	if _clear.has_area(): _chip(_clear, "Clear marker")
	_chip(_legend_button, "Legend", legend_open)
	if middle.distance_to(Vector2(game.player.global_position.x, game.player.global_position.z)) * s > 16.:
		for dir: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
			draw_line(c.get_center() + dir * 6, c.get_center() + dir * 14, PAPER, 2.)
	_filters.clear()
	_find_boxes.clear()
	_seek_box = Rect2()
	if _panel.has_area():
		draw_rect(_panel.grow(4), Color("07121699"))
		draw_rect(_panel, Color("0d1b21fa"))
	if legend_open:
		_search.hide()
		txt(o + Vector2(24, h * .68), "Map symbols", 25, GOLD, SERIF)
		_chip(Rect2(o.x + wide - h, o.y, h, h), "×")
		_panel_button = Rect2(o.x + wide - h, o.y, h, h)
		_legend(o + Vector2(32, h + 32), wide - 54.)
		return
	_chip(_panel_button, "×" if panel_open else "Search map")
	if not panel_open: return
	var right := Rect2(o, Vector2(wide - h - 6., h))
	_seek_box = right
	draw_rect(right, Color("27383d"))
	draw_rect(right, GOLD if seeking else RULE, false, 1.5)
	var label := words + ("|" if seeking else "") if seeking or words != "" else ("Search the map" if touch else "Search the map     " + ("X" if Controls.pad else "/"))
	if seeking and not keyboard():
		_search.position = right.position + Vector2(14, 0)
		_search.size = right.size - Vector2(28, 0)
		if _search.text != words:
			_search.text = words
			_search.caret_column = words.length()
		if not _search.visible:
			_search.show()
			_search.grab_focus()
	else:
		while label.length() > 1 and width(label, 18, BOLD) > right.size.x - 28: label = label.substr(1)
		txt(right.position + Vector2(20, h * .5 + pt(18) * .35), label, 18, PAPER if seeking else MUTE, BOLD)
	for i in FILTERS.size():
		var step := (wide - 24.) / 3.
		var box := Rect2(o + Vector2(12 + step * (i % 3), h + 12 + floori(i / 3.) * (h + 5)), Vector2(step - 5, h))
		_filters.append(box)
		_chip(box, FILTERS[i], filter == i)
	_found(o + Vector2(12, 3 * h + 28), wide - 24., _panel.end.y - 6.)


## Shared text entry on a controller or a touchscreen, including web builds
## without a native soft keyboard. Hardware keyboards still use typed().
func keyboard() -> bool:
	return (Controls.pad or Controls.touch) and ((leaf == 0 and seeking) or (leaf == 5 and field and field.typing))


func _type_letter(i: int) -> void:
	var e := InputEventKey.new()
	e.pressed = true
	if i == 29: e.keycode = KEY_ENTER
	elif i == 28: e.keycode = KEY_BACKSPACE
	else: e.unicode = "ABCDEFGHIJKLMNOPQRSTUVWXYZ '" .unicode_at(i)
	if i == 29 and leaf == 0: seeking = false
	else: typed(e)
	_dirty = true


func _draw_keys(f: Rect2) -> void:
	var d := 97. if phone_hub() else 68.
	var o := Vector2(f.end.x - d * 10 - 32, f.get_center().y - d * 1.5)
	_key_boxes.clear()
	draw_rect(Rect2(o - Vector2(16, 16), Vector2(d * 10 + 32, d * 3 + 32)), INK)
	for i in 30:
		var box := Rect2(o + Vector2(i % 10 * d, i / 10 * d), Vector2(d - 5, d - 5))
		_key_boxes.append(box)
		var here := Controls.pad and i == _letter
		draw_rect(box, GOLD if here else Color("30424a"))
		var label: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"[i] if i < 26 else ["Space", "'", "Del", "OK"][i - 26]
		txt(box.get_center() + Vector2(0, 7), label, 19 if i < 26 else 13, INK if here else PAPER, BOLD, 1)


## A name for something on the map. Lower numbers choose first; `spot` is how
## far round its sign a name must keep, and a ward's name, which has no sign,
## stands on the middle of its place instead of beside it.
func _name(rank: float, at_: Vector2, s: String, size_: float, c: Color, font: Font = SANS, spot := 9.0) -> void:
	_names.append({"rank": rank, "at": at_, "text": s, "size": size_, "ink": c, "font": font, "spot": spot})


## A sign that a name may not cover.
func _sign(at_: Vector2, r: float) -> void:
	_taken.append(Rect2(at_ - Vector2(r, r), Vector2(r, r) * 2.0))


## The wards, the wide before the narrow. One that is laid out in more boxes
## than one is named once, in the box that shows most; one that is much narrower
## on the page than its name waits until he looks closer.
func _wards(c: Rect2, s: float, orig: Vector2) -> void:
	var quiet: Array = game.world.site.chart.quiet
	var most := {}
	for d: Dictionary in game.world.plan.districts:
		if d.name in quiet or not state_known(d.name): continue
		var box := Rect2(orig + Vector2(d.box[0], d.box[1]) * s, Vector2(d.box[2] - d.box[0], d.box[3] - d.box[1]) * s)
		var seen := box.intersection(c)
		if seen.get_area() > most.get(d.name, {"seen": Rect2()}).seen.get_area(): most[d.name] = {"box": box, "seen": seen}
	for name_: String in most:
		var box: Rect2 = most[name_].box
		var at_ := Vector2(box.get_center().x, box.position.y + 9.0 * s)
		if box.size.x * 1.9 < width(name_, 15, BOLD) or not c.grow(-14).has_point(at_): continue
		_name(4.0 - minf(0.9, box.get_area() / 1e7), at_, name_, 15, Color(PAPER, 1.0 if game.state.found.has(name_) else 0.75), BOLD, 0.0)


## Each name where it fits: beside its sign, or on the other side, or over or
## under it. Where there is no room the sign stands alone, and a name that is on
## the map already is not written again.
func _write_names(c: Rect2) -> void:
	_names.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.rank < b.rank)
	var room := c.grow(-5)
	_label_boxes.clear()
	var said := {}
	for n: Dictionary in _names:
		if said.has(n.text): continue
		var font: Font = n.font
		if n.spot == 0. and zoom < 1.45: continue
		var sz := maxf(n.size, 18. if n.spot > 0. else 21.)
		var w := width(n.text, sz, font)
		var up := font.get_ascent(pt(sz))
		var high := up + font.get_descent(pt(sz))
		var spot: float = n.spot + 10. if n.spot > 0 else 0.
		var tries: Array[Vector2] = []
		if spot <= 0.0: for dy: float in [0.0, high, -high, high * 2.0]: tries.append(Vector2(-w * 0.5, dy))
		else: tries.assign([Vector2(spot, up * 0.5), Vector2(-spot - w, up * 0.5), Vector2(-w * 0.5, spot + up), Vector2(-w * 0.5, -spot - 3.0)])
		for way: Vector2 in tries:
			var from: Vector2 = n.at + way
			if spot <= 0.0: from.x = clampf(from.x, room.position.x, maxf(room.position.x, room.end.x - w))
			var box := Rect2(from - Vector2(8, up + 5), Vector2(w + 16, high + 10))
			if not room.encloses(box) or _taken.any(func(b: Rect2) -> bool: return b.intersects(box)): continue
			_taken.append(box.grow(6))
			_label_boxes.append(box)
			said[n.text] = true
			draw_rect(box.grow(-3), Color("091419c9"))
			txt(from, n.text, sz, n.ink, font, 0, true)
			break


func _found(p: Vector2, wide: float, most: float) -> void:
	_find_boxes.clear()
	var me: Vector3 = game.player.global_position
	if _finds.is_empty(): txt(p + Vector2(4, 24), "Nothing by that name.", 16, MUTE)
	var stride := 98. if phone_hub() else 58.
	var count := maxi(1, int((most - p.y) / stride))
	_first = clampi(pick - count + 1, 0, maxi(0, _finds.size() - count))
	for i in range(_first, mini(_first + count, _finds.size())):
		var box := Rect2(p + Vector2(0, (i - _first) * stride), Vector2(wide, stride - 5))
		_find_boxes.append(box)
		var row: Array = _finds[i]
		draw_rect(box, Color("38453f") if i == pick else Color("192930"))
		if i == pick: draw_rect(Rect2(box.position, Vector2(4, box.size.y)), GOLD)
		var label: String = row[0]
		var dist := ("nearest %d m" if row[3] == 5 else "%d m") % roundi(row[2].distance_to(me))
		var color: Color = [PAPER, MUTE, JADE, GOLD, Color("9fd0e8"), MUTE][row[3]]
		diamond(box.position + Vector2(25, box.size.y * .5), 7, color, row[3] == 3)
		var line := box.get_center().y + pt(17) * .35
		txt(Vector2(box.position.x + 47, line), fit_label(label, wide - 76 - width(dist, 15, BOLD), 17), 17, PAPER, BOLD)
		txt(Vector2(box.end.x - 12, line), dist, 15, GOLD, BOLD, 2)
	if _finds.size() > count:
		var span := count * stride
		draw_rect(Rect2(p.x + wide + 5, p.y + span * _first / _finds.size(), 3, span * count / _finds.size()), GOLD)


func _marks(c: Rect2, scale_ := -1.0, orig := Vector2.ZERO) -> void:
	if scale_ < 0.0:
		scale_ = c.size.y / 366.0 * zoom
		orig = c.get_center() - middle * scale_
	var state: RefCounted = game.state
	var inner := c.grow(-4)
	for kind: Array in [["hide", JADE], ["barrel", JADE], ["drum", RED], ["ladder", PAPER], ["notice", PAPER]]:
		var kname: String = kind[0]
		var list: Array = game.marks.of(kname)
		for i in list.size():
			if not state.found.has("%s %d" % [kname, i]): continue
			var p: Vector3 = list[i].at
			var q := Vector2(orig.x + p.x * scale_, orig.y + p.z * scale_)
			if not inner.has_point(q): continue
			if kname == "drum": draw_arc(q, 5, 0, TAU, 16, RED, 2.0, true)
			elif kname == "ladder": draw_rect(Rect2(q - Vector2(4, 4), Vector2(8, 8)), PAPER, false, 1.5)
			elif kname == "hide" or kname == "barrel": hideaway(q, 4.6)
			else: draw_circle(q, 2.4, kind[1])
	var boxes: Array = game.chests.rows
	for i: int in state.stashes:
		if i < boxes.size():
			var p: Vector3 = boxes[i].at
			var q := Vector2(orig.x + p.x * scale_, orig.y + p.z * scale_)
			if inner.has_point(q): house(q, 7.0)
	if game.healing.su_closet_open():
		var closet: Variant = game.healing.su_closet_at()
		if closet != null:
			var q := Vector2(orig.x + closet.x * scale_, orig.y + closet.z * scale_)
			if inner.has_point(q):
				house(q, 7.5)
				_sign(q, 7.0)
				_name(2.0, q, "Su Yin's safehouse", 12, JADE, BOLD, 10.0)
	for i in boxes.size():
		if state.stashes.has(i) or not state.found.has("chest %d" % i): continue
		var p: Vector3 = boxes[i].at
		var q := Vector2(orig.x + p.x * scale_, orig.y + p.z * scale_)
		if inner.has_point(q):
			draw_rect(Rect2(q - Vector2(3, 2.4), Vector2(6, 4.8)), GOLD if state.emptied.get(i, 0.0) <= state.elapsed else Color(GOLD, 0.4))
	for g: Node3D in game.watch.guards:
		if not g.visible or not g.up(): continue
		var p := g.global_position
		var q := Vector2(orig.x + p.x * scale_, orig.y + p.z * scale_)
		if inner.has_point(q):
			draw_circle(q, 3.6, INK)
			draw_circle(q, 2.6, RED if g.active() else Color("e8ebe6"))
	var shelters: Array = game.marks.of("hideout")
	for i in shelters.size():
		if state.base == i or (state.base < 0 and state.found.has("hideout %d" % i)):
			var p: Vector3 = shelters[i].at
			var q := Vector2(orig.x + p.x * scale_, orig.y + p.z * scale_)
			if inner.has_point(q):
				_sign(q, 6.0)
				diamond(q, 6, JADE, state.base >= 0)
	var ids := _ids()
	for i in ids.size():
		if ids[i] == "hideout": continue
		var is_trader: bool = ids[i] == "trader"
		var p: Vector3
		if is_trader:
			if game.marks.of("trader").is_empty(): continue
			p = game.marks.of("trader")[0].at
		else:
			var who: Node3D = game.court.who(ids[i])
			if who == null or not state.know("seen." + ids[i]) or not who.up() or who.gone_away: continue
			p = who.global_position
		var q := Vector2(orig.x + p.x * scale_, orig.y + p.z * scale_)
		if inner.has_point(q):
			draw_circle(q, 10, Color("27735b") if is_trader else Color("ab3927"))
			_sign(q, 10.0)
			if state.tracked == ids[i]: draw_arc(q, 14, 0, TAU, 24, GOLD, 2.0, true)
			if not phone_hub(): txt(q + Vector2(0, 5), str(i + 1), 13, PAPER, BOLD, 1)
	for id: String in _contacts:
		var row: Array = _contacts[id]
		var q := orig + Vector2(row[2].x, row[2].z) * scale_
		if inner.has_point(q) and zoom >= 1.6:
			draw_circle(q, 9., INK)
			draw_circle(q, 6., JADE)
			_sign(q, 9.)
			_name(1., q, row[0], 17, JADE, BOLD, 13.)
	for m: Dictionary in game.marks.of("perch"):
		if state.found.has("perch " + str(m.id)):
			var p: Vector3 = m.at
			var q := Vector2(orig.x + p.x * scale_, orig.y + p.z * scale_)
			if inner.has_point(q):
				draw_polyline(PackedVector2Array([q + Vector2(-6, 5), q + Vector2(0, -6), q + Vector2(6, 5)]), GOLD, 2.0, true)
				_sign(q, 6.0)
				if zoom >= 0.7: _name(7.0, q, m.name, 12, PAPER, SANS, 9.0)
	for id: String in ["farm_house", "hermitage", "hamlet", "levy_post", "ferry", "roadside_shrine", "graves"]:
		var p: Dictionary = game.world.place(id)
		if not p.is_empty() and state.found.has("place " + id):
			var at_: Vector3 = p.at
			var q := Vector2(orig.x + at_.x * scale_, orig.y + at_.z * scale_)
			if inner.has_point(q):
				draw_circle(q, 3, JADE)
				var label: String = {"farm_house": "The Tians", "hermitage": "Mountain hideout" if state.base >= 0 else "The broken shrine", "hamlet": "Stone Ford", "levy_post": "Tax post", "ferry": "Ferry", "roadside_shrine": "Roadside shrine", "graves": "Graves"}[id]
				_name(5.0, q, label, 12, PAPER, SANS, 8.0)
	var entered_city := _services_known()
	var service_spots: Array = [
		[game.healing.tea_at(), "Teahouse", "T", Color("e5be6b")],
		[game.healing.inn_at(), "Inn", "I", Color("9fd0e8")],
		[game.healing.food_store_at(), "Food store", "F", Color("e6a063")]
	]
	for svc: Array in service_spots:
		var sat: Variant = svc[0]
		if sat == null: continue
		if not entered_city and not state.found.has(game.world.district(sat)): continue
		var q := Vector2(orig.x + sat.x * scale_, orig.y + sat.z * scale_)
		if inner.has_point(q):
			var col: Color = svc[3]
			draw_circle(q, 8.0, Color(INK, 0.94))
			draw_arc(q, 8.0, 0.0, TAU, 24, col, 1.8, true)
			txt(q + Vector2(0.0, 4.5), svc[2], 12.0, col, BOLD, 1)
			_sign(q, 8.0)
			if zoom >= 0.45: _name(4.5, q, svc[1], 12.0, col, BOLD, 11.0)
	for y: Dictionary in game.riding.stables():
		if y.found:
			var q := Vector2(orig.x + y.at.x * scale_, orig.y + y.at.z * scale_)
			if inner.has_point(q):
				horseshoe(q, 7.0, PAPER)
				_sign(q, 9.0)
				if zoom >= 0.45: _name(6.0, q, y.name, 12, PAPER, SANS, 12.0)
	var mine: Node3D = game.riding.fav()
	if mine and mine != game.riding.on:
		var mp := mine.global_position
		var q := Vector2(orig.x + mp.x * scale_, orig.y + mp.z * scale_)
		if inner.has_point(q):
			horseshoe(q - Vector2(0, 14), 8.0, JADE)
			_sign(q - Vector2(0, 14), 10.0)
			_name(3.0, q - Vector2(0, 14), mine.title, 13, JADE, BOLD, 12.0)
	if game.travel.anywhere():
		for s: Dictionary in game.travel.stops():
			var q := Vector2(orig.x + s.at.x * scale_, orig.y + s.at.z * scale_)
			if inner.has_point(q):
				draw_circle(q, 9, INK)
				draw_circle(q, 7.5, GOLD)
				_sign(q, 8.0)
				txt(q + Vector2(0, 5), "T", 13, INK, BOLD, 1)
	var way: PackedVector3Array = game.guide.route
	for i in range(1, way.size()):
		var a := orig + Vector2(way[i - 1].x, way[i - 1].z) * scale_
		var b := orig + Vector2(way[i].x, way[i].z) * scale_
		if c.has_point(a) and c.has_point(b): draw_line(a, b, GOLD, 3.0, true)
	for cid: String in game.scenes.along:
		var comp: Node3D = game.court.who(cid)
		if comp == null or not comp.up() or comp.gone_away: continue
		var cp := comp.global_position
		var q := Vector2(orig.x + cp.x * scale_, orig.y + cp.z * scale_)
		if inner.has_point(q):
			draw_circle(q, 8, INK)
			draw_circle(q, 6.5, JADE)
			draw_arc(q, 11, 0, TAU, 24, GOLD, 1.6, true)
			_sign(q, 10.0)
			_name(1.0, q, comp.title, 13, JADE, BOLD, 13.0)
	var to: Dictionary = game.guide.target()
	if game.missions.two_roads():
		for opt: Dictionary in game.missions.options("weather"):
			var goal: Vector3 = game.find(opt.steps[0].mark)
			var label: String = "Convoy" if opt.id == "home" else "Stone Ford"
			var q := Vector2(orig.x + goal.x * scale_, orig.y + goal.z * scale_)
			if inner.has_point(q):
				diamond(q, 12, INK, true)
				diamond(q, 9, GOLD, true)
				_sign(q, 10.0)
				_name(0.0, q, label, 14, GOLD, BOLD, 13.0)
	if not to.is_empty() and not (game.missions.two_roads() and to.kind=="mission" and game.missions.followed().get("id","")=="weather"):
		var q := Vector2(orig.x + to.at.x * scale_, orig.y + to.at.z * scale_)
		if inner.has_point(q):
			diamond(q, 12, INK, true)
			diamond(q, 9, GOLD, true)
			_sign(q, 10.0)
			_name(0.0, q, to.name if to.name else "Mission", 14, GOLD, BOLD, 15.0)
	_player_mark(c, scale_, orig)


func _player_mark(c: Rect2, scale_: float, orig: Vector2) -> void:
	var me: Vector3 = game.player.global_position
	var q := orig + Vector2(me.x, me.z) * scale_
	if c.has_point(q):
		_sign(q, 10.0)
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
	# A long name is written smaller rather than over what is beside it.
	var room := box.size.x - 26.0 - (width(note, 13, BOLD) + 12.0 if note else 0.0)
	var s := 19.0
	while s > 15.0 and width(label, s, BOLD) > room: s -= 0.5
	txt(Vector2(box.position.x + 14, base), fit_label(label, room, s), s, INK if on else Color(PAPER, 0.45 if dead else 1.0), BOLD)
	txt(Vector2(box.end.x - 12, base), note, 13, INK if on else GOLD, BOLD, 2)


## Every sign on the map as it is drawn there, in two columns.
func _legend(p: Vector2, wide: float) -> void:
	var rows := ["Mission", "Target", "Companion", "Trader", "Guard, alert", "Stable", "Travel stop", "Lookout", "Shelter / Safehouse", "Tea / Inn / Food", "Hiding place", "Chest", "War drum", "Ladder"]
	var half := ceili(rows.size() * 0.5)
	var step := 62. if phone_hub() else 46.
	for i in rows.size():
		var q := p + Vector2(8.0 + (wide * 0.5 if i >= half else 0.0), i % half * step + 6.0)
		match i:
			0:
				diamond(q, 7.5, GOLD, true)
			1, 3:
				draw_circle(q, 8.0, Color("ab3927") if i == 1 else Color("27735b"))
				txt(q + Vector2(0, 4), "1", 11, PAPER, BOLD, 1)
			2:
				draw_circle(q, 5.0, JADE)
				draw_arc(q, 7.5, 0, TAU, 24, GOLD, 1.5, true)
			4:
				draw_circle(q - Vector2(4, 0), 2.8, Color("e8ebe6"))
				draw_circle(q + Vector2(4, 0), 2.8, RED)
			5: horseshoe(q, 5.0, PAPER)
			6:
				draw_circle(q, 7.0, GOLD)
				txt(q + Vector2(0, 4), "T", 12, INK, BOLD, 1)
			7: draw_polyline(PackedVector2Array([q + Vector2(-5, 4), q + Vector2(0, -5), q + Vector2(5, 4)]), GOLD, 2.0, true)
			8: diamond(q, 5.5, JADE, true)
			9:
				draw_circle(q, 7.0, Color(INK, 0.94))
				draw_arc(q, 7.0, 0.0, TAU, 20, Color("e5be6b"), 1.6, true)
				txt(q + Vector2(0, 4), "T", 12, Color("e5be6b"), BOLD, 1)
			10: hideaway(q, 5.0)
			11: draw_rect(Rect2(q - Vector2(4, 3.2), Vector2(8, 6.4)), GOLD)
			12: draw_arc(q, 5, 0, TAU, 16, RED, 2.0, true)
			13: draw_rect(Rect2(q - Vector2(4, 4), Vector2(8, 8)), PAPER, false, 1.5)
		txt(q + Vector2(21, 8), rows[i], 15, PAPER, BOLD)


## Act by Act, the one he is in first. In each: under way, the story before what
## need not be done, and then what is done, the latest first.
func _journal() -> Array:
	var past: Array = game.state.missions.done.duplicate()
	past.reverse()
	var out: Array = []
	for n in range(game.acts.rows.size(), 0, -1):
		out.append_array((rows_of(false) + rows_of(true)).filter(func(r: Dictionary) -> bool: return int(r.act) == n))
		out.append_array(past.map(func(id: String) -> Dictionary: return game.missions.row(id)).filter(func(r: Dictionary) -> bool: return int(r.act) == n))
	if _section == 0: return out
	return out.filter(func(row: Dictionary) -> bool: return _status_of(row.id) == _section)


# The mission engine starts eligible work automatically. An untouched,
# untracked first step is an offer. Never read forward into locked work.
func _status_of(id: String) -> int:
	if game.missions.done(id): return 3
	if game.state.missions.at.get(id, 0) == 0 and id != game.missions.followed().get("id", ""): return 2
	return 1


func section(i: int) -> void:
	_section = i
	at = 0
	top = 0
	_dirty = true


func next_way() -> void:
	var rows := _journal()
	if at >= rows.size(): return
	var id: String = rows[at].id
	var options: Array = game.missions.options(id)
	if not options.is_empty(): number((options.find(game.missions.chosen(id)) + 1) % options.size())


func show_on_map() -> void:
	var from := leaf
	var to: Variant
	if leaf == 1:
		var rows := _journal()
		if at >= rows.size(): return
		var id: String = rows[at].id
		if not game.missions.doing(id) or game.missions.shut(id): return
		to = game.find(game.missions.now(id).get("mark", {}))
		if to != null: _track(id)
	elif leaf == 2:
		var people := _friends()
		if at >= people.size() or not _can_go_to(people[at].id): return
		game.state.tracked = people[at].id
		to = game.court.who(people[at].id).global_position
	if to == null: return
	filter = 0
	game.open_book(0)
	jump(to)
	panel_open = false
	_return_leaf = from


func rows_of(side: bool) -> Array:
	return game.missions.rows.filter(func(r: Dictionary) -> bool: return game.missions.doing(r.id) and bool(r.get("side", false)) == side)


## The missions of each Act under its name, with how far one is and who waits at
## the end of it. The one that is chosen is always in view.
func _list(rows: Array, o: Vector2, end: float, h: float) -> void:
	var first: String = game.missions.followed().get("id", "")
	var head := 0. if phone_hub() else pt(17) + pt(13) + 42.0
	# As far down as it takes for the chosen one to be on the page.
	while top > at: top -= 1
	while top < at:
		var y := o.y
		for i in range(top, at + 1): y += h + 4 + (head if i == top or rows[i].act != rows[i - 1].act else 0.0)
		if y <= end: break
		top += 1
	var y := o.y
	for i in range(top, rows.size()):
		var r: Dictionary = rows[i]
		if not phone_hub() and (i == top or r.act != rows[i - 1].act):
			if y + head + h > end: return _more(rows.size() - i, o.x, end)
			_act_head(int(r.act), Vector2(o.x, y + (0.0 if i == top else 8.0)), 390.0)
			y += head
		if y + h > end: return _more(rows.size() - i, o.x, end)
		var done: bool = game.missions.done(r.id)
		_row(i, Rect2(o.x, y, 510 if phone_hub() else 390, h), r.title, "done" if done else (("TRACKED" if r.id == first else SECTIONS[_status_of(r.id)]) + _hurry(r.id)), done)
		y += h + 4


func _more(many: int, x: float, y: float) -> void:
	txt(Vector2(x + 14, y + 16), "%d more below" % many, 13, MUTE, BOLD)


func _act_head(n: int, p: Vector2, wide: float) -> void:
	var a: Dictionary = game.acts.row(n)
	var far: Array = game.acts.progress(n)
	txt(p + Vector2(0, pt(17)), "%s: %s" % [a.name, a.title], 17, GOLD, BOLD)
	txt(p + Vector2(wide, pt(17)), "%d of %d" % far, 14, JADE if far[0] == far[1] else PAPER, BOLD, 2)
	var y := p.y + pt(17) + 9.0
	var one: float = (wide - (float(far[1]) - 1) * 4.0) / far[1]
	for i in int(far[1]): draw_rect(Rect2(p.x + i * (one + 4.0), y, one, 4), JADE if i < far[0] else Color(1, 1, 1, 0.16))
	if not a.has("boss"): return
	var e: Dictionary = game.acts.outcome(n)
	var subject: String = a.place
	for r: Dictionary in game.acts.mains(n):
		if game.missions.doing(r.id):
			subject = r.title
			break
	txt(Vector2(p.x, y + pt(13) + 10), subject if e.is_empty() else e.head, 13, MUTE if e.is_empty() else (RED if e.get("lost", false) else JADE), BOLD)


func _hurry(id: String) -> String:
	var left: float = game.missions.time_left(id)
	return "  %s" % game.missions.span(left) if left >= 0.0 else ""


func _journal_leaf(f: Rect2) -> void:
	var o := f.position + Vector2(36, 116)
	var rows := _journal()
	_mission_tabs.clear()
	_go_box = Rect2()
	_show_box = Rect2()
	var tab_x := o.x
	for i in SECTIONS.size():
		var w: float = [98., 122., 166., 106.][i] if phone_hub() else 95.
		var box := Rect2(tab_x, o.y, w, 94 if phone_hub() else 49)
		tab_x += w + 5
		_mission_tabs.append(box)
		_chip(box, SECTIONS[i], i == _section)
	if rows.is_empty():
		passage(o + Vector2(0, 74), "No missions here yet.", 390, 18, MUTE)
		return
	at = clampi(at, 0, rows.size() - 1)
	_list(rows, o + Vector2(0, 104 if phone_hub() else 64), f.end.y - (48 if phone_hub() else 80), 94 if phone_hub() else pt(19) + 30.)
	var row: Dictionary = rows[at]
	var x := o.x + (556. if phone_hub() else 434.)
	var wide := f.end.x - x - 40
	var y := detail_start(row.id, Vector2(x, o.y))
	var a: Dictionary = game.acts.row(int(row.act))
	var done: bool = game.missions.done(row.id)
	var step: Dictionary = game.missions.now(row.id)
	var to: Variant = null if done or game.missions.shut(row.id) else game.find(step.get("mark", {}))
	txt(Vector2(x, y + 24), "%s   /   %s" % [a.name, a.title], 18, GOLD, BOLD)
	y += 36.
	y += passage(Vector2(x, y), row.title, wide, 40, PAPER, SERIF) + 8.
	y += passage(Vector2(x, y), game.missions.said(row.why), wide, 19, MUTE) + 20.
	var progress: int = row.steps.size() if done else int(game.state.missions.at.get(row.id, 0))
	var first := 0 if done else maxi(0, progress - 2)
	for i in range(first, progress):
		var line: String = game.missions.said(row.steps[i].text)
		draw_polyline(PackedVector2Array([Vector2(x, y + 13), Vector2(x + 7, y + 20), Vector2(x + 21, y + 4)]), JADE, 3., true)
		y += rich(Vector2(x + 36, y), line, wide - 36., 18, MUTE) + 8.
	if done:
		y += passage(Vector2(x, y), "Completed", wide, 20, JADE, BOLD) + 14.
	else:
		for c: Array in game.missions.clock(row.id):
			y += passage(Vector2(x, y), c[0], wide, 18, RED if c[1] else GOLD, BOLD) + 6.
		diamond(Vector2(x + 10, y + 17), 9, GOLD, true)
		y += rich(Vector2(x + 36, y), game.missions.said(step.get("text", "")), wide - 36, 23) + 8
		if step.get("help", "") != "":
			y += rich(Vector2(x + 36, y), game.missions.said(step.help), wide - 36, 18, MUTE) + 12
		if to != null:
			var card := Rect2(x, y + 5, wide, 134 if phone_hub() else 142)
			_preview(card, to, step)
			y = card.end.y + 14
		var tracked: bool = game.missions.followed().get("id", "") == row.id and game.state.tracked == ""
		var h := 94 if phone_hub() else 52
		_go_box = Rect2(x, y, wide * .44, h)
		_chip(_go_box, "Tracking" if tracked else "Track mission", true)
		if to != null:
			_show_box = Rect2(x + wide * .44 + 14., y, wide * .56 - 14., h)
			_chip(_show_box, "Show on map   ·   %d m" % int(game.player.global_position.distance_to(to)))
		y += h + 14.
		if not game.missions.options(row.id).is_empty():
			_options(row.id, Vector2(x, y), wide)
			if not _ways.is_empty(): y = _ways[-1][0].end.y + 12
	var reward := reward_text(row)
	if reward != "": y += passage(Vector2(x, y), reward, wide, 18, JADE, BOLD)
	if first > 0:
		y += passage(Vector2(x, y), "Earlier steps", wide, 19, GOLD, BOLD) + 8
		for i in first:
			draw_polyline(PackedVector2Array([Vector2(x, y + 13), Vector2(x + 7, y + 20), Vector2(x + 21, y + 4)]), JADE, 3., true)
			y += rich(Vector2(x + 36, y), game.missions.said(row.steps[i].text), wide - 36., 18, MUTE) + 8.
	detail_end(y, f.end.y - (24 if phone_hub() else 66))


# Only unconditional, explicit payouts. A conditional deduction can make a
# nominal amount misleading, and narrative rewards would disclose later events.
func reward_text(row: Dictionary) -> String:
	var count := 0
	for action: String in row.get("then", []):
		if "take coin" in action or ("give coin" in action and not action.begins_with("give coin ")): return ""
		if action.begins_with("give coin "): count += action.get_slice(" ", 2).to_int()
	return "Reward   ·   %d coins" % count if count > 0 else ""


func _preview(card: Rect2, to: Vector3, step: Dictionary) -> void:
	draw_rect(card, Color("203238"))
	var map := Rect2(card.position, Vector2(card.size.x * .42, card.size.y))
	draw_rect(map, Color("16272d"))
	var origin := map.get_center() - Vector2(to.x, to.z) * 2.
	for building: Dictionary in _places:
		var pts: PackedVector2Array = building.pts
		if not map.has_point(origin + pts[0] * 2.): continue
		var corners := PackedVector2Array()
		for p: Vector2 in pts:
			var q := origin + p * 2.
			if not map.has_point(q): break
			corners.append(q)
		if corners.size() == 4: draw_colored_polygon(corners, building.hue if state_known(building.ward) else Color("354449"))
	diamond(map.get_center(), 15, INK, true)
	diamond(map.get_center(), 11, GOLD, true)
	var who: String = step.get("mark", {}).get("who", "")
	var person: Dictionary = game.story.people.get(who, {})
	var name_: String = person.get("name", "")
	if not (game.state.know(who + ".met") or game.state.bonds.has(who) or name_ in step.get("text", "")): name_ = ""
	var loc: String = game.world.district(to)
	var start := Vector2(map.end.x + 24., card.position.y + 22.)
	var room := card.size.x - map.size.x - 44.
	txt(start + Vector2(0, 19), "Next stop", 16, GOLD, BOLD)
	txt(start + Vector2(0, 68), fit_label((name_ + "   ·   " if name_ else "") + loc, room, 23), 23, PAPER, BOLD)


func _chip(rect: Rect2, label: String, active := false) -> void:
	draw_rect(rect, GOLD if active else Color("304247"))
	var sz := 16.
	while sz > 10. and width(label, sz, BOLD) > rect.size.x - 12: sz -= 1.
	txt(rect.get_center() + Vector2(0, pt(sz) * .35), fit_label(label, rect.size.x - 12, sz), sz, INK if active else PAPER, BOLD, 1)


## Every way to deal with him, with what is done and what is still wanting. One
## of them is followed: a click, or its number, takes another.
func _options(id: String, p: Vector2, wide: float) -> void:
	var all: Array = game.missions.options(id)
	var on: Dictionary = game.missions.chosen(id)
	_ways.clear()
	var across := 2 if all.size() > 2 else 1
	var step := wide / across
	for i in all.size():
		var o: Dictionary = all[i]
		var box := Rect2(p + Vector2(i % across * step, floori(float(i) / across) * (100 if phone_hub() else 56)), Vector2(step - 8, 94 if phone_hub() else 50))
		_ways.append([box, id, o.id])
		_chip(box, "%d   %s" % [i + 1, o.name], o.id == on.get("id", ""))


func _take_way(id: String, way: String) -> void:
	game.missions.choose(id, way)
	game.missions.follow(id)
	game.state.tracked = ""
	game.guide.look()
	_dirty = true
	if visible: queue_redraw()
	game.cues.play("choose")


## Everybody with a name whom the player has met, and how things are between them.
func business(id: String, title: String) -> Array:
	var open := []
	for row: Dictionary in game.missions.under_way():
		var step: Dictionary = game.missions.now(row.id)
		if step.get("mark", {}).get("who", "") == id or title in step.get("text", ""):
			open.append([row.title, game.missions.said(step.text)])
	return open


func _friends() -> Array:
	return [{"id": "self", "name": "You"}] + game.story.people.values().filter(func(p: Dictionary) -> bool: return game.state.know(p.id + ".met") or game.state.bonds.has(p.id))


func _people(f: Rect2) -> void:
	var o := f.position + Vector2(34, 118)
	var left := 474. if phone_hub() else 374.
	var h := 94. if phone_hub() else 56.
	_switch_box = Rect2(o, Vector2(left, h))
	_chip(_switch_box, "View targets")
	var rows := _friends()
	at = clampi(at, 0, rows.size() - 1)
	var area := f.end.y - o.y - (26 if phone_hub() else 70)
	var fits := maxi(1, int((area - h - 16) / (h + 6)))
	top = clampi(top, maxi(0, at - fits + 1), mini(at, maxi(0, rows.size() - fits)))
	for i in range(top, mini(rows.size(), top + fits)):
		var person: Dictionary = rows[i]
		var note := "Standing" if i == 0 else _between(person.id)
		_row(i, Rect2(o.x, o.y + h + 16 + (i - top) * (h + 6), left, h), person.name, note, game.state.know(person.id + ".dead"))
	if rows.size() > fits:
		var span := fits * (h + 6.)
		draw_rect(Rect2(o.x + left + 8., o.y + h + 16 + span * top / rows.size(), 4., span * fits / rows.size()), GOLD)
	var p := o + Vector2(left + 48., 0)
	var wide := f.end.x - p.x - 38
	_go_box = Rect2()
	_show_box = Rect2()
	p.y = detail_start(rows[at].id, p)
	if at == 0: _standing(p, wide)
	else: _person(rows[at], p, wide)


func _standing(o: Vector2, wide: float) -> void:
	txt(o + Vector2(0, 44), game.legend.title(), 42, PAPER, SERIF)
	for i in 2:
		var p := o + Vector2(i * wide * .5, 98)
		txt(p, ["Feared", "Known"][i], 19, GOLD, BOLD)
		var span := wide * .5 - 38
		draw_rect(Rect2(p + Vector2(0, 16), Vector2(span, 12)), Color("324448"))
		draw_rect(Rect2(p + Vector2(0, 16), Vector2(span * [game.legend.fear, game.legend.known][i], 12)), [RED, JADE][i])
	txt(o + Vector2(0, 203), "How the wards think of you", 29, PAPER, SERIF)
	var all: Array = game.state.trust.keys()
	var half := ceili(all.size() / 2.)
	for i in all.size():
		var known := state_known(all[i])
		var t := int(game.state.trust[all[i]])
		var p := o + Vector2(wide * .5 * int(i / float(half)), 260 + (i % half) * 49.)
		txt(p, fit_label(all[i], wide * .5 - 185, 18), 18, PAPER if known else MUTE, BOLD)
		for k in 7: diamond(p + Vector2(wide * .5 - 160 + k * 20, -7), 6, JADE if t > 0 else (RED if t < 0 else MUTE), k == t + 3)
	detail_end(o.y + 260 + half * 49., _frame().end.y - (25 if phone_hub() else 70))


func _person(person: Dictionary, o: Vector2, wide: float) -> void:
	var id: String = person.id
	var r: RefCounted = game.regard
	var n: int = r.much(id)
	var portrait := Rect2(o, Vector2(300, 326) if phone_hub() else Vector2(246, 268))
	if DisplayServer.get_name() != "headless":
		if not _portrait:
			_portrait = preload("res://ui/portrait.gd").new()
			add_child(_portrait)
		_portrait.sit(game, person)
		draw_texture_rect(_portrait.get_texture(), portrait, false)
	draw_rect(portrait, Color(GOLD, .6), false, 2.)
	var x := portrait.end.x + 32.
	var w := wide - portrait.size.x - 32.
	var y := o.y
	y += passage(Vector2(x, y), person.name, w, 42, PAPER, SERIF) + 8
	var relation: String = r.word(id).capitalize()
	var role: String = {"trader": "Trader", "merchant": "Merchant", "monk": "Monk", "farmer": "Farmer", "guard_captain": "Captain", "servant": "Servant", "vega": "Squad medic", "pike": "Squadmate"}.get(person.role, "")
	y += passage(Vector2(x, y), (role + "   ·   " if role else "") + relation, w, 21, GOLD, BOLD) + 12
	txt(Vector2(x, y + 18), "Trust   %+d" % n, 17, MUTE, BOLD)
	y += 36
	var bar := Rect2(x, y, w, 12)
	draw_rect(bar, Color("36454a"))
	var zero := x + w / 3.
	var amount := w / 15. * n
	draw_rect(Rect2(minf(zero, zero + amount), y, absf(amount), 12), RED if n < 0 else JADE)
	draw_rect(Rect2(zero - 1, y - 4, 2, 20), PAPER)
	y += 34.
	var actor: Node3D = game.court.who(id)
	var where := ""
	if actor and actor.up(): where = game.world.district(actor.global_position) if _can_go_to(id) else game.guide.absent(id)
	elif not game.state.know(id + ".dead") and game.Places.of(person) != game.state.place: where = game.Places.row(game.Places.of(person)).name
	if where: y += passage(Vector2(x, y), where, w, 19, PAPER, BOLD) + 12.
	y = maxf(portrait.end.y, y) + 24.
	var facts := PackedStringArray()
	var chapter: int = r.visits.chapter(id)
	if chapter > 0:
		facts.append("Last time together   ·   " + r.visits.topic(id, chapter - 1))
		var reply := int(game.state.regards.get(id, {}).get("reply", -1))
		if reply in [0, 1] and chapter >= 2: facts.append("You told them   ·   “" + r.visits.paths[id].reply[reply][0] + "”")
	var known: Array = r.book.get(id, {}).get("likes", {}).keys().filter(func(i: String) -> bool: return game.state.regards.get(id, {}).has("knows_" + i)).map(func(i: String) -> String: return game.story.goods.items[i].name.to_lower())
	if not known.is_empty(): facts.append("Likes   ·   " + ", ".join(known))
	var next: String = r.next(id)
	if next: facts.append(next)
	if not facts.is_empty():
		y += passage(Vector2(o.x, y), "What you know", wide, 23, GOLD, BOLD) + 6
		for fact: String in facts: y += passage(Vector2(o.x, y), fact, wide, 19, PAPER) + 6
		y += 12
	for work: Array in business(id, person.name):
		y += passage(Vector2(o.x, y), "Open business   ·   " + work[0], wide, 21, GOLD, BOLD) + 6
		y += rich(Vector2(o.x, y), work[1], wide, 19) + 12
	if _can_go_to(id):
		var h := 94. if phone_hub() else 54.
		_go_box = Rect2(o.x, y + 8, wide * .5 - 6, h)
		_chip(_go_box, "Stop tracking" if game.state.tracked == id else "Track", true)
		_show_box = Rect2(o.x + wide * .5 + 6, y + 8, wide * .5 - 6, h)
		_chip(_show_box, "Show on map")
		y += h + 16.
	detail_end(y, _frame().end.y - (18 if phone_hub() else 66))


func state_known(ward: String) -> bool:
	return game.state.found.has(ward)


## Somebody who is alive and has not left for good.
func _can_go_to(id: String) -> bool:
	var f: Node3D = game.court.who(id)
	return f != null and f.up() and not f.gone_away and (f.visible or (f.away > 300. and not f.stop.get("away", false)))


func _between(id: String) -> String:
	if game.state.tracked == id: return "marked"
	if game.regard.visits.ready(id): return "new topic"
	return game.regard.word(id)


func _targets(f: Rect2) -> void:
	var o := f.position + Vector2(36, 118)
	var h := 94. if phone_hub() else pt(16) + 32.
	_switch_box = Rect2(o, Vector2(330, h))
	_chip(_switch_box, "Back to people")
	o.y += h + 14.
	var all: Array = game.acts.targets()
	if all.is_empty():
		txt(o + Vector2(0, 42), "When you learn a name, you can look up the evidence here.", 18, MUTE, SANS)
		return
	at = clampi(at, 0, all.size() - 1)
	var fits := maxi(1, int((f.end.y - o.y - 30.) / (h + 6.)))
	top = clampi(top, maxi(0, at - fits + 1), at)
	for i in range(top, mini(all.size(), top + fits)):
		var fate: String = game.acts.fate(all[i].id)
		_row(i, Rect2(o.x, o.y + (i - top) * (h + 6), 330, h), all[i].name, fate if fate != "" else ("tracked" if game.state.tracked == all[i].id else ""), fate != "")
	var n: Dictionary = all[at]
	var x := o.x + 372
	var wide := f.end.x - x - 40
	var y := detail_start(n.id, Vector2(x, o.y))
	txt(Vector2(x, y + 30), n.name, 37, PAPER, SERIF)
	txt(Vector2(x, y + 56), "%s,  %s" % [n.office, n.ward], 15, GOLD, BOLD)
	y += 78
	# All of it on one page: with much known and large text, a size smaller.
	var small := 1.0
	while small > 0.6 and y + _dossier(n, Vector2(x, y), wide, small, false) > f.end.y - 52: small -= 0.04
	detail_end(y + _dossier(n, Vector2(x, y), wide, small, true), f.end.y - 54.)


## Writes what is known of someone, or only measures it.
func _dossier(n: Dictionary, p: Vector2, wide: float, small: float, ink: bool) -> float:
	_pen = p
	var put := func(text: String, size_: float, hue: Color, gap: float, font: Font = SANS) -> void:
		if ink: passage(_pen, text, wide, size_ * small, hue, font)
		_pen.y += passage_high(text, wide, size_ * small, font) + gap * small
	var fate: String = game.acts.fate(n.id)
	if fate != "": put.call(n.fates[fate].city if n.has("fates") else _told(n.id), 18, JADE, 16)
	var knows := func(l: Dictionary) -> bool: return game.story.holds(l.when)
	for l: Dictionary in n.lines.filter(knows): put.call(l.text, 16, PAPER, 7)
	if fate != "": return _pen.y - p.y
	_pen.y += 10
	if ink: rule(_pen, _pen + Vector2(wide, 0))
	_pen.y += 14
	var ways: Array = n.ways.filter(knows)
	for w: Dictionary in ways:
		put.call(w.title, 15, GOLD, 1, BOLD)
		put.call(w.text, 15, MUTE, 9)
	var left: int = n.ways.size() - ways.size()
	if left > 0: put.call("There %s." % ("is something you have not found out yet" if left == 1 else "are %d things you have not found out yet" % left), 14, Color(MUTE, 0.7), 0)
	return _pen.y - p.y


## How it went with the boss of an Act who has no office in the city.
func _told(id: String) -> String:
	for a: Dictionary in game.acts.rows:
		if a.get("dossier", {}).get("id", "") == id:
			var e: Dictionary = game.acts.outcome(int(a.id))
			return "%s. %s" % [e.get("head", ""), e.get("text", "")]
	return ""


func _paper_list(f: Rect2) -> void:
	var o := f.position + Vector2(36, 118)
	_papers = game.state.papers.duplicate()
	_papers.reverse()
	if _papers.is_empty():
		passage(o, "Nothing yet. People here write everything down and leave it on desks.", 520, 18, MUTE)
		return
	var h := 94. if phone_hub() else pt(18) + 30.
	var fits := int((f.size.y - 176) / (h + 4))
	top = clampi(top, maxi(0, at - fits + 1), at)
	for i in mini(fits, _papers.size() - top): _row(i + top, Rect2(o.x, o.y + i * (h + 4), 390, h), game.story.papers[_papers[i + top]].title, "")
	var x := o.x + 418
	var wide := f.end.x - x - 30
	var v := Artifact.view(game.story.papers[_papers[clampi(at, 0, _papers.size() - 1)]])
	var y := o.y - 4.0
	if v.about: y += passage(Vector2(x + 4, y), v.about, wide - 8, 14, MUTE) + 4.0
	var end := f.end.y - 58.0
	if v.eli:
		var s := 16.0
		while s > 13.0 and thought_high(v.eli, wide, s) > f.size.y * 0.24: s -= 1.0
		var high := thought_high(v.eli, wide, s)
		thought(Rect2(x, end - high, wide, high), v.eli, s)
		end -= high + 4.0
	art.show_in(v, Rect2(x, y, wide, end - y), 1.0)
