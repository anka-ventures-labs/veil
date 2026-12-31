extends Node
## Whoever speaks in a filmed scene: his recording, his mouth and what the rest
## of the face does with the words. The opening (first_light.gd) and the calls
## of the last act (last_call.gd) share it.
##
## There is one clock, and it is what is heard: the mouth reads its place in the
## track from the sound that has left the loudspeaker, and the picture is told
## by how much it has to follow (`slip`). Without sound (no recording, no
## screen, a test) the picture's own clock carries on.
##
## The tracks are made by tools/install_opening_voices.py (tools/mouths.py):
##   key: [seconds, open, round, wide, press, tuck, marks], 60 a second, 0 to 100
const Lips := preload("res://game/sets/lips.gd")
const FPS := 60.0
## What is worked out now is seen a picture later.
const AHEAD := .018
## Sound and picture may be this far apart before the picture moves.
const LOOSE := .035
## Rooms in which the dry recordings are heard: [high pass, low pass, room, wet].
const ROOMS := {
	"Cabin": [95., 9500., .10, .055],
	"Room": [80., 11000., .30, .07],
	"Field": [110., 12500., .0, .0],
	"Radio": [430., 2950., .0, .0],
}

class Line:
	var tag := ""
	var key := ""
	var seconds := 0.
	var tracks: Array[PackedFloat32Array] = []
	var on := 0.
	var off := 0.
	var beats: Array = []
	var rests: Array = []
	var player: AudioStreamPlayer
	## Seconds of it by the picture's clock, and the last heard of the sound's.
	var age := 0.
	var last := -1.
	var sounding := false
	var blinked := -1

	func read(channel: int, at: float) -> float:
		if channel >= tracks.size(): return 0.
		var row := tracks[channel]
		var x := at * FPS
		var i := floori(x)
		if i < 0 or i >= row.size(): return 0.
		return lerpf(row[i], row[mini(i + 1, row.size() - 1)], x - i) * .01

var book: Dictionary
## The one speaking now, and one whose last word hangs over the cut.
var now: Line
var before: Line
var room := "Cabin"
## A test puts its own ear here: Callable(line) -> seconds heard.
var ear := Callable()
var _clips := {}
var _players: Array[AudioStreamPlayer] = []
var _latency := 0.
var _movie := OS.has_feature("movie")
var _heard := false
var _state := {}
var _paused := false
var _unit: Node
## Whose mouth has fallen open, and how far: tag -> 0 to 1. Only while he is silent.
var gape := {}
## Who is about to speak, and in how many seconds.
var _next := ""
var _wait := INF


## Takes in the tracks and every recording of a scene, so that nothing has to be
## fetched in the middle of a sentence.
func setup(unit: Node, scene: Dictionary, where: String) -> void:
	_unit = unit
	room = where
	book = unit.game.story.read("performances")
	_heard = DisplayServer.get_name() != "headless"
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -1.75
		add_child(p)
		_players.append(p)
	if not _heard: return
	for name_: String in ROOMS: _bus(name_)
	for s: Dictionary in scene.shots:
		if not s.has("voice"): continue
		var path := "res://game/sets/lines/%s.ogg" % s.voice
		if ResourceLoader.exists(path): _clips[s.voice] = load(path)
		elif FileAccess.file_exists(path): _clips[s.voice] = AudioStreamOggVorbis.load_from_file(path)


static func _bus(name_: String) -> void:
	var id := StringName("Voice" + name_)
	if AudioServer.get_bus_index(id) >= 0: return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, id)
	AudioServer.set_bus_send(i, &"Voices")
	var row: Array = ROOMS[name_]
	var low := AudioEffectHighPassFilter.new()
	low.cutoff_hz = row[0]
	var high := AudioEffectLowPassFilter.new()
	high.cutoff_hz = row[1]
	if name_ == "Radio":
		# A narrow band, driven a little too hard and held level.
		low.db = AudioEffectFilter.FILTER_12DB
		high.db = AudioEffectFilter.FILTER_18DB
		var grit := AudioEffectDistortion.new()
		grit.mode = AudioEffectDistortion.MODE_OVERDRIVE
		grit.drive = .16
		grit.post_gain = -1.5
		var level := AudioEffectCompressor.new()
		level.threshold = -22.
		level.ratio = 5.
		level.attack_us = 900.
		level.release_ms = 90.
		level.gain = 10.
		for e: AudioEffect in [low, grit, high, level]: AudioServer.add_bus_effect(i, e)
		return
	AudioServer.add_bus_effect(i, low)
	AudioServer.add_bus_effect(i, high)
	if row[3] > 0.:
		var walls := AudioEffectReverb.new()
		walls.room_size = row[2]
		walls.damping = .75
		walls.predelay_msec = 20.
		walls.spread = .4
		walls.dry = 1.
		walls.wet = row[3]
		AudioServer.add_bus_effect(i, walls)


