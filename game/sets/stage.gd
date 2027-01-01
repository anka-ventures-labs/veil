extends Node3D
## The director of a scene that is acted: what first_light.gd is for the opening,
## for any scene, in the place itself. A row of cutscenes.json asks for it with
## `stage`: the name of its script in game/sets/staged/, which extends this one,
## or true if it needs none. The row says who stands where, who says what and
## where the camera is; the script is for the hands, the things and the light.
##
## A shot of such a scene has one line at most, with the id of its recording
## (`voice`). It has no `time` then: it lasts as long as the line does, with
##   lead   seconds from the cut to the first sound, .30 without
##   tail   from the last one to the next cut, .35 without; below 0 the last word
##          hangs over it
## Any number in the shot can be tied to what is said instead, so that it is
## still right after the next recording:
##   "=word"  when that word begins    "=word#1+.2"  the second time, and a little later
##   "=end-.1"  by the end of the line    "=50%"  half way through the shot
##
## Beside what cinema.gd reads, a shot can have
##   beat    its name. The script asks for it.
##   cuts    [[name, from, till, camera]] other pictures in it, while the voice goes on
##   cam     also takes: by, a point that bends its way; roll and roll_to, degrees;
##           when, [from, till] of the move in seconds; focus and focus_to, what is
##           sharp; iris, 1 is the lens's own, more is a shallower picture;
##           aside, [right, up], metres by which what it looks at stands out of the middle;
##           sway, 1 is a steady hand; ease, "in", "out", "both" or "none"
##   light   {side, power, rim, colour, edge, high} of the two lights on the cast
##   eyes_on {tag: a tag, "@thing", [x, y, z], "down", "off" or [[second, any of them], ...]}
##   face    {tag: {smile, worry, awe, lids} or [[second, the same], ...]}, each 0 to 1
##   hands   {tag: {L, R: "lap", "ease", "own"}}: see `_hands`. Others are the script's.
##   talk    false: the speaker keeps the pose he has. Without it he talks with his hands.
##   sound   [[second, name, dB, pitch, tag or point]]: a file of game/sets/lines, or a sound of the game
const Speech := preload("res://game/sets/speech.gd")
const Lips := preload("res://game/sets/lips.gd")
const Hands := preload("res://game/sets/hands.gd")
const Props := preload("res://game/sets/props.gd")
const Cutaways := preload("res://game/sets/cutaways.gd")
const Mobile := preload("res://game/mobile.gd")
const Cast32 := preload("res://people/v32/cast.gd")
const LEAD := .30
const TAIL := .35

var cinema
var game: Node3D
var speech := Speech.new()
## What a script sets before anything else, in `_init`: where the voices are heard
## (Speech.ROOMS), a file of game/sets/lines that goes on under the scene and how
## loud, how far the place gives way to a voice, whether breath stands in the air.
var room := "Field"
var bed := ""
var bed_db := -18.0
var duck := 5.0
var frost := false
## The shot, its name, and how far it has come: in seconds and from 0 to 1.
var shot := {}
var beat := ""
var t := 0.0
var k := 0.0
## Seconds since the scene began, and the name of the close picture on the screen.
var age := 0.0
var close_up := ""
var close_for := 0.0
## For the tests: how far each hand is from what it holds.
var contact := {}

var _cast: Dictionary
var _saved := {}
var _last := 0.0
var _bed := AudioStreamPlayer.new()
var _air: Array[AudioStreamPlayer3D] = []
var _dying: Array[AudioStreamPlayer3D] = []
var _under := 0.0
var _faces := {}
var _memo := {}
var _lamps: Array = []
var _puffs := {}
var _heard := false
var _sidechain: AudioEffectCompressor
## Where the faces are that the camera is on: it follows a head, but not its every nod.
var _heads := {}


# ------------------------------------------------- for the script of a scene

