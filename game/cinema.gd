extends Node3D
## Scenes that are watched: a camera that cuts and moves, people who walk, act
## and speak, black bars, and words below. Played in the place itself, at the
## hour it is, with the real people. The game stands still meanwhile, and
## everybody is back where they were when it is over.
##
## game/story/cutscenes.json: id -> {place, cast, shots, then}. Points are
## metres in the frame of the place, x right, z out of its front, and y over
## the ground at that point.
##   cast   tag -> {who: a person of the story} {role, seed, hold, wear} or {me: true}
##   shot   put:  [[tag, [x, z], yaw in degrees, pose]]    where they stand as it begins
##          go:   [[tag, [x, z], metres a second]]
##          act:  [[second, tag, act]]    pose: [[second, tag, pose]]   fall: [[second, tag]]
##          cam:  {from: [x, y, z], to: the same, look: tag or [x, y, z], then: where the look goes, fov}
##          says: [[tag, words]], one after another   cue: [[second, name]]
##          time: seconds at least    fade: "in", "out" or "both"    text: words alone, over the picture

const BAR := 0.115

var game: Node3D
var id := ""
var book: Dictionary
## What the page draws: who speaks, the words, how black it is.
var speaker := ""
var words := ""
var black := 0.0
var caption := ""

var _cast := {}
var _made: Array[Node3D] = []
var _shot := -1
var _time := 0.0
var _long := 0.0
var _line := -1
var _line_left := 0.0
var _done_marks := {}
var _camera := Camera3D.new()
## A little light from beside the camera, as anybody who films people brings.
var _lamp := OmniLight3D.new()
var _frame := Transform3D.IDENTITY
var _look := Vector3.ZERO


func setup(of: Node3D) -> void:
	game = of
	book = game.story.read("cutscenes")
	add_child(_camera)
	_camera.near = 0.05
	_camera.far = 6000.0
	_camera.add_child(_lamp)
	_lamp.position = Vector3(-0.7, 0.5, 0.2)
	_lamp.light_color = Color("ffdcb4")
	_lamp.light_specular = 0.2
	_lamp.visible = false


func has(name_: String) -> bool:
	return book.has(name_)


func play(name_: String) -> void:
	id = name_
	var row: Dictionary = book[id]
	var place: Dictionary = game.world.place(row.place) if row.get("place", "") != "" else {}
	_frame = Transform3D(Basis(Vector3.UP, place.get("yaw", 0.0)), place.get("at", Vector3.ZERO)) if row.get("place", "") != "" else Transform3D(Basis(Vector3.UP, game.player.yaw + PI), game.player.global_position)
	for tag: String in row.cast: _cast_one(tag, row.cast[tag])
	game.player.person.visible = false
	game.player.scoped = false
	_camera.make_current()
	_lamp.visible = true
	_shot = -1
	_next_shot()


func _cast_one(tag: String, c: Dictionary) -> void:
	var who: Node3D
	var back := {}
	if c.has("who"):
		var f: Node3D = game.court.who(c.who)
		# Somebody who is down, or gone for good, is not raised for a scene.
		if f == null or not f.up(): return
		who = f
		back = {"at": f.global_position, "turn": f.rotation.y, "held": f.held, "seen": f.visible}
		f.visible = true
	else:
		who = Node3D.new()
		add_child(who)
		var person: Node3D = game.make_person("player" if c.has("me") else c.role, int(c.get("seed", 1)))
		who.add_child(person)
		if c.has("me"): person.wear(game.story.goods.clothes[game.state.worn].wear)
		if c.has("hold"): person.hold(c.hold)
		who.set_meta("person", person)
		_made.append(who)
	_cast[tag] = {"node": who, "person": who.person if c.has("who") else who.get_meta("person"), "back": back, "to": null, "pace": 0.0, "name": _name_of(c)}


func _name_of(c: Dictionary) -> String:
	if c.has("me"): return "You"
	if c.has("name"): return c.name
	return game.court.who(c.who).title if c.has("who") else ""


