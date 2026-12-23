extends SceneTree
## tools/godot.sh --headless --script res://tests/sound.gd [-- FOLDER]
## Plays the town's sound against a small stand-in world and measures what
## leaves the Master bus. Needs no speakers. With FOLDER every scene is saved
## there as WAV, to look at as a spectrogram or to listen to.

const Sound := preload("res://sound/sound.gd")
const Cues := preload("res://game/cues.gd")

var sound: Node
var world: Node3D
var camera: Camera3D
var folder := ""
var failed := 0
var passed := 0
var capture := AudioEffectCapture.new()


class Yard extends Node3D:
	var hour := 11.0
	var night := 0.0
	var rain := 0.0
	var daylight: Variant = null
	var plan := {}
	var roof := false
	var under := "stone"
	func indoors(p: Vector3) -> bool: return roof and p.length() < 6.0
	func surface_at(_p: Vector3) -> String: return under
	func place(id: String) -> Dictionary:
		for b: Dictionary in plan.buildings:
			if b.id == id: return b
		return {}


func check(right: bool, what: String) -> void:
	if right: passed += 1
	else:
		failed += 1
		printerr("FAILED: ", what)


func _initialize() -> void:
	_run()


func _run() -> void:
	create_timer(180.0).timeout.connect(quit.bind(1)) # a script error must not hold the lock
	var args := OS.get_cmdline_user_args()
	if args: folder = args[0]
	world = Yard.new()
	world.plan = JSON.parse_string(FileAccess.get_file_as_string("res://city/plan.json"))
	root.add_child(world)
	camera = Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	sound = Sound.new()
	root.add_child(sound)
	await process_frame
	capture.buffer_length = 12.0
	AudioServer.add_bus_effect(0, capture)
	sound.setup(world)
	_table()
	await _beds()
	await _events()
	await _walls()
	await _loud()
	print("%d passed, %d failed" % [passed, failed])
	sound.stop()
	sound.queue_free()
	world.queue_free()
	await process_frame
	quit(1 if failed else 0)


# ------------------------------------------------------------- what is there

func _table() -> void:
	var table: Dictionary = sound.table
	for name: String in Cues.CUES: check(table.cues.has(name), "the game's cue %s has no sound" % name)
	var clips := {}
	for name: String in table.cues:
		var row: Dictionary = table.cues[name]
		check(row.level > 20.0 and row.level < 130.0, name + " has no real level")
		for clip: String in [row.get("clip", ""), row.get("soft", [0, ""])[1], row.get("far", [0, ""])[1]]:
			if clip: clips[clip] = name
		if row.has("say"): check(table.barks.has(row.say), name + " says nothing")
		else: check(row.has("clip"), name + " has no clip")
	for group: String in ["around", "trees", "music"]:
		for row: Dictionary in table[group].values(): clips[row.clip] = group
	for row: Dictionary in table.sources + [table.water, table.lamp]: clips[row.clip] = "sources"
	for clip: String in clips: check(sound.bank.clips.has(clip), "%s wants a clip %s" % [clips[clip], clip])
	for kind: String in table.barks:
		for line: String in table.barks[kind].lines:
			check(sound.bank.clips.has(line), "no recording of " + line)
			var said: Dictionary = table.speech.get(line, {})
			check(said.get("chinese", "") != "" and said.get("english", "") != "", line + " has no words")
	for bus: String in ["Master", "World", "Voices", "Interface", "Music"]: check(AudioServer.get_bus_index(bus) >= 0, "no bus " + bus)
	var size := FileAccess.open("res://sound/town.bin", FileAccess.READ).get_length() / 1048576.0
	check(size < 45.0, "the bank is %.1f MB" % size)
	print("%d cues, %d clips, %.1f MB" % [table.cues.size(), sound.bank.clips.size(), size])


# ------------------------------------------------------------- what is around

