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
const _SRC_CELL := 32.0
const _INV_SRC_CELL := 1.0 / 32.0
const _BUSY_ROWS := [[0.0, 0.0], [4.8, 0.02], [6.0, 0.35], [8.0, 0.8], [12.0, 1.0], [14.0, 0.75], [16.5, 1.0], [18.6, 0.8], [19.4, 0.2], [21.0, 0.06], [24.0, 0.0]]
const _ALL_DAY := [0.0, 24.0]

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
var _always_sources: Array[Dictionary] = []
var _source_grid: Dictionary[int, Array] = {}
var _nearby_sources: Array[Dictionary] = []
var _active_beds: Array[Dictionary] = []
var _src_ear := Vector3.INF
var _calls: Array[Dictionary] = []
var _crowd: LazyBed
var _crowd_level := 0.0
var _crowd_target_lvl := Bank.SILENT
var _crowd_target_mid := Vector3.ZERO
var _crowd_has_mid := false
var _crowd_clock := 0.1
var _step_clock := 0.0
var _crowd_areas: Array[Dictionary] = []
var _feet := {}
var _clock := 0.0
var _turn := 0
var _noise := FastNoiseLite.new()
var _random := RandomNumberGenerator.new()
var _music: AudioStreamPlayer
var _quiet_for := 90.0
var _last_mood := "calm"
var _trees: Array[Vector3] = []
var _game: Node
var _game_checked := false
var _folk_buf: Array = []
var _town_near_ear := Vector3.INF
var _town_near_val := 0.0
var _cut_stage := false
var _cut_quiet := false


## Lazy wrapper around Bed: loads the clip from town.bin only when the bed
## actually becomes audible, keeping silent weather/night loops out of RAM.
class LazyBed extends RefCounted:
	var player: Node
	var level := 0.0
	var _bank: Bank
	var _clip: String
	var _bed: Bed

	func _init(bank: Bank, clip: String, on: Node) -> void:
		_bank = bank
		_clip = clip
		player = on

	func set_level(loudness: float, dt: float, rate := 7.0, pitch := 1.0) -> void:
		if _bed == null:
			var target := db_to_linear(Bank.gain(loudness))
			if target < 0.0005:
				level = 0.0
				return
			_bed = Bed.new(_bank, _clip, player)
		_bed.set_level(loudness, dt, rate, pitch)
		level = _bed.level

	func stop() -> void:
		level = 0.0
		if _bed != null: _bed.stop()

	func release_if_silent() -> void:
		if _bed != null and level == 0.0 and not player.playing:
			player.stream = null
			_bed = null


func setup(of: Node) -> void:
	sound = of
	_noise.frequency = 0.035
	for name: String in sound.table.around:
		var row: Dictionary = sound.table.around[name]
		if not sound.bank.clips.has(row.clip): continue
		var player := AudioStreamPlayer.new()
		player.bus = Outdoors.BUS if row.get("outdoors", true) else &"World"
		add_child(player)
		_around[name] = LazyBed.new(sound.bank, row.clip, player)
	if sound.bank.clips.has("crowd_near"):
		var player: AudioStreamPlayer3D = sound.placed_player()
		player.panning_strength = 0.45
		add_child(player)
		_crowd = LazyBed.new(sound.bank, "crowd_near", player)
	_music = AudioStreamPlayer.new()
	_music.bus = &"Music"
	add_child(_music)
	var plan: Dictionary = sound.world.get("plan")
	for a: Dictionary in plan.get("areas", []):
		if a.kind == "water" and _source(sound.table.water, Vector3.ZERO, true): _sources[-1].box = a.box
		elif a.kind == "crowd": _crowd_areas.append(a)
	for i in 2:
		if _source(sound.table.lamp, Vector3(0, -900, 0), true): _sources[-1].lamp = i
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


