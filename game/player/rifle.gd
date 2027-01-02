extends Node3D
## What the player shoots with: the long rifle and the suppressed pistol. How
## they are held, aimed, worked and reloaded, and what a bullet does to what it
## meets. Ballistics, hold and scope are anka_world/weapons; the models, the
## hands and the glass are in held.gd, which outlives a campaign.

const Flight := preload("res://addons/anka_world/weapons/flight.gd")
const Action := preload("res://addons/anka_world/weapons/action.gd")
const Aim := preload("res://addons/anka_world/weapons/aim.gd")
const Senses := preload("res://game/watch/senses.gd")
const Held := preload("res://game/player/held.gd")
const Mobile := preload("res://game/mobile.gd")
const SHEETS := "res://addons/anka_world/weapons/sheets/"
const ZEROS := [50, 100, 150, 200, 250, 300, 400]
const MIL := 0.001
## Share of its speed a bullet keeps going through. Anything else stops it.
const THIN := {"paper": 0.995, "cloth": 0.99, "straw": 0.9, "wood": 0.82, "lattice": 0.95}
## Metres of a thing it gets through.
const DEEP := {"paper": 0.3, "cloth": 0.4, "straw": 2.5, "wood": 0.16, "lattice": 0.2}
const MASK := 3 | 16
## Seconds to bring a gun up, and to put one away for the other.
const RAISE := 0.25
const LOWER := 0.18
## Seconds from letting go of the trigger until the hand is at the bolt.
const TO_BOLT := 0.22
## Metres at which people hear the pistol in the open. The game's choice: a
## subsonic round through a suppressor is still a slap and a slide.
const WHISPER := 18.0

## `change` is laid over the engine's sheet. `hip` minutes of angle of a group
## fired without aiming. `field` how far the view narrows without a scope.
## `shows` metres at which it is seen: lowered, and aimed.
const GUNS := {
	"rifle": {"name": "Rifle", "sheet": "bolt_300wm", "model": "res://art/rifle/chassis_rifle.gltf", "fact": "has.rifle", "bag": "rounds", "kept": "loaded",
		"hip": 45.0, "field": 0.85, "shows": [INF, INF], "change": {"feed": {"bolt_time": 1.15},
		# Lower than the engine has it, so that the scope does not stand before the street. BY EYE.
		"hold": {"hip": [0.14, -0.195, -0.3]}}},
	# 147 grain at 975 ft/s, G1 0.212: Hornady 90287, sellers' pages as quoted by
	# a search. Slower than sound, so there is no crack. The suppressor of
	# props/make/pistol.py adds 8.8 oz (SilencerCo Osprey 9, the same way) and
	# holds the gas back. How much its weight steadies the muzzle is an ESTIMATE,
	# written as length. `feel` is by eye, for a screen.
	"pistol": {"name": "Pistol", "sheet": "pistol9", "model": "res://art/pistol/pistol.gltf", "fact": "has.pistol", "bag": "pistol", "kept": "sidearm",
		"hip": 100.0, "field": 0.8, "shows": [9.0, 25.0], "change": {"load": {"mass": 0.00953, "speed": 297.0, "bc": 0.212, "gas": 0.0},
		"body": {"mass": 1.395, "length": 0.26}, "hold": {"feel": 1.6}}},
}

class Arm:
	var id := ""
	var row: Dictionary
	var sheet: Dictionary
	var gun: RefCounted
	var aim: RefCounted
	var scope: ColorRect
	var zero := 0.0 # radians the barrel points above the sight
	var feel := 1.0

var game: Node3D
var held: Node3D
var arms := {}
var which := "rifle"
## Flight subdivides long frames and clips the last segment at the actual
## impact. Its acoustic trail omits subsonic rounds, including the pistol.
class GunFlight extends Flight:
	signal segment(a: Vector3, b: Vector3)

	func _advance(shot: Dictionary, h: float, space: PhysicsDirectSpaceState3D) -> bool:
		var from: Vector3 = shot.position
		var flying := super(shot, h, space)
		if from != shot.position: segment.emit(from, shot.position)
		return flying


var flight := GunFlight.new()
var dial := 1
## The trigger is back.
var pulled := false
## 0 out of sight, 1 up and ready.
var up := 0.0

var arm: Arm: get = _arm
var gun: RefCounted: get = _gun
var sheet: Dictionary: get = _sheet
var aim: RefCounted: get = _aim
var kick: RefCounted: get = _kick

