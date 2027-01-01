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
##          insert: {at, cam, to}  another camera from that second on, or until `to`
##          views: {name: [from, till]}  seconds of the close pictures game/sets/cutaways.gd has for this shot
##          sentences: true  a recorded line stands below one sentence at a time, each when it is said
##          intro: {tag: second}  not before then the card with who that is (ui/intro.gd); without it as soon as the face can be seen
##          title: true, the name of the game on black               set: what the set is asked to show, see game/sets
## A scene with a `set` is played on one built for it, far above the city.
## The endings of missions are in endings.json: `ends` a mission, `when` it holds.
## `next` are the scenes or pages that follow it, each if it holds itself.
## `only`: whatever tells this scene, it is left out unless this holds.
## `hour` lends the scene another time of day. `quiet` leaves out the murmur.
## `stage` names the script in game/sets/staged/ that directs it: recorded voices,
## lips, hands, light and whatever else game/sets/stage.gd says a shot can have.
## `mood` is how it is photographed: the name of a row in game/sets/film.gd, or
## {of: name} with what is different. Without one the picture is as the eye has it.

const BAR := 0.115
## Where sets are put up: over the city, out of everybody's sight.
const HIGH := 3000.0
const Rig := preload("res://people/v25/light.gd")
const Mime := preload("res://game/sets/mime.gd")
const Cutaways := preload("res://game/sets/cutaways.gd")
const Stage := preload("res://game/sets/stage.gd")

var game: Node3D
var id := ""
var book: Dictionary
## What the page draws: who speaks, the words, how black it is.
var speaker := ""
var words := ""
var black := 0.0
var caption := ""
var title := false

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
## After dark the cast has a soft key and an edge of its own, as it has in a
## fight (people/v25/light.gd). They reach the people and nothing else, so
## the street stays as dark as it is.
var _key: OmniLight3D
var _rim: OmniLight3D
var _dark := false
var _lit: Array[VisualInstance3D] = []
var _frame := Transform3D.IDENTITY
var _look := Vector3.ZERO
## Whoever happened to stand in the picture and is not in the scene. Out of sight until it is over.
var _aside: Array[Node3D] = []
## A place built for one scene, and the hour it borrowed.
var _set: Node3D
var _call: Node3D
var _prologue: Node3D
## Mouths by the words alone, for the squad where nobody is recorded.
var _mime: Node
## Who directs a scene that has a `stage`.
var _stage: Node3D
var _film: Node3D
var _hour := -1.0
var _hidden_world: Node3D
var _world_mode := Node.PROCESS_MODE_INHERIT
## Until when a second press on skip means it.
var _sure := 0.0


func setup(of: Node3D) -> void:
	game = of
	book = game.story.read("cutscenes")
	book.merge(game.story.read("endings"))
	var own: Variant = game.Places.brings(game.state.place, "cutscenes")
	if own: book.merge(own)
	for old: Dictionary in game.missions.earlier:
		for changed: String in old.omit: book.erase(changed)
		# Local endings stay on their own map, even in a converted save.
		for key: String in old.films:
			if book.has(key): book[key] = old.films[key]
	game.regard.scenes_for(book)
	add_child(_camera)
	_camera.near = 0.05
	_camera.far = 6000.0
	_camera.add_child(_lamp)
	_lamp.position = Vector3(-0.7, 0.5, 0.2)
	_lamp.light_color = Color("fff1e2")
	_lamp.light_specular = 0.2
	_lamp.visible = false
	var rig := Rig.new()
	_key = rig.light(_camera, Color.WHITE)
	_rim = rig.light(_camera, Color.WHITE)
	_key.visible = false
	_rim.visible = false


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
	return not book.has(name_) or game.story.holds(book[name_].get("only", [])) and not _robbed(name_)


## A directed scene is a talk between certain people. Without one of them it is not
## shown at all: what it leads to happens all the same.
func _robbed(name_: String) -> bool:
	if not book[name_].has("stage") or _all_there(book[name_]): return false
	game.story.apply(book[name_].get("then", []))
	return true


func _all_there(row: Dictionary) -> bool:
	for c: Dictionary in row.cast.values():
		if not c.has("who"): continue
		var f: Node3D = game.court.who(c.who)
		if f == null or not f.up(): return false
	return true