func _beds() -> void:
	var market := Vector3(30, 1.6, 0)
	var calls: Array = sound.town._calls.duplicate()
	sound.town._calls.clear() # a dog or a donkey would spoil the comparison
	var noon := await listen("market_noon", 4.0, market)
	world.hour = 1.0
	world.night = 1.0
	var night := await listen("market_night", 4.0, market)
	check(noon.level > night.level + 5.0, "the market is no louder at noon: %s, %s" % [noon.level, night.level])
	check(night.level > -75.0, "the night is dead silent")
	var top := await listen("wall_night", 4.0, Vector3(0, 11.6, -170))
	check(top.level > night.level + 3.0, "the wall top is no windier: %s" % top.level)
	sound.town._calls.assign(calls)
	world.hour = 17.0
	world.night = 0.0
	var temple := await listen("temple_dusk", 4.0, Vector3(-112, 1.6, 2))
	check(temple.level > -60.0, "no monks at the temple")
	await listen("quay", 4.0, Vector3(10, 1.6, 83))
	world.rain = 0.9
	var rain := await listen("rain", 5.0, Vector3(0, 1.6, -30))
	world.rain = 0.0
	check(rain.level > night.level + 6.0, "rain is not heard")
	world.hour = 2.0


# The town holds its breath, so that one thing at a time can be measured.
func _hush(here: Vector3) -> Node:
	var town: Node = sound.town
	sound.stop()
	sound.town = null
	await listen("", 1.5, here)
	return town


# -------------------------------------------------------------- what happens

func _events() -> void:
	var here := Vector3(0, 1.6, -40)
	var town := await _hush(here)
	var still := await listen("still", 1.0, here)
	for cue: String in ["step_stone", "boot_stone", "bolt", "door", "coin", "bell", "say_challenge"]:
		sound._voices.silence(true)
		sound._voices.silence(false)
		var made: Dictionary = sound.play(cue, here + Vector3(1, -1, -1))
		check(made.get("seconds", 0.0) > 0.0, cue + " makes no sound")
		var got := await listen(cue, 1.2, here)
		check(got.peak > still.peak + 3.0, "%s is not heard: %s against %s" % [cue, got.peak, still.peak])
		if cue == "say_challenge": check(made.english != "" and made.chinese != "", "speech without words")
	for name: String in sound.table.cues:
		world.under = "stone"
		check(sound.play(name, here + Vector3(1, -0.5, 0)).get("seconds", 0.0) > 0.0, name + " cannot be played")
	for under: String in ["stone", "earth", "wood", "tile", "water"]:
		world.under = under
		check(not sound.play("step", here).is_empty() and not sound.play("impact", here + Vector3(5, 0, 0)).is_empty(), "nothing underfoot on " + under)
	world.under = "stone"
	sound.stop()
	sound.hold("drag", 1.0, here + Vector3(1, -1.6, 0))
	await listen("drag", 1.5, here)
	sound.hold("drag", 0.0, here)
	sound.strain(1.0)
	await listen("breath", 2.0, here)
	sound.strain(0.0)
	await listen("", 1.5, here)
	check(not sound._held.drag.bed.player.playing and not sound._held.breath_hard.bed.player.playing, "a held sound never ends")
	sound.volume("World", 0.0)
	await listen("", 1.0, here) # the last echo
	sound.play("door", here + Vector3(1, 0, 0))
	var mute := await listen("", 0.7, here)
	check(mute.peak < -80.0, "World does not turn down: %s" % mute.peak)
	sound.play("coin")
	check((await listen("", 0.7, here)).peak > -60.0, "Interface went down with World")
	sound.volume("World", 1.0)
	sound.town = town


# --------------------------------------------------------------------- walls

# The next sound is one certain recording of it, at one pitch.
func _same_take() -> void:
	sound.bank._last.clear()
	sound.bank._random.seed = 1
	seed(1)