var _rng := RandomNumberGenerator.new()
var _up := {}
var _by_hand := -1.0
var _swap := ""
var _clicks := 0
var _next_click := 0.0
var _phase := 0.0
var _rested := false
var _turn := 0
var _aim_again := false
var _held_down := false
var _racks := false
var _rest_box := PhysicsShapeQueryParameters3D.new()


func _arm() -> Arm: return arms[which]
func _gun() -> RefCounted: return arms[which].gun
func _sheet() -> Dictionary: return arms[which].sheet
func _aim() -> RefCounted: return arms[which].aim
func _kick() -> RefCounted: return arms[which].aim.recoil


var _guns_opened := false


func _open_gun_audio() -> void:
	if _guns_opened or game.sparring or game.title_stage or game.needs_pack("campaign"): return
	_guns_opened = true
	game.cues.open_guns()
	game.cues.ready_guns(arms.values().map(func(a: Arm) -> Dictionary: return a.sheet), flight.air)


func ensure_held(id: String) -> void:
	if not arms.has(id) or held.things.has(id) or game.sparring or game.title_stage or game.needs_pack("campaign"):
		return
	var a: Arm = arms[id]
	var thing: Dictionary = held.thing(id, a.row, a.sheet)
	var prev_air: float = a.aim.air if a.aim else 1.0
	var prev_effort: float = a.aim.effort if a.aim else 0.0
	a.aim = Aim.new(a.sheet, thing.model)
	a.aim.air = prev_air
	a.aim.effort = prev_effort
	a.aim.hip.z += thing.nearer
	a.scope = thing.scope
	if a.scope: a.scope.up = 0.0
	a.feel = a.aim.feel
	_open_gun_audio()


func setup(of: Node3D) -> void:
	game = of
	_guns_opened = false
	flight.air = Flight.air_at(-2.0, 930.0)
	flight.reach = 1500.0
	flight.struck.connect(_struck)
	flight.segment.connect(_lamps)
	game.fx.cased.connect(func(at: Vector3) -> void: game.cues.play("casing", at))
	held = Held.of(game)
	var defer_mobile := Mobile.on()
	for id: String in GUNS:
		var a := Arm.new()
		a.id = id
		a.row = GUNS[id]
		a.sheet = read(id)
		if game.sparring or game.title_stage or game.needs_pack("campaign") or (defer_mobile and not have(id)):
			# Title, melee practice, and phones before firearms are acquired defer
			# the ~45 MB gun models/textures until a gun is owned or drawn.
			a.aim = Aim.new(a.sheet, held)
		else:
			var thing: Dictionary = held.thing(id, a.row, a.sheet)
			a.aim = Aim.new(a.sheet, thing.model)
			a.aim.hip.z += thing.nearer
			a.scope = thing.scope
		a.feel = a.aim.feel
		a.zero = flight.zero(a.sheet.load, a.sheet.body.zero, a.sheet.body.sight)
		arms[id] = a
		_load(a, game.state.get(a.row.kept))
	if arms.rifle.scope: arms.rifle.scope.up = 0.0
	which = game.state.weapon if GUNS.has(game.state.weapon) else "rifle"
	choose()
	if not defer_mobile or have("rifle") or have("pistol"):
		_open_gun_audio()
	var box := BoxShape3D.new()
	box.size = Vector3(0.3, 0.55, 0.5)
	_rest_box.shape = box
	_rest_box.collision_mask = 1


static func read(id: String) -> Dictionary:
	var out: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SHEETS + GUNS[id].sheet + ".json"))
	for part: String in GUNS[id].change: out[part].merge(GUNS[id].change[part], true)
	# The suppressor hangs on the barrel and goes with it.
	var parts: Dictionary = out.moves.get("parts", {})
	if parts.has("Barrel"): parts.Suppressor = parts.Barrel
	return out


func load_gun(rounds: int) -> void:
	_load(arm, rounds)


func _load(a: Arm, rounds: int) -> void:
	a.gun = Action.new(a.sheet, rounds)
	a.gun.ejected.connect(_ejected.bind(a.id))
	a.gun.fed.connect(_fed.bind(a.id))


## Writes the rounds in both guns into the campaign.
func store() -> void:
	for a: Arm in arms.values(): game.state.set(a.row.kept, a.gun.count())
	game.state.weapon = which


# ------------------------------------------------------------- what he has

func have(id: String) -> bool:
	return game.state.know(GUNS[id].fact) and game.evidence_city(id) == ""


