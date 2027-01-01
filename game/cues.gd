extends Node
## Every sound the game asks for, by name, with how loud it is at one metre in
## dB(A), its bus, and which rough synthetic stand-in to use until recordings
## exist. If res://sound/sound.gd is there it plays instead, through
## `play(name: String, at, level: float)`, where `at` is a Vector3 or null, with
## `ambience`, `mood` and `strain` once a second.

const BANK := "res://sound/sound.gd"
const RECORDINGS := "res://sound/town.bin"
const Report := preload("res://addons/anka_world/weapons/report.gd")
const Shots := preload("res://addons/anka_world/audio/bank.gd")
const GUNS := "res://sound/guns/sounds"
## dB. Report takes 31 off for a suppressor and has no crack in one's own shot.
## With 6 back the rifle measured -19 dB over its loudest eighth of a second, a
## powder charge at 12 m -18, the pistol -27 and a shout at 6 m the same.
const GUNS_UP := 6.0
## name: [level, bus, stand-in, pitch]
const CUES := {
	"step_stone": [50, "World", "step", 1.0], "step_earth": [46, "World", "step", 0.8], "step_wood": [54, "World", "step", 1.3],
	"step_tile": [56, "World", "step", 1.6], "step_water": [55, "World", "splash", 1.2], "land": [62, "World", "thud", 1.0],
	"land_low": [56, "World", "step", 0.8], "land_mid": [62, "World", "thud", 1.0], "land_high": [70, "World", "thud", 0.8], "tile_slip": [62, "World", "tick", 0.7],
	"door_shut": [64, "World", "thud", 1.2], "bow_draw": [50, "World", "creak", 1.8], "sword_draw": [66, "World", "clang", 1.6], "spear": [60, "World", "cloth", 1.5],
	"splash": [70, "World", "splash", 0.7], "climb": [48, "World", "cloth", 0.9], "ladder": [52, "World", "step", 1.4], "cloth": [44, "World", "cloth", 1.0],
	"shot": [118, "World", "shot", 1.0], "crack": [115, "World", "crack", 1.0], "bolt": [66, "World", "bolt", 1.0], "bolt_open": [62, "World", "bolt", 1.1],
	"mag_out": [60, "World", "tick", 0.8], "mag_in": [62, "World", "tick", 1.0], "slide": [62, "World", "bolt", 1.4], "casing": [56, "World", "tick", 1.9],
	"impact_stone": [80, "World", "thud", 1.7], "impact_brick": [80, "World", "thud", 1.6], "impact_tile": [80, "World", "thud", 1.9], "impact_wood": [78, "World", "thud", 1.3],
	"impact_earth": [74, "World", "thud", 0.9], "impact_water": [74, "World", "splash", 1.4], "impact_cloth": [64, "World", "cloth", 1.3],
	"click": [48, "World", "tick", 1.0], "zero": [42, "Interface", "tick", 1.4], "impact": [80, "World", "thud", 1.7], "impact_body": [72, "World", "thud", 0.8],
	"draw_rifle": [52, "World", "cloth", 0.8], "breath_in": [40, "Interface", "breath", 1.1], "breath_out": [42, "Interface", "breath", 0.8],
	"boom": [125, "World", "boom", 1.0], "cracker": [100, "World", "crackers", 1.0], "stone": [68, "World", "tick", 0.6], "throw": [46, "World", "cloth", 1.3],
	"twang": [84, "World", "twang", 1.0], "bolt_hit": [74, "World", "thud", 1.5], "swing": [58, "World", "cloth", 1.6], "parry": [88, "World", "clang", 1.0],
	"hit": [70, "Interface", "thud", 1.1], "takedown": [60, "World", "cloth", 0.7], "choke": [42, "World", "cloth", 0.5], "knife": [48, "World", "cloth", 1.4],
	"body_fall": [64, "World", "thud", 0.7], "body_lift": [50, "World", "cloth", 0.6], "hay": [52, "World", "cloth", 0.8],
	"door": [60, "World", "creak", 1.0], "gate": [70, "World", "creak", 0.6], "lamp_out": [44, "World", "breath", 1.5],
	"drum": [105, "World", "drum", 1.0], "dawn_drum": [80, "World", "drum", 0.8], "bell": [90, "World", "bell", 1.0], "watch_beat": [78, "World", "tick", 0.4],
	"whistle": [72, "World", "whistle", 1.0],
	"shout": [84, "Voices", "voice", 1.0], "call": [76, "Voices", "voice", 0.9], "mutter": [58, "Voices", "voice", 0.7], "scream": [90, "Voices", "voice", 1.6],
	"murmur": [56, "Voices", "voice", 0.8], "coin": [54, "Interface", "coin", 1.0], "paper": [44, "Interface", "cloth", 1.5], "pick": [50, "Interface", "cloth", 1.2],
	"chest": [58, "World", "creak", 1.4], "build": [66, "World", "thud", 1.4], "focus": [38, "Interface", "tick", 1.8], "choose": [44, "Interface", "tick", 1.1],
	"refuse": [44, "Interface", "thud", 1.3], "learnt": [48, "Interface", "bell", 2.4], "spotted": [60, "Interface", "drum", 1.7], "lost": [50, "Interface", "bell", 1.6],
	"eat": [48, "World", "cloth", 1.6], "cart": [64, "World", "creak", 0.7],
	"hoof_stone": [66, "World", "hoof", 1.15], "hoof_earth": [60, "World", "hoof_soft", 1.0], "neigh": [84, "World", "neigh", 1.0], "snort": [58, "World", "snort", 1.0],
	"saddle": [50, "World", "creak", 1.7], "creak_cart": [54, "World", "creak", 0.8], "whistle_call": [76, "World", "whistle_call", 1.0],
}
const RATE := 22050

