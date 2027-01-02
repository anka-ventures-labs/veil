extends Node3D
## The country round the walls that one can walk: heights a metre apart from
## city/country.py, drawn in squares that grow coarser with distance, and the
## same heights to stand on. world/ground.gd lays the town inside it, and
## nature/hills.gd everything beyond.

const Materials := preload("res://world/materials.gd")
const Mobile := preload("res://game/mobile.gd")
const FOLDER := "res://art/country/"
## As in city/country.py. Another place says its own: see of().
const REACH := Rect2(-448, -512, 1088, 960)
const TOWN := Rect2(-190, -210, 380, 420)
## For a place whose land runs through under its houses: a hole nobody meets.
const NOWHERE := Rect2(-100000, -100000, 16, 16)
const SIDE := 64
## Metres from the eye to a square up to which it is drawn every 1, 2 and 4 m.
const NEAR: Array[float] = [48.0, 150.0, 380.0]

var folder := FOLDER
## The rectangle one can walk, and in it the hole that the town's own ground fills.
var reach := REACH
var town := TOWN
var material: ShaderMaterial
## The same ground every four metres, for the field of open sky.
var coarse: ArrayMesh
var _high: PackedFloat32Array
var _wide := int(REACH.size.x) + 1
var _shader := "res://world/country.gdshader"
## What lies high and steep is rock, as a rule of the first country.
var _rocky := true
var _pieces: Array = []
var _levels: Array[ArrayMesh] = []
var _levels_wide: Array[ArrayMesh] = []
var _levels_tri: Array[ArrayMesh] = []
var _levels_huge: Array[ArrayMesh] = []
var _from := Vector3.INF
var _zoom := 1.0
var _near: Array[float] = [48.0, 150.0, 380.0]
var _base_near: Array[float] = [48.0, 150.0, 380.0]
var _shadow_dist := 110.0
static var _read := {}


static func clear_cache() -> void:
	_read.clear()


static func keep(folder_: String) -> void:
	for k: String in _read.keys():
		if k != folder_: _read.erase(k)


## Another land than the first: {folder, reach, town, shader}, boxes as x, z, width, depth.
func of(land: Dictionary) -> void:
	folder = land.folder
	reach = Rect2(land.reach[0], land.reach[1], land.reach[2], land.reach[3])
	town = Rect2(land.town[0], land.town[1], land.town[2], land.town[3]) if land.town else NOWHERE
	_shader = land.shader
	_rocky = folder == FOLDER
	_wide = int(reach.size.x) + 1


func build(drawn := true) -> void:
	if not _read.has(folder):
		var file := FileAccess.get_file_as_bytes(folder + "height.bin")
		_read[folder] = file.decompress(_wide * (int(reach.size.y) + 1) * 4, FileAccess.COMPRESSION_GZIP).to_float32_array()
	_high = _read[folder]
	_stand()
	if drawn: _draw()


## The ground's height over the streets. 0 inside the town and past the edge.
func height(x: float, z: float) -> float:
	var u := x - reach.position.x
	var v := z - reach.position.y
	if u < 0.0 or v < 0.0 or u >= reach.size.x or v >= reach.size.y or town.grow(-0.001).has_point(Vector2(x, z)): return 0.0
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var k := j * _wide + i
	var b := _high[k + 1]
	var c := _high[k + _wide]
	if u + v <= 1.0:
		var a := _high[k]
		return a + (b - a) * u + (c - a) * v
	var d := _high[k + _wide + 1]
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)