func play(name_: String) -> void:
	id = name_
	# Its script and its cameras count on everybody in it. fits() sees to that; should one be gone all the same,
	# there is nothing to watch and the story goes on.
	if book[id].has("stage") and not _all_there(book[id]):
		finish()
		return
	game.beacon.hide()
	game.scenes.hush()
	game.traces.refresh(id)
	if book[id].has("stage"): book[id] = Stage.resolve(book[id], game.story)
	var row: Dictionary = book[id]
	if row.has("visit"): game.regard.visits.prepare(row)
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
	if row.has("origin"):
		var anchor:Vector3=_on_ground(row.origin)
		_frame.origin=anchor
	for tag: String in row.cast: _cast_one(tag, row.cast[tag])
	if row.get("opening", false) or row.get("set","") == "storm":
		_prologue=preload("res://game/sets/first_light.gd").new()
		add_child(_prologue)
		_prologue.setup(self)
	elif row.get("radio_call",false):
		_call = preload("res://game/sets/last_call.gd").new()
		add_child(_call)
		_call.setup(self)
	elif row.has("stage"):
		_stage = (Stage if row.stage is bool else load("res://game/sets/staged/%s.gd" % row.stage)).new()
		add_child(_stage)
	elif Mime.fits(row):
		_mime = Mime.new()
		add_child(_mime)
		_mime.setup(self)
	if row.has("mood"):
		_film = preload("res://game/sets/film.gd").new()
		add_child(_film)
		_film.setup(self, row.mood, _prologue == null)
		if _prologue and _prologue._lens: _film.grade(_prologue._lens)
	if _stage: _stage.setup(self)
	_key.shadow_enabled = _stage != null and _stage._rich()
	_by_night()
	game.player.person.visible = false
	game.player.scoped = false
	_camera.make_current()
	_lamp.visible = true
	_shot = -1
	_next_shot()
	# Only suppress the city once the isolated set owns the camera. The
	# camera also releases it if the set is torn down outside finish().
	if row.get("set", "") == "storm" and _camera.current and is_instance_valid(game.world) and game.world.visible:
		_hidden_world = game.world
		_world_mode = _hidden_world.process_mode
		_hidden_world.hide()
		_hidden_world.process_mode = Node.PROCESS_MODE_DISABLED


func _restore_world() -> void:
	if is_instance_valid(_hidden_world):
		_hidden_world.process_mode = _world_mode
		_hidden_world.show()
	_hidden_world = null


func _exit_tree() -> void:
	_restore_world()


func _cast_one(tag: String, c: Dictionary) -> void:
	var who: Node3D
	var back := {}
	if c.has("who"):
		var f: Node3D = game.court.who(c.who)
		# Somebody who is down, or gone for good, is not raised for a scene.
		if f == null or not f.up(): return
		who = f
		back = {"at": f.global_position, "turn": f.rotation.y, "held": f.held, "seen": f.visible}
		if c.has("wear") and f.person.outfit != c.wear:
			back.outfit = f.person.outfit
			f.person.wear(c.wear)
		f.visible = true
	else:
		who = Node3D.new()
		add_child(who)
		var person: Node3D = game.make_person("player" if c.has("me") else c.role, int(c.get("seed", 1)))
		who.add_child(person)
		if c.has("me"):
			var outfit: String = c.get("wear", game.story.goods.clothes[game.state.worn].wear)
			if book[id].get("opening", false) or book[id].get("set","") == "storm": person.wear(outfit)
			else: game.dress_tang(person, outfit)
		elif c.has("wear"): person.wear(c.wear)
		if c.has("hold"): person.hold(c.hold)
		who.set_meta("person", person)
		_made.append(who)
	_cast[tag] = {"node": who, "person": who.person if c.has("who") else who.get_meta("person"), "back": back, "to": null, "pace": 0.0, "name": _name_of(c)}


## Whether this scene is out under the night, and its people take the lights.
## A set brings its own, and so do the truck and the radio call.
func _by_night() -> void:
	var hour: float = game.world.hour
	_dark = _set == null and _prologue == null and _call == null and (hour >= 19.0 or hour < 6.0)
	if not _dark and not _film: return
	for c: Dictionary in _cast.values():
		for m: Variant in c.person._near:
			if m is VisualInstance3D and is_instance_valid(m) and not m.layers & Rig.ACTOR_LAYER:
				m.layers |= Rig.ACTOR_LAYER
				_lit.append(m)


