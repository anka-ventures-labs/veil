extends Node3D
## The harbour clerk's book: every name in Yunjing stands in it, those struck out
## in red are not seen again, and one line is still empty. Two open pages on a
## board; x to the writer's right, z toward him, y out of the page.
const Props := preload("res://game/sets/props.gd")
const FORD := preload("res://game/sets/same_seal.svg")
const CART := preload("res://game/sets/xu_cart.svg")
const STORE := preload("res://game/sets/grain_actual.svg")
const GRAIN := preload("res://game/sets/grain_empty.svg")
const BACK := preload("res://game/sets/refund.svg")
## One sign each, cut out of the papers of the story: which one, and its middle in it.
const SIGNS := {
	"xu": [CART, .502, .098], "che": [CART, .144, .100], "gu": [CART, .322, .100], "shi": [FORD, .870, .110], "mi": [GRAIN, .507, .100], "mai": [STORE, .503, .094],
	"jia": [CART, .500, .191], "fu": [CART, .142, .198], "men": [CART, .864, .193], "dong": [CART, .867, .098], "chun": [BACK, .855, .170], "winter": [GRAIN, .680, .198],
	"qi": [CART, .689, .287], "ten": [CART, .687, .190], "two": [CART, .320, .287], "three": [STORE, .503, .193], "nine": [STORE, .680, .202], "bai": [STORE, .680, .490], "four": [STORE, .503, .493], "self": [GRAIN, .148, .198]}
const NAMES := [["xu", "qi"], ["shi", "chun"], ["mai", "three"], ["che", "fu"], ["mi", "nine"], ["gu", "men"], ["xu", "jia", "ten"], ["shi", "winter"], ["mi", "bai"], ["mai", "self"]]
const STRUCK := [1, 3, 4, 7]
const PITCH := .0262
const SIGN := .0205
## The line that is empty, the one that is written and the one that is struck out while we look on.
const EMPTY := 11
const WRITTEN := 10
const GONE := 6
var _fresh: Array[MeshInstance3D] = []
var _red: MeshInstance3D
var _blot: MeshInstance3D
var _paint := {}


func _init() -> void:
	var p := Props.new()
	p.of = "wood"
	p.box(Vector3(.362, .008, .262), Vector3(0, -.016, 0), "3c2416")
	p.of = "paper"
	for s: float in [-1., 1.]:
		for i in 7: p.box(Vector3(.166 - .0006 * i, .0016, .240), Vector3(s * (.0835 - .0003 * i), -.0112 + .0016 * i, 0), "d9c298" if i % 2 else "b9986a")
	p.of = "cloth"
	p.box(Vector3(.344, .002, .248), Vector3(0, -.0122, 0), "1d3442")
	p.of = "paper"
	# Ruled in red, as an office has it.
	for s: float in [-1., 1.]:
		p.box(Vector3(.164, .0003, .0009), Vector3(s * .0835, -.0005, -.104), "a8553a")
		p.box(Vector3(.164, .0003, .0009), Vector3(s * .0835, -.0005, .106), "a8553a")
		for i in 7: p.box(Vector3(.0005, .0003, .210), Vector3(s * .0835 + (i - 3) * PITCH, -.0005, .001), "b46a48")
	p.build(self)
	for i in NAMES.size():
		_name_(i, NAMES[i], 0)
		if i in STRUCK: _strike(line(i), .060 if NAMES[i].size() < 3 else .078).show()
	# What he writes now: a passenger of the ship before this one.
	_fresh = _name_(WRITTEN, ["che", "three"], 1)
	for m in _fresh: m.hide()
	_red = _strike(line(GONE), .078)
	_red.hide()
	var b := Props.new()
	for i in 9:
		var a := i * 2.4
		b.cone(Vector3(.0042 * sin(a), 0, .0042 * cos(a)), Vector3(.0042 * sin(a), .0003, .0042 * cos(a)), .0036 + .0016 * sin(i * 1.7), "14110f", 1., 16)
	b.cone(Vector3.ZERO, Vector3.UP * .0004, .0062, "14110f", 1., 24)
	_blot = b.build(self, line(EMPTY) + Vector3(0, .0004, -.030))
	_blot.hide()


## The head of a line: the first is at the right edge, as such a book is written.
func line(i: int) -> Vector3:
	var s := 1.0 if i < 6 else -1.0
	return Vector3(s * .0835 + (2.5 - i % 6) * PITCH, 0, -.088)


func _name_(i: int, signs: Array, seed_: int) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for j in signs.size():
		var c: Array = SIGNS[signs[j]]
		var q := QuadMesh.new()
		q.size = Vector2.ONE * SIGN * 1.12
		q.orientation = PlaneMesh.FACE_Y
		var m := MeshInstance3D.new()
		m.mesh = q
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = c[0]
		paint.albedo_color = Color(.55, .5, .5)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.roughness = .75
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var half := Vector2(.060, .060 * 262.0 / 342.0)
		paint.uv1_scale = Vector3(half.x * 2, half.y * 2, 1)
		paint.uv1_offset = Vector3(float(c[1]) - half.x, float(c[2]) - half.y, 0)
		m.material_override = paint
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = line(i) + Vector3(.0006 * sin(i * 3.0 + j), .0002, j * SIGN * 1.16)
		m.rotation.y = .05 * sin(i * 2.0 + j + seed_)
		add_child(m)
		out.append(m)
	return out


## A red line through a name, thick where the brush was set down.
func _strike(top: Vector3, long: float) -> MeshInstance3D:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 24
	for i in n + 1:
		var k := float(i) / n
		var w := .0026 * (1.0 - .55 * k) * (1.0 + .25 * sin(k * 19.0)) * smoothstep(0.0, .05, k + .02)
		for s: float in [-1., 1.]:
			t.set_normal(Vector3.UP)
			t.add_vertex(Vector3(s * w + .0022 * sin(k * 3.4), 0, k * long))
	for i in n: for q: int in [0, 1, 2, 1, 3, 2]: t.add_index(i * 2 + q)
	var m := MeshInstance3D.new()
	m.mesh = t.commit()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("b0190d")
	paint.roughness = .55
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = paint
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.position = top + Vector3(0, .0006, -SIGN * .6)
	return m


## How many signs of the name he writes are there; how far the red line has come; the blot.
func show_as(signs: int, red: float, blot: float) -> void:
	for i in _fresh.size(): _fresh[i].visible = i < signs
	_red.visible = red > .01
	_red.scale.z = maxf(red, .01)
	_blot.visible = blot > .01
	_blot.scale = Vector3(maxf(blot, .01), 1, maxf(blot, .01))


func spot(local: Vector3) -> Vector3:
	return global_transform * local


func red_at(k: float) -> Vector3:
	return line(GONE) + Vector3(.002 * sin(k * 3.4), .0006, -SIGN * .6 + .078 * k)