func has(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	return reach.has_point(q) and not town.has_point(q)


## What feet and bullets meet: stone, or earth.
func surface(p: Vector3) -> String:
	if p.y > height(p.x, p.z) + 1.2: return "stone"
	return "stone" if normal(p.x, p.z).y < 0.74 and _limestone(p) else "earth"


## The knoll by the kiln, the hill of graves and all that is low are loess.
func _limestone(p: Vector3) -> bool:
	return p.y > 14.0 and p.z < 40.0 if _rocky else p.y > 5.0


func normal(x: float, z: float, step := 1.0) -> Vector3:
	return Vector3(height(x - step, z) - height(x + step, z), 2.0 * step, height(x, z - step) - height(x, z + step)).normalized()


## Squares that no part of the town's ground fills.
func _squares() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for j in int(reach.size.y) / SIDE:
		for i in int(reach.size.x) / SIDE:
			if not town.grow(0.01).encloses(Rect2(reach.position + Vector2(i, j) * SIDE, Vector2(SIDE, SIDE))): out.append(Vector2i(i, j))
	return out


func _stand() -> void:
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.set_meta("stuff", "earth")
	add_child(body)
	for at in _squares():
		var map := PackedFloat32Array()
		for j in SIDE + 1:
			var k := (at.y * SIDE + j) * _wide + at.x * SIDE
			map.append_array(_high.slice(k, k + SIDE + 1))
		var corner := reach.position + Vector2(at) * SIDE
		if town.grow(-0.001).intersects(Rect2(corner, Vector2(SIDE, SIDE))):
			# What lies inside the town is a hole: its ground is the town's own.
			for j in SIDE + 1:
				for i in SIDE + 1:
					if town.grow(-0.5).has_point(corner + Vector2(i, j)): map[j * (SIDE + 1) + i] = NAN
		var shape := HeightMapShape3D.new()
		shape.map_width = SIDE + 1
		shape.map_depth = SIDE + 1
		shape.map_data = map
		var owner_ := body.create_shape_owner(body)
		body.shape_owner_add_shape(owner_, shape)
		body.shape_owner_set_transform(owner_, Transform3D(Basis.IDENTITY, Vector3(corner.x + SIDE * 0.5, 0, corner.y + SIDE * 0.5)))


func _draw() -> void:
	material = Materials.dress(load(_shader))
	var image := Image.create_from_data(_wide, int(reach.size.y) + 1, false, Image.FORMAT_RF, _high.to_byte_array())
	material.set_shader_parameter("heights", ImageTexture.create_from_image(image))
	for name: String in ["land", "cover", "dusk_a", "dusk_b"]: material.set_shader_parameter(name, load(folder + name + ".webp"))
	material.set_shader_parameter("corner", reach.position)
	material.set_shader_parameter("far_corner", reach.end)
	material.set_shader_parameter("town", Vector4(town.position.x, town.position.y, town.end.x, town.end.y))
	var lay := PackedFloat32Array()
	for name: String in ["rammed", "earth", "leaves", "rock", "path"]: lay.append(Materials.slice(name))
	material.set_shader_parameter("lay", lay)
	for step: int in [1, 2, 4, 8]: _levels.append(_square(step))
	var mobile := Mobile.on()
	if mobile:
		for step: int in [2, 4, 8, 16]: _levels_wide.append(_square(step, SIDE * 2))
		for step: int in [3, 6, 12, 24]: _levels_tri.append(_square(step, SIDE * 3))
		for step: int in [4, 8, 16, 16]: _levels_huge.append(_square(step, SIDE * 4))
	var nx := int(reach.size.x) / SIDE
	var nz := int(reach.size.y) / SIDE
	var used := {}
	if mobile:
		# Greedily merge 4x4 (256m) and 3x3 (192m) outer squares, then 2x2 (128m)
		# including town-border squares (_levels_wide[0] is step 2m), cutting 215 -> ~35 chunks.
		for mult: int in [4, 3, 2]:
			var span := SIDE * mult
			var sample_step := 16 if mult >= 3 else 8
			for j in range(0, nz - mult + 1):
				for i in range(0, nx - mult + 1):
					var clash := false
					for dj in mult:
						for di in mult:
							if used.has(Vector2i(i + di, j + dj)): clash = true; break
						if clash: break
					if clash: continue
					var corner := reach.position + Vector2(i, j) * SIDE
					var big := Rect2(corner, Vector2(span, span))
					if mult >= 3 and town.intersects(big): continue
					if town.encloses(big): continue
					for dj in mult:
						for di in mult: used[Vector2i(i + di, j + dj)] = true
					var node := MeshInstance3D.new()
					node.position = Vector3(corner.x, 0, corner.y)
					node.material_override = material
					node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
					var low := INF
					var top := -INF
					for jj in range(0, span + 1, sample_step):
						for ii in range(0, span + 1, sample_step):
							var h := _high[(j * SIDE + jj) * _wide + i * SIDE + ii]
							low = minf(low, h)
							top = maxf(top, h)
					node.custom_aabb = AABB(Vector3(0, low - 8.0, 0), Vector3(span, top - low + 14.0, span))
					add_child(node)
					_pieces.append([node, big, -1, big.intersects(town), true, mult])
	for at in _squares():
		if used.has(at): continue
		var corner := reach.position + Vector2(at) * SIDE
		var node := MeshInstance3D.new()
		node.position = Vector3(corner.x, 0, corner.y)
		node.material_override = material
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		var low := INF
		var top := -INF
		for j in range(0, SIDE + 1, 4):
			for i in range(0, SIDE + 1, 4):
				var h := _high[(at.y * SIDE + j) * _wide + at.x * SIDE + i]
				low = minf(low, h)
				top = maxf(top, h)
		node.custom_aabb = AABB(Vector3(0, low - 8.0, 0), Vector3(SIDE, top - low + 14.0, SIDE))
		add_child(node)
		var square := Rect2(corner, Vector2(SIDE, SIDE))
		_pieces.append([node, square, -1, square.intersects(town), true, 1])
	coarse = _outline()
	update(Vector3(0, 2, 0))


func set_quality(level: int, shadow_dist: float) -> void:
	_shadow_dist = shadow_dist
	const TIERS := [
		[32.0, 95.0, 240.0],
		[40.0, 125.0, 300.0],
		[48.0, 150.0, 380.0],
		[56.0, 180.0, 420.0],
	]
	const MOBILE_TIERS := [
		[18.0, 56.0, 140.0],
		[24.0, 75.0, 180.0],
		[34.0, 110.0, 260.0],
		[48.0, 150.0, 380.0],
	]
	_base_near.assign(MOBILE_TIERS[level] if Mobile.on() else TIERS[level])
	_near.assign(_base_near)
	_from = Vector3.INF


func set_adaptive(dist_mult: float) -> void:
	var m := clampf(dist_mult, 0.55, 1.0)
	_near = [maxf(12.0, _base_near[0] * m), maxf(36.0, _base_near[1] * m), maxf(95.0, _base_near[2] * m)]
	_from = Vector3.INF


## One square of ground: the eye's distance picks how fine.
func update(eye: Vector3) -> void:
	if eye.distance_squared_to(_from) < 16.0: return
	_from = eye
	var q := Vector2(eye.x, eye.z)
	var mobile := Mobile.on()
	for piece: Array in _pieces:
		var box: Rect2 = piece[1]
		var away := q.distance_to(q.clamp(box.position, box.end)) / _zoom
		var level := 3
		for k in 3:
			if away < _near[k]:
				level = k
				break
		# The town's edge lies on the grid of two metres and not on that of four.
		var mult: int = int(piece[5]) if piece.size() > 5 else 1
		if piece[3]: level = 0 if mult >= 2 else mini(level, 1)
		var want_shadow := (not mobile) and level <= 1 and away < _shadow_dist
		if level == piece[2] and want_shadow == piece[4]: continue
		var node := piece[0] as MeshInstance3D
		if level != piece[2]:
			piece[2] = level
			node.mesh = _levels_huge[level] if mult == 4 else (_levels_tri[level] if mult == 3 else (_levels_wide[level] if mult == 2 else _levels[level]))
		if want_shadow != piece[4]:
			piece[4] = want_shadow
			if node.has_meta("web_hidden"):
				web_visibility(node, false, want_shadow)
			else:
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if want_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func zoom(factor: float) -> void:
	_zoom = factor
	_from = Vector3.INF


## A hill behind the eye can still shadow a street. Preserve its current
## shadow LOD independently of the colour pass, including while zooming.
static func web_visibility(node: GeometryInstance3D, shown: bool, casts: bool) -> void:
	if shown: node.remove_meta("web_hidden")
	else: node.set_meta("web_hidden", true)
	node.visible = shown or casts
	if casts:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shown else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	else:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Register terrain chunks with the Web visibility mask.
func add_static_batches(visuals: Array[GeometryInstance3D]) -> void:
	for piece: Array in _pieces:
		visuals.append(piece[0] as GeometryInstance3D)


## A flat square with a hem that hangs down behind its edges, where a finer
## neighbour would show a crack.
func _square(step: int, extent := SIDE) -> ArrayMesh:
	var n := extent / step
	var points := PackedVector3Array()
	var index := PackedInt32Array()
	for j in n + 1:
		for i in n + 1: points.append(Vector3(i, 0, j) * step)
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			index.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
	for side in 4:
		var first := points.size()
		for i in n + 1:
			var p: Vector3 = [Vector3(i, 0, 0), Vector3(n, 0, i), Vector3(n - i, 0, n), Vector3(0, 0, n - i)][side] * step
			points.append(p)
			points.append(p - Vector3(0, step * 0.8 + 0.2, 0))
		for i in n:
			var a := first + i * 2
			index.append_array([a, a + 1, a + 2, a + 2, a + 1, a + 3])
	var up := PackedVector3Array()
	up.resize(points.size())
	up.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = up
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _outline() -> ArrayMesh:
	var step := 4
	var n := int(reach.size.x) / step + 1
	var m := int(reach.size.y) / step + 1
	var points := PackedVector3Array()
	var index := PackedInt32Array()
	var inside := town.grow(-3.0)
	for j in m:
		for i in n: points.append(Vector3(reach.position.x + i * step, _high[j * step * _wide + i * step], reach.position.y + j * step))
	for j in m - 1:
		for i in n - 1:
			var a := j * n + i
			if inside.has_point(Vector2(points[a].x, points[a].z)) and inside.has_point(Vector2(points[a + n + 1].x, points[a + n + 1].z)): continue
			index.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Roads and footpaths: name -> {half, points: [[x, y, z] ...]}.
func ways() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(folder + "ways.json"))