## What each thing sounds like when a bullet meets it.
const HITS := {"stone": "impact_stone", "rock": "impact_stone", "brick": "impact_brick", "roof": "impact_tile", "tile": "impact_tile", "wood": "impact_wood", "lattice": "impact_wood",
	"earth": "impact_earth", "leaves": "impact_earth", "snow": "impact_earth", "gravel": "impact_earth", "straw": "impact_cloth", "water": "impact_water", "cloth": "impact_cloth", "paper": "impact_cloth"}

var sound: Node
## The guns' own sounds, near and from afar.
var guns: Node
var quiet := false
var played := {}
var _made := {}
var _flat: Array[AudioStreamPlayer] = []
var _placed: Array[AudioStreamPlayer3D] = []
var _next := 0
var _own: AudioStreamPlayer
var _weight: AudioStreamPlayer


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	quiet = quiet or DisplayServer.get_name() == "headless"
	if quiet:
		set_process(false)
		return
	if ResourceLoader.exists(BANK) and FileAccess.file_exists(RECORDINGS):
		var script: GDScript = load(BANK)
		if script and script.can_instantiate():
			sound = script.new()
			add_child(sound)
	open_guns()
	set_process(guns != null)
	_own = AudioStreamPlayer.new()
	add_child(_own)
	# Some for what is made here and has a place, beside the recordings.
	for i in 8 if sound else 0: _placed_one()
	if sound: return
	for i in 6:
		_flat.append(AudioStreamPlayer.new())
		add_child(_flat[i])
	for i in 20: _placed_one()


## A short, damped body resonance under the recorded contact. Build it
## once and vary the mass with the hit, independently of the game clock.
func thump(force: float) -> void:
	if quiet: return
	if not _weight:
		_weight = AudioStreamPlayer.new()
		_weight.bus = &"Interface"
		var wave := AudioStreamWAV.new()
		wave.mix_rate = 24000
		wave.format = AudioStreamWAV.FORMAT_16_BITS
		var pcm := PackedByteArray()
		pcm.resize(7200)
		for i in 3600:
			var t := float(i) / wave.mix_rate
			var phase := TAU * (63.0 * t + 1.7 * (1.0 - exp(-65.0 * t)))
			var env := smoothstep(0.0, 0.003, t) * exp(-32.0 * t) * (1.0 - smoothstep(0.10, 0.15, t))
			pcm.encode_s16(2 * i, roundi(24000.0 * env * (sin(phase) + 0.28 * sin(phase * 2.16))))
		wave.data = pcm
		_weight.stream = wave
		add_child(_weight)
	var amount := smoothstep(0.68, 2.08, force)
	_weight.volume_db = lerpf(-18.0, -7.5, amount)
	_weight.pitch_scale = lerpf(1.38, 0.86, amount)
	_weight.play()


