extends Node3D
## Puts up everything the plan lists under `buildings`: drawn meshes, contact,
## what hides what, doors, and the places inside that mean something.

const Kit := preload("res://world/kit.gd")
const Materials := preload("res://world/materials.gd")
const Field := preload("res://addons/anka_world/environment/field.gd")
const Mobile := preload("res://game/mobile.gd")
const CELL := 64.0
const INV_CELL := 1.0 / CELL
# How soon distance simplifies a mesh; 1 is the engine's own, very late, pace.
const DETAIL := 0.45
# Runs of one module, drawn many at a time.
const RUNS := ["yard_wall", "yard_corner", "yard_wall_end", "palace_wall", "palace_corner", "city_wall", "city_wall_open", "city_bastion", "quay", "quay_steps",
	"fort_wall", "fort_wall_open", "fort_bastion", "earth_wall", "earth_corner", "long_wall", "tent", "flat_shop",
	"mud_wall", "mud_corner", "haystack", "corn_rack", "grave", "house_poor", "tenement", "roof_plank", "pier", "covered_way", "palace_row", "drain_cover"]
# Open underneath, so the ground below them keeps some of its sky.
const OPEN := ["stall_a", "stall_b", "stall_c", "lookout", "watchtower", "arch_wood", "arch_stone", "bridge_arch", "bridge_flat", "market_tower", "bell_pavilion", "well", "farm_gate", "levy_bar", "landing", "corn_rack", "ruin", "stable_row", "smithy", "reed_shade", "tent", "tent_big",
	"opera_stage", "opera_side", "roof_plank", "roof_deck", "pier", "harbour_crane", "covered_way", "drain_cover"]
const STONE := ["city_wall", "city_wall_open", "city_bastion", "city_corner", "city_gate", "city_ramp", "water_gate", "quay", "quay_steps", "bridge_arch", "arch_stone", "stele", "well", "field_shrine", "kiln", "ruin", "cave", "grave", "drain_wall", "drain_cover", "drain_steps"]
const BRICK := ["yard_wall", "yard_corner", "yard_wall_end", "palace_wall", "palace_corner", "palace_gate", "warehouse", "mud_wall", "mud_corner", "farmhouse", "farm_gate",
	"fort_wall", "fort_wall_open", "fort_bastion", "fort_corner", "fort_ramp", "fort_gate", "earth_wall", "earth_corner", "earth_gate", "long_wall", "beacon", "cells",
	"flat_house", "flat_shop", "flat_tall", "flat_row", "stable_row", "smithy", "archive_hall", "tenement", "palace_row", "palace_door", "sky_tower"]
const _PLAIN_SLOTS := [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]

static var _runs_set := {}
static var _open_set := {}
static var _stone_set := {}
static var _brick_set := {}

var places := {}
var marks: Array[Dictionary] = []
var doors: Array[Dictionary] = []
var lamps: Array[Dictionary] = []
## Drawn faces of every solid, for navigation. stuff -> PackedVector3Array
var solids := {}
## Only populate solids when offline navigation baking asks for them.
var keep_solids := false
var missing := {}
var _rooms := {}
## Past so many metres a whole block of CELL is drawn as one plain mesh, in
## the same surfaces: city/kit/plain.py. 0: never. What stands higher than TALL
## is seen over the roofs from everywhere, and stays what it is.
const TALL := 13.5
var plain_from := 0.0
## Block -> its plain mesh, whose presence hides everything in _show and _run.
var _plain := {}
var _plain_types := {}
var _base_plain_from := 0.0
var _visuals: Array[GeometryInstance3D] = []
var _landmarks: Array[GeometryInstance3D] = []
var _small_visuals: Array[GeometryInstance3D] = []
var _mid_visuals: Array[GeometryInstance3D] = []
var _shades: Array[GeometryInstance3D] = []
static var _solid_shade_mat: StandardMaterial3D
var _door_meshes: Array[MeshInstance3D] = []
var _door_range := 85.0
var _base_detail := 0.45
var _base_landmark_detail := 0.85
var _base_shade_detail := 0.06
var _base_shade_end := 140.0
var _base_door_range := 85.0
var _zoom := 1.0
# The web template omits Godot's native occluder. Only the static colour
# meshes participate here. Their shadow siblings and all doors stay live.
var _web_sections := PackedFloat32Array()
var _web_blocks: JavaScriptObject
var _web_visuals: Array[GeometryInstance3D] = []
var _web_clip := ""
var _web_eye := Vector3.INF
var _web_xform := Transform3D()
var _web_fov := -1.0
var _web_projection := Projection()
var _web_active := false
var _web_has_cam := false
var _web_tick := 0
var _terrain_start := 0
var _web_runs := {}
var _web_owner := PackedInt32Array()
var _web_slot := PackedInt32Array()
static var _forms := {}


