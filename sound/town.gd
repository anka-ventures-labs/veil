extends Node
## What the town sounds like when nobody asks it to: wind, water, birds, the
## market, trades at work, fires, dogs, feet. Everything has a place and hours,
## taken from the plan the world was built from. Levels are dB(A) at one metre
## for what has a place, and at the ear for what is all around.

const Bank := preload("res://addons/anka_world/audio/bank.gd")
const Bed := preload("res://addons/anka_world/audio/bed.gd")
const Outdoors := preload("res://addons/anka_world/audio/outdoors.gd")

## Raised voices, dB(A) at a metre. In a crowd one in three is talking.
const TALK := 63.0
const STRIDE := 0.74

## Set by sound.gd from the game: rested, watched, hunted, done.
var mood := "calm"
## The game may say these when there is no world to ask.
var told := {"hour": 16.5, "night": 0.0, "rain": 0.0, "district": ""}
## Turn off if the game plays the steps of other people itself.
var walkers := true

var sound: Node
var wind := 0.5
var wet := 0.0

var _around := {} # flat beds: name -> Bed
var _sources: Array[Dictionary] = []
var _calls: Array[Dictionary] = []
var _crowd: Bed
var _crowd_level := 0.0
var _feet := {}
var _clock := 0.0
var _turn := 0
var _noise := FastNoiseLite.new()
var _random := RandomNumberGenerator.new()
var _music: AudioStreamPlayer
var _quiet_for := 90.0
var _last_mood := "calm"
var _trees: Array[Vector3] = []


func setup(of: Node) -> void:
	sound = of
	_noise.frequency = 0.035
	for name: String in sound.table.around:
		var row: Dictionary = sound.table.around[name]
		if not sound.bank.clips.has(row.clip): continue
		var player := AudioStreamPlayer.new()
		player.bus = Outdoors.BUS if row.get("outdoors", true) else &"World"
		add_child(player)
		_around[name] = Bed.new(sound.bank, row.clip, player)
	if sound.bank.clips.has("crowd_near"):
		var player: AudioStreamPlayer3D = sound.placed_player()
		player.panning_strength = 0.45
		add_child(player)
		_crowd = Bed.new(sound.bank, "crowd_near", player)
	_music = AudioStreamPlayer.new()
	_music.bus = &"Music"
	add_child(_music)
	var plan: Dictionary = sound.world.get("plan")
	for a: Dictionary in plan.get("areas", []):
		if a.kind == "water" and _source(sound.table.water, Vector3.ZERO): _sources[-1].box = a.box
	for i in 2:
		if _source(sound.table.lamp, Vector3(0, -900, 0)): _sources[-1].lamp = i
	for t: Dictionary in plan.get("trees", []):
		var at := _v(t.at) + Vector3(0, 4.5, 0)
		_trees.append(at)
		for kind: String in sound.table.trees:
			if t.species in sound.table.trees[kind].species: _source(sound.table.trees[kind], at)
	for row: Dictionary in sound.table.sources:
		for at: Vector3 in _spots(row): _source(row, at + Vector3(0, row.get("high", 1.0), 0))
	for row: Dictionary in sound.table.calls:
		_calls.append(row.merged({"next": _random.randf_range(2.0, row.every[1]), "spots": _spots(row)}))


## Where the plan has the things a row names: props, buildings, a place by
## id, or a district.
func _spots(row: Dictionary) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var plan: Dictionary = sound.world.plan
	for p: Dictionary in plan.get("props", []):
		if p.name in row.get("props", []): out.append(_v(p.at))
	for b: Dictionary in plan.get("buildings", []):
		if b.type in row.get("buildings", []) or b.id in row.get("ids", []): out.append(_v(b.at))
	var step: int = row.get("one_in", 1)
	if step > 1: out = _every(out, step, row.get("skip", 0))
	return out