## A new picture. After one that ran its length, the last word may go on over it.
func cut(shot: Dictionary, whole: bool) -> void:
	_end(before)
	before = null
	if now and whole and now.age < now.off + .1: before = now
	else: _end(now)
	now = null
	_next = shot.says[0][0] if shot.has("voice") else ""
	_wait = INF
	if _next != "":
		var row: Array = book.get(shot.voice, [])
		_wait = float(shot.get("lead", .35)) + (float(row[-1].on) if row and row[-1] is Dictionary else 0.)


func _end(line: Line) -> void:
	if line and line.player:
		line.player.stop()
		line.player.stream_paused = false


## Begins a line. Gives back how long its words stay below the picture.
func say(tag: String, key: String, where := "") -> float:
	var line := Line.new()
	line.tag = tag
	line.key = key
	var row: Array = book.get(key, [])
	if row.size() >= 7:
		line.seconds = float(row[0])
		for i in range(1, 6): line.tracks.append(PackedFloat32Array(row[i]))
		var marks: Dictionary = row[6]
		line.on = marks.on
		line.off = marks.off
		line.beats = marks.beats
		line.rests = marks.rest
	now = line
	_wait = INF
	if _clips.has(key):
		line.player = _players[1] if before and before.player == _players[0] else _players[0]
		line.player.bus = StringName("Voice" + (where if where else room))
		line.player.stream = _clips[key]
		line.player.play()
		line.sounding = true
		_latency = 0. if _movie else AudioServer.get_output_latency()
	return line.off + .30 if line.seconds > 0. else INF


## Seconds of a line that have been heard by now.
func heard(line: Line) -> float:
	if ear.is_valid(): return ear.call(line)
	if not line.sounding: return line.age
	if line.player.stream_paused: return maxf(line.last, 0.)
	if not line.player.playing:
		# It has run out: the picture's clock takes over where it ended.
		line.sounding = false
		return line.age
	var t := line.player.get_playback_position()
	if not _movie: t += AudioServer.get_time_since_last_mix() - _latency
	line.last = maxf(line.last, t)
	return line.last


## Moves the clocks on. The answer is by how many seconds the picture has to
## leap to be with the sound again, or to wait for it if less than nothing.
func step(dt: float) -> float:
	_wait -= dt
	if before:
		before.age += dt
		if before.age > before.seconds: before = null
	if not now: return 0.
	now.age += dt
	if now.age > now.seconds + .2: return 0.
	var off := heard(now) - now.age
	if absf(off) <= LOOSE: return 0.
	off = maxf(off, -.8 * dt)
	now.age += off
	return off


## The scene stands still behind another page, and so do those in it.
func _process(_dt: float) -> void:
	var still: bool = _unit.game.page != "scene"
	if still == _paused: return
	_paused = still
	for line: Line in [now, before]:
		if line and line.sounding: line.player.stream_paused = still


func talking() -> bool:
	return now != null and now.sounding and now.age < now.off


## The one sentence of `text` that is being said: from its first word until the
## next one begins. Nothing before that.
func sentence(text: String) -> String:
	if now == null: return ""
	var row: Array = book.get(now.key, [])
	if row.size() < 7: return text
	var said: Array = row[-1].words
	var out := ""
	var k := 0
	for part: String in text.replace("? ", "?|").replace("! ", "!|").replace(". ", ".|").split("|"):
		if k < said.size() and now.age >= float(said[k][1]) - .04: out = part
		k += part.split(" ", false).size()
	return out


## Whose voice it is at this moment, or nobody's.
func speaker() -> String:
	return now.tag if now and now.age <= now.off else ""


func _of(tag: String) -> Line:
	if now and now.tag == tag: return now
	if before and before.tag == tag: return before
	return null