## Once, when everybody is there: builds what the scene needs.
func begin() -> void: pass
## At every cut.
func on_cut() -> void: pass
## At every step of the picture's clock.
func tick(_dt: float) -> void: pass
## After the face: the hands, and whatever else of him is not in the poses.
func act(_tag: String, _p: Node3D, _dt: float) -> void: pass
## Where a thing is that a camera or somebody's eyes are on: "@name".
func thing(_name: String) -> Vector3: return global_position
## Where he looks, if the shot does not say: a point, or null to leave it.
func gaze(_tag: String) -> Variant: return INF
## How somebody sits or lies, as `seat` of person.gd wants it; {} leaves him his pose.
func sit(_tag: String) -> Dictionary: return {}
func end() -> void: pass


func person(tag: String) -> Node3D:
	return _cast[tag].person

func node(tag: String) -> Node3D:
	return _cast[tag].node

## From metres of the scene to the world. `y` is over the floor of the scene.
func at(x: float, y: float, z: float) -> Vector3:
	return global_transform * Vector3(x, y, z)

func memo(tag: String) -> Dictionary:
	return _memo.get_or_add(tag, {})

## Where a bone of his is now.
func bone(tag: String, name_: String) -> Transform3D:
	var p := person(tag)
	return p._world() * p._bones.get_bone_global_pose(p._id[name_])

## A light that is a thing in the scene: a lamp, a fire, a window. `flicker` 0 to 1.
func lamp(point: Vector3, colour: String, reach: float, power: float, flicker := 0.0, shadow := false) -> OmniLight3D:
	var l := Props.lamp(self, point, colour, reach, power)
	l.shadow_enabled = shadow and _rich()
	l.shadow_bias = .04
	l.shadow_blur = 2.0
	_lamps.append([l, power, flicker])
	return l

## The seconds of a word of the line that is being said, as `=` has them.
func when(what: String) -> float:
	return _moment("=" + what, shot, speech.book)


# ------------------------------------------------- the shots, before they play

## The row with every moment worked out. What is recorded sets the times; a line
## that is not yet is taken to be as long as its words.
static func resolve(row: Dictionary, story: RefCounted) -> Dictionary:
	if row.get("resolved", false):
		if not row.has("raw"): return row
		row = row.raw
	var out := row.duplicate(true)
	out.resolved = true
	for s: Dictionary in out.shots:
		# "or": [[facts], {...}]: how the shot is when they hold, say when somebody it speaks of is dead.
		if not s.has("or"): continue
		out.raw = row
		if story.holds(s["or"][0]): s.merge(s["or"][1], true)
		s.erase("or")
	var heard: Dictionary = book(story, out)
	for s: Dictionary in out.shots:
		if not s.has("says"): continue
		if not s.has("voice"): s.voice = "-" + s.says[0][1]
		var marks := _marks(s, heard)
		# `lead` is when the sound file starts. A little of the silence before the voice is in it.
		s.lead = maxf(0.0, float(s.get("lead", LEAD)) - float(marks.on))
		s.time = float(s.lead) + float(marks.off) + float(s.get("tail", TAIL))
	for s: Dictionary in out.shots:
		for key: String in s:
			if not key in ["says", "text", "beat", "voice"]: s[key] = _settled(s[key], s, heard)
	return out


## Every line of it: as it was recorded, or else its mouth by the words alone.
static func book(story: RefCounted, row: Dictionary) -> Dictionary:
	var out: Dictionary = story.read("performances")
	var mimed: Dictionary = story.read("mimed")
	for s: Dictionary in row.shots:
		if not s.has("says"): continue
		var words: String = s.says[0][1]
		var key: String = s.get("voice", "-" + words)
		if not out.has(key) and mimed.has(words): out[key] = mimed[words]
	return out


static func _settled(v: Variant, s: Dictionary, heard: Dictionary) -> Variant:
	if v is String and v.begins_with("="): return _moment(v, s, heard)
	if v is Array:
		for i in v.size(): v[i] = _settled(v[i], s, heard)
	elif v is Dictionary:
		for key: Variant in v: v[key] = _settled(v[key], s, heard)
	return v