static func _init_sets() -> void:
	if not _runs_set.is_empty(): return
	for k: String in RUNS: _runs_set[k] = true
	for k: String in OPEN: _open_set[k] = true
	for k: String in STONE: _stone_set[k] = true
	for k: String in BRICK: _brick_set[k] = true


func build(buildings: Array, field: Field) -> void:
	_init_sets()
	var runs := {}
	var contact := {}
	var solid_shades := {}
	var hidden := {"points": PackedVector3Array(), "indices": PackedInt32Array()}
	var is_web := OS.has_feature("web")
	var mobile := Mobile.on()
	if plain_from <= 0.0 and not is_web and FileAccess.file_exists("res://art/far/plain.json") and FileAccess.file_exists("res://art/far/plain.bin"):
		plain_from = 110.0
	_base_plain_from = plain_from
	if plain_from > 0.0: _plainly(buildings)
	for b: Dictionary in buildings:
		if not Kit.has(b.type):
			missing[b.type] = missing.get(b.type, 0) + 1
			continue
		var p := Kit.piece(b.type)
		var turn := Basis(Vector3.UP, b.yaw)
		var origin := Vector3(b.at[0], b.at[1], b.at[2])
		var at := Transform3D(turn * Basis.from_scale(Vector3(b.stretch, 1, 1)), origin)
		var base := _base(b.type)
		var cell := Vector2i(floori(origin.x * INV_CELL), floori(origin.z * INV_CELL))
		var key := [cell, b.type]
		if not runs.has(key): runs[key] = []
		runs[key].append(at)
		var stuff := "straw" if base == "haystack" else ("stone" if _stone_set.has(base) else ("brick" if _brick_set.has(base) else "wood"))
		var where := [cell, stuff]
		if not contact.has(where): contact[where] = PackedVector3Array()
		var xf_faces: PackedVector3Array = at * p.faces
		contact[where].append_array(xf_faces)
		if mobile and not xf_faces.is_empty():
			if not solid_shades.has(cell): solid_shades[cell] = PackedVector3Array()
			solid_shades[cell].append_array(xf_faces)
		field.add_occluder(p.solid, at, Field.OPEN if _open_set.has(base) else Field.SOLID)
		# Godot's Web template omits the renderer's occlusion culler.
		if not is_web: _occlude(p.info.get("boxes", []), at, hidden)
		elif plain_from == 0.0: _web_walls(p.info.get("boxes", []), at, _web_sections)
		_furnish(b, p, turn, origin)
	for key: Array in runs:
		var list: Array = runs[key]
		var piece := Kit.piece(key[1])
		var far := _far_of(key[0], piece)
		var landmark: bool = piece.info.high[1] > TALL
		var small: bool = (not landmark) and (piece.info.high[1] < 4.5 or _base(key[1]) in ["yard_wall", "yard_corner", "yard_wall_end", "mud_wall", "mud_corner", "grave", "haystack", "corn_rack", "stall_a", "stall_b", "stall_c", "tent", "reed_shade", "drain_cover", "roof_plank"])
		if list.size() == 1: _show(piece.mesh, list[0], far, landmark, small)
		else: _run(piece.mesh, list, far, landmark, small)
	if mobile:
		if _solid_shade_mat == null:
			_solid_shade_mat = StandardMaterial3D.new()
		for cell: Vector2i in solid_shades:
			var faces: PackedVector3Array = solid_shades[cell]
			if faces.is_empty(): continue
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var i := 0
			while i + 2 < faces.size():
				var a := faces[i]; var b := faces[i + 1]; var c := faces[i + 2]
				var cr := (c - a).cross(b - a)
				var cl := cr.length()
				if cl > 1e-6:
					var n := cr / cl
					var off := n * 0.07
					st.set_normal(n); st.add_vertex(a - off)
					st.set_normal(n); st.add_vertex(b - off)
					st.set_normal(n); st.add_vertex(c - off)
				i += 3
			var sm := st.commit()
			sm.surface_set_material(0, _solid_shade_mat)
			var sn := MeshInstance3D.new()
			sn.mesh = sm
			sn.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			sn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			sn.visibility_range_end = 55.0 + CELL * 0.5
			add_child(sn)
			_shades.append(sn)
	for key: Array in contact: _touch(contact[key], key[1])
	_hide(hidden)
	Kit.clear_faces()


