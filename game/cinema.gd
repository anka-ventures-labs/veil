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
##          eyes: [[tag, tag]]  who looks at whom
##          title: true, the name of the game on black               set: what the set is asked to show, see game/sets
## A scene with a `set` is played on one built for it, far above the city.
## The endings of missions are in endings.json: `ends` a mission, `when` it holds.
## `next` are the scenes or pages that follow it, each if it holds itself.
## `only`: whatever tells this scene, it is left out unless this holds.
## `takes`: the same shots filmed from several sides. The one with most room is played.
## `lamp` of a shot: how much light the camera brings. 0 is none, also at night: then it is as dark as it is.
## `goggles`: true, the shot is seen through night vision, see game/goggles.gd.
## `burst`: [[second, [x, y, z]]], dust flies up there, as where a bullet strikes.
## `hour` lends the scene another time of day. `quiet` leaves out the murmur.

const BAR := 0.115
## Where sets are put up: over the city, out of everybody's sight.
const HIGH := 3000.0
## The lamp beside the camera by day and by night, and how much more it gives then.
const DAYLIT := Color("fff1e2")
const LANTERN := Color("ffdcae")
const BY_NIGHT := 3.2

var game: Node3D
var id := ""
var book: Dictionary
## What the page draws: who speaks, the words, how black it is.
var speaker := ""
var words := ""
var black := 0.0
var caption := ""
var title := false
## Whether this picture is one through the night vision.
var goggles_on := false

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
## Whoever happened to stand in the picture and is not in the scene. Out of sight until it is over.
var _aside: Array[Node3D] = []
## A place built for one scene, and the hour it borrowed.
var _set: Node3D
var _hour := -1.0
## Until when a second press on skip means it.
var _sure := 0.0


func setup(of: Node3D) -> void:
	game = of
	book = game.story.read("cutscenes")
	book.merge(game.story.read("endings"))
	var own: Variant = game.Places.brings(game.state.place, "cutscenes")
	if own: book.merge(own)
	game.regard.scenes_for(book)
	add_child(_camera)
	_camera.near = 0.05
	_camera.far = 6000.0
	_camera.add_child(_lamp)
	_lamp.position = Vector3(-0.7, 0.5, 0.2)
	_lamp.light_color = DAYLIT
	_lamp.light_specular = 0.2
	_lamp.visible = false


func has(name_: String) -> bool:
	return book.has(name_)


## How a mission ends: the first scene of endings.json for it whose `when` holds
## and whose people are all there, with those that follow it.
func ending(mission: String) -> Array[String]:
	for name_: String in book:
		var row: Dictionary = book[name_]
		if row.get("ends", "") != mission or not game.story.holds(row.get("when", [])) or not _all_there(row): continue
		return _chain(name_)
	return []


func _chain(name_: String) -> Array[String]:
	var out: Array[String] = [name_]
	if not book.has(name_): return out
	var after: Variant = book[name_].get("next", [])
	for n: String in (after if after is Array else [after]):
		if not book.has(n) or _all_there(book[n]) and game.story.holds(book[n].get("when", [])): out.append_array(_chain(n))
	return out


## Whether a scene still makes sense, now that its turn has come.
func fits(name_: String) -> bool:
	return not book.has(name_) or game.story.holds(book[name_].get("only", []))


func _all_there(row: Dictionary) -> bool:
	for c: Dictionary in row.cast.values():
		if not c.has("who"): continue
		var f: Node3D = game.court.who(c.who)
		if f == null or not f.up(): return false
	return true


func play(name_: String) -> void:
	id = name_
	var row: Dictionary = book[id]
	var place: Dictionary = game.world.place(row.place) if row.get("place", "") != "" else {}
	if row.has("set"):
		_set = load("res://game/sets/%s.gd" % row.set).new()
		add_child(_set)
		_set.global_position = Vector3(0, HIGH, 0)
		_set.setup(game)
		_camera.environment = _set.environment
	if row.has("hour"):
		_hour = game.world.hour
		game.world.hour = float(row.hour)
	_sure = 0.0
	_frame = Transform3D(Basis(Vector3.UP, place.get("yaw", 0.0)), place.get("at", Vector3.ZERO)) if row.get("place", "") != "" else Transform3D(Basis(Vector3.UP, game.player.yaw + PI), game.player.global_position)
	if _set: _frame = _set.global_transform
	if row.has("takes"): row.shots = _clearest(row.takes)
	for tag: String in row.cast: _cast_one(tag, row.cast[tag])
	game.player.person.visible = false
	game.player.scoped = false
	_camera.make_current()
	_lamp.visible = true
	_shot = -1
	_next_shot()


