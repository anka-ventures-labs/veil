extends Node3D
## The loose things the plan sets down, drawn many at a time, with contact and
## the lights some of them carry.

const Props := preload("res://props/props.gd")
const Float := preload("res://addons/anka_world/water/float.gd")
const Materials := preload("res://world/materials.gd")
const Lamps := preload("res://world/lamps.gd")
const Mobile := preload("res://game/mobile.gd")
const CELL := 64.0
const WATER := -1.1
# What the plan calls a thing, where the catalogue has another word.
const ALSO := {"stone_lion_l": "lion_female", "stone_lion_r": "lion_male", "bronze_vat": "vat_bronze", "stone_lantern": "lantern_stone",
	"bronze_bell": "bell", "war_drum": "drum", "garden_rock": "rock_b", "jar_large": "vat", "hand_cart": "cart_hand", "wooden_barrel": "barrel",
	"wooden_bucket_01": "bucket", "wicker_basket_01": "basket_lidded", "jar_small": "wine_jar_one", "hay_cart": "cart_hay"}
const HARD := {"rock_a": "stone", "rock_b": "stone", "rock_c": "stone", "boulder": "stone", "lantern_stone": "stone", "lion_male": "stone", "lion_female": "stone",
	"vat": "brick", "vat_lidded": "brick", "vat_water": "brick", "vat_bronze": "stone", "bell": "stone", "incense_burner": "stone", "sack": "cloth", "sacks": "cloth", "silk": "cloth"}

# What stands at a mark of the kit, and where only some buildings want it.
const AT := {"desk": "desk", "chair": "armchair", "table": "tea_table", "weapon_rack": "weapon_rack", "cabinet": "cabinet", "chest": "chest_iron",
	"incense": "incense_burner", "drum": "drum", "bed/mansion": "daybed", "seat/mansion": "armchair", "seat/barracks": "stool", "seat/library": "armchair",
	"seat/hall_temple": "stool", "seat/house_main": "bench"}

var lamps: Array[Dictionary] = []
var missing := {}
var _spans := {}
var _casters: Array = []
var _boats: Array[Dictionary] = []
var _deferred: Array[Dictionary] = []
var _quality := 2
var _zoom := 1.0
var _base_lod := 0.35
var _base_min_shadow := 1.5
var _adapt_dist := 1.0


func build(list: Array) -> void:
	var runs := {}
	var bodies := {}
	var cords := {}
	for p: Dictionary in list:
		var name: String = ALSO.get(p.name, p.name)
		var at := Transform3D(Basis(Vector3.UP, p.yaw), Vector3(p.at[0], p.at[1], p.at[2]))
		if name == "lantern_string":
			_string(at.origin, Vector3(p.to[0], p.to[1], p.to[2]), runs, cords)
			continue
		if not Props.has(name):
			missing[name] = missing.get(name, 0) + 1
			continue
		if not Props.available(name):
			_deferred.append(p)
			continue
		if p.get("float", false):
			_launch(name, at)
			continue
		_put(name, at, runs)
		var shape := Props.solid(name)
		if shape == null: continue
		var where := [_cell(at.origin), HARD.get(name, "wood")]
		if not bodies.has(where):
			var body := StaticBody3D.new()
			body.collision_mask = 0
			body.set_meta("stuff", where[1])
			body.set_meta("prop", true)
			add_child(body)
			bodies[where] = body
		var holder := CollisionShape3D.new()
		holder.shape = shape
		# Several props share a body. Identify only the cart at this hide mark.
		if name == "cart_hay": holder.set_meta("hay_at", at.origin)
		holder.transform = at.translated_local(Props.solid_offset(name))
		bodies[where].add_child(holder)
	for key: Array in runs: _run(key[1], runs[key])
	# Share props/made.gdshader with the rest of street props instead of compiling
	# a separate cord shader; vertex color is pre-encoded for made_read().
	var hung := Props.surface_material() if not cords.is_empty() else null
	for cell: Vector2i in cords:
		var cord := MeshInstance3D.new()
		cord.mesh = (cords[cell] as SurfaceTool).commit()
		cord.material_override = hung
		if RenderingServer.get_current_rendering_method() != "gl_compatibility":
			cord.set_instance_shader_parameter("street", 1.0)
		cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cord.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		cord.visibility_range_end = 70.0 + CELL * 0.5
		add_child(cord)