# Cross sections through the centres of solid boxes in world X and Z.
# Inset the occluders and expand the bounds to err towards drawing.
func _web_walls(boxes: Array, at: Transform3D, walls: PackedFloat32Array) -> void:
	var inv := at.basis.inverse()
	var side := inv.x.abs().max(Vector3.ONE * 0.000001)
	var front := inv.z.abs().max(Vector3.ONE * 0.000001)
	for box: Dictionary in boxes:
		var c := at * Vector3(box.at[0], box.at[1], box.at[2])
		var h := Vector3(box.size[0], box.size[1], box.size[2]) * 0.5 - Vector3.ONE * 0.08
		if h[h.min_axis_index()] <= 0.0: continue
		walls.append_array(PackedFloat32Array([c.x, c.y - h.y, c.z,
			minf(h.x / side.x, h.z / side.z), c.y + h.y, minf(h.x / front.x, h.z / front.z)]))


# The city, dressing, planting, rocks and country share local coordinates and one visibility mask.
func prepare_web(dressing: Node3D, country: Node3D = null, planting: Node3D = null, rocks: Node3D = null) -> void:
	if _web_sections.is_empty(): return
	var api := JavaScriptBridge.get_interface("veilOcclusion")
	if not api: return
	dressing.add_static_batches(_web_visuals)
	if Mobile.on():
		if planting != null and planting.has_method("add_static_batches"):
			planting.add_static_batches(_web_visuals)
		if rocks != null and rocks.has_method("add_static_batches"):
			rocks.add_static_batches(_web_visuals)
	_terrain_start = _web_visuals.size()
	if country != null and country.has_method("add_static_batches"):
		country.add_static_batches(_web_visuals)
	var bounds := PackedFloat32Array()
	for id in _web_visuals.size():
		var node := _web_visuals[id]
		if node is MultiMeshInstance3D and node.multimesh.instance_count > 1 and not node.has_meta("web_whole"):
			# The shadow duplicate keeps the complete original batch. Its
			# colour sibling only submits the instances the camera can see.
			var source: MultiMesh = node.multimesh
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = source.mesh
			batch.instance_count = source.instance_count
			batch.buffer = source.buffer
			batch.custom_aabb = source.get_aabb()
			node.multimesh = batch
			var keep := PackedByteArray()
			keep.resize(batch.instance_count)
			keep.fill(1)
			_web_runs[id] = {"source":source, "batch":batch, "keep":keep}
			for i in source.instance_count:
				var at := node.transform * source.get_instance_transform(i)
				_web_bound(bounds, id, i, at * source.mesh.get_aabb())
		else:
			var raw: AABB = node.transform * (node.custom_aabb if node.custom_aabb.has_volume() else node.get_aabb())
			if node.has_meta("web_whole"): raw = raw.grow(1.5)
			_web_bound(bounds, id, -1, raw)
	_web_blocks = api.create(JSON.stringify([_web_sections, bounds]))
	_web_sections.clear()
	RenderingServer.frame_pre_draw.connect(_cull_web)


func _web_bound(bounds: PackedFloat32Array, id: int, slot: int, raw: AABB) -> void:
	var box := raw.grow(.15)
	_web_owner.append(id)
	_web_slot.append(slot)
	bounds.append_array(PackedFloat32Array([box.position.x, box.position.y, box.position.z,
		box.end.x, box.end.y, box.end.z]))


