extends Node
## All the game hears. One node: `setup(world)` once, `update(eye, delta)` every
## frame, `play(cue, at, loudness)` when something happens. What a cue is made
## of is in cues.json, how loud in dB(A) at one metre, as a meter would show.
## Without setup() or update() it finds the world and the camera by itself.

const Bank := preload("res://addons/anka_world/audio/bank.gd")
const Bed := preload("res://addons/anka_world/audio/bed.gd")
const Voices := preload("res://addons/anka_world/audio/voices.gd")
const Outdoors := preload("res://addons/anka_world/audio/outdoors.gd")
const Town := preload("res://sound/town.gd")

const TABLE := "res://sound/cues.json"
const INDEX := "res://sound/town.json"
const DATA := "res://sound/town.bin"
const BUSES := ["World", "Voices", "Interface", "Music"]
const SPEED := 343.0
## A recording is never turned up past this. What is louder still than that
## pushes everything else down instead, as ears do after a shot.
const LOUDEST := 9.0
const STARTLING := 96.0
## Lost through a wall or over a roof, where a cue does not say.
const WALL := 8.0
## [room size, damping, wet, seconds before the first return]
const ROOMS := {"open": [0.2, 0.9, 0.0, 0.02], "street": [0.42, 0.62, 0.11, 0.034], "hall": [0.66, 0.45, 0.17, 0.018]}

var bank: Bank
var world: Node
var town: Node
var table := {}
var ear := Vector3.ZERO
## True while the ear is under a roof.
var inside := false
## 0 in the open, 1 between walls that throw sound back.
var walled := 0.0
## How far everything steady is pushed down after a loud report, in dB.
var stunned := 0.0
## Every cue asked for and every one that could be heard, for tests.
var asked := {}
var heard := {}

var _voices := Voices.new()
var _later: Array[Array] = []
var _held := {}
var _echo := AudioEffectReverb.new()
var _room := "open"
var _around := PackedFloat32Array([30, 30, 30, 30, 30, 30, 30, 30])
var _turn := 0
var _since := 0.0
var _driven := -9
var _last_said := {}
var _random := RandomNumberGenerator.new()
var _ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1)
var _air_bus := -1
var _echo_on := false
var _wall_dirs: Array[Vector3] = []
var _was_muted := false
var _evict_clock := 0.0
var _echo_dirty := true
var _last_muffle := -1.0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	table = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
	bank = Bank.open(INDEX, DATA)
	if bank == null: return
	make_buses()
	_voices.setup(bank, 26)
	add_child(_voices)
	_wall_dirs.resize(8)
	for i in 8:
		_wall_dirs[i] = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0) * 30.0
	# Streams are loaded lazily on demand from the open town.bin handle on both
	# desktop and web, saving ~28 MB RAM and startup I/O stalls.


## Call once the world is built.
func setup(of: Node) -> void:
	if bank == null or world == of: return
	world = of
	if town: town.queue_free()
	town = Town.new()
	add_child(town)
	town.setup(self)


## The world is taken down. Another is found, or handed over, later.
func leave_world() -> void:
	world = null
	if town: town.queue_free()
	town = null
	_evict_unused_streams(true)