static func _every(from: Array[Vector3], step: int, skip: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in range(skip, from.size(), step): out.append(from[i])
	return out


static func _v(a: Variant) -> Vector3:
	return a if a is Vector3 else Vector3(a[0], a[1], a[2])


func _source(row: Dictionary, at: Vector3) -> bool:
	if not sound.bank.clips.has(row.clip): return false
	_sources.append({"row": row, "at": at, "bed": null, "behind": false})
	return true


# ------------------------------------------------------------------ every frame

func tick(delta: float) -> void:
	_clock += delta
	var world: Node = sound.world
	var hour: float = world.hour
	var night: float = world.night
	var rain: float = world.rain
	var sky: Object = world.get("daylight")
	var cover: float = sky.get("cover") if sky else 0.0
	# Stone stays wet for a while after the rain.
	wet = maxf(rain, move_toward(wet, 0.0, delta / 100.0))
	wind = clampf(0.42 + 0.55 * _noise.get_noise_1d(_clock) + 0.3 * cover, 0.0, 1.0)
	var ear: Vector3 = sound.ear
	var up := clampf((ear.y - 3.0) / 9.0, 0.0, 1.0)
	var busy := _busy(hour) * (1.0 - 0.5 * rain)
	var out := {
		"wind": lerpf(29.0, 47.0, up) + 13.0 * (wind - 0.4),
		"wind_wall": lerpf(6.0, 51.0, up) + 16.0 * (wind - 0.4),
		"town": 20.0 + 25.0 * busy - 14.0 * smoothstep(90.0, 230.0, Vector2(ear.x, ear.z).length()),
		"night": 27.0 * night,
		"rain_light": 30.0 + 24.0 * smoothstep(0.02, 0.35, rain) - 6.0 * smoothstep(0.5, 0.9, rain) if rain > 0.02 else Bank.SILENT,
		"rain_heavy": 28.0 + 35.0 * smoothstep(0.35, 1.0, rain) if rain > 0.35 else Bank.SILENT,
		"rain_roof": 30.0 + 22.0 * smoothstep(0.02, 0.8, rain) if rain > 0.02 and sound.inside else Bank.SILENT,
		"drips": 26.0 + 18.0 * wet if wet > 0.06 and rain < 0.4 else Bank.SILENT,
	}
	for name: String in _around: _around[name].set_level(out.get(name, Bank.SILENT) - sound.stunned, delta, 1.2)
	_steady(hour, rain, delta)
	_call(hour, rain, delta)
	_people(busy, delta)
	_play_music(delta)


## 0 at dead of night, 1 when the market is full.
static func _busy(hour: float) -> float:
	var rows := [[0, 0.0], [4.8, 0.02], [6, 0.35], [8, 0.8], [12, 1.0], [14, 0.75], [16.5, 1.0], [18.6, 0.8], [19.4, 0.2], [21, 0.06], [24, 0.0]]
	for i in rows.size() - 1:
		if hour <= rows[i + 1][0]: return lerpf(rows[i][1], rows[i + 1][1], inverse_lerp(rows[i][0], rows[i + 1][0], hour))
	return 0.0


static func _open(hours: Array, hour: float) -> bool:
	return hour >= hours[0] and hour < hours[1] if hours[0] <= hours[1] else hour >= hours[0] or hour < hours[1]


# Fires, leaves, water, trades. A player exists only while something can be
# heard, and one ray a frame asks whether a wall is in the way.
func _steady(hour: float, rain: float, delta: float) -> void:
	var ear: Vector3 = sound.ear
	if _turn % 30 == 0: _nearest_lamps(ear, hour)
	for i in _sources.size():
		var s := _sources[i]
		if s.has("box"): s.at = Vector3(clampf(ear.x, s.box[0], s.box[2]), -1.2, clampf(ear.z, s.box[1], s.box[3]))
		var row: Dictionary = s.row
		var away := ear.distance_to(s.at)
		var level := Bank.SILENT
		if away < row.reach and _open(row.get("hours", [0, 24]), hour) and rain < row.get("dry", 2.0):
			level = row.level - Bank.spread(maxf(away, row.get("size", 1.0))) + row.get("wind", 0.0) * (wind - 0.45)
			# It fades out at its reach instead of stopping there.
			level -= 14.0 * smoothstep(0.6, 1.0, away / row.reach)
			if s.behind: level -= row.get("wall", 9.0)
		if level > 8.0 and s.bed == null:
			var player: AudioStreamPlayer3D = sound.placed_player()
			add_child(player)
			s.bed = Bed.new(sound.bank, row.clip, player)
		if s.bed == null: continue
		if i == _turn % _sources.size() and away > 1.5: s.behind = sound.behind_wall(s.at)
		var player: AudioStreamPlayer3D = s.bed.player
		player.global_position = s.at
		player.bus = &"Blocked" if s.behind else (Outdoors.BUS if sound.inside and row.get("outdoors", true) else &"World")
		s.bed.set_level(level - sound.stunned, delta, 2.5)
		if s.bed.level == 0.0 and away > row.reach:
			player.queue_free()
			s.bed = null
	_turn += 1


# A flame is worth hearing from the next few steps only, so two players
# follow whichever lamps burn nearest.
func _nearest_lamps(ear: Vector3, hour: float) -> void:
	var lamps: Variant = sound.world.get("lamps")
	var lights: Variant = sound.world.get("lanterns")
	if not lamps is Array or not lights is Object: return
	var near: Array = lamps.filter(func(l: Dictionary) -> bool: return l.at.distance_to(ear) < sound.table.lamp.reach and lights.burning(l, hour) > 0.5)
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.distance_squared_to(ear) < b.at.distance_squared_to(ear))
	for s in _sources:
		if s.has("lamp"): s.at = near[s.lamp].at if s.lamp < near.size() else Vector3(0, -900, 0)


# Birds, dogs, a donkey, a hammer: now and then, never twice from one spot.
func _call(hour: float, rain: float, delta: float) -> void:
	for c in _calls:
		c.next -= delta
		if c.next > 0.0: continue
		c.next = _random.randf_range(c.every[0], c.every[1])
		if not _open(c.hours, hour) or rain > c.get("dry", 0.5): continue
		var ear: Vector3 = sound.ear
		var at := Vector3.ZERO
		if c.has("roams"):
			var way := _random.randf() * TAU
			var far := _random.randf_range(c.roams[0], c.roams[1])
			at = Vector3(ear.x + sin(way) * far, c.get("high", 1.0), ear.z + cos(way) * far)
		else:
			var from: Array = _trees if c.get("trees", false) else c.spots
			var near := from.filter(func(p: Vector3) -> bool: return p.distance_to(ear) < c.reach and p.distance_to(ear) > c.get("shy", 0.0))
			if near.is_empty(): continue
			at = near[_random.randi() % near.size()] + Vector3(0, c.get("high", 1.0), 0)
		sound.play(c.cue, at)