func _placed_one() -> void:
	var p := AudioStreamPlayer3D.new()
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.unit_size = 4.0
	p.max_distance = 260.0
	_placed.append(p)
	add_child(p)


## `at` is a Vector3, or null for something heard without a place.
func play(cue: String, at: Variant = null, softer := 0.0) -> void:
	played[cue] = played.get(cue, 0) + 1
	assert(CUES.has(cue), "No cue called " + cue)
	if quiet: return
	var row: Array = CUES[cue]
	if sound and sound.table.cues.has(cue):
		sound.play(cue, at, row[0] - softer)
		return
	if sound and at == null:
		# Not among the recordings: made here. Without this it would be silence.
		_own.stream = _stand_in(row[2])
		_own.bus = row[1]
		_own.volume_db = clampf((row[0] - softer - 80.0) * 0.55, -36.0, 6.0)
		_own.play()
		return
	_next += 1
	if at == null and _flat.is_empty(): return
	var player: Node = _flat[_next % _flat.size()] if at == null else _placed[_next % _placed.size()]
	player.stream = _stand_in(row[2])
	player.bus = row[1]
	player.volume_db = clampf((row[0] - softer - 80.0) * 0.55, -36.0, 6.0)
	player.pitch_scale = row[3] * randf_range(0.93, 1.07)
	if at != null: player.global_position = at
	player.play()


func open_guns() -> void:
	if guns != null or quiet or not FileAccess.file_exists(GUNS + ".json"): return
	guns = Report.new()
	add_child(guns)
	guns.setup(Shots.open(GUNS + ".json", GUNS + ".bin"))
	# sound.gd has its own way of being deaf for a moment, and it knows the city's
	# beds. Two of them would add up.
	guns.ducking = 0.0
	guns.walls = func(at: Vector3) -> float: return 0.6 if sound and sound.behind_wall(at) else 0.0
	set_process(true)


## Works out while loading what would hold up the first shot.
func ready_guns(sheets: Array, air: Dictionary) -> void:
	if guns == null: return
	guns.air = air
	for s: Dictionary in sheets: guns.prepare(s)


## The player's own shot.
func shot(sheet: Dictionary, at: Vector3, way: Vector3) -> void:
	played["shot"] = played.get("shot", 0) + 1
	if guns == null: return
	guns.shot(sheet, at, way, true)
	if sound and sheet.load.speed > guns.air.sound: sound.stunned = maxf(sound.stunned, 9.0)


## The crack of a bullet that is thrown back from where it ended.
func crack(bullet: Dictionary, at: Vector3, seconds: float) -> void:
	played["crack"] = played.get("crack", 0) + 1
	if guns: guns.crack(bullet, at, seconds)


func hit(stuff: String, at: Vector3) -> void:
	played["impact"] = played.get("impact", 0) + 1
	play(HITS.get(stuff, "impact_brick"), at)


var _room_bus := -1
var _world_bus := -1
var _last_world_db := -INF
var _last_world_mute := false
var _bus_synced := false


func _process(_dt: float) -> void:
	if guns == null: return
	if AudioServer.is_bus_mute(0) and _bus_synced: return
	var camera := get_viewport().get_camera_3d()
	if camera: guns.listen(camera.global_transform)
	if sound and absf(guns.room - sound.walled * 0.6) > 0.03: guns.room = sound.walled * 0.6
	# They go to Master beside the World, and as loud as the World is set.
	if _room_bus < 0: _room_bus = AudioServer.get_bus_index(Report.ROOM)
	if _world_bus < 0: _world_bus = AudioServer.get_bus_index(&"World")
	if _room_bus >= 0 and _world_bus >= 0:
		var db := AudioServer.get_bus_volume_db(_world_bus)
		var muted := AudioServer.is_bus_mute(_world_bus)
		if not _bus_synced or db != _last_world_db:
			_last_world_db = db
			AudioServer.set_bus_volume_db(_room_bus, db + GUNS_UP)
		if not _bus_synced or muted != _last_world_mute:
			_last_world_mute = muted
			AudioServer.set_bus_mute(_room_bus, muted)
		_bus_synced = true


