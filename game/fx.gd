extends Node3D
## Small things that show what happened: what a bullet throws up and the mark
## it leaves, the bent air behind it, cases, smoke and sparks. Impact, Wake,
## Cases and Burst are anka_world/weapons. Without a screen it draws nothing.

const Impact := preload("res://addons/anka_world/weapons/impact.gd")
const Wake := preload("res://addons/anka_world/weapons/wake.gd")
const Cases := preload("res://addons/anka_world/weapons/cases.gd")
const Burst := preload("res://addons/anka_world/weapons/burst.gd")
## The surface of the canals, world/ground.gd.
const WATER := -1.1

## What Lingzhou is built of, beside the engine's stone, wood, earth, water and
## cloth on a body. Grey clay for brick and tile: the engine's brick is red.
## Colours linear. All BY EYE, on the engine's own measures for plaster and stone.
const SURFACES := {
	"brick": {"like": "stone", "dust": {"size": 0.45, "wide": 0.45, "last": 1.6, "quick": 0.07, "dense": 0.6, "heavy": 0.013, "puffs": 7, "colour": [0.24, 0.235, 0.225]},
		"bits": [{"kind": "chip", "many": 16, "size": 0.015, "speed": 4.0, "cone": 62, "lean": 0.3, "drag": 0.5, "last": 5.0, "colour": [0.17, 0.17, 0.168]}],
		"mark": {"kind": "crater", "size": 0.026, "colour": [0.3, 0.295, 0.285]}},
	# A roof tile breaks into flat pieces.
	"tile": {"like": "stone", "dust": {"size": 0.3, "wide": 0.5, "last": 1.1, "quick": 0.06, "dense": 0.5, "heavy": 0.012, "puffs": 5, "colour": [0.17, 0.17, 0.172]},
		"bits": [{"kind": "shard", "many": 18, "size": 0.026, "speed": 3.8, "cone": 60, "lean": 0.25, "drag": 0.5, "last": 6.0, "colour": [0.085, 0.088, 0.092]},
			{"kind": "chip", "many": 10, "size": 0.01, "speed": 4.4, "cone": 60, "lean": 0.3, "drag": 0.6, "last": 5.0, "colour": [0.11, 0.112, 0.115]}],
		"mark": {"kind": "crater", "size": 0.034, "colour": [0.2, 0.2, 0.2]}, "loud": 74},
	"lattice": {"like": "wood"},
	"cloth": {"dust": {"size": 0.14, "wide": 0.6, "last": 0.6, "quick": 0.05, "dense": 0.22, "heavy": 0.0, "puffs": 3, "colour": [0.3, 0.27, 0.23]},
		"bits": [{"kind": "blade", "many": 6, "size": 0.011, "speed": 1.8, "cone": 60, "lean": 0.3, "drag": 5.0, "last": 1.6, "colour": [0.34, 0.3, 0.25]}],
		"mark": {"kind": "wood", "size": 0.013, "colour": [0.03, 0.026, 0.022]}, "loud": 58},
	"paper": {"dust": {"size": 0.1, "wide": 0.6, "last": 0.5, "quick": 0.05, "dense": 0.16, "heavy": 0.0, "puffs": 2, "colour": [0.62, 0.58, 0.48]},
		"bits": [{"kind": "blade", "many": 9, "size": 0.014, "speed": 1.6, "cone": 65, "lean": 0.35, "drag": 5.5, "last": 2.4, "colour": [0.7, 0.65, 0.53]}],
		"mark": {"kind": "wood", "size": 0.014, "colour": [0.02, 0.018, 0.014]}, "loud": 54},
	"straw": {"dust": {"size": 0.3, "wide": 0.5, "last": 1.2, "quick": 0.08, "dense": 0.3, "heavy": 0.01, "puffs": 4, "colour": [0.42, 0.33, 0.18]},
		"bits": [{"kind": "blade", "many": 22, "size": 0.05, "speed": 2.6, "cone": 55, "lean": 0.3, "drag": 3.5, "last": 3.0, "colour": [0.5, 0.37, 0.16]}], "loud": 60},
	"leaves": {"like": "earth", "bits": [{"kind": "blade", "many": 14, "size": 0.05, "speed": 3.0, "cone": 50, "lean": 0.3, "drag": 3.6, "last": 4.0, "colour": [0.17, 0.09, 0.035]},
		{"kind": "clod", "many": 9, "size": 0.016, "speed": 4.6, "cone": 38, "lean": 0.45, "drag": 0.5, "last": 5.0, "colour": [0.07, 0.045, 0.026]}]},
	"snow": {"like": "earth", "dust": {"size": 0.65, "wide": 0.35, "last": 2.0, "quick": 0.09, "dense": 0.72, "heavy": 0.03, "puffs": 9, "colour": [0.72, 0.75, 0.8]},
		"bits": [{"kind": "clod", "many": 14, "size": 0.014, "speed": 4.2, "cone": 40, "lean": 0.4, "drag": 1.4, "last": 2.0, "colour": [0.8, 0.83, 0.88]}],
		"mark": {"kind": "earth", "size": 0.06, "colour": [0.5, 0.53, 0.58]}},
}
## Other names the world uses.
const CALLED := {"roof": "tile", "body": "cloth_body", "thatch": "straw", "hay": "straw", "gravel": "earth", "rock": "stone", "plank": "wood", "ice": "stone", "iron": "steel"}
## What a thunder charge looks like. Black powder: white-grey smoke, a dull
## flash. The shape of the numbers is that of anka_world's grenades. BY EYE.
const THUNDER := {"flash": 2.0, "light": {"energy": 16.0, "range": 26.0, "time": 0.14, "colour": [1.0, 0.7, 0.4]}, "fireball": {"size": 1.3, "time": 0.16},
	"dust": {"high": 3.2, "wide": 3.4, "last": 4.0, "puffs": 22},
	"smoke": {"volume": 40.0, "pour": 0.2, "last": 7.0, "rise": 0.6, "dense": 0.7, "colour": [0.42, 0.41, 0.39], "puffs": 26}}