## Of several ways to film the same talk the first with nothing before or behind
## any of its cameras. Where there is none, he stands on another side of her, by
## quarters, and at the last it is whichever has the most space.
func _clearest(takes: Array) -> Array:
	var best: Array = takes[0]
	var most := -1.0
	var first := _frame
	var stand := _frame
	for i in 4:
		_frame = first.rotated_local(Vector3.UP, PI * 0.5 * i)
		# They stand along the frame, from its middle to its front. Not into a wall.
		if not game.clear(_frame * Vector3(0, 1.3, 0), _frame * Vector3(0, 1.3, 1.6)): continue
		for shots: Array in takes:
			var room := _room(shots)
			if room <= most + 0.01: continue
			best = shots
			most = room
			stand = _frame
			if room >= 1.0: return best
	_frame = stand
	return best


## The part of the way from what they look at to the cameras that is free, for the
## worst of them. 1 is all of it, and a hand's breadth behind.
func _room(shots: Array) -> float:
	var room := 1.0
	for s: Dictionary in shots:
		var look: Variant = s.cam.look
		# Nobody has been put in his place yet.
		for p: Array in shots[0].put: if look is String and p[0] == look: look = [p[1][0], 1.5, p[1][1]]
		var at := _point(look)
		for from: Array in [s.cam.from, s.cam.get("to", s.cam.from)]:
			var eye := _point(from)
			var past := eye + (eye - at).normalized() * 0.25
			var hit: Dictionary = game.ray(at, past, 1)
			if hit: room = minf(room, at.distance_to(hit.position) / at.distance_to(past))
			# On top of a table, or with its head in a shelf.
			if absf(eye.y - _frame.origin.y - from[1]) > 0.5 or not game.clear(eye, eye + Vector3(0, 0.3, 0)): room = minf(room, 0.5)
	return room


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
		if c.has("me"): person.wear(c.get("wear", game.story.goods.clothes[game.state.worn].wear))
		elif c.has("wear"): person.wear(c.wear)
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
	# On a set the height is given, for whoever sits in something.
	if _set: return at + Vector3(0, p[1] if p.size() > 2 else 0.0, 0)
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
	title = s.get("title", false)
	goggles_on = s.get("goggles", false)
	for p: Array in s.get("put", []):
		if not _cast.has(p[0]): continue
		var c: Dictionary = _cast[p[0]]
		c.node.global_position = _on_ground(p[1])
		c.node.rotation.y = _frame.basis.get_euler().y + deg_to_rad(p[2]) + PI
		c.to = null
		if p.size() > 3: c.person.pose(p[3])
		c.person.look_at_point(null)
	for e: Array in s.get("eyes", []):
		if _cast.has(e[0]) and _cast.has(e[1]): _cast[e[0]].person.look_at_point(_face(_cast[e[1]]))
	for tag: String in s.get("hide", []): if _cast.has(tag): _cast[tag].node.visible = false
	for tag: String in s.get("show", []): if _cast.has(tag): _cast[tag].node.visible = true
	for g: Array in s.get("go", []):
		if _cast.has(g[0]):
			_cast[g[0]].to = _on_ground(g[1])
			_cast[g[0]].pace = float(g[2])
	_aim(0.0)
	_step_aside(s.get("cam", {}))
	_sharpen()


## The place is a real one, and people go about in it. Nobody of them stands
## before the camera, or where somebody of the scene does.
func _step_aside(cam: Dictionary) -> void:
	if _set or cam.is_empty(): return
	var eyes: Array = [_point(cam.from), _point(cam.get("to", cam.from))]
	var cast: Array = _cast.values().map(func(c: Dictionary) -> Node3D: return c.node)
	for list: Array in [game.court.six, game.court.folk, game.watch.guards, game.crowd.people, game.scenes.people()]:
		for who: Node3D in list:
			if not is_instance_valid(who) or not who.visible or who in cast: continue
			var at := who.global_position * Vector3(1, 0, 1)
			var close: bool = who.get_meta("as", "") != "" and book[id].cast.values().any(func(c: Dictionary) -> bool: return c.get("who", "") == who.get_meta("as")) or cast.any(func(n: Node3D) -> bool: return n.visible and (n.global_position * Vector3(1, 0, 1)).distance_to(at) < 1.5)
			for from: Vector3 in eyes:
				var near := Geometry3D.get_closest_point_to_segment(at, from * Vector3(1, 0, 1), _look * Vector3(1, 0, 1))
				# Nor between the camera and anybody of the scene.
				close = close or cast.any(func(n: Node3D) -> bool: return n.visible and Geometry3D.get_closest_point_to_segment(at, from * Vector3(1, 0, 1), n.global_position * Vector3(1, 0, 1)).distance_to(at) < 0.8)
				close = close or near.distance_to(at) < 0.8 or at.distance_to(from * Vector3(1, 0, 1)) < 1.8
			if close:
				who.visible = false
				_aside.append(who)