## `eye` is where the player's head is. Everything is placed against it.
func update(eye: Transform3D, delta: float) -> void:
	if bank == null: return
	_driven = Engine.get_process_frames()
	ear = eye.origin
	_voices.listener = ear
	var muted := AudioServer.is_bus_mute(0)
	if muted:
		if not _was_muted:
			_was_muted = true
			if _air_bus > 0 and _echo_on:
				_echo_on = false
				AudioServer.set_bus_effect_enabled(_air_bus, 0, false)
			for name: String in _held: _held[name].bed.stop()
			if town: town.silence()
		if not _later.is_empty():
			var i := _later.size() - 1
			while i >= 0:
				_later[i][0] -= delta
				if _later[i][0] <= 0.0: _later.remove_at(i)
				i -= 1
		return
	if _was_muted:
		_was_muted = false
		_echo_dirty = true
	inside = world != null and world.has_method("indoors") and world.indoors(ear)
	if stunned > 0.0: stunned = move_toward(stunned, 0.0, delta * 7.0)
	var want_muffle := 0.62 if inside else 0.0
	if absf(want_muffle - _last_muffle) > 0.001 or _last_muffle < 0.0:
		Outdoors.muffle(want_muffle, delta, 5.0)
		_last_muffle = lerpf(_last_muffle if _last_muffle >= 0.0 else want_muffle, want_muffle, 1.0 - exp(-delta * 5.0))
	_listen_to_walls(delta)
	if not _later.is_empty():
		var i := _later.size() - 1
		while i >= 0:
			var row := _later[i]
			row[0] -= delta
			if row[0] <= 0.0:
				_later.remove_at(i)
				_sound(row[1], row[2], row[3], row[4])
			i -= 1
	if not _held.is_empty():
		for name: String in _held: _held[name].bed.set_level(_held[name].level - stunned, delta, 5.0)
	if town: town.tick(delta)
	_evict_clock += delta
	if _evict_clock >= 30.0:
		_evict_clock = 0.0
		_evict_unused_streams(false)


## Releases decoded QOA buffers for large non-playing clips to keep audio RAM low.
func _evict_unused_streams(aggressive: bool) -> void:
	if bank == null: return
	var streams: Dictionary = bank._streams
	if not aggressive and streams.size() <= 48: return
	var in_use := {}
	for p: AudioStreamPlayer in _voices._near:
		if p.playing and p.stream != null: in_use[p.stream] = true
	for p: AudioStreamPlayer3D in _voices._placed:
		if p.playing and p.stream != null: in_use[p.stream] = true
	for name: String in _held:
		var st: AudioStream = _held[name].bed.player.stream
		if st != null: in_use[st] = true
	if town != null:
		for name: String in town._around:
			town._around[name].release_if_silent()
			var st: AudioStream = town._around[name].player.stream
			if st != null: in_use[st] = true
		if town._crowd != null:
			town._crowd.release_if_silent()
			if town._crowd.player.stream != null: in_use[town._crowd.player.stream] = true
		if town._music != null and town._music.playing and town._music.stream != null:
			in_use[town._music.stream] = true
		for s: Dictionary in town._active_beds:
			if s.bed != null and s.bed.player.stream != null: in_use[s.bed.player.stream] = true
	var min_bytes := 0 if aggressive else 65536
	var drop: Array[String] = []
	for key: String in streams:
		var wav: AudioStreamWAV = streams[key]
		if in_use.has(wav): continue
		if wav.data.size() >= min_bytes: drop.append(key)
	for key: String in drop:
		streams.erase(key)


func _process(delta: float) -> void:
	if bank == null or Engine.get_process_frames() - _driven <= 2: return
	if world == null: _find_world()
	var camera := get_viewport().get_camera_3d()
	update(camera.global_transform if camera else Transform3D.IDENTITY, delta)
	_driven = -9


func _find_world() -> void:
	var above := get_parent()
	while above:
		var found: Variant = above.get("world")
		if found is Node and found.has_method("indoors") and found.get("plan"): return setup(found)
		above = above.get_parent()


# -------------------------------------------------------------------- playing

## `at` is where it happens, or null for something at the ear. `loudness` is
## dB(A) one metre from it (at the ear without a place), or null for what the
## table says. Returns {} if nothing could be heard, or how long it lasts in
## `seconds`. Speech also returns `chinese` and `english`, for subtitles.
func play(cue: String, at: Variant = null, loudness: Variant = null) -> Dictionary:
	if bank == null: return {}
	asked[cue] = asked.get(cue, 0) + 1
	var row: Dictionary = table.cues.get(cue, {})
	if row.is_empty():
		if asked[cue] == 1: push_warning("No sound called " + cue)
		return {}
	var level: float = row.level if loudness == null or row.get("own", false) else float(loudness)
	if row.get("bus", "") == "Interface": at = null
	elif at == null: at = _usual_place(row)
	if row.has("say"): return say(row.say, at, -1, _random.randf() < 0.3, level)
	var out := _all(row, 0.0, at, level)
	if out: heard[cue] = heard.get(cue, 0) + 1
	return out