## From the frame of the place to the world, on the ground there.
func _on_ground(p: Array) -> Vector3:
	var at := _frame * Vector3(p[0], 0.0, p[-1])
	var hit: Dictionary = game.ray(at + Vector3(0, 2.2, 0), at - Vector3(0, 6.0, 0), 1)
	return hit.position if hit else at


func _next_shot() -> void:
	_shot += 1
	var shots: Array = book[id].shots
	if _shot >= shots.size():
		finish()
		return
	var s: Dictionary = shots[_shot]
	_time = 0.0
	_line = -1
	_line_left = 0.35 if s.has("says") else 0.0
	_done_marks = {}
	speaker = ""
	words = ""
	caption = s.get("text", "")
	_long = float(s.get("time", 0.0))
	for p: Array in s.get("put", []):
		if not _cast.has(p[0]): continue
		var c: Dictionary = _cast[p[0]]
		c.node.global_position = _on_ground(p[1])
		c.node.rotation.y = _frame.basis.get_euler().y + deg_to_rad(p[2]) + PI
		c.to = null
		if p.size() > 3: c.person.pose(p[3])
		c.person.look_at_point(null)
	for g: Array in s.get("go", []):
		if _cast.has(g[0]):
			_cast[g[0]].to = _on_ground(g[1])
			_cast[g[0]].pace = float(g[2])
	_aim(0.0)


func _physics_process(dt: float) -> void:
	if id == "" or game.page != "scene": return
	var s: Dictionary = book[id].shots[_shot]
	_time += dt
	for tag: String in _cast: _walk(_cast[tag], dt)
	_marks(s, "act", func(row: Array) -> void: _cast[row[1]].person.act(row[2]), true)
	_marks(s, "pose", func(row: Array) -> void: _cast[row[1]].person.pose(row[2]), true)
	_marks(s, "fall", func(row: Array) -> void: _cast[row[1]].person.fall(_cast[row[1]].node.global_basis.z), true)
	_marks(s, "cue", func(row: Array) -> void: game.cues.play(row[1]), false)
	_speak(s, dt)
	_aim(clampf(_time / maxf(_length(s), 0.1), 0.0, 1.0))
	var fade: String = s.get("fade", "")
	black = 0.0
	if fade in ["in", "both"]: black = maxf(black, 1.0 - _time / 0.9)
	if fade in ["out", "both"]: black = maxf(black, 1.0 - _remaining(s) / 0.9)
	if _time >= _long and (not s.has("says") or _line >= s.says.size()): _next_shot()


func _marks(s: Dictionary, kind: String, run: Callable, needs_cast: bool) -> void:
	var rows: Array = s.get(kind, [])
	for i in rows.size():
		var key := "%s%d" % [kind, i]
		if _done_marks.has(key) or _time < float(rows[i][0]): continue
		_done_marks[key] = true
		if not needs_cast or _cast.has(rows[i][1]): run.call(rows[i])


static func reading(text: String) -> float:
	return 1.3 + text.length() * 0.056


## How long the shot will be with all that is said in it.
func _length(s: Dictionary) -> float:
	var said := 0.5
	for l: Array in s.get("says", []): said += reading(l[1])
	return maxf(float(s.get("time", 0.0)), said if s.has("says") else 0.0)


## Seconds until the next picture.
func _remaining(s: Dictionary) -> float:
	var left := _long - _time
	if s.has("says") and _line < s.says.size(): left = maxf(left, _line_left if _line == s.says.size() - 1 else 99.0)
	return left


func _speak(s: Dictionary, dt: float) -> void:
	if not s.has("says") or _line >= s.says.size(): return
	_line_left -= dt
	if _line_left > 0.0: return
	if _line >= 0 and _cast.has(s.says[_line][0]): _cast[s.says[_line][0]].person.pose("idle")
	_line += 1
	if _line >= s.says.size():
		words = ""
		speaker = ""
		return
	var tag: String = s.says[_line][0]
	words = s.says[_line][1]
	_line_left = reading(words)
	speaker = ""
	if not _cast.has(tag): return
	var c: Dictionary = _cast[tag]
	speaker = c.name
	if c.to == null and not s.get("still", false): c.person.pose("talk")
	for other: String in _cast:
		if other != tag and _cast[other].to == null: _cast[other].person.look_at_point(_face(c))
	game.cues.play("murmur", _face(c))


