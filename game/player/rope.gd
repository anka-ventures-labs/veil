extends MeshInstance3D
## The climbing hook: it goes round at the end of a short line, flies up to the
## edge, bites, and its rope hangs there until he is up or down.

const SWING := 0.98
const FLY := 0.42
## Seconds that it stays when he has done with it.
const STAYS := 0.6
const TURNS := 2.6

var game: Node3D
## Where it holds, where the rope ends below, and the hand it comes from.
var _top := Vector3.ZERO
var _foot := Vector3.ZERO
var _time := -1.0
var _left := 0.0
var _from := Vector3.ZERO
var _bitten := false
var _hook := Node3D.new()
var _drawn := ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	mesh = _drawn
	var hemp := StandardMaterial3D.new()
	hemp.albedo_color = Color(0.36, 0.29, 0.19)
	hemp.roughness = 1.0
	hemp.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = hemp
	custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 5000, 8000))
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.16, 0.16, 0.17)
	iron.metallic = 0.9
	iron.roughness = 0.45
	# A shank and three claws.
	_rod(iron, Vector3.ZERO, Vector3(0, 0.16, 0), 0.010)
	for i in 3:
		var out := Vector3(1, 0, 0).rotated(Vector3.UP, i * TAU / 3.0)
		_rod(iron, Vector3(0, 0.16, 0), Vector3(0, 0.20, 0) + out * 0.07, 0.008)
		_rod(iron, Vector3(0, 0.20, 0) + out * 0.07, Vector3(0, 0.12, 0) + out * 0.115, 0.007)
	add_child(_hook)
	visible = false
	set_process(false)


func _rod(of: Material, a: Vector3, b: Vector3, thick: float) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = thick
	c.bottom_radius = thick
	c.height = a.distance_to(b)
	c.radial_segments = 6
	m.mesh = c
	m.material_override = of
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	m.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	_hook.add_child(m)


## Up: he swings and throws it. Down: it is hung on the edge he stands at.
func throw(top: Vector3, foot: Vector3, up: bool) -> void:
	_top = top
	_foot = foot
	_time = 0.0 if up else SWING + FLY
	_left = STAYS
	_bitten = not up
	visible = true
	set_process(true)


func _process(dt: float) -> void:
	_time += dt
	var p: Node3D = game.player
	var hand: Vector3 = p.person.limb("R Hand") if is_instance_valid(p.person) else p.chest()
	_drawn.clear_surfaces()
	if _time < SWING:
		# Round beside him, wider and faster until it goes.
		var k := _time / SWING
		var angle := TAU * TURNS * k * (0.6 + 0.4 * k)
		var side: Vector3 = -Basis(Vector3.UP, p.person.global_rotation.y).z
		var at := hand + (side * sin(angle) + Vector3.UP * -cos(angle)) * (0.45 + 0.35 * k)
		_hold(at, (at - hand).normalized())
		_from = at
		_line(hand, at, 0.0)
		return
	if _time < SWING + FLY:
		var k := (_time - SWING) / FLY
		var at := _from.lerp(_top, k) + Vector3.UP * sin(PI * k) * (0.5 + _from.distance_to(_top) * 0.08)
		_hold(at, (_top - _from).normalized())
		_line(hand, at, 0.35 * (1.0 - k))
		return
	if not _bitten:
		_bitten = true
		game.cues.play("bolt_hit", _top, 8.0)
		game.watch.noise(_top, 7.0, "climb")
	_hold(_top, Vector3.UP)
	_line(_top, _foot, 0.0)
	if p.doing in ["busy", "ladder", "step", "mantle"]: _left = STAYS
	else: _left -= dt
	if _left > 0.0: return
	visible = false
	set_process(false)


func _hold(at: Vector3, along: Vector3) -> void:
	var y := along
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	_hook.global_transform = Transform3D(Basis(x, y, x.cross(y)), at)


## A rope as a flat band that faces the eye, with some sag.
func _line(a: Vector3, b: Vector3, sag: float) -> void:
	var eye: Vector3 = game.view.global_position
	_drawn.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 13:
		var k := i / 12.0
		var at := a.lerp(b, k) - Vector3.UP * sag * sin(PI * k)
		var side := (b - a).cross(at - eye).normalized() * 0.011
		_drawn.surface_set_normal((eye - at).normalized())
		_drawn.surface_add_vertex(at - side)
		_drawn.surface_set_normal((eye - at).normalized())
		_drawn.surface_add_vertex(at + side)
	_drawn.surface_end()