signal cased(at: Vector3)

var quiet := false
var bloody := true
var impact: Node3D
var wake: Node3D
var _brass := {}
var _pool: Array[CPUParticles3D] = []
var _next := 0
static var _puff_tex: GradientTexture2D
static var _quad_lit: QuadMesh
static var _quad_glow: QuadMesh


static func _ensure_quads() -> void:
	if _quad_lit != null: return
	_puff_tex = _puff()
	var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var m_lit := StandardMaterial3D.new()
	m_lit.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# Without this every speck is a metre across.
	m_lit.billboard_keep_scale = true
	m_lit.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_lit.vertex_color_use_as_albedo = true
	m_lit.albedo_texture = _puff_tex
	m_lit.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	if not compat:
		m_lit.proximity_fade_enabled = true
		m_lit.proximity_fade_distance = 0.3
	_quad_lit = QuadMesh.new()
	_quad_lit.material = m_lit
	var m_glow := m_lit.duplicate() as StandardMaterial3D
	m_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_quad_glow = QuadMesh.new()
	_quad_glow.material = m_glow


func _ready() -> void:
	quiet = DisplayServer.get_name() == "headless"
	Impact.prepare()
	impact = Impact.new()
	impact.surfaces.merge(SURFACES.duplicate(true), true)
	impact.ground = 1
	add_child(impact)
	# A paused game holds its dust in the air too.
	impact.set_process(false)
	wake = Wake.new()
	add_child(wake)
	if quiet: return
	_ensure_quads()
	for i in 14:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.mesh = _quad_lit
		var ramp := Gradient.new()
		ramp.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		p.color_ramp = ramp
		add_child(p)
		_pool.append(p)


static func _puff() -> GradientTexture2D:
	var t := GradientTexture2D.new()
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.gradient = Gradient.new()
	t.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	t.width = 64
	t.height = 64
	return t


func _burst(at: Vector3, way: Vector3, count: int, size: float, life: float, speed: float, color: Color, fall: float, spread := 35.0, glow := false) -> void:
	if quiet: return
	var p := _pool[_next % _pool.size()]
	_next += 1
	p.global_position = at
	p.amount = count
	p.lifetime = life
	p.explosiveness = 0.95
	p.direction = way
	p.spread = spread
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -fall, 0)
	p.damping_min = speed * 0.8
	p.damping_max = speed * 1.4
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size * 1.4
	p.color = color
	var ramp := p.color_ramp
	ramp.set_color(0, color)
	ramp.set_color(1, Color(color, 0.0))
	var want_mesh := _quad_glow if glow else _quad_lit
	if p.mesh != want_mesh: p.mesh = want_mesh
	p.restart()