# A cue, everything heard with it, and every beat of it.
func _all(row: Dictionary, wait: float, at: Variant, level: float) -> Dictionary:
	if row.has("by") and world:
		var under: String = world.surface_at(at if at != null else ear)
		if row.by.has(under): row = table.cues[row.by[under]].merged({"also": row.get("also", [])})
	var out := {}
	for beat: float in _watch_beats(row) if row.has("count_watch") else row.get("beats", [0.0]):
		var made := _begin(row, wait + beat, at, level)
		if made: out = {"seconds": wait + beat + made.seconds}
	for extra: Array in row.get("also", []):
		if extra.size() < 4 or _random.randf() < extra[3]: _all(table.cues[extra[0]], wait + extra[2], at, level + extra[1])
	return out


## Speech. `kind` is a list under `barks` in the table, `who` any number that
## stays with a person, so that one man keeps one pitch.
func say(kind: String, at: Variant = null, who := -1, woman := false, loudness: Variant = null) -> Dictionary:
	if bank == null: return {}
	var set: Dictionary = table.barks.get(kind, {})
	if set.is_empty():
		# Not recorded: the words are on the screen all the same.
		print_verbose("Nobody can say " + kind)
		return {}
	var lines: Array = []
	for lid: String in set.lines:
		if table.speech[lid].get("woman", false) == woman: lines.append(lid)
	if lines.is_empty(): lines = set.lines
	var id: String = lines[_random.randi() % lines.size()]
	if lines.size() > 1 and id == _last_said.get(kind, ""): id = lines[(lines.find(id) + 1) % lines.size()]
	_last_said[kind] = id
	var line: Dictionary = table.speech[id]
	var level: float = set.level if loudness == null else float(loudness)
	var row := {"clip": id, "bus": "Voices", "reach": set.get("reach", 90.0), "pitch": 1.0 if who < 0 else 0.95 + 0.1 * fposmod(who * 0.618, 1.0)}
	var made := _begin(row, 0.0, at, level)
	if made.is_empty(): return {}
	return {"seconds": made.seconds, "chinese": line.get("chinese", ""), "english": line.get("english", ""), "id": id}


## A sound that goes on until it is let go: breath, a body dragged, the heart.
## `amount` 0 stops it, 1 is the level in the table.
func hold(cue: String, amount: float, at: Variant = null) -> void:
	if bank == null: return
	var row: Dictionary = table.cues.get(cue, {})
	if row.is_empty(): return
	if not _held.has(cue):
		if amount <= 0.0: return
		var player: Node = AudioStreamPlayer.new() if at == null else placed_player()
		player.bus = row.get("bus", "World")
		add_child(player)
		_held[cue] = {"bed": Bed.new(bank, row.clip, player), "level": Bank.SILENT}
	_held[cue].level = row.level + 20.0 * log(clampf(amount, 0.01, 1.0)) / log(10.0) if amount > 0.0 else -200.0
	if at != null:
		_held[cue].bed.player.global_position = at
		_held[cue].level -= Bank.spread(ear.distance_to(at))


## Out of breath: 0 rested, 1 after a long run.
func strain(amount: float) -> void:
	hold("breath_hard", smoothstep(0.35, 1.0, amount))


## calm, watched, hunted or done. Mostly silence; see town.gd.
func mood(name: String) -> void:
	if town: town.mood = name


## What the game says once a second. Only used while no world is known.
func ambience(hour: float, night: float, rain: float, district: String) -> void:
	if town: town.told = {"hour": hour, "night": night, "rain": rain, "district": district}