func _face(c: Dictionary) -> Vector3:
	return c.node.global_position + Vector3(0, 1.5, 0)


func _walk(c: Dictionary, dt: float) -> void:
	var node: Node3D = c.node
	var v := Vector3.ZERO
	if c.to != null:
		var gap: Vector3 = c.to - node.global_position
		gap.y = 0.0
		if gap.length() < 0.08: c.to = null
		else:
			v = gap.normalized() * minf(c.pace, gap.length() / dt)
			node.global_position += v * dt
			var under: Dictionary = game.ray(node.global_position + Vector3(0, 1.0, 0), node.global_position - Vector3(0, 2.0, 0), 1)
			if under: node.global_position.y = under.position.y
			node.rotation.y = lerp_angle(node.rotation.y, atan2(-v.x, -v.z), 1.0 - exp(-8.0 * dt))
	c.person.move(v, false)


func _point(what: Variant) -> Vector3:
	if what is String: return _face(_cast[what]) if _cast.has(what) else _frame.origin + Vector3(0, 1.5, 0)
	return _on_ground([what[0], what[2]]) + Vector3(0, what[1], 0)


## The camera eases along its way. If a wall has got between it and what it
## looks at, it comes forward to this side of the wall.
func _aim(k: float) -> void:
	var cam: Dictionary = book[id].shots[_shot].get("cam", {})
	if cam.is_empty(): return
	var ease_ := k * k * (3.0 - 2.0 * k)
	var from := _point(cam.from)
	if cam.has("to"): from = from.lerp(_point(cam.to), ease_)
	_look = _point(cam.look)
	if cam.has("then"): _look = _look.lerp(_point(cam.then), ease_)
	var wall: Dictionary = game.ray(_look, from, 1)
	if wall and _look.distance_to(wall.position) > 0.9: from = wall.position + (_look - from).normalized() * 0.25
	if from.distance_to(_look) < 0.05: return
	# A hand holds it: it is never quite still.
	var t := _time + _shot * 3.0
	_camera.global_position = from + Vector3(sin(t * 0.9), sin(t * 1.3 + 1.0), sin(t * 0.7 + 2.0)) * 0.012
	_camera.look_at(_look, Vector3.UP)
	# Reaches the faces and no farther, less by day.
	var far := _camera.global_position.distance_to(_look)
	_lamp.omni_range = clampf(far * 1.8, 2.0, 7.0)
	_lamp.light_energy = lerpf(0.35, 0.5, game.world.night) * clampf(far * 0.6, 0.5, 2.0)
	_camera.fov = lerpf(float(cam.get("fov", 40.0)), float(cam.get("fov_to", cam.get("fov", 40.0))), ease_)


## The next line, or the next picture if nobody has more to say.
func hurry() -> void:
	var s: Dictionary = book[id].shots[_shot]
	if s.has("says") and _line < s.says.size() - 1: _line_left = 0.0
	else: _next_shot()


func finish() -> void:
	if id == "": return
	var row: Dictionary = book[id]
	id = ""
	black = 0.0
	words = ""
	caption = ""
	_lamp.visible = false
	for tag: String in _cast:
		var c: Dictionary = _cast[tag]
		if c.back.is_empty(): continue
		var f: Node3D = c.node
		f.jump_to(c.back.at)
		f.rotation.y = c.back.turn
		f.visible = c.back.seen
		f.held = ""
		f.pose(c.back.held)
		f.watch_point(null)
		f.person.look_at_point(null)
	_cast.clear()
	for node in _made: node.queue_free()
	_made.clear()
	game.view.make_current()
	game.story.apply(row.get("then", []))
	game.scene_over()