func dust(at: Vector3, normal: Vector3, much: float) -> void:
	_burst(at, normal, int(14 * much) + 4, 0.22 * much, 1.1, 2.6, Color(0.55, 0.5, 0.44, 0.5), 0.6)


func hit_body(at: Vector3, way: Vector3) -> void:
	_burst(at, way, 8, 0.07, 0.5, 2.4, Color(0.24, 0.03, 0.02, 0.8), 7.0, 25.0)


## Where a blow lands: a flash as short as a blink, drops that fly on the way of
## it, and for a heavy one dust shaken out of the coat.
func impact_at(at: Vector3, way: Vector3, much: float) -> void:
	_burst(at, way, 1, 0.42 * much, 0.075, 0.01, Color(1.0, 0.95, 0.82, 0.95), 0.0, 1.0, true)
	_burst(at, (way + Vector3.UP * 0.5).normalized(), int(9 * much), 0.018, 0.4, 4.2 * much, Color(0.95, 0.93, 0.88, 0.8), 9.0, 34.0)
	if much > 1.0: dust(at, way, 0.5 * much)


## A blade's or a bolt's. Can be turned off.
func blood(at: Vector3, way: Vector3, much: float) -> void:
	if not bloody: return
	_burst(at, (way * 0.4 + Vector3.UP * 0.5).normalized(), int(26 * much), 0.022 * much + 0.022, 0.6, 2.6, Color(0.42, 0.02, 0.015, 1.0), 9.0, 38.0)
	_burst(at, way, int(6 * much), 0.12 * much, 0.35, 0.8, Color(0.36, 0.03, 0.02, 0.5), 1.0, 60.0)


func spark(at: Vector3, much: float) -> void:
	_burst(at, Vector3.UP, 12, 0.05 * much + 0.02, 0.35, 5.0, Color(1.0, 0.72, 0.36), 6.0, 90.0, true)


func muzzle(at: Vector3, way: Vector3) -> void:
	# What a silencer lets out: a little grey, gone at once.
	_burst(at, way, 5, 0.09, 0.35, 5.0, Color(0.62, 0.63, 0.65, 0.09), -0.3, 9.0)


## Where a bullet lands, or comes out. `hit` as Flight gives it, `stuff` what
## the thing is made of, and `under` what the ground is there. Returns the name
## of the surface it was.
func struck(hit: Dictionary, stuff: String, under := "") -> String:
	# The ground is one body, but paved, planted or under water by place.
	if stuff == "earth" and under in ["water", "stone", "leaves", "snow", "gravel", "straw"]: stuff = under
	var at: Vector3 = hit.position
	var normal: Vector3 = hit.normal
	if stuff == "water" and hit.direction.y < -0.01:
		at -= hit.direction * ((WATER - at.y) / -hit.direction.y)
		normal = Vector3.UP
	var look: String = CALLED.get(stuff, stuff)
	impact.strike(at, normal, hit.direction, hit.energy, look if impact.surfaces.has(look) else "brick", hit.collider)
	return stuff


## The air behind a bullet, seen from behind the gun.
func follow(shot: Dictionary) -> void:
	wake.follow(shot)


## A case out of the port of a gun. It lies where it lands.
func brass(id: String, sheet: Dictionary, port: Transform3D, _live: bool) -> void:
	if not _brass.has(id):
		var c := Cases.new(sheet.case, 40)
		c.mask = 1
		if sheet.moves.has("eject"): c.away = Vector3(sheet.moves.eject[0], sheet.moves.eject[1], sheet.moves.eject[2])
		c.landed.connect(_landed)
		add_child(c)
		_brass[id] = c
	_brass[id].throw(port)


func _landed(at: Vector3, speed: float) -> void:
	if speed > 1.0: cased.emit(at)


func blast(at: Vector3) -> void:
	_burst(at, Vector3.UP, 26, 0.24, 0.4, 16.0, Color(1.0, 0.75, 0.4), 6.0, 90.0, true)
	impact.strike(at, Vector3.UP, Vector3.DOWN, 20000.0, "earth")
	if quiet: return
	var b := Burst.new(THUNDER)
	add_child(b)
	b.go(at, Vector3.UP)


func tick(dt: float, _eye: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	for id: String in _brass: _brass[id].tick(dt, space)
	impact.tick(dt)
	wake.tick(dt, get_viewport().get_camera_3d())