## The key comes from beside the lens and the edge from behind them. Both
## take the colour of the lanterns once those are lit.
func _light_cast(amount: float) -> void:
	if _film and id != "":
		_film.light(_key, _rim, _look, minf(amount, 1.5))
		return
	var on := _dark and amount > 0.0
	_key.visible = on
	_rim.visible = on
	if not on: return
	var day: Variant = game.world.get("daylight")
	var lanterns: float = day.lamplight if day else game.world.night
	var left := _camera.global_basis.x
	var back := left.cross(Vector3.UP).normalized()
	_key.light_color = Color("f3e6d8").lerp(Color("ffc88e"), lanterns)
	_rim.light_color = Color("c9d6ee").lerp(Color("ffb878"), lanterns * 0.8)
	_key.global_position = _look + Vector3.UP * 0.8 + back * 3.2 - left * 2.1
	_rim.global_position = _look + Vector3.UP * 1.3 - back * 3.5 + left * 1.7
	var w := minf(amount, 1.5)
	_key.light_energy = 0.95 * w
	_rim.light_energy = 1.25 * w


func _name_of(c: Dictionary) -> String:
	if c.has("me"): return c.get("name","Tang")
	if c.has("name"): return c.name
	return game.court.who(c.who).title if c.has("who") else ""


## From the frame of the place to the world, on the ground there.
func _on_ground(p: Array) -> Vector3:
	var at := _frame * Vector3(p[0], 0.0, p[-1])
	# On a set the height is given, for whoever sits in something.
	if _set or (_prologue and _prologue.level): return at + Vector3(0, p[1] if p.size() > 2 else 0.0, 0)
	# The crown of an arch can be higher than the wall along its
	# approach. Start above the deck so the ray never hits the bed
	# of the canal instead. Keep interior shots below the roof.
	var high := 4.2 if book[id].get("place","")=="great_bridge" else 2.2
	var hit: Dictionary = game.ray(at + Vector3(0, high, 0), at - Vector3(0, 6.0, 0), 1)
	return hit.position if hit else at


func _next_shot() -> void:
	_shot += 1
	var shots: Array = book[id].shots
	if _shot >= shots.size():
		finish()
		return
	var s: Dictionary = shots[_shot]
	_time = 0.0
	if _prologue: _prologue.cut(s)
	if _call: _call.cut(s)
	if _mime: _mime.cut(s)
	if _stage: _stage.cut(s)
	if _film: _film.cut()
	_line = -1
	_line_left = float(s.get("lead",.35)) if s.has("says") else 0.0
	_done_marks = {}
	speaker = ""
	words = ""
	caption = s.get("text", "")
	_long = float(s.get("time", 0.0))
	title = s.get("title", false)
	for p: Array in s.get("put", []):
		if not _cast.has(p[0]): continue
		var c: Dictionary = _cast[p[0]]
		c.node.global_position = _on_ground(p[1])
		c.node.rotation.y = _frame.basis.get_euler().y + deg_to_rad(p[2]) + PI
		c.to = null
		if p.size() > 3: c.person.pose(p[3])
		c.person.look_at_point(null)
	if id == "end_night_tea" and _shot == 0 and DisplayServer.get_name() != "headless":
		var pot := preload("res://game/sets/tea_carrier.gd").new()
		add_child(pot)
		_made.append(pot)
		pot.carry(_cast.me.person)
	if id == "twelve_cases" and _shot == 0 and DisplayServer.get_name() != "headless":
		var packet := preload("res://game/sets/parcel.gd").new()
		add_child(packet)
		_made.append(packet)
		var tang: Node3D = _cast.me.node
		packet.global_transform = Transform3D(_frame.basis.rotated(Vector3.UP, -PI/2.0), tang.global_position + _frame.basis * Vector3(.70,.34,.0))
		packet.present()
		_cast.me.person.look_at_point(packet.global_position)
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
	var room: float = book[id].get("clearance", 1.5)
	for list: Array in [game.court.six, game.court.folk, game.watch.guards, game.crowd.people, game.scenes.people()]:
		for who: Node3D in list:
			if not is_instance_valid(who) or not who.visible or who in cast: continue
			# A long lens can focus on the actors already present in the
			# world. They are the subject of this shot, not bystanders.
			if _in_frame(who): continue
			var at := who.global_position * Vector3(1, 0, 1)
			var close: bool = who.get_meta("as", "") != "" and book[id].cast.values().any(func(c: Dictionary) -> bool: return c.get("who", "") == who.get_meta("as")) or cast.any(func(n: Node3D) -> bool: return n.visible and (n.global_position * Vector3(1, 0, 1)).distance_to(at) < room)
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
func _in_frame(who: Node3D) -> bool:
	var subjects: Array = book[id].get("subjects", [])
	if subjects.is_empty(): return false
	if who.get_meta("stage","") in subjects: return true
	return who.is_in_group("figures") and who.row.id in subjects


