extends Node3D
## The rifle in use: the ballistics, action and recoil of anka_world/weapons,
## the dial on the scope, and what a bullet does to what it meets.

const Flight := preload("res://addons/anka_world/weapons/flight.gd")
const Action := preload("res://addons/anka_world/weapons/action.gd")
const Recoil := preload("res://addons/anka_world/weapons/recoil.gd")
const SHEET := "res://addons/anka_world/weapons/sheets/bolt_300wm.json"
const ZEROS := [50, 100, 150, 200, 250, 300, 400]
## Share of its speed a bullet keeps going through. Anything else stops it.
const THIN := {"paper": 0.995, "cloth": 0.99, "straw": 0.9, "wood": 0.82, "lattice": 0.95}
## Metres of a thing it gets through.
const DEEP := {"paper": 0.3, "cloth": 0.4, "straw": 2.5, "wood": 0.16, "lattice": 0.2}
const MASK := 3

var game: Node3D
var sheet: Dictionary
var gun: RefCounted
var kick: RefCounted
var flight := Flight.new()
var dial := 1
var model: Node3D

var _rng := RandomNumberGenerator.new()
var _up := {}
var _far := Vector3.ZERO
var _was := ""


func setup(of: Node3D) -> void:
	game = of
	sheet = JSON.parse_string(FileAccess.get_file_as_string(SHEET))
	sheet.feed.bolt_time = 1.15
	# A standing man is moved more than one lying down.
	sheet.hold = {"shoulder": 18.0, "aim": 8.0, "lever": 0.07}
	kick = Recoil.new(sheet.hold)
	flight.air = Flight.air_at(-2.0, 930.0)
	flight.reach = 1500.0
	flight.struck.connect(_struck)
	flight.spent.connect(func(_shot: Dictionary) -> void: _far = Vector3.ZERO)
	load_gun(game.state.loaded)


func load_gun(rounds: int) -> void:
	gun = Action.new(sheet, rounds)
	gun.ejected.connect(func(live: bool) -> void: game.fx.brass(game.view.global_transform, live))


func zero_text() -> String:
	return "%d m" % ZEROS[dial]


func elevation() -> float:
	if not _up.has(dial): _up[dial] = flight.zero(sheet.load, ZEROS[dial], sheet.body.sight)
	return _up[dial]


func turn_dial(by: int) -> void:
	var to := clampi(dial + by, 0, ZEROS.size() - 1)
	if to != dial: game.cues.play("zero")
	dial = to


func reload() -> void:
	if gun.doing != "" or gun.magazine == sheet.feed.rounds: return
	if game.state.bag.rounds <= 0:
		game.note("No rounds left. They can be made in the field kit.")
		return
	game.state.bag.rounds = gun.reload(game.state.bag.rounds)
	game.player.scoped = false
	game.cues.play("reload", game.player.eye())


func fire() -> void:
	var p: Node3D = game.player
	if gun.doing != "" or p.doing != "" or p.carrying: return
	if gun.count() == 0:
		game.cues.play("click", p.eye())
		reload()
		return
	if not gun.trigger():
		gun.work()
		return
	gun.work()
	kick.kick(sheet.load, sheet.body.mass, sheet.body.length, _rng.randf_range(-0.4, 0.4))
	game.view.jolt(0.35)
	var sight: Basis = game.view.global_basis
	var bore := (-sight.z).rotated(sight.x, elevation())
	var from: Vector3 = game.view.global_position - sight.y * float(sheet.body.sight)
	# Fired from the hip the group is a barn door.
	var spread: float = sheet.body.group if p.scoped else 45.0
	var shot := flight.fire(from, Flight.scatter(bore, spread, _rng), sheet.load, MASK)
	shot.muzzle = from + sight.x * 0.12 - sight.y * 0.05 - sight.z * 1.1
	game.state.tally.shots += 1
	game.cues.play("shot", shot.muzzle)
	game.fx.muzzle(shot.muzzle, -sight.z)
	game.fx.trace_begin(shot)
	var reach := from - sight.z * 700.0
	var hit: Dictionary = game.ray(from, reach, 1)
	game.watch.shot(from, hit.position if hit else reach)
	game.crowd.shot(from, hit.position if hit else from - sight.z * 120.0)


func tick(dt: float) -> void:
	_was = gun.doing
	gun.tick(dt)
	if _was == "bolt" and gun.doing == "": game.cues.play("bolt", game.player.eye())
	kick.tick(dt)
	flight.tick(dt, get_world_3d().direct_space_state)
	game.state.loaded = gun.count()


func _struck(shot: Dictionary, hit: Dictionary) -> void:
	var what: Node = hit.collider
	if what.has_meta("who"):
		var who: Node3D = what.get_meta("who")
		game.cues.play("impact_body", hit.position)
		game.fx.hit_body(hit.position, hit.direction)
		if who.up(): game.killed(who, hit.direction * 4.0, "shot")
		return
	var stuff: String = game.stuff_of(hit)
	game.fx.dust(hit.position, hit.normal, 1.0 if stuff in ["stone", "brick", "roof"] else 0.5)
	game.cues.play("impact", hit.position)
	game.watch.noise(hit.position, 26.0, "impact")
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
	on.muzzle = beyond
	game.fx.trace_begin(on)
	game.fx.dust(beyond, dir, 0.4)