## The gun that is out, or "".
func in_hand() -> String:
	return which if game.player.armed else ""


## The rounds out of both guns, for whoever empties his pockets.
func unload() -> Dictionary:
	var out := {}
	for id: String in GUNS:
		var n: int = arms[id].gun.count()
		if n > 0 and have(id): out["rounds" if id == "rifle" else "pistol"] = n
		_load(arms[id], 0)
	return out


## Nobody here could make him another: the two guns can be taken from him, and
## never be lost. Whoever has one has both, and what comes out of the chest of
## evidence is loaded and has a few rounds with it.
const FEWEST := {"rifle": 10, "pistol": 30}


func never_lost(rounds := false) -> void:
	var state: RefCounted = game.state
	if not GUNS.values().any(func(g: Dictionary) -> bool: return state.know(g.fact)): return
	for id: String in GUNS:
		if not state.know(GUNS[id].fact):
			state.facts[GUNS[id].fact] = true
			state.bag[GUNS[id].bag] = maxi(state.bag.get(GUNS[id].bag, 0), FEWEST[id])
		if not rounds or not have(id): continue
		var a: Arm = arms[id]
		state.bag[GUNS[id].bag] = maxi(state.bag.get(GUNS[id].bag, 0), FEWEST[id] - a.gun.count())
		var full: int = {"rifle": 5, "pistol": 15}[id]
		var n: int = mini(full - a.gun.count(), state.bag[GUNS[id].bag])
		if n <= 0: continue
		state.bag[GUNS[id].bag] -= n
		_load(a, a.gun.count() + n)


## Settles on a gun he has. False with none.
func choose() -> bool:
	if not have(which):
		for id: String in GUNS:
			if have(id): _take(id)
	if have(which): ensure_held(which)
	return have(which)


func _take(id: String) -> void:
	ensure_held(id)
	# One pair of lungs for both.
	arms[id].aim.air = aim.air
	arms[id].aim.effort = aim.effort
	arms[id].aim.ready = 0.0
	arms[id].gun.release()
	which = id
	game.state.weapon = id


## The other gun. With empty hands it is only chosen, not drawn.
func swap() -> void:
	var p: Node3D = game.player
	if p.doing != "" or p.carrying or _swap != "": return
	var to := "pistol" if which == "rifle" else "rifle"
	if not have(to):
		game.note("You carry no other gun." if have(which) else "You carry no gun.")
		return
	let_go()
	_by_hand = -1.0
	p.scoped = false
	if p.armed:
		_swap = to
		game.cues.play("cloth", p.eye())
	else:
		_take(to)
		game.cues.play("focus")


## Metres at which somebody can see that he is armed. 0 with empty hands.
func shows() -> float:
	if not game.player.armed: return 0.0
	return arm.row.shows[1 if game.player.scoped else 0]


## Rounds carried for the gun in hand.
func spare() -> int:
	return game.state.bag.get(arm.row.bag, 0)


## 0 to 1, how much of the picture is the scope's.
func glass() -> float:
	return arm.scope.shown if arm.scope and game.player.armed else 0.0


# ------------------------------------------------------------------ the sight

func zero_text() -> String:
	return "%d m" % (ZEROS[dial] if arm.scope else int(sheet.body.zero))


## Radians the barrel points above the line of sight, with what is dialled.
func elevation() -> float:
	return arm.zero + (arm.scope.up * MIL if arm.scope else 0.0)


func turn_dial(by: int) -> void:
	if arm.scope == null: return
	var to := clampi(dial + by, 0, ZEROS.size() - 1)
	if to == dial: return
	dial = to
	if not _up.has(dial): _up[dial] = flight.zero(sheet.load, ZEROS[dial], sheet.body.sight)
	# A turret goes by whole clicks.
	var clicks := roundi((float(_up[dial]) - arm.zero) / MIL / arm.scope.click) - roundi(arm.scope.up / arm.scope.click)
	arm.scope.dial(clicks)
	_clicks = clampi(absi(clicks), 1, 7)


func zoom(by: int) -> void:
	if arm.scope: arm.scope.zoom(by)


## As far as two fingers on a screen spread.
func zoom_by(much: float) -> void:
	if arm.scope: arm.scope.power = clampf(arm.scope.power * much, arm.scope.least, arm.scope.most)


## The steps of the scope key.
const LEVELS := [6.0, 12.0, 20.0]

func zoom_to(level: int) -> void:
	if arm.scope == null: return
	arm.scope.power = LEVELS[level]
	game.cues.play("zero")