func _cull_web() -> void:
	if not is_inside_tree(): return
	var camera := get_viewport().get_camera_3d()
	var active := camera != null and camera.projection == Camera3D.PROJECTION_PERSPECTIVE and camera.near <= 0.1
	var xform := camera.get_camera_transform() if active else Transform3D()
	var fov := camera.fov if active else 0.0
	var projection := camera.get_camera_projection() if active else Projection()
	if _web_has_cam and active == _web_active and (not active or (xform == _web_xform and fov == _web_fov and projection == _web_projection)):
		return
	if _web_has_cam and active and _web_active and Mobile.on() and fov == _web_fov and projection == _web_projection:
		var moved2 := xform.origin.distance_squared_to(_web_xform.origin)
		var fwd_dot := xform.basis.z.dot(_web_xform.basis.z)
		var side_dot := xform.basis.x.dot(_web_xform.basis.x)
		if moved2 < 0.04 and fwd_dot > 0.9994 and side_dot > 0.9994:
			return
		_web_tick += 1
		if _web_tick % 3 != 0 and moved2 < 0.25 and fwd_dot > 0.998 and side_dot > 0.998:
			return
	_web_has_cam = true
	_web_active = active
	_web_xform = xform
	_web_fov = fov
	_web_projection = projection
	var eye := xform.origin if active else Vector3.INF
	var clip := ""
	if active:
		var planes := PackedFloat32Array()
		for plane: Plane in camera.get_frustum():
			planes.append_array(PackedFloat32Array([plane.normal.x, plane.normal.y, plane.normal.z, plane.d]))
		clip = JSON.stringify(planes)
	if eye == _web_eye and clip == _web_clip: return
	_web_eye = eye
	_web_clip = clip
	if not active: eye = Vector3.ZERO
	var changed: String = _web_blocks.update(eye.x, eye.y, eye.z, active, clip)
	if changed.is_empty(): return
	var dirty := {}
	for key in changed.split_floats(",", false):
		var index := absi(int(key)) - 1
		var id := _web_owner[index]
		var slot := _web_slot[index]
		if id >= _terrain_start:
			var node := _web_visuals[id]
			preload("res://world/country.gd").web_visibility(node, key > 0, node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		elif slot == -1: _web_visuals[id].visible = key > 0
		else:
			var row: Dictionary = _web_runs[id]
			row.keep[slot] = int(key > 0)
			dirty[id] = row
	for id: int in dirty:
		var row: Dictionary = dirty[id]
		var keep: PackedByteArray = row.keep
		var batch: MultiMesh = row.batch
		var source: MultiMesh = row.source
		var n := 0
		for i in keep.size():
			if keep[i] == 0: continue
			batch.set_instance_transform(n, source.get_instance_transform(i))
			n += 1
		batch.visible_instance_count = n
		_web_visuals[id].visible = n > 0


## The building whose rooms hold a point, or nothing.
func room_at(p: Vector3) -> String:
	var list: Variant = _rooms.get(Vector2i(floori(p.x * INV_CELL), floori(p.z * INV_CELL)))
	if list == null: return ""
	for r: Array in list:
		if (r[0] as AABB).has_point((r[1] as Transform3D) * p): return r[2]
	return ""


static func _base(kind: String) -> String:
	return kind.left(kind.rfind("_")) if kind.right(1).is_valid_int() else kind


func _far_of(cell: Vector2i, p: Kit.Piece) -> GeometryInstance3D:
	return null if p.info.high[1] > TALL or not _plain_types.has(p.name) else _plain.get(cell)


## Joins the plain forms of each block. One draw then stands for some hundred.
func _plainly(buildings: Array) -> void:
	var used := {}
	for b: Dictionary in buildings: used[b.type] = true
	var need_load := _forms.is_empty()
	if not need_load:
		var cached_rows: Dictionary = _forms.rows
		var meta_rows: Dictionary = _forms.meta.rows
		for kind: String in used:
			if meta_rows.has(kind) and not cached_rows.has(kind):
				need_load = true
				break
	if need_load:
		var meta: Dictionary = _forms.meta if _forms.has("meta") else JSON.parse_string(FileAccess.get_file_as_string("res://art/far/plain.json"))
		var raw := FileAccess.get_file_as_bytes("res://art/far/plain.bin").decompress(int(meta.count) * int(meta.floats) * 4, FileAccess.COMPRESSION_GZIP).to_float32_array()
		var floats := int(meta.floats)
		var rows: Dictionary = _forms.rows if _forms.has("rows") else {}
		for kind: String in used:
			if meta.rows.has(kind) and not rows.has(kind):
				var entry: Array = meta.rows[kind]
				rows[kind] = _form(raw, int(entry[0]), int(entry[1]), floats)
		_forms = {"meta": meta, "rows": rows}
	_plain_types.clear()
	var eligible := {}
	for kind: String in used:
		if _forms.rows.has(kind) and Kit.has(kind) and Kit.piece(kind).info.high[1] <= TALL:
			eligible[kind] = true
			_plain_types[kind] = true
	var blocks := {}
	var form_rows: Dictionary = _forms.rows
	for b: Dictionary in buildings:
		if not eligible.has(b.type): continue
		var cell := Vector2i(floori(b.at[0] * INV_CELL), floori(b.at[2] * INV_CELL))
		if not blocks.has(cell): blocks[cell] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedVector2Array(), PackedColorArray()]
		var turn := Transform3D(Basis(Vector3.UP, b.yaw), Vector3.ZERO)
		var into: Array = blocks[cell]
		var form: Array = form_rows[b.type]
		into[0].append_array(Transform3D(turn.basis * Basis.from_scale(Vector3(b.stretch, 1, 1)), Vector3(b.at[0], b.at[1], b.at[2])) * (form[0] as PackedVector3Array))
		into[1].append_array(turn * (form[1] as PackedVector3Array))
		for i in 3: into[2 + i].append_array(form[2 + i])
	for cell: Vector2i in blocks:
		if blocks[cell][0].is_empty(): continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		for i in 5: arrays[_PLAIN_SLOTS[i]] = blocks[cell][i]
		var tool := SurfaceTool.new()
		tool.create_from_arrays(arrays)
		tool.generate_tangents()
		var mesh := tool.commit()
		mesh.surface_set_material(0, Materials.surface())
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		node.visibility_range_begin = plain_from
		add_child(node)
		_plain[cell] = node