## Instantiates indoor props deferred until a Web campaign pack is mounted.
func populate_deferred() -> void:
	if _deferred.is_empty(): return
	var pending := _deferred
	_deferred = []
	build(pending)
	set_quality(_quality)


## Furniture for the marks: rows like the plan's own props.
static func furniture(marks: Array) -> Array:
	var out := []
	for m: Dictionary in marks:
		var name: String = AT.get("%s/%s" % [m.kind, m.get("in", "")], AT.get(m.kind, ""))
		if name: out.append({"name": name, "at": [m.at.x, m.at.y, m.at.z], "yaw": m.yaw})
	return out


func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


func _put(name: String, at: Transform3D, runs: Dictionary) -> void:
	var key := [_cell(at.origin), name]
	if not runs.has(key): runs[key] = []
	runs[key].append(at)
	var row: Dictionary = Props.table()[name]
	if row.has("light") and float(row.get("lit", 0.0)) > 0.0:
		lamps.append({"at": at * Vector3(row.light[0], row.light[1], row.light[2]), "lit": true, "reach": 9.0 if at.origin.y < 4.0 else 11.0, "kind": "lanterns", "tag": "street", "place": ""})


func _run(name: String, all: Array) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Props.mesh(name)
	many.instance_count = all.size()
	for i in all.size(): many.set_instance_transform(i, all[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		node.set_instance_shader_parameter("street", 1.0)
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.lod_bias = 0.35
	var row: Dictionary = Props.table()[name]
	# The sun and the moon still throw their shadows.
	if row.kind == "lantern" and float(row.get("lit", 0.0)) > 0.0 and row.get("solid", "") != "cylinder": node.layers = Lamps.SHELL
	var size := Props.size(name)
	var big := maxf(size.x, maxf(size.y, size.z))
	var casts: bool = big >= 0.85 and not (row.kind in ["food", "table", "picture", "carry"]) and (row.get("solid", "none") != "none" or row.kind in ["sign", "lantern", "watch"])
	if not casts:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		_casters.append([node, big])
	# Cull small clutter tightly; large stalls, carts and banners stay visible farther off.
	var span := clampf(big * 55.0, 28.0, 180.0) + CELL * 0.55
	_spans[node] = span
	node.visibility_range_end = span
	node.visibility_range_end_margin = 8.0
	node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(node)


## Keep the full original set of shadow casters, including range and scope
## settings. Only rigid props have bounds that stay valid in a gust of wind.
func add_static_batches(visuals: Array[GeometryInstance3D]) -> void:
	var split := {}
	for node: MultiMeshInstance3D in _spans.keys():
		var mesh := node.multimesh.mesh
		var rigid := true
		for i in mesh.get_surface_count():
			var material := mesh.surface_get_material(i) as ShaderMaterial
			if not material or material.shader not in [preload("res://props/made.gdshader"), preload("res://props/prop.gdshader")]:
				rigid = false
				break
		if not rigid: continue
		if node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			var shade := node.duplicate() as MultiMeshInstance3D
			shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			_spans[shade] = _spans[node]
			add_child(shade)
			split[node] = shade
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visuals.append(node)
	# Redirect quality small-caster checks to the shadow-only sibling so Low and
	# Medium limits still reach Web rigid props without enabling the visual copy.
	for row: Array in _casters:
		if split.has(row[0]):
			row[0] = split[row[0]]
			row.append(true)


## A cord across the street, sagging as a chain does, with a lantern a pace.
func _string(from: Vector3, to: Vector3, runs: Dictionary, cords: Dictionary) -> void:
	var span := from.distance_to(to)
	var sag := span * 0.045
	var on := func(t: float) -> Vector3: return from.lerp(to, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
	var cell := _cell((from + to) * 0.5)
	var tool: SurfaceTool = cords.get(cell)
	if tool == null:
		tool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		cords[cell] = tool
	var cloth := float(Materials.slice("cloth"))
	for i in 24:
		var a: Vector3 = on.call(i / 24.0)
		var b: Vector3 = on.call((i + 1) / 24.0)
		var side := (b - a).normalized().cross(Vector3.UP).normalized() * 0.009
		var up := side.cross(b - a).normalized() * 0.009
		var ring := [side, up, -side, -up]
		for k in 4:
			var p: Vector3 = ring[k]
			var q: Vector3 = ring[(k + 1) % 4]
			for v: Array in [[a + p, p], [b + p, p], [b + q, q], [a + p, p], [b + q, q], [a + q, q]]:
				tool.set_normal((v[1] as Vector3).normalized())
				tool.set_uv(Vector2((v[0] as Vector3).distance_to(from) * 2.0, k * 0.02))
				tool.set_uv2(Vector2(cloth, 0))
				tool.set_color(Color(0.1633, 0.1414, 0.1155, 1))
				tool.set_tangent(Plane((b - a).normalized(), 1.0))
				tool.add_vertex(v[0])
	var hung := maxi(3, roundi(span / 2.6))
	for i in hung:
		var t := (i + 0.5) / hung
		var name := "lantern_medium" if i % 2 == 0 else "lantern_small"
		var at: Vector3 = on.call(t) - Vector3(0, float(Props.table()[name].hang), 0)
		_put(name, Transform3D(Basis(Vector3.UP, hash(at) % 628 * 0.01), at), runs)


func _launch(name: String, at: Transform3D) -> void:
	var node := Props.make(name)
	node.transform = at
	add_child(node)
	var hull := Float.new()
	hull.length = 6.2
	hull.beam = 1.4
	_boats.append({"node": node, "hull": hull, "at": Vector2(at.origin.x, at.origin.z), "yaw": at.basis.get_euler().y})


## A scope brings small things near enough to be seen from farther off.
func zoom(factor: float) -> void:
	_zoom = factor
	_apply_ranges()


func set_quality(level: int) -> void:
	_quality = level
	var mobile := Mobile.on()
	_base_lod = ([0.28, 0.36, 0.46, 0.65] if mobile else [0.22, 0.32, 0.45, 0.65])[level]
	_base_min_shadow = ([3.2, 2.2, 1.4, 1.0] if mobile else [1.5, 1.1, 0.85, 0.85])[level]
	_adapt_dist = 1.0
	_apply_detail(_base_lod, _base_min_shadow)
	_apply_ranges()


func set_adaptive(shadow_mult: float, lod_mult: float, dist_mult: float) -> void:
	_adapt_dist = dist_mult
	# Keep near props (lantern posts, shelves, pottery, barrels, signs) intact
	# at every ladder rung by clamping lod_bias above the coarse-collapse floor.
	var lod := maxf(0.26 if Mobile.on() else 0.16, _base_lod * lod_mult)
	# Raise minimum shadow caster size as shadow budget tightens; INF turns all off in emergency rung.
	var min_shadow := INF if shadow_mult <= 0.01 else (_base_min_shadow / maxf(0.35, shadow_mult))
	_apply_detail(lod, min_shadow)
	_apply_ranges()


func _apply_detail(lod: float, min_shadow_size: float) -> void:
	var mobile := Mobile.on()
	for node: GeometryInstance3D in _spans:
		if mobile and node is MultiMeshInstance3D:
			var mm := (node as MultiMeshInstance3D).multimesh
			if mm != null and mm.mesh != null and mm.mesh.resource_name.begins_with("lantern_post"):
				# Keep lantern posts intact so lanterns never float at any ladder rung.
				node.lod_bias = maxf(lod, 0.85)
				continue
		node.lod_bias = lod
	for entry: Array in _casters:
		var node: MultiMeshInstance3D = entry[0]
		var casts := float(entry[1]) >= min_shadow_size
		if entry.size() > 2:
			# OFF would render the complete batch in the colour pass.
			node.visible = casts
		else:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _apply_ranges() -> void:
	var mobile := Mobile.on()
	var mult: float = ([0.36, 0.52, 0.78, 1.0] if mobile else [0.68, 0.85, 1.0, 1.25])[_quality] * _adapt_dist * _zoom
	var floor_dist := 30.0 if mobile else 24.0
	for node: GeometryInstance3D in _spans:
		node.visibility_range_end = maxf(floor_dist, _spans[node] * mult)


static func _ripple(x: float, z: float, t: float) -> float:
	return 0.012 * sin(x * 0.9 + t * 1.1) + 0.009 * sin(z * 1.4 - t * 1.7) + 0.006 * sin((x + z) * 2.1 + t * 2.3)


## Moored boats, which answer ripples a hand high at most.
func update(eye: Vector3, seconds: float, delta: float) -> void:
	if _boats.is_empty(): return
	var surface := _ripple
	for b in _boats:
		if eye.distance_squared_to((b.node as Node3D).global_position) > 8100.0: continue
		(b.node as Node3D).transform = (b.hull as Float).ride(surface, b.at, b.yaw, 0.0, WATER - 0.22, seconds, delta)