static func _marks(s: Dictionary, heard: Dictionary) -> Dictionary:
	var row: Array = heard.get(s.get("voice", ""), [])
	if row.size() >= 7: return row[6]
	# As cinema.gd lets one read: 1.3 s and 56 ms a letter, less the silence round it.
	var text: String = s.says[0][1]
	var long := .25 + .062 * text.length()
	var words := []
	var gone := 0
	for w: String in text.split(" ", false):
		words.append([_bare(w), .06 + long * gone / text.length()])
		gone += w.length() + 1
	return {"on": .06, "off": .06 + long, "said": .06 + long, "words": words}


static func _bare(word: String) -> String:
	var out := ""
	for c: String in word.to_lower().replace("’", "'"):
		if c == "'" or c.to_upper() != c or c.is_valid_int(): out += c
	return out


static func _moment(what: String, s: Dictionary, heard: Dictionary) -> float:
	var said := what.substr(1)
	if said.ends_with("%"): return float(s.time) * said.to_float() * .01
	var plus := maxi(said.rfind("+"), said.rfind("-"))
	var more := 0.0
	if plus > 0 and said.substr(plus + 1).is_valid_float():
		more = said.substr(plus).to_float()
		said = said.left(plus)
	var nth := 0
	if "#" in said:
		nth = said.get_slice("#", 1).to_int()
		said = said.get_slice("#", 0)
	var marks := _marks(s, heard)
	var lead := float(s.get("lead", 0.0))
	if said == "end": return lead + float(marks.get("said", marks.off)) + more
	for w: Array in marks.words:
		if _bare(w[0]) != _bare(said): continue
		if nth == 0: return maxf(0.0, lead + float(w[1]) + more)
		nth -= 1
	push_error("No word %s in: %s" % [what, s.says[0][1]])
	return lead


# ------------------------------------------------------------- the scene runs

func setup(unit) -> void:
	cinema = unit
	game = unit.game
	_cast = unit._cast
	global_transform = unit._frame
	_heard = DisplayServer.get_name() != "headless"
	add_child(speech)
	speech.setup(unit, unit.book[unit.id], room)
	speech.book = book(game.story, unit.book[unit.id])
	add_child(_bed)
	_bed.bus = &"World"
	if _heard: _quieten()
	if bed != "" and _heard:
		var stream: AudioStreamOggVorbis = load("res://game/sets/lines/%s.ogg" % bed).duplicate()
		stream.loop = true
		_bed.stream = stream
		_bed.volume_db = bed_db - 24.0
		_bed.play()
	var talkers := {}
	for s: Dictionary in unit.book[unit.id].shots:
		for l: Array in s.get("says", []): talkers[l[0]] = true
		for tag: String in s.get("face", {}): talkers[tag] = true
	for tag: String in _cast:
		var p: Node3D = person(tag)
		_saved[tag] = [p.seat, p.perform]
		p.detail(0)
		if talkers.has(tag):
			# A face of his own may come only once he is near: its lips are ready by then.
			if p.role in Cast32.SQUAD:
				var own: Array = Cast32.own(Cast32.SQUAD[p.role])
				if own: Lips.know(own[1])
			Lips.fit(p)
		p.perform = _perform.bind(tag, talkers.has(tag))
	begin()


## The place goes on, and gives way to whoever speaks.
func _quieten() -> void:
	var world := AudioServer.get_bus_index(&"World")
	if world < 0 or duck <= 0.0: return
	_sidechain = AudioEffectCompressor.new()
	_sidechain.sidechain = &"Voices"
	_sidechain.threshold = -34.0
	_sidechain.ratio = 1.0 + duck * .5
	_sidechain.attack_us = 60000.0
	_sidechain.release_ms = 480.0
	AudioServer.add_bus_effect(world, _sidechain)