## The farmhouse is a room too small for the map, behind a door too narrow for
## it: this is its free floor.
static func rooms(plan: Dictionary, map: RID) -> Array[RID]:
	var out: Array[RID] = []
	for b: Dictionary in plan.buildings:
		if b.type != "farmhouse": continue
		var at := Transform3D(Basis(Vector3.UP, b.yaw), Vector3(b.at[0], b.at[1] + 0.3, b.at[2]))
		var floor_ := NavigationMesh.new()
		floor_.cell_size = 0.2
		floor_.cell_height = 0.2
		# A neck in the doorway comes within reach of the yard's map; the rest does not.
		floor_.vertices = PackedVector3Array([Vector3(-1.9, 0, -1.0), Vector3(1.7, 0, -1.0), Vector3(1.7, 0, 1.6), Vector3(0.5, 0, 1.6), Vector3(-0.2, 0, 1.6), Vector3(-1.9, 0, 1.6), Vector3(0.5, 0, 2.2), Vector3(-0.2, 0, 2.2)])
		floor_.add_polygon(PackedInt32Array([0, 1, 2, 3, 4, 5]))
		floor_.add_polygon(PackedInt32Array([4, 3, 6, 7]))
		var region := NavigationServer3D.region_create()
		NavigationServer3D.region_set_use_async_iterations(region, false)
		NavigationServer3D.region_set_map(region, map)
		NavigationServer3D.region_set_transform(region, at)
		NavigationServer3D.region_set_navigation_mesh(region, floor_)
		out.append(region)
	return out