static func clear_cache() -> void:
	_forms.clear()


static func _form(raw: PackedFloat32Array, first: int, many: int, floats: int) -> Array:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cols := PackedColorArray()
	verts.resize(many)
	norms.resize(many)
	uvs.resize(many)
	uv2s.resize(many)
	cols.resize(many)
	var base := first * floats
	for k in many:
		var i := base + k * floats
		verts[k] = Vector3(raw[i], raw[i + 1], raw[i + 2])
		norms[k] = Vector3(raw[i + 3], raw[i + 4], raw[i + 5])
		uvs[k] = Vector2(raw[i + 6], raw[i + 7])
		uv2s[k] = Vector2(raw[i + 8], raw[i + 9])
		cols[k] = Color(raw[i + 10], raw[i + 11], raw[i + 12], raw[i + 13])
	return [verts, norms, uvs, uv2s, cols]


## Through a scope the plain forms begin farther off.
func zoom(factor: float) -> void:
	if factor == _zoom: return
	_zoom = factor
	var dist := _base_plain_from * factor
	for cell: Vector2i in _plain:
		(_plain[cell] as GeometryInstance3D).visibility_range_begin = dist
	var door_dist := _door_range * factor
	for d: MeshInstance3D in _door_meshes:
		d.visibility_range_end = door_dist


func set_quality(level: int, shadow_dist: float) -> void:
	var mobile := Mobile.on()
	var detail: float = ([0.38, 0.45, 0.54, 0.68] if mobile else [0.30, 0.42, 0.48, 0.65])[level]
	var landmark_detail: float = ([0.32, 0.50, 0.70, 0.85][level]) if mobile else detail
	var shade_detail: float = ([0.02, 0.03, 0.05, 0.08] if mobile else [0.04, 0.06, 0.09, 0.14])[level]
	var shade_end := shadow_dist + (CELL * 0.35 if mobile else CELL * 0.6)
	_base_detail = detail
	_base_landmark_detail = landmark_detail
	_base_shade_detail = shade_detail
	_base_shade_end = shade_end
	for v: GeometryInstance3D in _visuals:
		v.lod_bias = detail
	for lm: GeometryInstance3D in _landmarks:
		lm.lod_bias = landmark_detail
	for s: GeometryInstance3D in _shades:
		s.lod_bias = shade_detail
		s.visibility_range_end = shade_end
	if not _plain.is_empty():
		_base_plain_from = ([55.0, 75.0, 105.0, 145.0] if mobile else [75.0, 95.0, 130.0, 175.0])[level]
		var dist := _base_plain_from * _zoom
		for cell: Vector2i in _plain:
			(_plain[cell] as GeometryInstance3D).visibility_range_begin = dist
	elif mobile:
		var sm_end: float = [95.0, 120.0, 160.0, 220.0][level] * _zoom
		var md_end: float = [160.0, 210.0, 280.0, 380.0][level] * _zoom
		for sv: GeometryInstance3D in _small_visuals: sv.visibility_range_end = sm_end
		for mv: GeometryInstance3D in _mid_visuals: mv.visibility_range_end = md_end
	_base_door_range = ([42.0, 65.0, 90.0, 130.0] if mobile else [55.0, 75.0, 95.0, 130.0])[level]
	_door_range = _base_door_range
	var door_dist := _door_range * _zoom
	for d: MeshInstance3D in _door_meshes:
		d.lod_bias = detail
		d.visibility_range_end = door_dist


