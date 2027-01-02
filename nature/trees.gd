extends RefCounted
## Trees and low plants.
##   Trees.make("pine", 1)             one tree with its levels of detail
##   Trees.scatter(parent, records)    a townful, grouped into MultiMeshes
##   Trees.drift(count)                dead leaves that the wind moves
## Records: {kind, at: Vector3} and optionally variant, yaw (radians), scale.
## Kinds are Trees.species() and the keys of PLANTS.

const FOLDER := "res://art/nature/"
const Mobile := preload("res://game/mobile.gd")
## Metres over which the near mesh gives way to the middle one, and that to
## the photograph.
const NEAR := Vector2(24.0, 32.0)
const MIDDLE := Vector2(90.0, 115.0)
const PHONE_NEAR := Vector2(18.0, 26.0)
const PHONE_MIDDLE := Vector2(36.0, 48.0)
const PHONE_WOOD_MIDDLE := Vector2(26.0, 36.0)
## How far shadows of crowns are drawn, and low plants.
const SHADE := 120.0
const LOW := Vector2(46.0, 62.0)
const CELL := 48.0
const CELL_MID := 80.0
const CELL_PLANT := 64.0
## In a wood one tree hides the next, so each gives way sooner. Levels of
## detail for it have names of their own, "near_wood" and so on.
const WOOD_NEAR := Vector2(13.0, 18.0)
const WOOD_MIDDLE := Vector2(52.0, 68.0)
const WOOD_SHADE := 75.0
const WOOD_DULL := Vector3(0.62, 0.60, 0.66)
## And their photographs, which come out darker than the trees.
const WOOD_TONE := 1.25
## How bright a photograph is drawn: it has no shadows of its own, so darker
## than the leaves were, but thin leaves still glow.
const TONE := {"ginkgo": 1.15, "willow": 1.0, "pine": 0.85, "juniper": 0.85, "bamboo": 0.85}

## Upright: cards standing in a star, [sprig, scale] by turns. Flat: one
## card lying on the ground, or on a wall when the record's up is its normal.
const PLANTS := {
	"grass": {"cards": [["grass_a", 1.0], ["grass_a", 0.85], ["grass_b", 0.9]]},
	"grass_low": {"cards": [["grass_c", 1.0], ["grass_c", 0.8], ["grass_b", 0.6]]},
	"weed": {"cards": [["weed_a", 1.0], ["weed_a", 0.85], ["grass_c", 0.8]]},
	"rosette": {"flat": "weed_b", "lift": 0.012},
	"reed": {"cards": [["reed", 1.0], ["reed", 0.92], ["reed", 1.05], ["grass_a", 1.5]], "spread": 0.18, "far": 3.0},
	"creeper": {"flat": "creeper_a", "lift": 0.02, "far": 1.6},
	"creeper_red": {"flat": "creeper_b", "lift": 0.02, "far": 1.6},
	"carpet_ginkgo": {"flat": "carpet_ginkgo", "lift": 0.006, "far": 1.6},
	"carpet_brown": {"flat": "carpet_brown", "lift": 0.006},
	"carpet_thin": {"flat": "carpet_thin", "lift": 0.006},
}

static var _table: Dictionary
static var _sprigs: Dictionary
static var _materials := {}
static var _meshes := {}
static var _binders: Array[Callable] = []
static var _zoom := 1.0
static var _samples := 1
static var _part := 0.0
## Nodes with a range, so that a scope can widen it: WeakRef -> metres.
static var _ranged: Array = []


# -- what there is ------------------------------------------------------------

## art/nature/trees.json: name -> height, spread, girth of the stem, triangles.
static func table() -> Dictionary:
	if _table.is_empty():
		_table = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "trees.json"))
	return _table

static func species() -> PackedStringArray:
	var out := PackedStringArray()
	for each: String in table():
		var name := each.get_slice("_", 0)
		if not name in out: out.append(name)
	return out

static func variants(kind: String) -> int:
	var n := 0
	while table().has("%s_%d" % [kind, n + 1]): n += 1
	return n

static func key(kind: String, variant: int) -> String:
	return "%s_%d" % [kind, posmod(variant - 1, maxi(variants(kind), 1)) + 1]

static func row(kind: String, variant := 1) -> Dictionary:
	return table()[key(kind, variant)]

## The stem, for collision: a cylinder of 2.4 m, its middle at 1.2 m.
static func solid(kind: String, variant := 1) -> CylinderShape3D:
	var shape := CylinderShape3D.new()
	shape.height = 2.4
	shape.radius = maxf(float(row(kind, variant).girth), 0.05)
	return shape


