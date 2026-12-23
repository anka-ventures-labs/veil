extends Node3D
## The rifle in the hands, as the player sees it: where it sits, how it kicks,
## how it is carried while the bolt or the magazine is worked. Draws
## props/rifle.gd and people/arms.gd when they are there, and a plain rifle of
## boxes until then.

const RIFLE := "res://props/rifle.gd"
const ARMS := "res://people/arms.gd"
const REST := Vector3(0.17, -0.19, -0.42)

var game: Node3D
var model: Node3D
var arms: Node3D
var _sway := Vector2.ZERO
var _yaw := 0.0
var _pitch := 0.0


func _init(of: Node3D) -> void:
	game = of


func _ready() -> void:
	if DisplayServer.get_name() == "headless": return
	if ResourceLoader.exists(RIFLE):
		var script: GDScript = load(RIFLE)
		if script and script.can_instantiate(): model = script.create()
	if model == null: model = _plain()
	add_child(model)
	if ResourceLoader.exists(ARMS):
		var script: GDScript = load(ARMS)
		if script and script.can_instantiate():
			arms = script.create()
			add_child(arms)


func _physics_process(dt: float) -> void:
	if model == null: return
	var p: Node3D = game.player
	visible = p.armed and not p.scoped and not p.gone
	if not visible: return
	var gun: RefCounted = game.rifle.gun
	var kick: RefCounted = game.rifle.kick
	var turned := Vector2(wrapf(p.yaw - _yaw, -PI, PI), p.pitch - _pitch)
	_yaw = p.yaw
	_pitch = p.pitch
	# The weight of it lags a turn of the head.
	_sway = _sway.lerp((turned / maxf(dt, 0.001) * 0.012).limit_length(0.05), 1.0 - exp(-9.0 * dt))
	var tip := sin(gun.phase() * PI) if gun.doing == "reload" else 0.0
	var bolt := sin(gun.phase() * PI) if gun.doing == "bolt" else 0.0
	var walk: float = p.speed()
	var t := Time.get_ticks_msec() * 0.001
	position = REST + Vector3(sin(t * 4.6) * 0.004 * walk, absf(cos(t * 4.6)) * 0.004 * walk, kick.back) + Vector3(-0.07, 0.12, -0.02) * tip
	rotation = Vector3(kick.rise * 2.0 + tip * 0.22 + _sway.y - bolt * 0.02, _sway.x, tip * -0.55 + bolt * 0.09)
	if model.has_method("cycle"): model.cycle(gun.phase() if gun.doing == "bolt" else 0.0)
	if model.has_method("reload"): model.reload(gun.phase() if gun.doing == "reload" else 0.0)
	if arms and arms.has_method("follow"): arms.follow(model, gun.doing, gun.phase())


static func _plain() -> Node3D:
	var root := Node3D.new()
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("22252a")
	steel.roughness = 0.5
	steel.metallic = 0.6
	var stock := StandardMaterial3D.new()
	stock.albedo_color = Color("5d5648")
	stock.roughness = 0.85
	for part: Array in [[Vector3(0, 0, 0.02), Vector3(0.05, 0.065, 0.42), stock], [Vector3(0, -0.03, 0.3), Vector3(0.045, 0.12, 0.24), stock],
			[Vector3(0, -0.09, 0.08), Vector3(0.035, 0.12, 0.05), stock], [Vector3(0, 0.035, 0.0), Vector3(0.036, 0.036, 0.34), steel],
			[Vector3(0, 0.035, -0.46), Vector3(0.022, 0.022, 0.6), steel], [Vector3(0, 0.035, -0.84), Vector3(0.042, 0.042, 0.2), steel],
			[Vector3(0, 0.105, 0.02), Vector3(0.036, 0.036, 0.3), steel], [Vector3(0, 0.105, -0.14), Vector3(0.056, 0.056, 0.07), steel],
			[Vector3(0, -0.055, -0.06), Vector3(0.03, 0.08, 0.09), steel], [Vector3(0.045, 0.03, 0.1), Vector3(0.06, 0.014, 0.014), steel]]:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[1]
		box.material = part[2]
		m.mesh = box
		m.position = part[0]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)
	return root