func _source(row: Dictionary, at: Vector3, dynamic := false) -> bool:
	if not sound.bank.clips.has(row.clip): return false
	var reach: float = float(row.reach)
	var s := {
		"row": row,
		"at": at,
		"bed": null,
		"behind": false,
		"reach": reach,
		"reach_sq": reach * reach,
		"hours": row.get("hours", _ALL_DAY),
		"dry": float(row.get("dry", 2.0)),
		"size": float(row.get("size", 1.0)),
		"wind": float(row.get("wind", 0.0)),
		"wall": float(row.get("wall", 9.0)),
		"outdoors": bool(row.get("outdoors", true)),
	}
	_sources.append(s)
	if dynamic:
		_always_sources.append(s)
	else:
		var r := reach + 4.0
		var x0: int = floori((at.x - r) * _INV_SRC_CELL) + 32768
		var x1: int = floori((at.x + r) * _INV_SRC_CELL) + 32768
		var z0: int = floori((at.z - r) * _INV_SRC_CELL) + 32768
		var z1: int = floori((at.z + r) * _INV_SRC_CELL) + 32768
		for cx in range(x0, x1 + 1):
			var row_key: int = cx << 16
			for cz in range(z0, z1 + 1):
				var key := row_key + cz
				var bucket: Variant = _source_grid.get(key)
				if bucket != null: (bucket as Array).append(s)
				else: _source_grid[key] = [s]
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
	if rain > 0.0 or wet > 0.0: wet = maxf(rain, move_toward(wet, 0.0, delta / 100.0))
	wind = clampf(0.42 + 0.55 * _noise.get_noise_1d(_clock) + 0.3 * cover, 0.0, 1.0)
	var ear: Vector3 = sound.ear
	_update_cutscene_state(ear)
	var stage: bool = _cut_stage
	var hush_town: bool = stage or _cut_quiet
	var near_town := 0.0 if hush_town else _town_near(ear)
	var up := 0.0 if stage else clampf((ear.y - 3.0) / 9.0, 0.0, 1.0)
	var busy := _busy(hour) * (1.0 - 0.5 * rain)
	var stunned: float = sound.stunned
	for name: String in _around:
		var bed: LazyBed = _around[name]
		var lvl := Bank.SILENT
		match name:
			"wind":
				if not stage: lvl = lerpf(29.0, 47.0, up) + 13.0 * (wind - 0.4)
			"wind_wall":
				if not stage: lvl = lerpf(6.0, 51.0, up) + 16.0 * (wind - 0.4)
			"town":
				if near_town > 0.001:
					lvl = (20.0 + 25.0 * busy) - 34.0 * (1.0 - near_town) - (8.0 if sound.inside else 0.0)
			"night": lvl = 27.0 * night if not stage else Bank.SILENT
			"rain_light": lvl = 30.0 + 24.0 * smoothstep(0.02, 0.35, rain) - 6.0 * smoothstep(0.5, 0.9, rain) if rain > 0.02 and not stage else Bank.SILENT
			"rain_heavy": lvl = 28.0 + 35.0 * smoothstep(0.35, 1.0, rain) if rain > 0.35 and not stage else Bank.SILENT
			"rain_roof": lvl = 30.0 + 22.0 * smoothstep(0.02, 0.8, rain) if rain > 0.02 and sound.inside and not stage else Bank.SILENT
			"drips": lvl = 26.0 + 18.0 * wet if wet > 0.06 and rain < 0.4 and not stage else Bank.SILENT
		if lvl <= Bank.SILENT and bed.level == 0.0 and not bed.player.playing: continue
		bed.set_level(lvl - stunned, delta, 1.2)
	_steady(hour, rain, delta, stage)
	if not stage: _call(hour, rain, delta, near_town, hush_town)
	_people(busy, delta, hush_town)
	_play_music(delta)


## 1.0 inside the walled town / market districts, fading smoothly to 0.0 outside
## the walls so Stone Ford, country fields, and ridges have zero market hubbub.
func _town_near(ear: Vector3) -> float:
	if _town_near_ear != Vector3.INF and ear.distance_squared_to(_town_near_ear) < 4.0:
		return _town_near_val
	_town_near_ear = ear
	var best_sq := INF
	var has_urban := false
	for a: Dictionary in _crowd_areas:
		if float(a.get("most", 0)) < 5.0: continue
		has_urban = true
		var b: Array = a.box
		var px := clampf(ear.x, float(b[0]), float(b[2]))
		var pz := clampf(ear.z, float(b[1]), float(b[3]))
		var dx := ear.x - px
		var dz := ear.z - pz
		var d2 := dx * dx + dz * dz
		if d2 < best_sq: best_sq = d2
	if not has_urban:
		_town_near_val = 1.0 - smoothstep(90.0, 210.0, sqrt(ear.x * ear.x + ear.z * ear.z))
	else:
		_town_near_val = 1.0 - smoothstep(35.0, 145.0, sqrt(best_sq))
	return _town_near_val