func _walls() -> void:
	var here := Vector3(0, 1.6, -40)
	var there := here + Vector3(0, 0, -9)
	var town := await _hush(here)
	_same_take()
	sound.play("door_shut", there, 90.0)
	var clear := await listen("door_open", 1.3, here)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(12, 5, 0.6)
	wall.add_child(shape)
	root.add_child(wall)
	wall.global_position = here + Vector3(0, 0, -4)
	for i in 3: await physics_frame
	check(sound.behind_wall(there), "a wall does not block")
	_same_take()
	sound.play("door_shut", there, 90.0)
	var shut := await listen("door_behind_wall", 1.3, here)
	check(shut.peak < clear.peak - 4.0, "a wall takes nothing away: %s, %s" % [clear.peak, shut.peak])
	check(shut.treble < clear.treble * 0.7, "a wall leaves the treble: %s, %s" % [clear.treble, shut.treble])
	wall.queue_free()
	await physics_frame
	sound.town = town
	town.wet = 0.0
	world.rain = 0.9
	var outside := await listen("", 4.0, Vector3(0, 1.6, 0))
	world.roof = true
	var indoors := await listen("rain_indoors", 4.0, Vector3(0, 1.6, 0))
	check(indoors.treble < outside.treble * 0.8, "rain is as bright indoors: %s, %s" % [outside.treble, indoors.treble])
	world.roof = false
	world.rain = 0.0
	await listen("", 2.0, here)


# --------------------------------------------------------------------- shots

func _loud() -> void:
	var here := Vector3(0, 1.6, -40)
	await _hush(here)
	sound.play("shot", here + Vector3(0.2, 0, -1))
	var near := await listen("shot", 2.5, here)
	check(near.peak > -14.0 and near.peak < 0.0, "the shot peaks at %s" % near.peak)
	sound.play("shot", here + Vector3(0, 0, -343))
	check((await listen("", 0.7, here)).peak < near.peak - 12.0, "a far shot comes before its time")
	var far := await listen("shot_far", 2.0, here)
	check(far.peak > -50.0 and far.level < near.level - 5.0, "a far shot peaks at %s" % far.peak)
	for i in 3: sound.play("boom", here + Vector3(3, 0, -3 - i))
	var boom := await listen("boom", 4.0, here)
	check(boom.peak <= -0.5, "three bombs clip: %s" % boom.peak)
	sound.play("boom", here + Vector3(0, 0, -200))
	await listen("boom_far", 4.0, here)
	sound.play("watch_beat")
	await listen("watch_beat", 9.0, here)


## Lets the game run and tells how loud it was: `level` and `peak` in dB of
## full scale, `treble` the share of quick movement in it.
func listen(name: String, seconds: float, eye := Vector3(0, 1.6, 0)) -> Dictionary:
	capture.clear_buffer()
	camera.position = eye
	var last := Time.get_ticks_usec()
	var until := last + int(seconds * 1e6)
	while last < until:
		await process_frame
		var now := Time.get_ticks_usec()
		sound.update(Transform3D(Basis(), eye), (now - last) / 1e6)
		last = now
	var got := capture.get_buffer(capture.get_frames_available())
	var power := 1e-14
	var quick := 0.0
	var peak := 1e-9
	var before := Vector2.ZERO
	var keep := folder != "" and name != ""
	var pcm := PackedByteArray()
	if keep: pcm.resize(got.size() * 4)
	for i in got.size():
		var f := got[i]
		power += f.length_squared()
		quick += (f - before).length_squared()
		before = f
		peak = maxf(peak, maxf(absf(f.x), absf(f.y)))
		if keep:
			pcm.encode_s16(i * 4, int(clampf(f.x, -1, 1) * 32767))
			pcm.encode_s16(i * 4 + 2, int(clampf(f.y, -1, 1) * 32767))
	if keep:
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.stereo = true
		wav.mix_rate = int(AudioServer.get_mix_rate())
		wav.data = pcm
		wav.save_to_wav(folder.path_join(name + ".wav"))
	var out := {"level": snappedf(10.0 * log(power / maxf(got.size() * 2, 1)) / log(10.0), 0.1), "peak": snappedf(linear_to_db(peak), 0.1), "treble": sqrt(quick / power)}
	if name: print("  %-20s %6.1f dB  peak %6.1f  treble %.2f" % [name, out.level, out.peak, out.treble])
	return out