## The next level. False past the last, and with sights that have none.
func zoom_on() -> bool:
	if arm.scope == null: return false
	for i in LEVELS.size():
		if LEVELS[i] > arm.scope.power + 0.4:
			zoom_to(i)
			return true
	return false


func power() -> float:
	return arm.scope.power if arm.scope else 1.0


# ------------------------------------------------------------------ the hands

func reload() -> void:
	if gun.doing != "" or gun.magazine >= sheet.feed.rounds: return
	if spare() <= 0:
		game.note("No rifle rounds left. You can make more under Crafting." if which == "rifle" else "No pistol rounds left.")
		return
	game.state.bag[arm.row.bag] = gun.reload(spare())
	_by_hand = -1.0
	_phase = 0.0
	_aim_again = game.player.scoped
	_held_down = Input.is_action_pressed("aim")
	game.player.scoped = false


## Pulls the trigger and lets it go at once.
func fire() -> void:
	pull()
	let_go()


func pull() -> void:
	var p: Node3D = game.player
	if not p.armed or not p.able() or p.carrying or up < 1.0 or _swap != "": return
	pulled = true
	if gun.doing != "": return
	if gun.chamber == Action.Chamber.CASE:
		_work()
		return
	if gun.count() == 0:
		game.cues.play("click", p.eye())
		reload()
		return
	if not gun.trigger():
		_work()
		return
	_shoot()


## The bolt waits for this, so that whoever fired sees where it went.
func let_go() -> void:
	pulled = false
	gun.release()
	if gun.chamber == Action.Chamber.CASE and not sheet.feed.get("self_loading", false): _by_hand = TO_BOLT


func _work() -> void:
	_by_hand = -1.0
	if not gun.work(): return
	game.cues.play("bolt_open", game.player.eye())
	aim.nudge(Vector2(0.35, -0.25) * _shake())


func _shoot() -> void:
	ensure_held(which)
	var p: Node3D = game.player
	# From where the gun is and the way it points, not where the eye looks.
	var place: Transform3D = game.view.head() * aim.gun()
	var way: Vector3 = arm.scope.bore(place.basis, arm.zero) if arm.scope else (-place.basis.z).rotated(place.basis.x, arm.zero)
	# From the saddle without aiming he is seen from behind: to where the middle of the picture points.
	if game.view.third() and game.view.aim: way = game.view.aim.position - place.origin
	var from: Vector3 = place * (aim.points.Eye - Vector3(0, sheet.body.sight, 0))
	var group := lerpf(arm.row.hip, sheet.body.group, aim.ready * aim.ready)
	var shot := flight.fire(from, Flight.scatter(way.normalized(), group, _rng), sheet.load, MASK)
	shot.arm = which
	shot.muzzle = place * (held.things[which].muzzle as Vector3)
	if _shake() > 0.0:
		aim.feel = arm.feel * _shake()
		aim.fire(_rng.randf_range(-0.6, 0.6))
		aim.shake *= _shake()
	game.state.tally.shots += 1
	game.cues.shot(sheet, shot.muzzle, way)
	game.fx.muzzle(shot.muzzle, way)
	if which == "pistol":
		_whisper(shot.muzzle)
		return
	game.fx.follow(shot)
	var reach := from + way * 700.0
	var hit: Dictionary = game.ray(from, reach, 1)
	game.watch.report_shot(from, hit.position if hit else reach)
	game.crowd.shot(from, hit.position if hit else from + way * 120.0)


## Only those near hear the pistol, and half as far through a wall.
func _whisper(at: Vector3) -> void:
	game.watch.noise(at, WHISPER, "shot")
	for who: Node3D in game.around(at, WHISPER):
		if not who.is_in_group("townsfolk") or not who.up(): continue
		var open: bool = game.clear(who.eye(), at)
		if Senses.heard(who.eye(), at, WHISPER, not open, game.world.rain) > 0.02: who.fright(at, open)


func _shake() -> float:
	return float(game.settings.of("shake"))


func _ejected(live: bool, id: String) -> void:
	game.fx.brass(id, arms[id].sheet, held.port(id), live)


func _fed(id: String) -> void:
	# The pistol's own slide is part of its shot, but not the one after a reload.
	if id == "rifle" or _racks: game.cues.play("bolt" if id == "rifle" else "slide", game.player.eye())
	_racks = false


# ------------------------------------------------------------------ each frame