# -- materials ----------------------------------------------------------------

## The world binds its environment field to every material through this.
static func bind(binder: Callable) -> void:
	# The world before this one has gone, and its field with it.
	_binders = _binders.filter(func(c: Callable) -> bool: return c.is_valid())
	_ranged = _ranged.filter(func(row: Array) -> bool: return row[0].get_ref() != null)
	_binders.append(binder)
	for k: String in _materials: binder.call(_materials[k])

## How many times nearer a scope brings things: levels of detail follow.
static func zoom(factor: float) -> void:
	factor = maxf(factor, 1.0)
	if is_equal_approx(factor, _zoom): return
	_zoom = factor
	for k: String in _materials: _materials[k].set_shader_parameter("zoom", _zoom)
	for i in range(_ranged.size() - 1, -1, -1):
		var node: GeometryInstance3D = _ranged[i][0].get_ref()
		if node == null: _ranged.remove_at(i)
		else: _range(node, _ranged[i][1])

## Trunks this near the eye give way, for a camera over the shoulder.
static func part(metres: float) -> void:
	if metres == _part: return
	_part = metres
	for level: String in ["near", "near_wood"]: bark(level).set_shader_parameter("part", metres)

## Samples a pixel, from the view's msaa_3d: 1, 2, 4 or 8. Bare twigs are
## drawn by the sample, and by noise where there is only one.
static func samples(count: int) -> void:
	_samples = maxi(count, 1)
	for k: String in _materials:
		if k.begins_with("twig:"):
			_materials[k].shader = _twigs()
			_materials[k].set_shader_parameter("grain", 1.2 / _samples)
	for each: String in ["far", "far_wood"]: if _materials.has(each): _materials[each].shader = _distant()
	if _materials.has("far_out"): _materials["far_out"].shader = _country()

static func _country() -> Shader:
	return preload("res://nature/far_air.gdshader") if _samples > 1 else preload("res://nature/far_air_plain.gdshader")

static func _distant() -> Shader:
	return preload("res://nature/far_sampled.gdshader") if _samples > 1 else preload("res://nature/far.gdshader")

static func _twigs() -> Shader:
	return preload("res://nature/twig.gdshader") if _samples > 1 else preload("res://nature/leaf.gdshader")

static func _keep(name: String, material: ShaderMaterial, span: Vector4) -> ShaderMaterial:
	material.set_shader_parameter("level_span", span)
	material.set_shader_parameter("zoom", _zoom)
	_materials[name] = material
	# A world that was left may still be listed until the next one binds.
	for binder in _binders:
		if binder.is_valid(): binder.call(material)
	return material

static func bark(level := "near") -> ShaderMaterial:
	if _materials.has("bark:" + level): return _materials["bark:" + level]
	var m := ShaderMaterial.new()
	m.shader = preload("res://nature/bark.gdshader")
	m.set_shader_parameter("bark_albedo", load(FOLDER + "bark_albedo.webp"))
	m.set_shader_parameter("bark_relief", load(FOLDER + "bark_relief.webp"))
	if level.begins_with("shade"): m.set_shader_parameter("shrink", 0.03)
	return _keep("bark:" + level, m, _span(level))

static func leaf(level := "near", twig := false, merged := false) -> ShaderMaterial:
	var id := ("twig:" if twig else ("merged:" if merged else "leaf:")) + level
	if _materials.has(id): return _materials[id]
	var m := ShaderMaterial.new()
	m.shader = _twigs() if twig else (preload("res://nature/leaf_merged.gdshader") if merged else preload("res://nature/leaf.gdshader"))
	m.set_shader_parameter("grain", 1.2 / _samples)
	m.set_shader_parameter("sprig_albedo", load(FOLDER + "sprigs_albedo.webp"))
	m.set_shader_parameter("sprig_relief", load(FOLDER + "sprigs_relief.webp"))
	if level.ends_with("_wood"): m.set_shader_parameter("dull", WOOD_DULL)
	return _keep(id, m, _span(level))

static func _near_span(wood: bool) -> Vector2:
	if wood: return WOOD_NEAR
	return PHONE_NEAR if Mobile.on() else NEAR

static func _mid_span(wood: bool) -> Vector2:
	if wood: return PHONE_WOOD_MIDDLE if Mobile.on() else WOOD_MIDDLE
	return PHONE_MIDDLE if Mobile.on() else MIDDLE