## Detects floating cutscene stages (placed high above the map, e.g. home dinner
## at ford_table or the truck/radio sets) and quiet intimate cutscenes.
func _update_cutscene_state(ear: Vector3) -> void:
	var stage := ear.y > 500.0
	var quiet := false
	var g := _game_node()
	if g != null:
		var cin: Variant = g.get("cinema")
		if cin is Object and str(cin.get("id")) != "":
			if cin.get("_set") != null: stage = true
			var book: Variant = cin.get("book")
			if book is Dictionary:
				var row: Dictionary = book.get(cin.get("id"), {})
				if row.get("quiet", false): quiet = true
	_cut_stage = stage
	_cut_quiet = quiet


## 0 at dead of night, 1 when the market is full.
static func _busy(hour: float) -> float:
	for i in _BUSY_ROWS.size() - 1:
		if hour <= _BUSY_ROWS[i + 1][0]: return lerpf(_BUSY_ROWS[i][1], _BUSY_ROWS[i + 1][1], inverse_lerp(_BUSY_ROWS[i][0], _BUSY_ROWS[i + 1][0], hour))
	return 0.0


static func _open(hours: Array, hour: float) -> bool:
	return hour >= hours[0] and hour < hours[1] if hours[0] <= hours[1] else hour >= hours[0] or hour < hours[1]


# Fires, leaves, water, trades. A player exists only while something can be
# heard, and one ray a frame asks whether a wall is in the way.
func _steady(hour: float, rain: float, delta: float, stage := false) -> void:
	var ear: Vector3 = sound.ear
	if stage:
		if not _active_beds.is_empty():
			var k := _active_beds.size() - 1
			while k >= 0:
				var s := _active_beds[k]
				s.bed.set_level(Bank.SILENT, delta, 2.5)
				if s.bed.level == 0.0:
					s.bed.player.queue_free()
					s.bed = null
					_active_beds.remove_at(k)
				k -= 1
		return
	if _turn % 30 == 0: _nearest_lamps(ear, hour)
	if _src_ear == Vector3.INF or ear.distance_squared_to(_src_ear) > 9.0:
		_src_ear = ear
		_nearby_sources.clear()
		_nearby_sources.append_array(_always_sources)
		var key: int = ((floori(ear.x * _INV_SRC_CELL) + 32768) << 16) + (floori(ear.z * _INV_SRC_CELL) + 32768)
		var bucket: Variant = _source_grid.get(key)
		if bucket != null:
			for s: Dictionary in (bucket as Array): _nearby_sources.append(s)
		for s: Dictionary in _active_beds:
			if not _nearby_sources.has(s): _nearby_sources.append(s)
	var count := _nearby_sources.size()
	if count == 0:
		_turn += 1
		return
	var ray_i := _turn % count
	var stunned: float = sound.stunned
	var inside: bool = sound.inside
	for i in count:
		var s := _nearby_sources[i]
		if s.has("box"):
			var b: Array = s.box
			s.at = Vector3(clampf(ear.x, b[0], b[2]), -1.2, clampf(ear.z, b[1], b[3]))
		var away_sq := ear.distance_squared_to(s.at)
		var level := Bank.SILENT
		var away := -1.0
		if away_sq < s.reach_sq:
			if _open(s.hours, hour) and rain < s.dry:
				away = sqrt(away_sq)
				var row: Dictionary = s.row
				level = row.level - Bank.spread(maxf(away, s.size)) + s.wind * (wind - 0.45)
				# It fades out at its reach instead of stopping there.
				level -= 14.0 * smoothstep(0.6, 1.0, away / s.reach)
				if s.behind: level -= s.wall
		elif s.bed == null:
			continue
		if level > 8.0 and s.bed == null:
			var player: AudioStreamPlayer3D = sound.placed_player()
			add_child(player)
			s.bed = Bed.new(sound.bank, s.row.clip, player)
			if not _active_beds.has(s): _active_beds.append(s)
		if s.bed == null: continue
		if i == ray_i and away_sq > 2.25: s.behind = sound.behind_wall(s.at)
		var player: AudioStreamPlayer3D = s.bed.player
		player.global_position = s.at
		player.bus = &"Blocked" if s.behind else (Outdoors.BUS if inside and s.outdoors else &"World")
		s.bed.set_level(level - stunned, delta, 2.5)
		if s.bed.level == 0.0 and away_sq > s.reach_sq:
			player.queue_free()
			s.bed = null
			_active_beds.erase(s)
	_turn += 1