func cut(s: Dictionary) -> void:
	speech.cut(s, not shot.is_empty() and _last >= float(shot.get("time", 0.0)) - .05)
	shot = s
	beat = s.get("beat", s.get("voice", ""))
	t = 0.0
	k = 0.0
	close_up = ""
	close_for = 0.0
	contact.clear()
	_heads.clear()
	for i in range(_air.size() - 1, -1, -1):
		if not _air[i].playing or s.get("mute", false): _dying.append(_air.pop_at(i))
	if cinema._film: cinema._film.over = s.get("light", {})
	for tag: String in _saved:
		var p: Node3D = person(tag)
		p.seat = sit.bind(tag) if sit(tag) else _saved[tag][0]
		# Hurried on in the middle of his line he would go on talking with his hands.
		hush(tag)
	on_cut()


func step(dt: float) -> void:
	age += dt
	t = cinema._time
	_last = t
	var long: float = cinema._length(shot)
	k = clampf(t / maxf(long, .01), 0.0, 1.0)
	var now: String = Cutaways.at(cinema.id, shot, t, long).name
	if now != close_up and cinema._film: cinema._film.cut()
	close_for = close_for + dt if now == close_up else 0.0
	close_up = now
	if _bed.playing:
		var talk := speech.talking()
		_under = lerpf(_under, -4.5 if talk else 0.0, 1.0 - exp(-(11.0 if talk else 2.6) * dt))
		_bed.volume_db = move_toward(_bed.volume_db, bed_db + _under, 34.0 * dt)
	for i in range(_dying.size() - 1, -1, -1):
		var a := _dying[i]
		a.volume_db -= 70.0 * dt
		if a.volume_db > -52.0 and a.playing: continue
		a.queue_free()
		_dying.remove_at(i)
	for l: Array in _lamps:
		if l[2] > 0.0: l[0].light_energy = l[1] * (1.0 + l[2] * (.045 * sin(age * 7.7) + .034 * sin(age * 17.6) + .05 * sin(age * 2.9 + 1.0)))
	for tag: String in _heads: _heads[tag] = _heads[tag].lerp(person(tag).head(), 1.0 - exp(-(9.0 if _cast[tag].to != null else 2.2) * dt))
	tick(dt)


func say(tag: String, key: String) -> float:
	var long := speech.say(tag, key)
	var left: float = float(shot.time) - cinema._time - .03
	if person(tag) and shot.get("talk", true) and not _posed(tag) and cinema._cast[tag].to == null and not person(tag).seat.is_valid(): person(tag).pose("talk")
	return minf(left, long)


func hush(tag: String) -> void:
	if _cast.has(tag) and person(tag)._held == "talk": person(tag).pose("idle")


## Whether the shot itself says how he stands.
func _posed(tag: String) -> bool:
	return shot.get("pose", []).any(func(r: Array) -> bool: return r[1] == tag) or shot.get("act", []).any(func(r: Array) -> bool: return r[1] == tag)


func effect(row: Array) -> void:
	var where: Variant = row[4] if row.size() > 4 else null
	var spot: Variant = null
	if where is String:
		if where.begins_with("@"): spot = thing(where.substr(1))
		elif _cast.has(where): spot = person(where).head()
	elif where is Array: spot = at(where[0], where[1], where[2])
	var path := "res://game/sets/lines/%s.ogg" % row[1]
	if not _heard: return
	# A spoken line can have the name of a sound ("cart", "cloth"). The loudness tells
	# them apart: a sound of the game has decibels above zero, a file has them below.
	var loud: Variant = null if row.size() < 3 or row[2] == null else float(row[2])
	var known: bool = game.cues.sound != null and game.cues.sound.table.cues.has(row[1])
	if (known and (loud == null or loud > 0.0)) or not ResourceLoader.exists(path):
		if game.cues.sound: game.cues.sound.play(row[1], spot, loud)
		return
	var a := AudioStreamPlayer3D.new()
	a.bus = &"World"
	a.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	a.panning_strength = .55
	a.stream = load(path)
	a.volume_db = float(row[2]) if row.size() > 2 and row[2] != null else -12.0
	a.pitch_scale = float(row[3]) if row.size() > 3 else 1.0
	add_child(a)
	a.global_position = spot if spot != null else at(0, 1.3, 0)
	_air.append(a)
	a.play()


# ------------------------------------------------------------------ the actors