func _sharpen() -> void:
	for c: Dictionary in _cast.values(): c.person.detail(0)
	for list: Array in [game.court.six, game.court.folk, game.watch.guards, game.crowd.people]:
		for who: Node3D in list:
			if is_instance_valid(who) and who.visible and (who.global_position.distance_to(_camera.global_position) < 24.0 or _in_frame(who)): who.person.detail(0)


## Two who hold one another are of all heights. He is moved until his mouth is on
## hers, by some centimetres, and goes with her as she breathes.
func _process(_dt: float) -> void:
	if _hidden_world and (id != "storm" or game.page != "scene" or not is_instance_valid(_set) or not _camera.current):
		_restore_world()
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
	# Whoever speaks sets the time: after a hitch the picture, the mouth and the
	# words below are where the voice is.
	var slip := 0.0
	if _prologue: slip = _prologue.speech.step(dt)
	elif _call: slip = _call.speech.step(dt)
	elif _stage: slip = _stage.speech.step(dt)
	elif _mime: _mime.speech.step(dt)
	_time += slip
	for tag: String in _cast: _walk(_cast[tag], dt)
	_marks(s, "act", func(row: Array) -> void: _cast[row[1]].person.act(row[2]), true)
	_marks(s, "pose", func(row: Array) -> void: _cast[row[1]].person.pose(row[2]), true)
	_marks(s, "fall", func(row: Array) -> void: _cast[row[1]].person.fall(_cast[row[1]].node.global_basis.z), true)
	_marks(s, "cue", func(row: Array) -> void: game.cues.play(row[1]), false)
	_speak(s, dt + slip)
	var voice: Node = _prologue if _prologue else _stage
	if s.get("sentences", false) and voice and _line >= 0 and _line < s.says.size(): words = voice.speech.sentence(s.says[_line][1])
	if _call: _call.beat(dt)
	if _set: _set.show_shot(s.get("set", {}), clampf(_time / maxf(_length(s), 0.1), 0.0, 1.0), dt)
	if _prologue:
		_marks(s,"sound",func(row:Array)->void:_prologue.effect(row),false)
		_prologue.beat(dt)
	if _stage:
		_marks(s, "sound", func(row: Array) -> void: _stage.effect(row), false)
		_stage.step(dt)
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
	if s.has("voice") and s.has("time"): return float(s.time)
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
	if _stage and _line >= 0:
		_stage.hush(s.says[_line][0])
		words = ""
		speaker = ""
		_line = s.says.size()
		return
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
	if _prologue and s.has("voice"): _line_left=_prologue.say(tag,s.voice)
	if _call and s.has("voice"): _line_left=_call.say(tag,s.voice)
	var c: Dictionary = _cast[tag]
	speaker = c.name
	if _stage:
		_line_left = _stage.say(tag, s.voice)
		return
	if _call: return
	var still: bool = s.get("still", false) or book[id].get("still", false)
	if _prologue: return
	if _mime: _mime.say(tag, words)
	if c.to == null and not still: c.person.pose("talk")
	for other: String in _cast:
		if other != tag and _cast[other].to == null: _cast[other].person.look_at_point(_face(c))
	if not book[id].get("quiet", false): game.cues.play("murmur", _face(c))