# The murmur is the sum of who is really there, from where they are.
func _people(busy: float, delta: float) -> void:
	var ear: Vector3 = sound.ear
	var folk := _folk()
	var power := 0.0
	var middle := Vector3.ZERO
	if folk.is_empty():
		# Nobody to count: the plan says where people gather and how many.
		for a: Dictionary in sound.world.plan.get("areas", []):
			if a.kind != "crowd": continue
			var p := Vector3(clampf(ear.x, a.box[0], a.box[2]), 1.6, clampf(ear.z, a.box[1], a.box[3]))
			var here: float = a.most * busy * pow(10.0, (TALK - Bank.spread(maxf(p.distance_to(ear), 5.0))) / 10.0) / 3.0
			power += here
			middle += p * here
	else:
		for who: Node3D in folk:
			if not who.visible: continue
			var away := who.global_position.distance_to(ear)
			if away > 60.0 or who.is_in_group("watch"): continue
			var here := pow(10.0, (TALK - Bank.spread(maxf(away, 2.5))) / 10.0) / 3.0
			power += here
			middle += (who.global_position + Vector3(0, 1.6, 0)) * here
		if walkers: _step_all(folk, ear)
	var level := 10.0 * log(power) / log(10.0) if power > 1.0 else Bank.SILENT
	# One or two people do not make a crowd.
	if level < 26.0: level = Bank.SILENT
	if _crowd == null: return
	if power > 1.0: _crowd.player.global_position = _crowd.player.global_position.lerp(middle / power, 1.0 - exp(-delta * 2.0))
	_crowd.player.bus = Outdoors.BUS if sound.inside else &"World"
	_crowd.set_level(level - (6.0 if sound.inside else 0.0) - sound.stunned, delta, 1.5)


func _folk() -> Array:
	var game: Node = sound.world.get_parent()
	while game and game.get("crowd") == null: game = game.get_parent()
	if game == null: return []
	var out := []
	for pair: Array in [["watch", "guards"], ["crowd", "people"], ["court", "folk"], ["court", "six"]]:
		var holder: Variant = game.get(pair[0])
		var list: Variant = holder.get(pair[1]) if holder is Object else null
		if list is Array: out.append_array(list.filter(func(p: Variant) -> bool: return is_instance_valid(p) and p is Node3D and p.is_inside_tree()))
	return out


# Feet of everyone near enough to hear, a step for each stride walked.
func _step_all(folk: Array, ear: Vector3) -> void:
	for who: Node3D in folk:
		var id := who.get_instance_id()
		var at := who.global_position
		if at.distance_to(ear) > 22.0 or not who.visible:
			_feet.erase(id)
			continue
		if not _feet.has(id):
			_feet[id] = [at, 0.0, _clock]
			continue
		var foot: Array = _feet[id]
		var gone := Vector2(at.x - foot[0].x, at.z - foot[0].z).length()
		foot[0] = at
		if gone > 1.0: continue
		foot[1] += gone
		if foot[1] < STRIDE: continue
		foot[1] = 0.0
		var pace: float = STRIDE / maxf(_clock - foot[2], 0.2)
		foot[2] = _clock
		var boots := who.is_in_group("watch")
		var under: String = sound.world.surface_at(at)
		var cue := ("boot_" if boots else "step_") + under
		if not sound.table.cues.has(cue): cue = "boot_stone" if boots else "step_stone"
		sound.play(cue, at, sound.table.cues[cue].level - 5.0 + 5.0 * clampf(pace - 1.0, 0.0, 2.0))


# Almost always nothing. A phrase when the mood turns, and in calm hours one
# from far off every few minutes, as if somebody were practising.
func _play_music(delta: float) -> void:
	_quiet_for -= delta
	var turned := mood != _last_mood
	_last_mood = mood
	if turned and mood != "calm" and _music.playing and _music.volume_db > -60.0: _quiet_for = 0.0
	if _music.playing and mood in ["watched", "hunted"]: _music.volume_db -= 14.0 * delta
	if not turned and (_quiet_for > 0.0 or mood != "calm"): return
	var row: Dictionary = sound.table.music.get(mood, {})
	if row.is_empty() or not sound.bank.clips.has(row.clip) or (turned and mood == "calm"): return
	_quiet_for = _random.randf_range(row.every[0], row.every[1])
	_music.stream = sound.bank.take(row.clip).stream
	_music.volume_db = Bank.gain(row.level)
	_music.play()


func silence() -> void:
	for name: String in _around: _around[name].stop()
	for s in _sources:
		if s.bed: s.bed.stop()
	if _crowd: _crowd.stop()
	_music.stop()