## Zero-allocation adaptive trim for phones. Keeps nearby buildings and
## landmark silhouettes intact while trimming shadows and distant LODs.
func set_adaptive(shadow_mult: float, lod_mult: float, dist_mult: float) -> void:
	var mobile := Mobile.on()
	# Never drop building lod_bias below 0.28 so near walls, lattice, signs,
	# wells and arches never collapse into holes or blank frames at any rung.
	var detail := maxf(0.28 if mobile else 0.18, _base_detail * lod_mult)
	var landmark_detail := maxf(0.28 if mobile else 0.70, _base_landmark_detail * maxf(0.75 if mobile else 0.82, lod_mult))
	var shadows_on := shadow_mult > 0.01
	var shade_detail := maxf(0.015, _base_shade_detail * shadow_mult)
	var shade_end := maxf(24.0 if mobile else 18.0, _base_shade_end * shadow_mult)
	for v: GeometryInstance3D in _visuals:
		v.lod_bias = detail
	for lm: GeometryInstance3D in _landmarks:
		lm.lod_bias = landmark_detail
	for s: GeometryInstance3D in _shades:
		s.visible = shadows_on
		if shadows_on:
			s.lod_bias = shade_detail
			s.visibility_range_end = shade_end
	if mobile and not _plain.is_empty():
		# Never let a 64 m cell (half-diagonal ~45 m) switch to plain boxes while
		# the camera is beside its shops at any ladder rung.
		var dist := maxf(48.0, _base_plain_from * dist_mult) * _zoom
		for cell: Vector2i in _plain:
			(_plain[cell] as GeometryInstance3D).visibility_range_begin = dist
	elif mobile:
		var sm_end := maxf(45.0, 95.0 * dist_mult) * _zoom
		var md_end := maxf(75.0, 160.0 * dist_mult) * _zoom
		for sv: GeometryInstance3D in _small_visuals: sv.visibility_range_end = sm_end
		for mv: GeometryInstance3D in _mid_visuals: mv.visibility_range_end = md_end
	_door_range = maxf(32.0 if mobile else 20.0, _base_door_range * dist_mult)
	var door_dist := _door_range * _zoom
	for d: MeshInstance3D in _door_meshes:
		d.lod_bias = detail
		d.visibility_range_end = door_dist


func _show(mesh: Mesh, at: Transform3D, far: GeometryInstance3D = null, landmark := false, small := false) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.transform = at
	_stand(node, far, landmark, small)