func _face(c: Dictionary) -> Vector3:
	return c.node.global_position + Vector3(0, float(book.get(id, {}).get("face", 1.5)), 0)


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
	# From a high ledge, a point behind a shoulder must not follow
	# the cliff. A second named point can be far down in the valley.
	if what is Dictionary:
		return game.spot(what.place, what.get("off", [0, 0, 0]), false) + Vector3.UP * float(what.get("height", 0.0))
	if what is Array and book[id].has("level_with"):
		var anchor: Node3D = _cast[book[id].level_with].node
		return anchor.global_position + _frame.basis * Vector3(what[0], what[1], what[2])
	if what is String and _stage and _cast.has(what): return _stage.eyes(what)
	if what is String: return _face(_cast[what]) if _cast.has(what) else _frame.origin + Vector3(0, 1.5, 0)
	return _on_ground([what[0], what[2]]) + Vector3(0, what[1], 0)


## The camera eases along its way. If a wall has got between it and what it
## looks at, it comes forward to this side of the wall.
func _aim(k: float) -> void:
	var shot:Dictionary=book[id].shots[_shot]
	var part := Cutaways.at(id, shot, _time, _length(shot))
	var cam: Dictionary = part.cam
	if cam.is_empty(): return
	if _prologue or _stage or shot.has("insert"): k = part.k
	var ease_ := k * k * (3.0 - 2.0 * k) if _stage == null else Stage.pace(cam, k, _time)
	var from_thing: Node = _prologue if _prologue else _stage
	var on: Vector3 = from_thing.thing(cam.on) if cam.has("on") else Vector3.ZERO
	var spot := func(p: Variant) -> Vector3:
		if p is String and p.begins_with("@"): return from_thing.thing(p.substr(1))
		return on + _frame.basis * Vector3(p[0], p[1], p[2]) if cam.has("on") and not p is String else _point(p)
	var from: Vector3 = spot.call(cam.from)
	if cam.has("to"):
		var far_end: Vector3 = spot.call(cam.to)
		if cam.has("by"):
			var bend: Vector3 = spot.call(cam.by)
			from = from.lerp(bend, ease_).lerp(bend.lerp(far_end, ease_), ease_)
		else: from = from.lerp(far_end, ease_)
	_look = spot.call(cam.look)
	if cam.has("then"): _look = _look.lerp(spot.call(cam.then), ease_)
	if _prologue and _prologue.car and _prologue.car.visible and from.distance_to(_frame.origin)<2.43 and not shot.beat in ["gate","watcher"]:
		# The camera rides the same springs as the occupants. Let the
		# road move in the windows, keeping a little residual shake.
		var mount:Transform3D=_prologue.car.global_transform*_frame.affine_inverse()
		from=from.lerp(mount*from,.94)
		_look=_look.lerp(mount*_look,.94)
		if shot.beat=="vanish" and _time>.0:
			var palm:Node3D=_cast.me.person
			var centre:Vector3=palm._world()*palm._hand("L").origin
			if centre.distance_to(_look)<.35:_look=_look.lerp(centre,.75*smoothstep(.0,.195,_time))
	if _prologue and id=="storm" and shot.beat in ["gate","watcher"]:
		_set._wall.visible=cam.get("space","")!="gate"
	if _prologue and cam.get("space","")=="gate":
		var tower:Transform3D=_set.convoy.gate.global_transform*_frame.affine_inverse()
		from=tower*from
		_look=tower*_look
	# Out in the storm there are none, only those of the city far below the set.
	var open: bool = _prologue and _prologue.car and not _prologue.car.visible
	var wall: Dictionary = {} if open else game.ray(_look, from, 1)
	if wall and _look.distance_to(wall.position) > 0.9: from = wall.position + (_look - from).normalized() * 0.25
	if _set == null and _prologue == null:
		var head: Dictionary = game.ray(from + Vector3(0, 0.02, 0), from + Vector3(0, 0.36, 0), 1)
		if head: from.y = maxf(from.y - 0.45, head.position.y - 0.36)
	if from.distance_to(_look) < 0.05: return
	# A hand holds it: it is never quite still.
	var t := _time + _shot * 3.0
	var drift := float(book[id].get("drift",.012)) if not _prologue else minf(.009,.005*from.distance_to(_look))
	if _stage: drift = minf(.012, .004 * from.distance_to(_look) + .002) * float(cam.get("sway", 1.0))
	_camera.global_position = from + Vector3(sin(t * 0.9), sin(t * 1.3 + 1.0), sin(t * 0.7 + 2.0)) * drift
	if _prologue: _camera.global_position+=_prologue.tremor()
	_camera.look_at(_look, Vector3.UP)
	if cam.has("aside"):
		# Out of the middle of the picture: so many metres to its right, and up.
		_camera.look_at(_look - _camera.global_basis.x * float(cam.aside[0]) - _camera.global_basis.y * float(cam.aside[1]), Vector3.UP)
	if cam.has("roll"): _camera.rotate_object_local(Vector3.BACK, deg_to_rad(lerpf(float(cam.roll), float(cam.get("roll_to", cam.roll)), ease_)))
	# Reaches the faces and no farther, less by day.
	var far := _camera.global_position.distance_to(_look)
	_lamp.omni_range = clampf(far * 1.8, 2.0, 7.0)
	_lamp.light_energy = lerpf(0.35, 0.5, game.world.night) * clampf(far * 0.6, 0.5, 2.0) * float(shot.get("lamp", .35 if _stage else 1.0))
	# A directed scene has its light from the side: what comes from the lens flattens it.
	_light_cast(1.0 if _stage else float(shot.get("lamp", 1.0)))
	_camera.fov = lerpf(float(cam.get("fov", 40.0)), float(cam.get("fov_to", cam.get("fov", 40.0))), ease_)
	if _prologue: _prologue.lens(far)
	if _film:
		var sharp := _look
		if _stage:
			if cam.has("focus"): sharp = spot.call(cam.focus)
			if cam.has("focus_to"): sharp = sharp.lerp(spot.call(cam.focus_to), ease_)
			_film.iris = float(cam.get("iris", 1.0))
		_film.look(sharp, get_physics_process_delta_time())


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


