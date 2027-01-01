extends Node3D
## A sheet out of Cao's vault: rice paper that will not lie quite flat, its columns,
## and across the totals the same hooked red stroke. Origin in its middle, x to
## the right of what is written, z down the column, y out of the page.
const Props := preload("res://game/sets/props.gd")
const WIDE := .262
const TALL := .342
const FORD := preload("res://game/sets/same_seal.svg")
const PAY := preload("res://game/sets/imperial_pay.svg")
const GRAIN := preload("res://game/sets/grain_empty.svg")
const STORE := preload("res://game/sets/grain_actual.svg")
## How much of the lamp comes through it.
var glow := 0.0:
	set(value):
		glow = value
		if _paper: _paper.emission_energy_multiplier = value
var _paper: StandardMaterial3D
var _curl := .004


## `words` is the sheet, `own` what stands in its right half instead.
func setup(words: Texture2D, own: Texture2D = null, tint := "d9bd8e", curl := .004, seed_ := 1) -> Node3D:
	_curl = curl
	_paper = StandardMaterial3D.new()
	_paper.albedo_color = Color(tint)
	_paper.roughness = .94
	_paper.metallic_specular = .12
	_paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paper.emission_enabled = true
	_paper.emission = Color("ff9f48")
	_paper.emission_energy_multiplier = 0.0
	_layer(Rect2(0, 0, 1, 1), 0.0, _paper, seed_)
	if own == null:
		_layer(Rect2(0, 0, 1, 1), .0005, _ink(words), seed_)
		return self
	# Each is cut between two of its columns; the rules go on over the gap.
	for part: Rect2 in [Rect2(0, 0, .5, 1), Rect2(.5, 0, .095, .06), Rect2(.5, .625, .5, .375)]: _layer(part, .0005, _ink(words), seed_)
	_layer(Rect2(.595, 0, .405, .622), .0005, _ink(own), seed_)
	return self


func _ink(words: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = words
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = .8
	m.metallic_specular = .2
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _rise(u: float, v: float, seed_: int) -> float:
	var x := u * 2.0 - 1.0
	var z := v * 2.0 - 1.0
	return _curl * (pow(absf(x), 3.0) * (.6 + .4 * sin(seed_ * 2.1)) + pow(absf(z), 4.0) * .7 + .22 * sin(u * 7.0 + seed_) * cos(v * 5.0 + seed_ * 1.7)) + .0006


func _layer(part: Rect2, over: float, paint: Material, seed_: int) -> void:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 14
	for i in n + 1:
		for j in n + 1:
			var uv := part.position + part.size * Vector2(float(i) / n, float(j) / n)
			t.set_uv(uv)
			t.add_vertex(Vector3((uv.x - .5) * WIDE, _rise(uv.x, uv.y, seed_) + over, (uv.y - .5) * TALL))
	for i in n:
		for j in n:
			var k := i * (n + 1) + j
			for q: int in [k, k + n + 1, k + 1, k + 1, k + n + 1, k + n + 2]: t.add_index(q)
	t.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = t.commit()
	m.material_override = paint
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if over > 0.0: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## Lies or is held at `where`, its face to `out`, the foot of its columns to `down`.
func rest(where: Vector3, out := Vector3.UP, down := Vector3.BACK) -> void:
	var y := out.normalized()
	var z := down.slide(y).normalized()
	global_transform = Transform3D(Basis(y.cross(z), y, z), where)


## A place on it, by shares of its width and height.
func spot(u: float, v: float) -> Vector3:
	return global_transform * Vector3((u - .5) * WIDE, .001, (v - .5) * TALL)