## Everybody is drawn as near as he is to the camera. The game goes by how far
## they are from the player, who may be on the other side of the mountain: then
## faces come without eyes.
func _sharpen() -> void:
	for c: Dictionary in _cast.values(): c.person.detail(0)
	for list: Array in [game.court.six, game.court.folk, game.watch.guards, game.crowd.people]:
		for who: Node3D in list:
			if is_instance_valid(who) and who.visible and who.global_position.distance_to(_camera.global_position) < 24.0: who.person.detail(0)


## Two who hold one another are of all heights. He is moved until his mouth is on
## hers, by some centimetres, and goes with her as she breathes.
func _process(_dt: float) -> void:
	if id == "" or game.page != "scene": return
	var him: Variant = null
	var her: Variant = null
	for c: Dictionary in _cast.values():
		if c.person._held == "hold_her": him = c
		elif c.person._held == "hold_him": her = c
	if him == null or her == null: return
	var off: Vector3 = her.person.mouth() - him.person.mouth()
	if off.length() > 0.6: return
	# Pressed together a little: lips are soft.
	him.node.global_position += off + her.node.global_basis.z * 0.003


func _physics_process(dt: float) -> void:
	if id == "" or game.page != "scene": return
	var s: Dictionary = book[id].shots[_shot]
	_time += dt
	for tag: String in _cast: _walk(_cast[tag], dt)
	_marks(s, "act", func(row: Array) -> void: _cast[row[1]].person.act(row[2]), true)
	_marks(s, "pose", func(row: Array) -> void: _cast[row[1]].person.pose(row[2]), true)
	_marks(s, "fall", func(row: Array) -> void: _cast[row[1]].person.fall(_cast[row[1]].node.global_basis.z), true)
	_marks(s, "cue", func(row: Array) -> void: game.cues.play(row[1]), false)
	_marks(s, "burst", func(row: Array) -> void: game.fx.dust(_point(row[1]), Vector3.UP, 1.6), false)
	_speak(s, dt)
	if _set: _set.show_shot(s.get("set", {}), clampf(_time / maxf(_length(s), 0.1), 0.0, 1.0), dt)
	_sure = maxf(0.0, _sure - dt)
	_aim(clampf(_time / maxf(_length(s), 0.1), 0.0, 1.0))
	if Engine.get_physics_frames() % 15 == 0: _sharpen()
	var fade: String = s.get("fade", "")
	black = 0.0
	if fade in ["in", "both"]: black = maxf(black, 1.0 - _time / 0.9)
	if fade in ["out", "both"]: black = maxf(black, 1.0 - _remaining(s) / 0.9)
	if title: black = 1.0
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
	if _line >= 0 and _cast.has(s.says[_line][0]) and not s.get("still", false) and not book[id].get("still", false): _cast[s.says[_line][0]].person.pose("idle")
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
	var still: bool = s.get("still", false) or book[id].get("still", false)
	if c.to == null and not still: c.person.pose("talk")
	for other: String in _cast:
		if other != tag and _cast[other].to == null: _cast[other].person.look_at_point(_face(c))
	if not book[id].get("quiet", false): game.cues.play("murmur", _face(c))


## What the camera of the scene sees through: the gain of the goggles, or nothing.
func lens(gain: CameraAttributes) -> void:
	_camera.attributes = gain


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
	# Reaches the faces and no farther, less by day. In the dark it is a lantern
	# held up beside the camera: warmer, and enough to read a face by.
	var far := _camera.global_position.distance_to(_look)
	var much := float(book[id].shots[_shot].get("lamp", 1.0))
	var dark: float = smoothstep(0.3, 0.9, game.world.night) if _set == null and much > 0.0 else 0.0
	_lamp.light_color = DAYLIT.lerp(LANTERN, dark)
	_lamp.omni_range = lerpf(clampf(far * 1.8, 2.0, 7.0), clampf(far * 2.4, 3.0, 11.0), dark)
	_lamp.light_energy = lerpf(0.35, 0.5, game.world.night) * clampf(far * 0.6, 0.5, 2.0) * maxf(much, BY_NIGHT * dark)
	_camera.fov = lerpf(float(cam.get("fov", 40.0)), float(cam.get("fov_to", cam.get("fov", 40.0))), ease_)


## Leaves the whole scene, if it is asked for twice. One key pressed by
## accident should not cost anybody the story.
func skip() -> void:
	if _sure > 0.0: finish()
	else: _sure = 2.5


func asks() -> bool:
	return _sure > 0.0


## The next line, or the next picture if nobody has more to say. Not in the
## first moment of a picture: that press was meant for the one before.
func hurry() -> void:
	if _time < 0.4: return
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
	title = false
	goggles_on = false
	_lamp.visible = false
	_camera.environment = null
	if _hour >= 0.0: game.world.hour = _hour
	_hour = -1.0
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
	for who in _aside: if is_instance_valid(who): who.visible = true
	_aside.clear()
	for node in _made: node.queue_free()
	_made.clear()
	if _set: _set.queue_free()
	_set = null
	game.view.make_current()
	game.story.apply(row.get("then", []))
	game.scene_over()