static func far(wood := false) -> ShaderMaterial:
	var id := "far_wood" if wood else "far"
	if _materials.has(id): return _materials[id]
	var m := ShaderMaterial.new()
	m.shader = _distant()
	m.set_shader_parameter("far_albedo", load(FOLDER + "far_albedo.webp"))
	m.set_shader_parameter("far_relief", load(FOLDER + "far_relief.webp"))
	var from := _mid_span(wood)
	return _keep(id, m, Vector4(from.x, from.y, 1e6, 1e6))

## The same trees out in the country, in the country's air. hills.gd binds
## this one to the light rig itself.
static func far_out() -> ShaderMaterial:
	if _materials.has("far_out"): return _materials["far_out"]
	var m := ShaderMaterial.new()
	m.shader = _country()
	m.set_shader_parameter("far_albedo", load(FOLDER + "far_albedo.webp"))
	m.set_shader_parameter("far_relief", load(FOLDER + "far_relief.webp"))
	return _keep("far_out", m, _span("all"))

static func _span(level: String) -> Vector4:
	var near_v := _near_span(false)
	var mid_v := _mid_span(false)
	var wood_mid_v := _mid_span(true)
	var mobile := Mobile.on()
	match level:
		"near": return Vector4(-2, -1, near_v.x, near_v.y)
		"mid": return Vector4(-2, -1, mid_v.x, mid_v.y) if mobile else Vector4(near_v.x, near_v.y, mid_v.x, mid_v.y)
		"near_wood": return Vector4(-2, -1, WOOD_NEAR.x, WOOD_NEAR.y)
		"mid_wood": return Vector4(-2, -1, wood_mid_v.x, wood_mid_v.y) if mobile else Vector4(WOOD_NEAR.x, WOOD_NEAR.y, WOOD_MIDDLE.x, WOOD_MIDDLE.y)
		"low": return Vector4(-2, -1, LOW.x, LOW.y)
		"tall": return Vector4(-2, -1, LOW.x * 2.6, LOW.y * 2.6)
	return Vector4(-2, -1, 1e6, 1e6)


# -- meshes -------------------------------------------------------------------

## level: "near" or "mid". shown: the distances it is drawn over, when not
## its own: "all", or "shade" for the mesh that only throws the shadow.
static func mesh(kind: String, variant := 1, level := "near", shown := "") -> Mesh:
	var name := key(kind, variant)
	if shown == "": shown = level
	var id := "%s:%s:%s" % [name, level, shown]
	if _meshes.has(id): return _meshes[id]
	var made: Mesh = load(FOLDER + name + ("_mid" if level == "mid" else "") + ".res")
	if Mobile.on() and level == "mid" and made is ArrayMesh:
		made = preload("res://people/phone_mesh.gd").add_static_lods(made as ArrayMesh)
	if shown != level: made = made.duplicate()
	for s in made.get_surface_count():
		var part: String = made.surface_get_name(s)
		made.surface_set_material(s, bark(shown) if part == "bark" else leaf(shown, part == "twig" and not shown.begins_with("shade")))
	_meshes[id] = made
	return made

## A unit card for the photographs: they turn to the eye in the shader.
static func _card(out := false, wood := false) -> Mesh:
	var id := "card_out" if out else ("card_wood" if wood else "card")
	if _meshes.has(id): return _meshes[id]
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	quad.material = far_out() if out else far(wood)
	_meshes[id] = quad
	return quad

static func sprigs() -> Dictionary:
	if _sprigs.is_empty():
		_sprigs = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "sprigs.json"))
	return _sprigs

static func plant(kind: String) -> Mesh:
	if _meshes.has(kind): return _meshes[kind]
	var what: Dictionary = PLANTS[kind]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if what.has("flat"):
		var cell: Dictionary = sprigs()[what.flat]
		var w: float = cell.size[0] * 0.5
		var y: float = what.lift
		_quad(tool, cell.uv, [Vector3(-w, y, w), Vector3(w, y, w), Vector3(w, y, -w), Vector3(-w, y, -w)], Vector3.UP, false)
	else:
		var cards: Array = what.cards
		for i in cards.size():
			var cell: Dictionary = sprigs()[cards[i][0]]
			var turn := Basis(Vector3.UP, i * PI / cards.size() + 0.3)
			var w: float = cell.size[0] * 0.5 * float(cards[i][1])
			var h: float = cell.size[1] * float(cards[i][1])
			var off: Vector3 = turn.z * float(what.get("spread", 0.0)) * (1.0 if i % 2 else -1.0)
			var lean := turn.z * h * 0.12 * (1.0 if i % 2 else -1.0)
			_quad(tool, cell.uv, [off - turn.x * w, off + turn.x * w, off + turn.x * w + Vector3.UP * h + lean, off - turn.x * w + Vector3.UP * h + lean], (Vector3.UP * 1.4 + turn.z * 0.4).normalized(), true)
	tool.generate_tangents()
	var made := tool.commit()
	made.surface_set_material(0, leaf("tall" if float(what.get("far", 1.0)) > 1.0 else "low"))
	_meshes[kind] = made
	return made