# A flame is worth hearing from the next few steps only, so two players
# follow whichever lamps burn nearest.
func _nearest_lamps(ear: Vector3, hour: float) -> void:
	var lamps: Variant = sound.world.get("lamps")
	var lights: Variant = sound.world.get("lanterns")
	if not lamps is Array or not lights is Object: return
	var reach: float = sound.table.lamp.reach
	var reach_sq := reach * reach
	var best0_sq := reach_sq
	var best1_sq := reach_sq
	var at0 := Vector3(0, -900, 0)
	var at1 := Vector3(0, -900, 0)
	var g := _game_node()
	if g != null and g.has_method("lamps_near"):
		for idx: int in g.lamps_near(ear, reach):
			var l: Dictionary = lamps[idx]
			var d2: float = (l.at as Vector3).distance_squared_to(ear)
			if d2 >= best1_sq or lights.burning(l, hour) <= 0.5: continue
			if d2 < best0_sq:
				best1_sq = best0_sq
				at1 = at0
				best0_sq = d2
				at0 = l.at
			else:
				best1_sq = d2
				at1 = l.at
	else:
		for l: Dictionary in lamps:
			var d2: float = (l.at as Vector3).distance_squared_to(ear)
			if d2 >= best1_sq or lights.burning(l, hour) <= 0.5: continue
			if d2 < best0_sq:
				best1_sq = best0_sq
				at1 = at0
				best0_sq = d2
				at0 = l.at
			else:
				best1_sq = d2
				at1 = l.at
	for s in _always_sources:
		if s.has("lamp"): s.at = at0 if s.lamp == 0 else at1


# Birds, dogs, a donkey, a hammer: now and then, never twice from one spot.
func _call(hour: float, rain: float, delta: float, near_town := 1.0, hush_town := false) -> void:
	for c in _calls:
		c.next -= delta
		if c.next > 0.0: continue
		c.next = _random.randf_range(c.every[0], c.every[1])
		if not _open(c.hours, hour) or rain > c.get("dry", 0.5): continue
		if hush_town and c.cue in ["cart", "hammer", "saw", "smith", "broom"]: continue
		if c.cue == "cart" and near_town < 0.25: continue
		var ear: Vector3 = sound.ear
		var at := Vector3.ZERO
		if c.has("roams"):
			var way := _random.randf() * TAU
			var far := _random.randf_range(c.roams[0], c.roams[1])
			at = Vector3(ear.x + sin(way) * far, c.get("high", 1.0), ear.z + cos(way) * far)
		else:
			var from: Array = _trees if c.get("trees", false) else c.spots
			var reach_sq: float = float(c.reach) * float(c.reach)
			var shy: float = float(c.get("shy", 0.0))
			var shy_sq := shy * shy
			var near: Array[Vector3] = []
			for p: Vector3 in from:
				var d2 := p.distance_squared_to(ear)
				if d2 < reach_sq and d2 > shy_sq: near.append(p)
			if near.is_empty(): continue
			at = near[_random.randi() % near.size()] + Vector3(0, c.get("high", 1.0), 0)
		sound.play(c.cue, at)


# The murmur is the sum of who is really there, from where they are.
func _people(busy: float, delta: float, hush_town := false) -> void:
	if hush_town:
		if _crowd != null and (_crowd.level > 0.0 or _crowd.player.playing): _crowd.set_level(Bank.SILENT, delta, 2.0)
		return
	var ear: Vector3 = sound.ear
	var g := _game_node()
	_crowd_clock += delta
	if _crowd_clock >= 0.10:
		_crowd_clock = 0.0
		var power := 0.0
		var middle := Vector3.ZERO
		if g != null and g.has_method("around"):
			var nearby := 0
			for who: Node3D in g.around(ear, 60.0):
				if not who.visible or who.is_in_group("watch"): continue
				var pos := who.global_position
				var d2 := pos.distance_squared_to(ear)
				if d2 > 3600.0: continue
				nearby += 1
				var here := pow(10.0, (TALK - Bank.spread(maxf(sqrt(d2), 2.5))) / 10.0) / 3.0
				power += here
				middle += (pos + Vector3(0, 1.6, 0)) * here
			# One, two or three people (like the Tian family at home) do not make a crowd.
			if nearby < 4: power = 0.0
		else:
			var folk := _folk()
			if folk.is_empty():
				# Nobody to count: the plan says where people gather and how many.
				for a: Dictionary in _crowd_areas:
					var p := Vector3(clampf(ear.x, a.box[0], a.box[2]), 1.6, clampf(ear.z, a.box[1], a.box[3]))
					var here: float = a.most * busy * pow(10.0, (TALK - Bank.spread(maxf(p.distance_to(ear), 5.0))) / 10.0) / 3.0
					power += here
					middle += p * here
			else:
				var nearby := 0
				for who: Node3D in folk:
					if not who.visible or who.is_in_group("watch"): continue
					var pos := who.global_position
					var d2 := pos.distance_squared_to(ear)
					if d2 > 3600.0: continue
					nearby += 1
					var here := pow(10.0, (TALK - Bank.spread(maxf(sqrt(d2), 2.5))) / 10.0) / 3.0
					power += here
					middle += (pos + Vector3(0, 1.6, 0)) * here
				if nearby < 4: power = 0.0
		var level := 10.0 * log(power) / log(10.0) if power > 1.0 else Bank.SILENT
		# One or two people do not make a crowd.
		if level < 26.0: level = Bank.SILENT
		_crowd_target_lvl = level
		_crowd_has_mid = power > 1.0
		if _crowd_has_mid: _crowd_target_mid = middle / power
	if walkers:
		_step_clock += delta
		if _step_clock >= 0.05:
			_step_clock = 0.0
			if g != null and g.has_method("around"):
				_step_all(g.around(ear, 22.0), ear)
			else:
				var folk := _folk()
				if not folk.is_empty(): _step_all(folk, ear)
	if _crowd == null: return
	if _crowd_target_lvl <= Bank.SILENT and _crowd.level == 0.0 and not _crowd.player.playing: return
	if _crowd_has_mid: _crowd.player.global_position = _crowd.player.global_position.lerp(_crowd_target_mid, 1.0 - exp(-delta * 2.0))
	_crowd.player.bus = Outdoors.BUS if sound.inside else &"World"
	_crowd.set_level(_crowd_target_lvl - (6.0 if sound.inside else 0.0) - sound.stunned, delta, 1.5)