## What holds now of a value that may change within the shot: itself, or the last
## row of [[second, value], ...] whose time has come.
func _now(v: Variant) -> Variant:
	if not (v is Array and v and v[0] is Array): return v
	var out: Variant = null
	for row: Array in v:
		if t >= float(row[0]): out = row[1]
	return out


func _target(tag: String) -> Variant:
	var on: Variant = _now(shot.get("eyes_on", {}).get(tag))
	var p := person(tag)
	if on is String:
		if on == "down": return p.head() + p.global_basis.orthonormalized() * Vector3(.05, -.62, -.55)
		if on == "off": return p.head() + p.global_basis.orthonormalized() * Vector3(.9, -.12, -1.6)
		if on.begins_with("@"): return thing(on.substr(1))
		if _cast.has(on): return person(on).head()
	elif on is Array: return at(on[0], on[1], on[2])
	var own: Variant = gaze(tag)
	if own == null or own is Vector3: return own
	if speech.now == null: return INF
	if speech.now.tag != tag: return person(speech.now.tag).head()
	# He who speaks looks at whom he says it to, or at whoever is nearest before him.
	var to: String = shot.get("to", "")
	if _cast.has(to): return person(to).head()
	var best := INF
	var who := ""
	for other: String in _cast:
		if other == tag or not node(other).visible: continue
		var away: Vector3 = person(other).head() - p.head()
		var d := away.length() * (2.0 if away.dot(-p.global_basis.z) < 0.0 else 1.0)
		if d < best:
			best = d
			who = other
	return person(who).head() if who and best < 9.0 else INF


func _perform(dt: float, tag: String, talks: bool) -> void:
	var p := person(tag)
	var target: Variant = _target(tag)
	if target is Vector3: p.look_at_point(target)
	elif target == null: p.look_at_point(null)
	if talks:
		var f: Dictionary = _faces.get_or_add(tag, {"smile": 0.0, "worry": 0.0, "awe": 0.0, "lids": 0.0})
		var goal: Variant = _now(shot.get("face", {}).get(tag, {}))
		for key: String in f: f[key] = lerpf(f[key], float(goal.get(key, 0.0)) if goal else 0.0, 1.0 - exp(-(9.0 if key == "awe" else 4.5) * dt))
		var said: Dictionary = speech.pose(p, tag, dt, f.smile)
		Speech.nod(p, said)
		_lean(p, tag, said)
		if p._v25_face:
			p._v25_face.set_blend_shape_value(1, clampf(f.worry + said.open * .09 + said.lean * .12, 0.0, .9) * (1.0 - .75 * float(f.awe)))
			if f.lids > .01: p._v25_face.set_blend_shape_value(0, maxf(p._v25_face.get_blend_shape_value(0), f.lids))
		elif f.lids > .01: p._lids(f.lids, 0.0)
		Lips.stare(p, f.awe)
		if frost and _heard: _fog(p, tag, said)
	_hands(p, tag)
	act(tag, p, dt)


## The body goes with the words too, by a degree: forward on what counts, and it
## is never quite still.
func _lean(p: Node3D, tag: String, said: Dictionary) -> void:
	if p.seat.is_valid(): return
	var s := float(tag.hash() % 7)
	var by: float = .030 * said.lean - .018 * said.breath + .006 * sin(age * .9 + s)
	var b: int = p._id.Spine1
	p._bones.set_bone_pose_rotation(b, p._bones.get_bone_pose_rotation(b) * Quaternion(Vector3.RIGHT, by) * Quaternion(Vector3.FORWARD, .007 * sin(age * .53 + s * 2.0)))