func tick(dt: float) -> void:
	var p: Node3D = game.player
	if p.armed and not held.things.has(which): ensure_held(which)
	# A page that opened, or a window that lost its keys, took the release.
	if pulled and not p.puppet and not Input.is_action_pressed("fire"): let_go()
	if _swap != "":
		up = move_toward(up, 0.0, dt / LOWER)
		if up <= 0.0 or not p.armed:
			_take(_swap)
			_swap = ""
	else: up = move_toward(up, 1.0, dt / RAISE) if p.armed else 0.0
	if _by_hand > 0.0:
		_by_hand -= dt
		if _by_hand <= 0.0: _work()
	var loading: bool = gun.doing == "reload"
	gun.tick(dt)
	if loading: _loading()
	flight.tick(dt, get_world_3d().direct_space_state)
	if _clicks > 0:
		_next_click -= dt
		if _next_click <= 0.0:
			_next_click = 0.05
			_clicks -= 1
			game.cues.play("zero")
	game.state.set(arm.row.kept, gun.count())


# What the hands are heard to do on the way, where moves.gd has them do it.
func _loading() -> void:
	var now: float = gun.phase() if gun.doing == "reload" else 1.0
	for beat: Array in [[0.1, "mag_out"], [0.84, "mag_in"]]:
		if _phase < beat[0] and now >= beat[0]: game.cues.play(beat[1], game.player.eye())
	_phase = now
	if now < 1.0: return
	_phase = 0.0
	_racks = gun.doing == "bolt"
	var p: Node3D = game.player
	# Up again after loading, unless whoever holds the button has let go of it.
	if _aim_again and p.armed and not p.puppet and (Input.is_action_pressed("aim") or not _held_down): p.scoped = true
	_aim_again = false


## The hold itself: breath, wander, lag and kick. `turned` is how far the
## player turned the look, right and up. The view calls it once a frame.
func hold(dt: float, turned: Vector2) -> void:
	var p: Node3D = game.player
	_turn += 1
	if _turn % 6 == 0: _rested = _rests()
	aim.aiming = p.scoped and _swap == ""
	aim.steady = p.scoped and p.want_run
	aim.speed = p.speed()
	aim.stance = Aim.RESTED if _rested else (Aim.CROUCHED if p.low() else Aim.STANDING)
	aim.effort = maxf(aim.effort, clampf((1.0 - p.stamina) * 0.9 + (1.0 - game.state.health / game.state.full()) * 0.5, 0.0, 1.0))
	var was: bool = aim.holding
	aim.tick(dt, turned)
	if aim.holding != was: game.cues.play("breath_in" if aim.holding else "breath_out")
	var by: Vector2 = aim.moved()
	p.yaw = wrapf(p.yaw - by.x, -PI, PI)
	p.pitch = clampf(p.pitch + by.y, -1.4, 1.35)
	p.breath = aim.air
	p.holding_breath = aim.holding


## With nothing in the hands he gets his breath back.
func ease_off(dt: float) -> void:
	aim.aiming = false
	aim.steady = false
	aim.speed = 0.0
	aim.tick(dt)
	aim.ready = 0.0
	game.player.breath = aim.air
	game.player.holding_breath = false


## Something solid just ahead that the gun can lie on, 0.1 to 0.65 m below the
## eye: the rail of a lookout to a man standing, a sill or a rock to one who
## crouches. And nothing before the muzzle.
func _rests() -> bool:
	var p: Node3D = game.player
	if not p.scoped or p.speed() > 0.3 or not p.is_on_floor(): return false
	var eye: Vector3 = p.eye()
	_rest_box.transform = Transform3D(Basis(Vector3.UP, p.yaw), eye + p.forward() * 0.55 - Vector3(0, 0.375, 0))
	if get_world_3d().direct_space_state.intersect_shape(_rest_box, 1).is_empty(): return false
	return game.clear(eye, eye - (game.view.head() as Transform3D).basis.z * 1.3)


func rested() -> bool:
	return _rested


## Puts the camera where the eye is and gives it its field of view.
func look(camera: Camera3D, head: Transform3D, dt: float) -> void:
	var wide: float = game.settings.of("fov")
	if arm.scope:
		arm.scope.look(camera, aim, wide, dt)
		camera.global_transform = head * aim.through(arm.scope.shown)
	else:
		camera.fov = aim.field(wide, wide * float(arm.row.field))
		camera.global_transform = head * aim.view()


# ------------------------------------------------------------------- what it hits