## Every triangle of a rectangle, for a town that stands on this ground.
func around(box: Rect2) -> PackedVector3Array:
	var out := PackedVector3Array()
	var a := Vector2i((box.position - reach.position).floor())
	var b := Vector2i((box.end - reach.position).ceil())
	for j in range(maxi(0, a.y), mini(b.y, int(reach.size.y))):
		for i in range(maxi(0, a.x), mini(b.x, int(reach.size.x))):
			var q := j * _wide + i
			var x := reach.position.x + i
			var z := reach.position.y + j
			var u := Vector3(x + 1, _high[q + 1], z)
			var v := Vector3(x, _high[q + _wide], z + 1)
			out.append_array([Vector3(x, _high[q], z), u, v, u, Vector3(x + 1, _high[q + _wide + 1], z + 1), v])
	return out


## Every triangle near a way, for navigation: `road` metres about a road and
## `path` about a footpath.
func faces(road := 40.0, path := 20.0) -> PackedVector3Array:
	var wide := {}
	var each := ways()
	for name: String in each:
		var r := ceili((road if each[name].half > 1.0 else path) / 8.0)
		var done := {}
		for p: Array in each[name].points:
			var at := Vector2i(floori(p[0] / 8.0), floori(p[2] / 8.0))
			if done.has(at): continue
			done[at] = true
			for a in range(-r, r + 1):
				for b in range(-r, r + 1):
					if a * a + b * b <= r * r: wide[at + Vector2i(a, b)] = true
	var out := PackedVector3Array()
	var n := int(reach.size.x)
	var m := int(reach.size.y)
	out.resize(n * m * 6)
	var k := 0
	var inside := town.grow(-0.01)
	for j in m:
		var z := reach.position.y + j
		for i in n:
			var x := reach.position.x + i
			if inside.intersects(Rect2(x, z, 1, 1)) or not wide.has(Vector2i(floori(x / 8.0), floori(z / 8.0))): continue
			var q := j * _wide + i
			var b := Vector3(x + 1, _high[q + 1], z)
			var c := Vector3(x, _high[q + _wide], z + 1)
			out[k] = Vector3(x, _high[q], z)
			out[k + 1] = b
			out[k + 2] = c
			out[k + 3] = b
			out[k + 4] = Vector3(x + 1, _high[q + _wide + 1], z + 1)
			out[k + 5] = c
			k += 6
	out.resize(k)
	return out