## Idempotent visual/env/camera/audio cleanup with zero story or dialogue side effects.
func abort() -> void:
	_restore_world()
	if _prologue:
		_prologue.close()
		_prologue.queue_free()
		_prologue = null
	if _call:
		_call.close()
		_call.queue_free()
		_call = null
	if _mime:
		_mime.close()
		_mime.queue_free()
		_mime = null
	if _stage:
		_stage.close()
		_stage.queue_free()
		_stage = null
	if _film:
		_film.close()
		_film.queue_free()
		_film = null
	id = ""
	_shot = -1
	_line = -1
	_time = 0.0
	_sure = 0.0
	black = 0.0
	speaker = ""
	words = ""
	caption = ""
	title = false
	if is_instance_valid(_lamp): _lamp.visible = false
	if is_instance_valid(_key) and is_instance_valid(_rim): _light_cast(0.0)
	_dark = false
	for m in _lit: if is_instance_valid(m): m.layers &= ~Rig.ACTOR_LAYER
	_lit.clear()
	if is_instance_valid(_camera): _camera.environment = null
	if _hour >= 0.0 and game != null and is_instance_valid(game.world): game.world.hour = _hour
	_hour = -1.0
	for tag: String in _cast:
		var c: Dictionary = _cast[tag]
		if c.back.is_empty() or not is_instance_valid(c.node): continue
		var f: Node3D = c.node
		f.jump_to(c.back.at)
		f.rotation.y = c.back.turn
		f.visible = c.back.seen
		if c.back.has("outfit"): f.person.wear(c.back.outfit)
		f.held = ""
		f.pose(c.back.held)
		f.watch_point(null)
		f.person.look_at_point(null)
	_cast.clear()
	for who in _aside: if is_instance_valid(who): who.visible = true
	_aside.clear()
	for node in _made: if is_instance_valid(node): node.queue_free()
	_made.clear()
	if is_instance_valid(_set): _set.queue_free()
	_set = null
	if game != null and is_instance_valid(game.view): game.view.make_current()
	if game != null and game.traces != null: game.traces.refresh()


func finish() -> void:
	if id == "": return
	var row: Dictionary = book[id]
	abort()
	game.story.apply(row.get("then", []))
	if row.has("visit"): game.regard.visits.remember(row.visit[0], int(row.visit[1]))
	game.scene_over()