static func _quad(tool: SurfaceTool, uv: Array, corner: Array, normal: Vector3, upright: bool) -> void:
	var e := 0.001
	var u := [uv[0] + e, uv[0] + uv[2] - e]
	var v := [uv[1] + uv[3] - e, uv[1] + e]
	for k: int in [0, 2, 1, 0, 3, 2]:
		var high := k > 1
		tool.set_normal(normal)
		tool.set_uv(Vector2(u[1] if k == 1 or k == 2 else u[0], v[1] if high else v[0]))
		tool.set_uv2(Vector2(1.0, 0.9 if upright and high else 0.0))
		tool.set_color(Color(1.0 if high or not upright else 0.42, 0.5, 0.0, 0.35 if upright and high else 0.0))
		tool.add_vertex(corner[k])


# -- placing ------------------------------------------------------------------

static func _range(node: GeometryInstance3D, metres: float) -> void:
	node.visibility_range_end = metres * _zoom
	node.visibility_range_end_margin = 4.0

static func _ranged_node(node: GeometryInstance3D, metres: float) -> void:
	_ranged.append([weakref(node), metres])
	_range(node, metres)

## One tree with every level of detail.
static func make(kind: String, variant := 1) -> Node3D:
	var root := Node3D.new()
	root.name = key(kind, variant)
	scatter(root, [{"kind": kind, "variant": variant, "at": Vector3.ZERO}])
	return root

static func _place(r: Dictionary) -> Transform3D:
	var up: Vector3 = r.get("up", Vector3.UP)
	var turn := Basis(Vector3.UP, float(r.get("yaw", 0.0)))
	if not up.is_equal_approx(Vector3.UP):
		# Lying on a wall: the card's own "up the page" stays up.
		turn = Basis(Vector3.UP.cross(up).normalized(), up, Vector3.DOWN) if absf(up.y) < 0.99 else turn
	return Transform3D(turn.scaled(Vector3.ONE * float(r.get("scale", 1.0))), r.at)

