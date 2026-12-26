extends Node3D
## Level ground with the canal, the moat and the pond cut out of it, one
## collision body, and the still water that fills them.

const Materials := preload("res://world/materials.gd")
const BED := -2.6
const WATER := -1.1
## Of the first city. Another place hands its own to of().
const REACH := Rect2(-190, -210, 380, 420)
# x0, z0, x1, z1 and the run of the bank: 0 is an upright wall.
const CUTS := [
	[-153.0, 84.0, 153.0, 96.0, 0.0],
	[-171.0, 84.0, -153.0, 96.0, 0.0], [153.0, 84.0, 171.0, 96.0, 0.0],
	# The moat, broken by causeways at the south and east gates.
	[-183.0, -202.0, -171.0, 202.0, 1.0], [171.0, -202.0, 183.0, -5.0, 1.0], [171.0, 5.0, 183.0, 202.0, 1.0],
	[-171.0, -202.0, 171.0, -190.0, 1.0], [-171.0, 190.0, -5.0, 202.0, 1.0], [5.0, 190.0, 171.0, 202.0, 1.0],
]

var material: ShaderMaterial
var water: ShaderMaterial
var mesh: ArrayMesh
var _cuts: Array
var _reach := REACH
var _own: Array = CUTS
var _cover := "res://art/ground/cover.png"
## Metres of ground that the picture of the paving covers, its middle at 0.
var _span := 400.0
## Still water past the edge of this ground, where the land goes on under it.
var _beyond: Array = []


## {reach: [x, z, width, depth], cuts, cover, span, beyond}, all or none.
func of(site: Dictionary) -> void:
	if site.is_empty(): return
	_reach = Rect2(site.reach[0], site.reach[1], site.reach[2], site.reach[3])
	_own = site.cuts
	_cover = site.cover
	_span = site.span
	_beyond = site.get("beyond", [])


func build(ponds: Array) -> void:
	_cuts = _own.duplicate()
	for p in ponds: _cuts.append([p[0], p[1], p[2], p[3], 1.2])
	mesh = _land()
	material = Materials.dress(preload("res://world/ground.gdshader"))
	material.set_shader_parameter("cover", load(_cover))
	material.set_shader_parameter("span", _span)
	var lay := PackedFloat32Array()
	for name in ["stone", "court", "alley", "rammed", "leaves", "earth"]: lay.append(Materials.slice(name))
	material.set_shader_parameter("lay", lay)
	var land := MeshInstance3D.new()
	land.mesh = mesh
	land.material_override = material
	land.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(land)
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.set_meta("stuff", "earth")
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)
	_water()


## Whether a point over the ground plan is over water.
func over_water(p: Vector3) -> bool:
	for c in _cuts:
		if p.x > c[0] and p.x < c[2] and p.z > c[1] and p.z < c[3]: return true
	return false


func _land() -> ArrayMesh:
	var xs := [_reach.position.x, _reach.end.x]
	var zs := [_reach.position.y, _reach.end.y]
	for c in _cuts:
		for x in [c[0], c[2]]: if not xs.has(x): xs.append(x)
		for z in [c[1], c[3]]: if not zs.has(z): zs.append(z)
	xs.sort()
	zs.sort()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		var n := (d - a).cross(b - a).normalized()
		for v in [a, b, c, a, c, d]:
			tool.set_normal(n)
			tool.add_vertex(v)
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			var m := Vector3((xs[i] + xs[i + 1]) * 0.5, 0, (zs[j] + zs[j + 1]) * 0.5)
			var y := 0.0
			if over_water(m): y = BED
			quad.call(Vector3(xs[i], y, zs[j]), Vector3(xs[i + 1], y, zs[j]), Vector3(xs[i + 1], y, zs[j + 1]), Vector3(xs[i], y, zs[j + 1]))
			if y == 0.0: continue
			# A bank on every side that meets dry land.
			for side in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
				var k: int = i + side[0]
				var l: int = j + side[1]
				if k < 0 or l < 0 or k >= xs.size() - 1 or l >= zs.size() - 1: continue
				var n := Vector3((xs[k] + xs[k + 1]) * 0.5, 0, (zs[l] + zs[l + 1]) * 0.5)
				if over_water(n): continue
				var run := _bank(m)
				var out := Vector3(side[0], 0, side[1])
				var a := Vector3(xs[i] if side[0] < 0 else xs[i + 1], 0, zs[j] if side[1] < 0 else zs[j + 1])
				var b := a
				if side[0]: b.z = zs[j + 1]
				else: b.x = xs[i + 1]
				if side[0]: a.z = zs[j]
				else: a.x = xs[i]
				var foot := -out * run * 2.6 + Vector3(0, BED, 0)
				if side[0] < 0 or side[1] > 0: quad.call(b, a, a + foot, b + foot)
				else: quad.call(a, b, b + foot, a + foot)
	return tool.commit()


func _bank(p: Vector3) -> float:
	for c in _cuts:
		if p.x > c[0] and p.x < c[2] and p.z > c[1] and p.z < c[3]: return c[4]
	return 0.0


func _water() -> void:
	water = ShaderMaterial.new()
	water.shader = preload("res://world/water.gdshader")
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.02
	noise.fractal_octaves = 4
	var ripples := NoiseTexture2D.new()
	ripples.width = 256
	ripples.height = 256
	ripples.seamless = true
	ripples.as_normal_map = true
	ripples.bump_strength = 6.0
	ripples.generate_mipmaps = true
	ripples.noise = noise
	water.set_shader_parameter("ripples", ripples)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in _cuts + _beyond:
		var a := Vector3(c[0], WATER, c[1])
		var b := Vector3(c[2], WATER, c[1])
		var d := Vector3(c[2], WATER, c[3])
		var e := Vector3(c[0], WATER, c[3])
		for v in [a, b, d, a, d, e]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(v)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = water
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