## 0 to 1 for Master, World, Voices, Interface or Music.
func volume(bus: String, amount: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0: return
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(amount, 0.0001)))
	AudioServer.set_bus_mute(i, amount <= 0.0)


func stop() -> void:
	_later.clear()
	_voices.silence(true)
	_voices.silence(false)
	for name: String in _held: _held[name].bed.stop()
	if town: town.silence()


# ---------------------------------------------------------------------- parts

func _usual_place(row: Dictionary) -> Variant:
	if row.has("place") and world:
		var spot: Dictionary = world.place(row.place)
		if spot.has("at"):
			var at: Variant = spot.at
			if at is Array: at = Vector3(at[0], at[1], at[2])
			return at + Vector3(0, row.get("high", 1.5), 0)
	if row.has("roams"):
		# Somebody is out there with it. Never the same corner.
		var way := _random.randf() * TAU
		var far := _random.randf_range(row.roams[0], row.roams[1])
		return Vector3(ear.x + sin(way) * far, 1.4, ear.z + cos(way) * far)
	return null


# The night has five watches of two hours from seven in the evening. The
# watchman knocks twice, then beats the gong once for each watch gone.
func _watch_beats(row: Dictionary) -> Array:
	var hour: float = world.hour if world else 0.0
	var watch := clampi(floori(fposmod(hour - 19.0, 24.0) / 2.0) + 1, 1, 5)
	var out: Array = []
	var step: float = float(row.count_watch)
	for i in watch: out.append(step * i)
	return out


func _begin(row: Dictionary, wait: float, at: Variant, level: float) -> Dictionary:
	var clip: String = row.clip
	if at != null:
		var away := ear.distance_to(at)
		if away > row.get("reach", 120.0): return {}
		if row.has("far") and away > row.far[0]: clip = row.far[1]
		# Nobody notices the sixtieth of a second a voice across a street takes.
		if away > 25.0: wait += away / SPEED
	if clip == row.clip and row.has("soft") and level <= row.soft[0]: clip = row.soft[1]
	if not bank.clips.has(clip): return {}
	if wait <= 0.0: return _sound(row, clip, at, level)
	_later.append([wait, row, clip, at, level])
	return {"seconds": bank.stream(clip).get_length()}


func _sound(row: Dictionary, clip: String, at: Variant, level: float) -> Dictionary:
	var bus: StringName = row.get("bus", "World")
	if at != null and bus in [&"World", &"Voices"]:
		if behind_wall(at):
			level -= row.get("wall", WALL)
			bus = &"Blocked" if bus == &"World" else &"BlockedVoices"
		elif inside and bus == &"World" and not world.indoors(at): bus = Outdoors.BUS
	var player := _voices.play(clip, level, at, bus, row.get("vary", 0.04))
	if player == null: return {}
	player.volume_db = minf(player.volume_db, LOUDEST)
	if row.has("pitch"): player.pitch_scale = row.pitch * _random.randf_range(0.99, 1.01)
	var arrives := level - (Bank.spread(ear.distance_to(at)) if at != null else 0.0)
	if arrives > STARTLING: stunned = maxf(stunned, minf((arrives - STARTLING) * 0.7, 14.0))
	return {"seconds": player.stream.get_length() / player.pitch_scale}


## One ray from the ear. Stops short, so a thing on a wall is not behind it.
func behind_wall(at: Vector3) -> bool:
	var space := _space()
	if space == null: return false
	var way := at - ear
	var dist_sq := way.length_squared()
	if dist_sq < 1.44: return false
	_ray.from = ear
	_ray.to = at - way * (0.6 / sqrt(dist_sq))
	return not space.intersect_ray(_ray).is_empty()


func _space() -> PhysicsDirectSpaceState3D:
	return (world as Node3D).get_world_3d().direct_space_state if world is Node3D and world.is_inside_tree() else null


static func placed_player() -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	p.attenuation_filter_cutoff_hz = 20500.0
	p.panning_strength = 0.8
	return p