func _lamps(a: Vector3, b: Vector3) -> void:
	if game.world.night < 0.05: return
	for i in game.world.lamps.size():
		var lamp: Dictionary = game.world.lamps[i]
		if lamp.lit and Geometry3D.get_closest_point_to_segment(lamp.at, a, b).distance_squared_to(lamp.at) < 0.28 * 0.28:
			game.reach.douse(i)


func _struck(shot: Dictionary, hit: Dictionary) -> void:
	var what: Node = hit.collider
	if what.has_meta("horse"):
		game.cues.play("impact_body", hit.position)
		game.riding.shot(what.get_meta("horse"), 95.0 if shot.arm == "rifle" else 34.0, shot.muzzle, hit.position)
		return
	if what.has_meta("who"):
		var who: Node3D = what.get_meta("who")
		game.cues.play("impact_body", hit.position)
		game.fx.struck(hit, "body")
		game.fx.hit_body(hit.position, hit.direction)
		if who.up(): _hurt(who, shot, hit)
		return
	var stuff: String = game.fx.struck(hit, game.stuff_of(hit), game.world.surface_at(hit.position))
	game.cues.hit(stuff, hit.position)
	# As far as the root of its size: 26 m for the rifle's 5,000 J.
	game.watch.report_impact(hit.position, 26.0 * clampf(pow(hit.energy / 5000.0, 1.0 / 3.0), 0.2, 1.0))
	# The crack of a fast one comes back from where it ended.
	if hit.speed > flight.air.sound and hit.distance > 60.0: game.cues.crack(shot, hit.position, hit.distance / flight.air.sound)
	if not THIN.has(stuff): return
	# Through it, if the far side is near enough.
	var dir: Vector3 = hit.direction
	var deep: float = DEEP[stuff]
	var back: Dictionary = game.ray(hit.position + dir * (deep + 0.02), hit.position, 1)
	if back.is_empty() and not game.clear(hit.position + dir * 0.02, hit.position + dir * (deep + 0.02)): return
	var beyond: Vector3 = (back.position if back else hit.position + dir * 0.03) + dir * 0.02
	var slower: Dictionary = shot.load.duplicate()
	slower.speed = float(hit.speed) * float(THIN[stuff])
	if slower.speed < 120.0: return
	var on := flight.fire(beyond, dir, slower, MASK)
	on.arm = shot.arm
	on.muzzle = beyond
	on.origin = shot.get("origin", shot.from)
	if on.arm == "rifle": game.fx.follow(on)
	game.fx.struck({"position": beyond - dir * 0.02, "normal": dir, "direction": dir, "energy": hit.energy * 0.3, "collider": what}, stuff)


## The rifle kills. So does the pistol, but the watch wear iron plates under the
## cloth: the first round in the body only staggers one of them.
func _hurt(who: Node3D, shot: Dictionary, hit: Dictionary) -> void:
	if shot.arm == "rifle":
		who.struck_on = hit.position
		game.killed(who, hit.direction * 2.4, "shot")
		var origin: Vector3 = shot.get("origin", shot.get("from", game.player.global_position))
		if origin.distance_to(hit.position) > 20.0: _witness(who, hit.position, "witchcraft")
		return
	if who.is_in_group("watch") and not in_head(who, hit) and not who.has_meta("winged"):
		who.set_meta("winged", true)
		who.hear(game.player.global_position, 1.0, "shot")
		who.halt()
		who.striking = -1.0
		who.staggered = who.act("hit") + 0.9
		return
	who.struck_on = hit.position
	game.killed(who, hit.direction * 1.1, "pistol")
	_witness(who, hit.position, "iron_fire")


func _witness(who: Node3D, at: Vector3, kind: String) -> void:
	if who.life != who.Life.DEAD: return
	var nearest: Node3D
	var best := 24.0 * 24.0
	for g: Node3D in game.watch.guards:
		if g == who or not g.up() or g.alone or g.held_by or not g.visible or g.staggered > 0.0: continue
		var distance := g.global_position.distance_squared_to(who.global_position)
		if distance > best or not game.clear(g.eye(), at) or game.throwing.veiled(g.eye(), at): continue
		best = distance
		nearest = g
	if nearest: nearest.react_shock(kind)


## Whether the bullet's way goes through the head, wherever the body holds it.
static func in_head(who: Node3D, hit: Dictionary) -> bool:
	var head: Vector3 = who.person.head()
	return Geometry3D.get_closest_point_to_segment_uncapped(head, hit.position, hit.position + hit.direction).distance_to(head) < 0.13