## Sets the mouth, and gives back what the brow and the head make of it:
## how far the jaw is down, how much a word is leaned on, how much he breathes in.
func pose(p: Node3D, tag: String, dt: float, smile := 0., power := 1.) -> Dictionary:
	var line := _of(tag)
	var state: Dictionary = _state.get_or_add(tag, {"smile": 0., "lean": 0.})
	var v := [0., 0., 0., 0., 0.]
	var lean := 0.
	var breath := 0.
	if line:
		var t := heard(line) + AHEAD
		for i in 5: v[i] = line.read(i, t)
		for b: Array in line.beats:
			# Up to it in a tenth of a second and slowly out of it again.
			var d: float = t - float(b[0])
			if d > -.16 and d < .55: lean = maxf(lean, float(b[1]) * smoothstep(-.16, .02, d) * smoothstep(.55, .08, d))
		_blinks(p, line, t)
	elif tag == _next and _wait < .45:
		# Air first: the lips part a little and the chest and chin come up.
		breath = smoothstep(.42, .22, _wait) * smoothstep(-.02, .10, _wait)
	elif now:
		lean = _listen(p, tag, state)
	state.smile = lerpf(state.smile, smile, 1. - exp(-3.8 * dt))
	state.lean = lerpf(state.lean, lean, 1. - exp(-24. * dt))
	var open: float = v[0] * power
	var sigh := air(line) if line else Vector2.ZERO
	Lips.shape(p, maxf(maxf(open, maxf(.34 * sigh.x, .30 * sigh.y)), maxf(breath * .09, 0. if line else float(gape.get(tag, 0.)))), v[1], v[2], v[3], v[4], state.smile)
	return {"open": open, "lean": state.lean, "breath": maxf(breath, sigh.x), "shut": v[3]}


## What he does that is no word: how far he is in a gasp, and in the jolt of a cough.
func air(line: Line) -> Vector2:
	var out := Vector2.ZERO
	var row: Array = book.get(line.key, [])
	if row.size() < 7: return out
	var t := heard(line)
	for a: Array in row[-1].get("air", []):
		var from: float = a[0]
		var till: float = a[1]
		if a[2] == "gasp": out.x = maxf(out.x, smoothstep(from - .05, from + .22, t) * smoothstep(till + .30, till - .08, t))
		# Two jolts: the first throws him, the second is what is left of it.
		else: out.y = maxf(out.y, maxf(smoothstep(from - .02, from + .05, t) * smoothstep(from + .24, from + .06, t), .7 * smoothstep(from + .23, from + .29, t) * smoothstep(till + .06, from + .30, t)))
	return out


## Eyes close at the end of a phrase and not in the middle of one.
func _blinks(p: Node3D, line: Line, t: float) -> void:
	for i in line.rests.size() + 1:
		var at: float = line.rests[i][0] if i < line.rests.size() else line.off
		if t >= at and t < at + .2 and line.blinked < i:
			line.blinked = i
			p._next_blink = 0.
			return
	if t > line.on - .1 and t < line.off: p._next_blink = maxf(p._next_blink, .12)


## Whoever only listens does little: the brow answers the word that counted most,
## a moment late, and the eyes close once when the sentence is over.
func _listen(p: Node3D, tag: String, state: Dictionary) -> float:
	var late := .22 + .05 * (tag.hash() % 5)
	if now.age > now.off + late and state.get("heard") != now.key:
		state.heard = now.key
		p._next_blink = 0.
	var top := -1.
	var most := .5
	for b: Array in now.beats:
		if float(b[1]) > most:
			most = b[1]
			top = b[0]
	if top < 0.: return 0.
	var d := now.age - top - late
	return .38 * smoothstep(0., .18, d) * smoothstep(1., .35, d)


## Those beside the speaker look over at him for a second, then back to their own.
func turned_to(tag: String) -> String:
	if now == null or now.tag == tag: return ""
	var d := now.age - now.on - .20 - .07 * (tag.hash() % 4)
	return now.tag if d > 0. and d < 1.15 else ""


## The head goes with the words by a degree or two, over whatever it looks at.
static func nod(p: Node3D, s: Dictionary, much := 1.) -> void:
	var by: float = (.030 * s.lean - .022 * s.breath) * much
	if absf(by) < .0004: return
	var turn: Quaternion = p._bones.get_bone_pose_rotation(p._id.Head)
	p._bones.set_bone_pose_rotation(p._id.Head, turn * Quaternion(Vector3.RIGHT, by))


func close() -> void:
	for p in _players: p.stop()
	now = null
	before = null