func _run(mesh: Mesh, all: Array, far: GeometryInstance3D = null, landmark := false, small := false) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = all.size()
	for i in all.size(): many.set_instance_transform(i, all[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	_stand(node, far, landmark, small)


## The sun draws everything again for each of its four shadow maps, where a
## roof tile is less than a texel. A coarser copy casts the shadow.
func _stand(node: GeometryInstance3D, far: GeometryInstance3D = null, landmark := false, small := false) -> void:
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.lod_bias = DETAIL
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_visuals.append(node)
	if landmark: _landmarks.append(node)
	elif small: _small_visuals.append(node)
	else: _mid_visuals.append(node)
	if OS.has_feature("web") and plain_from == 0.0 and node.get_aabb().has_volume():
		_web_visuals.append(node)
	if not Mobile.on():
		var shade := node.duplicate() as GeometryInstance3D
		shade.lod_bias = DETAIL * 0.16
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shade.visibility_range_end = 115.0 + CELL * 0.6
		add_child(shade)
		_shades.append(shade)
		if far: shade.visibility_parent = node.get_path_to(far)
	if far:
		node.visibility_parent = node.get_path_to(far)


func _touch(faces: PackedVector3Array, stuff: String) -> void:
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	var holder := CollisionShape3D.new()
	holder.shape = shape
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.set_meta("stuff", stuff)
	body.add_child(holder)
	add_child(body)
	if keep_solids:
		if not solids.has(stuff): solids[stuff] = PackedVector3Array()
		solids[stuff].append_array(faces)


func _occlude(boxes: Array, at: Transform3D, into: Dictionary) -> void:
	for box: Dictionary in boxes:
		var c := Vector3(box.at[0], box.at[1], box.at[2])
		var h := Vector3(box.size[0], box.size[1], box.size[2]) * 0.5
		var first: int = into.points.size()
		for k in 8: into.points.append(at * (c + h * Vector3(1 if k & 1 else -1, 1 if k & 2 else -1, 1 if k & 4 else -1)))
		for k in [0, 1, 3, 0, 3, 2, 4, 6, 7, 4, 7, 5, 0, 4, 5, 0, 5, 1, 2, 3, 7, 2, 7, 6, 0, 2, 6, 0, 6, 4, 1, 5, 7, 1, 7, 3]:
			into.indices.append(first + k)


func _hide(what: Dictionary) -> void:
	if what.points.is_empty(): return
	var shape := ArrayOccluder3D.new()
	shape.set_arrays(what.points, what.indices)
	var node := OccluderInstance3D.new()
	node.occluder = shape
	add_child(node)


func _furnish(b: Dictionary, p: Kit.Piece, turn: Basis, origin: Vector3) -> void:
	var info := p.info
	var at := Transform3D(turn, origin)
	var size := Vector3(info.size[0], info.size[1], info.size[2])
	places[b.id] = {"id": b.id, "kind": _base(b.type), "tag": b.tag, "at": origin, "yaw": b.yaw, "size": size}
	for m: Dictionary in info.get("marks", []):
		# Which shelter is which is the plan's to say.
		if m.kind == "hideout": continue
		var made := m.duplicate()
		made.merge({"at": at * Vector3(m.at[0], m.at[1], m.at[2]), "yaw": b.yaw + float(m.get("yaw", 0.0)), "place": b.id, "tag": b.tag, "in": _base(b.type)}, true)
		marks.append(made)
	for kind: String in ["lanterns", "lamps"]:
		for l: Array in info.get(kind, []):
			lamps.append({"at": at * Vector3(l[0], l[1], l[2]), "lit": true, "reach": 9.0 if kind == "lanterns" else 7.0, "kind": kind, "tag": b.tag, "place": b.id})
	for r: Dictionary in info.get("rooms", []):
		var c := Vector3(r.at[0], r.at[1], r.at[2])
		var s := Vector3(r.size[0], r.size[1], r.size[2])
		# Daylight from the front, where the paper is.
		var panes := maxi(1, roundi(s.x / 5.0))
		for i in panes:
			var x := c.x + s.x * ((i + 0.5) / panes - 0.5)
			lamps.append({"at": at * Vector3(x, c.y - s.y * 0.5 + minf(1.9, s.y * 0.6), c.z + s.z * 0.5 - 1.1), "lit": false, "reach": s.z + 3.0, "kind": "window", "tag": b.tag, "place": b.id})
		var cell := Vector2i(floori(origin.x * INV_CELL), floori(origin.z * INV_CELL))
		var row := [AABB(c - s * 0.5, s), at.affine_inverse(), b.id]
		for dx in 3:
			for dz in 3:
				var k := cell + Vector2i(dx - 1, dz - 1)
				if not _rooms.has(k): _rooms[k] = []
				_rooms[k].append(row)
	var made := {}
	for leaf in p.leaves:
		var node := MeshInstance3D.new()
		node.mesh = leaf.mesh
		node.transform = at * (leaf.at as Transform3D)
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.lod_bias = DETAIL
		node.visibility_range_end = _door_range
		add_child(node)
		_door_meshes.append(node)
		var far := _far_of(Vector2i(floori(origin.x * INV_CELL), floori(origin.z * INV_CELL)), p)
		if far: node.visibility_parent = node.get_path_to(far)
		if not made.has(leaf.door): made[leaf.door] = []
		made[leaf.door].append(node)
	var listed: Array = info.get("doors", [])
	for i in listed.size():
		if not made.has(i): continue
		var d: Dictionary = listed[i]
		var leaves: Array[Node3D] = []
		leaves.assign(made[i])
		doors.append({"id": b.id if i == 0 else "%s_%d" % [b.id, i], "place": b.id, "tag": b.tag, "at": at * Vector3(d.at[0], d.at[1], d.at[2]),
			"yaw": b.yaw + float(d.yaw), "width": float(d.width), "height": float(d.height), "leaves": leaves})