static func _many(shape: Mesh, places: Array, custom := []) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = not custom.is_empty()
	many.mesh = shape
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
		if many.use_custom_data: many.set_instance_custom_data(i, custom[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return node

## Layer, half the side of the square it was photographed in, warmth, tone.
static func _photo(r: Dictionary) -> Color:
	var v := 1 if Mobile.on() else int(r.get("variant", 1))
	var t := row(r.kind, v)
	return Color(t.layer, t.frame * 0.5, fposmod(r.at.x * 0.37 + r.at.z * 0.73, 1.0), TONE.get(r.kind, 0.75))

## Trees nobody comes near, as photographs only.
static func distant(parent: Node3D, records: Array) -> void:
	var sides := {}
	var sectors := 2.0 if Mobile.on() else 8.0
	for r: Dictionary in records:
		var side := int(fposmod(atan2(r.at.x, -r.at.z), TAU) / TAU * sectors)
		if not sides.has(side): sides[side] = [[], []]
		sides[side][0].append(_place(r))
		sides[side][1].append(_photo(r))
	for side: int in sides:
		var node := _many(_card(true), sides[side][0], sides[side][1])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = node.multimesh.get_aabb().grow(12.0)
		parent.add_child(node)

## Returns the node that holds them all.
static func scatter(parent: Node3D, records: Array, wood := false) -> Node3D:
	var holder := Node3D.new()
	holder.name = "planting"
	var mobile := Mobile.on()
	var cell_mid := 64.0 if mobile else CELL_MID
	var cell_plant := 96.0 if mobile else CELL_PLANT
	var near_groups := {}
	var mid_groups := {}
	var plant_groups := {}
	var photos := {}
	for r: Dictionary in records:
		var at: Vector3 = r.at
		var place := _place(r)
		if PLANTS.has(r.kind):
			var pcell := Vector2i(floori(at.x / cell_plant), floori(at.z / cell_plant))
			var pid := [r.kind, pcell]
			if not plant_groups.has(pid): plant_groups[pid] = []
			plant_groups[pid].append(place)
			continue
		var variant := 1 if mobile else int(r.get("variant", 1))
		if not mobile:
			var ncell := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
			var nid := [r.kind, variant, ncell]
			if not near_groups.has(nid): near_groups[nid] = []
			near_groups[nid].append(place)
		var mcell := Vector2i(floori(at.x / cell_mid), floori(at.z / cell_mid))
		var mid_id := [r.kind, variant, mcell]
		if not mid_groups.has(mid_id): mid_groups[mid_id] = []
		mid_groups[mid_id].append(place)
		var cell_photo := 768.0 if mobile else 160.0
		var wide := Vector2i(floori(at.x / cell_photo), floori(at.z / cell_photo))
		if not photos.has(wide): photos[wide] = [[], []]
		photos[wide][0].append(place)
		var photo := _photo(r)
		if wood: photo.a = WOOD_TONE
		photos[wide][1].append(photo)
	var suffix := "_wood" if wood else ""
	var near_v := _near_span(wood)
	var mid_v := _mid_span(wood)
	var near_end := near_v.y + CELL * 0.75
	var mid_end := mid_v.y + cell_mid * (0.55 if mobile else 0.75)
	var shade_end := (24.0 if mobile else (WOOD_SHADE if wood else SHADE)) + cell_mid * (0.35 if mobile else 0.75)
	var mid_begin := 0.0 if mobile else maxf(near_v.x - cell_mid * 0.75, 0.0)
	if mobile:
		# Merge all low plants in each cell by their shared material (low vs tall) into 1-2 draws.
		var merged := {} # [is_tall, pcell] -> Array[Array] of [kind, Transform3D]
		for pid: Array in plant_groups:
			var is_tall := float(PLANTS[pid[0]].get("far", 1.0)) > 1.0
			var mkey := [is_tall, pid[1]]
			if not merged.has(mkey): merged[mkey] = []
			for xf: Transform3D in plant_groups[pid]:
				(merged[mkey] as Array).append([pid[0], xf])
		for mkey: Array in merged:
			var node := _merge_plants(merged[mkey], mkey[0])
			if node == null: continue
			node.name = "plant_batch_%s_%d_%d" % ["tall" if mkey[0] else "low", (mkey[1] as Vector2i).x, (mkey[1] as Vector2i).y]
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			_ranged_node(node, (LOW.y * 2.6 if mkey[0] else LOW.y) + cell_plant * 0.75)
			holder.add_child(node)
	else:
		for pid: Array in plant_groups:
			var node := _many(plant(pid[0]), plant_groups[pid])
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_ranged_node(node, (LOW.y * 2.6 if float(PLANTS[pid[0]].get("far", 1.0)) > 1.0 else LOW.y) + CELL_PLANT * 0.75)
			holder.add_child(node)
	for nid: Array in near_groups:
		var node := _many(mesh(nid[0], nid[1], "near", "near" + suffix), near_groups[nid])
		node.name = "%s_%d_near_%d_%d" % [nid[0], nid[1], nid[2].x, nid[2].y]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 1.5
		_ranged_node(node, near_end)
		holder.add_child(node)
	for mid_id: Array in mid_groups:
		var places: Array = mid_groups[mid_id]
		var levels_list: Array = ["mid"] if (mobile and wood) else ["mid", "shade"]
		for level: String in levels_list:
			var node := _many(mesh(mid_id[0], mid_id[1], "mid", level + suffix), places)
			node.name = "%s_%d_%s_%d_%d" % [mid_id[0], mid_id[1], level, mid_id[2].x, mid_id[2].y]
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if level == "shade" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if mobile: node.lod_bias = 0.06 if level == "shade" else 0.14
			# Twigs give way in the wind: leave room round the still shape.
			node.extra_cull_margin = 1.5
			_ranged_node(node, mid_end if level == "mid" else shade_end)
			if level == "mid" and mid_begin > 0.0: node.visibility_range_begin = mid_begin
			holder.add_child(node)
	for wide: Vector2i in photos:
		var node := _many(_card(false, wood), photos[wide][0], photos[wide][1])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The cards are unit squares that the shader widens.
		var box := node.multimesh.get_aabb()
		node.custom_aabb = box.grow(12.0)
		holder.add_child(node)
	parent.add_child(holder)
	return holder


static func _merge_plants(entries: Array, is_tall: bool) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var tangs := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cols := PackedColorArray()
	var stands := PackedFloat32Array()
	var idxs := PackedInt32Array()
	var has_t := false
	var has_uv2 := false
	var has_col := false
	var cache := {}
	for entry: Array in entries:
		var kind: String = entry[0]
		var xf: Transform3D = entry[1]
		var a: Array = cache.get(kind, [])
		if a.is_empty():
			a = plant(kind).surface_get_arrays(0)
			cache[kind] = a
		var sv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var sn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var st_v: Variant = a[Mesh.ARRAY_TANGENT]
		var suv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var suv2_v: Variant = a[Mesh.ARRAY_TEX_UV2]
		var scol_v: Variant = a[Mesh.ARRAY_COLOR]
		var si_v: Variant = a[Mesh.ARRAY_INDEX]
		var base_v := verts.size()
		var nb := xf.basis.inverse().transposed()
		verts.append_array(xf * sv)
		for i in sv.size():
			stands.append(xf.origin.x); stands.append(xf.origin.y); stands.append(xf.origin.z)
		if st_v != null:
			has_t = true
			var st: PackedFloat32Array = st_v
			for i in sn.size():
				norms.append((nb * sn[i]).normalized())
				var t := (xf.basis * Vector3(st[i * 4], st[i * 4 + 1], st[i * 4 + 2])).normalized()
				tangs.append(t.x); tangs.append(t.y); tangs.append(t.z); tangs.append(st[i * 4 + 3])
		else:
			for i in sn.size():
				norms.append((nb * sn[i]).normalized())
		uvs.append_array(suv)
		if suv2_v != null:
			has_uv2 = true
			uv2s.append_array(suv2_v as PackedVector2Array)
		if scol_v != null:
			has_col = true
			cols.append_array(scol_v as PackedColorArray)
		var old_n := idxs.size()
		if si_v != null:
			var si: PackedInt32Array = si_v
			idxs.resize(old_n + si.size())
			for i in si.size(): idxs[old_n + i] = si[i] + base_v
		else:
			idxs.resize(old_n + sv.size())
			for i in sv.size(): idxs[old_n + i] = base_v + i
	if verts.is_empty(): return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	if has_t and tangs.size() == verts.size() * 4: arr[Mesh.ARRAY_TANGENT] = tangs
	arr[Mesh.ARRAY_TEX_UV] = uvs
	if has_uv2 and uv2s.size() == verts.size(): arr[Mesh.ARRAY_TEX_UV2] = uv2s
	if has_col and cols.size() == verts.size(): arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_CUSTOM0] = stands
	arr[Mesh.ARRAY_INDEX] = idxs
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.surface_set_material(0, leaf("tall" if is_tall else "low", false, true))
	var mi := MeshInstance3D.new()
	mi.mesh = m
	return mi

## Dead leaves about the eye: most lie, the gusts carry some along. The node
## stays at the origin; gather() keeps the leaves about the camera.
static func drift(count := 260, reach := 22.0) -> MultiMeshInstance3D:
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.085, 0.085)
	var m := ShaderMaterial.new()
	m.shader = preload("res://nature/drift.gdshader")
	m.set_shader_parameter("sprig_albedo", load(FOLDER + "sprigs_albedo.webp"))
	var uv: Array = sprigs()["leaves"].uv
	m.set_shader_parameter("cell", Vector4(uv[0], uv[1], uv[2], uv[3]))
	m.set_shader_parameter("room", reach)
	quad.material = _keep("drift", m, _span("all"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var places := []
	var custom := []
	for i in count:
		places.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.15)), Vector3(rng.randf_range(-reach, reach), 0, rng.randf_range(-reach, reach))))
		custom.append(Color(rng.randi_range(0, 15), rng.randf(), rng.randf(), rng.randf()))
	var node := _many(quad, places, custom)
	node.custom_aabb = AABB(Vector3(-1000, -50, -1000), Vector3(2000, 100, 2000))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

## Where the eye is, at the height of the ground under it.
static func gather(node: MultiMeshInstance3D, home: Vector3, lean := Vector2.ZERO) -> void:
	var m := node.multimesh.mesh.surface_get_material(0) as ShaderMaterial
	m.set_shader_parameter("home", home)
	m.set_shader_parameter("lean", lean)