# Feels for walls in eight directions, one ray at a time, and sets the echo.
func _listen_to_walls(delta: float) -> void:
	if ear.y > 500.0:
		if _air_bus > 0 and _echo_on:
			_echo_on = false
			_echo.wet = 0.0
			AudioServer.set_bus_effect_enabled(_air_bus, 0, false)
		return
	_since += delta
	var sampled := false
	if _since > 0.07:
		_since = 0.0
		_turn = (_turn + 1) & 7
		var space := _space()
		if space:
			_ray.from = ear
			_ray.to = ear + _wall_dirs[_turn]
			var hit := space.intersect_ray(_ray)
			var dist := ear.distance_to(hit.position) if hit else 30.0
			if absf(dist - _around[_turn]) > 0.05:
				_around[_turn] = dist
				_echo_dirty = true
			sampled = true
	if not sampled and not _echo_dirty: return
	var close := 0.0
	var wide := 0.0
	for d in _around:
		close += smoothstep(26.0, 7.0, d)
		wide += minf(d, 30.0)
	var target_walled := close * 0.125
	walled = lerpf(walled, target_walled, 1.0 - exp(-delta * 2.0))
	_room = "hall" if inside and wide * 0.125 > 3.6 else ("street" if walled > 0.45 or inside else "open")
	var want: Array = ROOMS[_room]
	var wet: float = want[2] * (0.5 if inside and _room == "street" else 1.0)
	var ease_ := 1.0 - exp(-delta * 2.5)
	_echo.room_size = lerpf(_echo.room_size, want[0], ease_)
	_echo.damping = lerpf(_echo.damping, want[1], ease_)
	_echo.wet = lerpf(_echo.wet, wet, ease_)
	_echo.predelay_msec = maxf(20.0, want[3] * 1000.0)
	var want_echo := _echo.wet > 0.004
	if _air_bus > 0 and _echo_on != want_echo:
		_echo_on = want_echo
		AudioServer.set_bus_effect_enabled(_air_bus, 0, want_echo)
	if absf(walled - target_walled) < 0.002 and absf(_echo.wet - wet) < 0.001 and absf(_echo.room_size - want[0]) < 0.002:
		_echo_dirty = false
	else:
		_echo_dirty = true


# Master < Air (echo) < World, Voices < what is outside or behind a wall.
# Interface and Music go straight to Master.
func make_buses() -> void:
	_air_bus = AudioServer.get_bus_index(&"Air")
	if _air_bus < 0:
		AudioServer.add_bus(1)
		AudioServer.set_bus_name(1, &"Air")
		AudioServer.set_bus_send(1, &"Master")
		_echo.dry = 1.0
		_echo.wet = 0.0
		_echo.hipass = 0.12
		_echo.spread = 0.8
		AudioServer.add_bus_effect(1, _echo)
		_air_bus = 1
		_echo_on = true
	else:
		_echo = AudioServer.get_bus_effect(_air_bus, 0)
		_echo_on = AudioServer.is_bus_effect_enabled(_air_bus, 0)
	for name: String in BUSES:
		if AudioServer.get_bus_index(name) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, name)
		AudioServer.set_bus_send(AudioServer.get_bus_index(name), &"Air" if name in ["World", "Voices"] else &"Master")
	Outdoors.setup()
	AudioServer.set_bus_send(AudioServer.get_bus_index(Outdoors.BUS), &"World")
	for pair: Array in [[&"Blocked", &"World", 900.0, 0.36], [&"BlockedVoices", &"Voices", 1200.0, 0.42]]:
		if AudioServer.get_bus_index(pair[0]) >= 0: continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, pair[0])
		AudioServer.set_bus_send(i, pair[1])
		# Sound bends round and over a wall, treble least: a shelf, not a cut.
		# Godot applies the gain twice over: 0.36 measures as 18 dB less.
		var filter := AudioEffectHighShelfFilter.new()
		filter.cutoff_hz = pair[2]
		filter.gain = pair[3]
		AudioServer.add_bus_effect(i, filter)
	Bank.protect()