## Says a line of a kind from sound/cues.json in Mandarin. Returns what it
## means, or "" where nobody recorded one or it is too far to be heard.
func speak(kind: String, at: Vector3, who := -1) -> String:
	if sound == null or not sound.has_method("say"): return ""
	return sound.say(kind, at, who).get("english", "")


## The place that is heard is about to go. The next is found when it stands.
func leave_world() -> void:
	if sound and sound.has_method("leave_world"): sound.leave_world()


func ambience(hour: float, night: float, rain: float, district: String) -> void:
	if sound and sound.has_method("ambience"): sound.ambience(hour, night, rain, district)


## calm, watched, hunted, or done.
func mood(name_: String) -> void:
	if sound and sound.has_method("mood"): sound.mood(name_)


## 0 rested, 1 out of breath.
func strain(amount: float) -> void:
	if sound and sound.has_method("strain"): sound.strain(amount)


func stop() -> void:
	if sound: sound.stop()
	for p: Node in _flat + _placed:
		p.stop()
		p.stream = null


func _stand_in(kind: String) -> AudioStreamWAV:
	if _made.has(kind): return _made[kind]
	var length: float = {"shot": 1.2, "crack": 0.5, "boom": 1.8, "crackers": 1.6, "drum": 1.4, "bell": 2.4, "creak": 0.7, "voice": 0.5, "breath": 0.8, "splash": 0.6, "whistle": 0.85, "whistle_call": 1.1, "neigh": 1.5, "snort": 0.6, "hoof": 0.16, "hoof_soft": 0.18}.get(kind, 0.35)
	var data := PackedByteArray()
	var count := int(length * RATE)
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var low := 0.0
	var turn := 0.0
	for i in count:
		var t := float(i) / RATE
		var hiss := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, hiss, 0.055)
		var s := 0.0
		match kind:
			"shot": s = (hiss * 0.84 + sin(539 * t) * 0.4) * exp(-40 * t) + (low * 2.64 + sin(306 * t) * 0.26) * exp(-5.3 * t)
			"crack": s = hiss * exp(-90 * t) + low * 1.4 * exp(-12 * t)
			"boom": s = (low * 3.0 + sin(207 * t) * 0.5 + hiss * 0.22) * exp(-3.4 * t)
			"crackers": s = hiss * exp(-60 * fmod(t, 0.07 + 0.03 * sin(t * 31))) * 0.7 * exp(-0.8 * t)
			"coin": s = (sin(t * 4660) + 0.25 * sin(t * 8792)) * exp(-12 * t) * 0.113
			"bolt": s = hiss * (exp(-45 * t) + exp(-absf(t - 0.21) * 55)) * 0.34
			"thud": s = (low * 2.0 + sin(300 * t) * 0.5) * exp(-22 * t)
			"step": s = (low + hiss * 0.09 + sin(405 * t) * 0.15) * exp(-29 * t)
			"splash": s = (hiss * 0.3 + low) * exp(-7 * t) * (0.6 + 0.4 * sin(t * 60))
			"twang": s = (sin(t * (2560.0 - 1820.0 * t)) * 0.23 + hiss * 0.24) * exp(-12 * t)
			"cloth": s = hiss * 0.12 * sin(PI * t / length)
			"tick": s = (hiss * 0.3 + sin(3300 * t) * 0.3) * exp(-90 * t)
			"clang": s = (sin(5200 * t) + sin(7410 * t) * 0.6 + sin(9730 * t) * 0.3) * exp(-9 * t) * 0.3
			"creak": s = low * 0.8 * sin(t * (500 + 260 * sin(t * 9))) * sin(PI * t / length)
			"drum": s = (sin(TAU * 72 * t - 3 * exp(-20 * t)) * 0.9 + low * 0.7 * exp(-20 * t)) * exp(-3.6 * t)
			"bell": s = (sin(TAU * 220 * t) + 0.6 * sin(TAU * 583 * t) + 0.3 * sin(TAU * 1170 * t)) * exp(-2.1 * t) * 0.3
			"voice": s = (sin(TAU * 150 * t + 2.4 * sin(TAU * 5 * t)) + 0.5 * sin(TAU * 460 * t) + low * 0.5) * sin(PI * t / length) * 0.2
			# Two notes through the fingers: up, and a longer one that falls off.
			"whistle":
				var second := t > 0.30
				var u := t - 0.30 if second else t
				var f := 2350.0 - 380.0 * u if second else 1500.0 + 2300.0 * u
				turn += TAU * f / RATE
				s = (sin(turn) * 0.42 + sin(turn * 2.0) * 0.05 + hiss * 0.03) * (smoothstep(0.0, 0.03, u) * smoothstep(0.55 if second else 0.27, 0.42 if second else 0.22, u))
			# Four notes that rise to the last, for one's own horse.
			"whistle_call":
				var n := mini(int(t / 0.24), 3)
				var u := t - n * 0.24
				turn += TAU * ([1700.0, 1700.0, 2050.0, 2500.0][n] - (200.0 * u if n == 3 else 0.0)) / RATE
				s = (sin(turn) * 0.42 + sin(turn * 2.0) * 0.05 + hiss * 0.03) * smoothstep(0.0, 0.02, u) * smoothstep(0.23 if n < 3 else 0.38, 0.16 if n < 3 else 0.2, u)
			# A shell of horn on stone: a knock with a hollow in it. And on earth, dull.
			"hoof": s = (sin(TAU * 780 * t) * 0.35 + sin(TAU * 1310 * t) * 0.18 + low * 1.2 + hiss * 0.12) * exp(-46 * t)
			"hoof_soft": s = (sin(TAU * 95 * t) * 0.5 + low * 2.2) * exp(-34 * t)
			# A cry that climbs, then shakes on its way down.
			"neigh":
				var f := lerpf(700.0, 1250.0, smoothstep(0.0, 0.18, t)) * lerpf(1.0, 0.45, smoothstep(0.25, 1.5, t)) * (1.0 + 0.055 * sin(TAU * 11.0 * t) * smoothstep(0.2, 0.5, t))
				turn += TAU * f / RATE
				s = (sin(turn) * 0.5 + sin(turn * 2.0) * 0.34 + sin(turn * 3.0) * 0.2 + low * 0.5) * (0.62 + 0.38 * sin(TAU * 11.0 * t + 1.0)) * smoothstep(0.0, 0.05, t) * smoothstep(1.5, 0.9, t) * 0.55
			"snort": s = (low * 2.0 + hiss * 0.16) * (0.55 + 0.45 * sin(TAU * 26.0 * t)) * smoothstep(0.0, 0.04, t) * smoothstep(0.6, 0.15, t)
			"breath": s = hiss * 0.09 * sin(PI * t / length)
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32000))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.data = data
	_made[kind] = wave
	return wave