func _hands(p: Node3D, tag: String) -> void:
	var of: Dictionary = shot.get("hands", {}).get(tag, {})
	for s: String in of:
		match _now(of[s]):
			"lap": Hands.lap(p, s, memo(tag))
			"ease": Hands.ease(p, s)
			"own":
				# Round the other forearm, as one holds oneself.
				var other := "R" if s == "L" else "L"
				var arm := p._world() * p._bones.get_bone_global_pose(p._id[other + " Forearm"]) as Transform3D
				var down: Vector3 = (p._world() * p._hand(other).origin - arm.origin).normalized()
				var on := arm.origin + down * .14
				var out: Vector3 = (-p.global_basis.z + p.global_basis.y * .5).slide(down).normalized()
				contact[tag + s] = Hands.lay(p, s, on + out * .046, out, down.cross(out) * (1.0 if s == "L" else -1.0), Hands.rod(on, down, .044), .7, p.global_basis.orthonormalized() * Vector3(.5 if s == "R" else -.5, -.8, -.2), memo(tag))


## Breath in the cold: a little with every word, and one now and then.
func _fog(p: Node3D, tag: String, said: Dictionary) -> void:
	if Mobile.on(): return
	if not _puffs.has(tag):
		var c: CPUParticles3D = CPUParticles3D.new()
		var card := QuadMesh.new()
		card.size = Vector2(.16, .16)
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.vertex_color_use_as_albedo = true
		paint.albedo_color = Color(.93, .96, 1.0, .015)
		paint.albedo_texture = cinema._film._soft() if cinema._film else null
		paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		paint.disable_fog = true
		card.material = paint
		c.mesh = card
		c.amount = 26
		c.lifetime = 1.5
		c.local_coords = false
		c.spread = 14.0
		c.gravity = Vector3(0, .10, 0)
		c.initial_velocity_min = .25
		c.initial_velocity_max = .55
		c.damping_min = .5
		c.damping_max = .7
		c.scale_amount_min = .5
		c.scale_amount_max = 1.5
		var grow := Curve.new()
		grow.add_point(Vector2(0, .22))
		grow.add_point(Vector2(1, 1))
		c.scale_amount_curve = grow
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, .12, .5, 1.0])
		fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, .45), Color(1, 1, 1, 0)])
		c.color_ramp = fade
		add_child(c)
		_puffs[tag] = c
	var c: CPUParticles3D = _puffs[tag]
	var ahead: Vector3 = p._world().basis.orthonormalized() * (p._bones.get_bone_global_pose(p._id.Head).basis.orthonormalized() * Vector3(0, -.12, .99))
	c.global_position = p.mouth() + ahead * .035
	c.direction = ahead
	c.emitting = p.visible and (said.open > .12 or fposmod(age + float(tag.hash() % 5) * .7, 3.9) < .8 and speech.speaker() != tag)


# ------------------------------------------------------------------ the camera

## What a camera looks at that is told to look at somebody.
func eyes(tag: String) -> Vector3:
	var now: Vector3 = person(tag).head()
	if not _heads.has(tag): _heads[tag] = now
	return _heads[tag]


func _rich() -> bool:
	return not Mobile.on() and game.settings.values.quality in ["High", "Ultra"]


## How far along its way the camera is at this moment of it.
static func pace(cam: Dictionary, k_: float, seconds: float) -> float:
	if cam.has("when"): k_ = clampf((seconds - float(cam.when[0])) / maxf(.01, float(cam.when[1]) - float(cam.when[0])), 0.0, 1.0)
	match cam.get("ease", "both"):
		"none": return k_
		"in": return k_ * k_
		"out": return 1.0 - (1.0 - k_) * (1.0 - k_)
	return k_ * k_ * (3.0 - 2.0 * k_)


func close() -> void:
	end()
	for tag: String in _saved:
		var p: Node3D = person(tag)
		if not is_instance_valid(p): continue
		p.seat = _saved[tag][0]
		p.perform = _saved[tag][1]
		p.look_at_point(null)
		Lips.undo(p)
	Lips.forget()
	speech.close()
	_bed.stop()
	for a in _air + _dying: a.stop()
	if _sidechain:
		var world := AudioServer.get_bus_index(&"World")
		for i in range(AudioServer.get_bus_effect_count(world) - 1, -1, -1):
			if AudioServer.get_bus_effect(world, i) == _sidechain: AudioServer.remove_bus_effect(world, i)
		_sidechain = null