func _game_node() -> Node:
	if not _game_checked:
		_game_checked = true
		var g: Node = sound.world.get_parent()
		while g and g.get("crowd") == null: g = g.get_parent()
		_game = g
	return _game if _game != null and is_instance_valid(_game) else null


func _folk() -> Array:
	var g := _game_node()
	if g == null: return []
	_folk_buf.clear()
	var watch_obj: Variant = g.get("watch")
	if watch_obj is Object:
		for p: Variant in watch_obj.get("guards"):
			if is_instance_valid(p) and p is Node3D and p.is_inside_tree(): _folk_buf.append(p)
	var crowd_obj: Variant = g.get("crowd")
	if crowd_obj is Object:
		for p: Variant in crowd_obj.get("people"):
			if is_instance_valid(p) and p is Node3D and p.is_inside_tree(): _folk_buf.append(p)
	var court_obj: Variant = g.get("court")
	if court_obj is Object:
		for p: Variant in court_obj.get("folk"):
			if is_instance_valid(p) and p is Node3D and p.is_inside_tree(): _folk_buf.append(p)
		for p: Variant in court_obj.get("six"):
			if is_instance_valid(p) and p is Node3D and p.is_inside_tree(): _folk_buf.append(p)
	return _folk_buf


# Feet of everyone near enough to hear, a step for each stride walked.
func _step_all(folk: Array, ear: Vector3) -> void:
	for who: Node3D in folk:
		var id := who.get_instance_id()
		var at := who.global_position
		if not who.visible or at.distance_squared_to(ear) > 484.0:
			_feet.erase(id)
			continue
		if not _feet.has(id):
			_feet[id] = [at, 0.0, _clock]
			continue
		var foot: Array = _feet[id]
		var dx: float = at.x - foot[0].x
		var dz: float = at.z - foot[0].z
		var gone_sq := dx * dx + dz * dz
		foot[0] = at
		if gone_sq > 1.0 or gone_sq < 1e-6: continue
		foot[1] += sqrt(gone_sq)
		if foot[1] < STRIDE: continue
		foot[1] = 0.0
		var pace: float = STRIDE / maxf(_clock - foot[2], 0.2)
		foot[2] = _clock
		var boots := who.is_in_group("watch")
		var under: String = sound.world.surface_at(at)
		var cue := ("boot_" if boots else "step_") + under
		if not sound.table.cues.has(cue): cue = "boot_stone" if boots else "step_stone"
		sound.play(cue, at, sound.table.cues[cue].level - 5.0 + 5.0 * clampf(pace - 1.0, 0.0, 2.0))
	if _feet.size() > 32 and _turn % 60 == 0:
		var stale: Array = []
		for id: int in _feet:
			if not is_instance_id_valid(id) or (Vector3(_feet[id][0]).distance_squared_to(ear) > 625.0):
				stale.append(id)
		for id: int in stale: _feet.erase(id)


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