# Combat cues for the fitted cast. Build only in the private arena.
var _foley = null

func prepare_combat() -> void:
	if quiet or _foley: return
	_foley = preload("res://people/v25/foley.gd").new()
	_foley.prepare(self)


func wind_up(form: String, at: Vector3) -> void:
	if quiet: return
	prepare_combat()
	var soft := form in ["clinch","hip_throw","reap","leg_turn","jab","low_cross","rib"]
	if not soft: play("swing", at, 3.5 if form in ["parry","cross"] else 0.)
	_foley.play("cloth", -24.0 if soft else -19.0)


func grip(at: Vector3) -> void:
	if quiet: return
	prepare_combat()
	play("takedown", at, 1.5)
	_foley.play("grip", -11.0)


func strike(form: String, at: Vector3, force: float, sharp: bool, down: bool) -> void:
	if quiet: return
	prepare_combat()
	var k := smoothstep(.71,2.16,force)
	var kind: String = "edge" if sharp else _foley.strike_kind(form)
	_foley.play(kind, lerpf(-12.7,-7.3,k))
	play("knife" if sharp else "hit", at, 3.7 if sharp else 7.3-4.2*k)
	if not sharp: thump(force*.93)
	play("impact_body", at, 12.0-7.1*k)
	if down: play("body_fall", at, 5.5)


func slam(at: Vector3, force: float) -> void:
	if quiet: return
	prepare_combat()
	play("body_fall", at)
	play("impact_earth", at, 8.)
	thump(force)
	_foley.play("floor", -7.3)
