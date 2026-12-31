extends RefCounted
## Every loose thing in the town: furniture, vessels, carts, lanterns.
##
##   Props.make("stool")        a Node3D, base centre at its origin
##   Props.mesh("stool")        its Mesh with materials set, for a MultiMesh
##   Props.solid("stool")       a Shape3D, or null for what nobody bumps into
##   Props.names("lantern")     what the catalogue holds, by kind or all
##
## art/props/props.json is the catalogue: size [w, h, d] in metres, kind,
## triangles, source, and for lamps where the light comes from.

const Materials := preload("res://world/materials.gd")
const FOLDER := "res://art/props/"

static var _table: Dictionary
static var _meshes := {}
static var _materials := {}
static var _solids := {}
static var _binders: Array[Callable] = []

static func table() -> Dictionary:
	if _table.is_empty():
		_table = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "props.json"))
	return _table

static func has(name: String) -> bool:
	return table().has(name)

## False when a prop belongs to a deferred Web pack that is not mounted yet.
static func available(name: String) -> bool:
	var row: Dictionary = table().get(name, {})
	if row.is_empty(): return false
	var file: String = row.get("mesh", name)
	return ResourceLoader.exists(FOLDER + file + ".res")

static func names(kind := "") -> PackedStringArray:
	var out := PackedStringArray()
	for name: String in table():
		if kind == "" or table()[name].kind == kind: out.append(name)
	return out

static func size(name: String) -> Vector3:
	var s: Array = table()[name].size
	return Vector3(s[0], s[1], s[2])

static func make(name: String) -> Node3D:
	var row: Dictionary = table().get(name, {})
	if row.is_empty():
		push_error("No prop called " + name)
		return Node3D.new()
	var out := MeshInstance3D.new()
	out.name = name
	out.mesh = mesh(name)
	# On GLES the instance uniform buffer overflows before the first street
	# is drawn. Only loose props need a second material, shared across copies.
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		for i in out.mesh.get_surface_count():
			var source := out.mesh.surface_get_material(i) as ShaderMaterial
			if source.shader == preload("res://props/glass.gdshader"): continue
			var key: String = "loose:" + _materials.find_key(source)
			if not _materials.has(key):
				var loose := source.duplicate() as ShaderMaterial
				loose.set_shader_parameter("street", 0.0)
				_keep(key, loose)
			out.set_surface_override_material(i, _materials[key])
	if row.has("light"):
		var at: Array = row.light
		var spot := Marker3D.new()
		spot.name = "light"
		spot.position = Vector3(at[0], at[1], at[2])
		out.add_child(spot)
	return out

static func mesh(name: String) -> Mesh:
	if _meshes.has(name): return _meshes[name]
	var row: Dictionary = table().get(name, {})
	if row.is_empty():
		push_error("No prop called " + name)
		return null
	# A prop may be another's mesh in other colours or unlit.
	var file: String = row.get("mesh", name)
	var made: Mesh = load(FOLDER + file + ".res")
	if row.has("mesh"): made = made.duplicate()
	for s in made.get_surface_count():
		made.surface_set_material(s, _material(name, file, made.surface_get_name(s), row))
	_meshes[name] = made
	return made

## Boxes, cylinders and hulls, cached per prop name and shared by CollisionShape3D holders.
static func solid(name: String) -> Shape3D:
	if _solids.has(name): return _solids[name]
	var row: Dictionary = table().get(name, {})
	var s := size(name)
	var made: Shape3D = null
	match row.get("solid", "none"):
		"box":
			var box := BoxShape3D.new()
			box.size = s
			made = box
		"cylinder":
			var round_ := CylinderShape3D.new()
			round_.radius = maxf(s.x, s.z) * 0.5
			round_.height = s.y
			made = round_
		"post":
			var stem := CylinderShape3D.new()
			stem.radius = row.stem
			stem.height = s.y
			made = stem
		"hull":
			made = mesh(name).create_convex_shape(true, true)
	_solids[name] = made
	return made

## Solid shapes are centred: this is where their middle stands over the base.
static func solid_offset(name: String) -> Vector3:
	return Vector3.ZERO if table()[name].get("solid", "") == "hull" else Vector3(0, size(name).y * 0.5, 0)

## Calls back with every material a prop uses, now and as more are loaded, so
## that the world can bind its environment field or room light to them.
static func bind(binder: Callable) -> void:
	_binders = _binders.filter(func(c: Callable) -> bool: return c.is_valid())
	_binders.append(binder)
	for key in _materials: binder.call(_materials[key])

## Releases cached prop meshes, materials, and shapes when tearing down a place.
static func clear_cache() -> void:
	_meshes.clear()
	_materials.clear()
	_solids.clear()
	_binders.clear()


## Keeps cached props used by the next place and drops the rest on travel.
static func keep(names_: Dictionary) -> void:
	for k: String in _meshes.keys():
		if not names_.has(k): _meshes.erase(k)
	for k: String in _solids.keys():
		if not names_.has(k): _solids.erase(k)
	const SHARED := {"surface": true, "flag": true, "lit:ember": true, "print": true}
	for k: String in _materials.keys():
		var key := k.trim_prefix("loose:")
		if SHARED.has(key) or key.begins_with("res://"): continue
		var base := key.trim_prefix("lit:").trim_prefix("out:").trim_suffix(":pane")
		if not names_.has(base): _materials.erase(k)


static func surface_material() -> ShaderMaterial:
	if not _materials.has("surface"):
		var plain := Materials.dress(preload("res://props/made.gdshader"))
		# Mud splashed up a wall does not belong on every teacup.
		plain.set_shader_parameter("wear", 0.2)
		_keep("surface", plain)
	return _materials.surface

## How brightly the lit lanterns and braziers burn, 0 to 1.
static func burn(level: float) -> void:
	for key: String in _materials:
		if key.trim_prefix("loose:").begins_with("lit:"):
			var full: float = _materials[key].get_meta("full")
			_materials[key].set_shader_parameter("lit", full * level)

static func _keep(key: String, material: ShaderMaterial) -> ShaderMaterial:
	_materials[key] = material
	# A world that was left may still be listed until the next one binds.
	for binder in _binders:
		if binder.is_valid(): binder.call(material)
	return material

## The material of a scan by the path its two pictures share.
static func scanned(path: String) -> ShaderMaterial:
	if _materials.has(path): return _materials[path]
	var m := ShaderMaterial.new()
	m.shader = preload("res://props/prop.gdshader")
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		m.set_shader_parameter("street", 0.0)
	m.set_shader_parameter("albedo_map", load(path + "_albedo.webp"))
	m.set_shader_parameter("relief_map", load(path + "_relief.webp"))
	m.set_meta("full", 0.0)
	return _keep(path, m)

static func _material(name: String, file: String, part: String, row: Dictionary) -> ShaderMaterial:
	match part:
		"surface":
			return surface_material()
		"glass":
			var on: float = row.get("lit", 0.0)
			var key := ("lit:" if on > 0.0 else "out:") + name + ":pane"
			if _materials.has(key): return _materials[key]
			var m := ShaderMaterial.new()
			m.shader = preload("res://props/glass.gdshader")
			m.set_meta("full", on)
			m.set_shader_parameter("lit", on)
			m.set_shader_parameter("wick", Vector3(row.light[0], row.light[1], row.light[2]))
			m.set_shader_parameter("girth", row.get("girth", 0.1))
			return _keep(key, m)
		"lantern":
			var on: float = row.get("lit", 0.0)
			var key := "%s:%s" % ["lit" if on > 0.0 else "out", name]
			if _materials.has(key): return _materials[key]
			var m := Materials.dress(preload("res://props/lantern.gdshader"))
			m.set_meta("full", on)
			m.set_shader_parameter("lit", on)
			for k in ["wick", "hook", "girth", "swing", "glow"]:
				if row.has(k): m.set_shader_parameter(k, row[k])
			m.set_shader_parameter("out_", row.get("out", 0.0))
			return _keep(key, m)
		"flag":
			if _materials.has("flag"): return _materials["flag"]
			return _keep("flag", Materials.dress(preload("res://props/flag.gdshader")))
		"ember":
			if _materials.has("lit:ember"): return _materials["lit:ember"]
			var m := Materials.dress(preload("res://props/ember.gdshader"))
			m.set_meta("full", 1.0)
			return _keep("lit:ember", m)
		"print":
			if _materials.has("print"): return _materials["print"]
			var m := Materials.dress(preload("res://props/print.gdshader"))
			m.set_shader_parameter("prints", load(FOLDER + "prints_albedo.webp"))
			return _keep("print", m)
	var on: float = row.get("lit", 0.0)
	var key := ("lit:" if on > 0.0 else "") + name
	if _materials.has(key): return _materials[key]
	var m := ShaderMaterial.new()
	m.shader = preload("res://props/prop.gdshader")
	var maps: String = row.get("maps", file)
	m.set_shader_parameter("albedo_map", load(FOLDER + maps + "_albedo.webp"))
	m.set_shader_parameter("relief_map", load(FOLDER + maps + "_relief.webp"))
	if row.has("tint"): m.set_shader_parameter("tint", Color(row.tint[0], row.tint[1], row.tint[2]))
	if row.has("gloss"): m.set_shader_parameter("gloss", row.gloss)
	m.set_shader_parameter("lit", on)
	m.set_shader_parameter("paper", 1.0 if row.kind == "lantern" else 0.0)
	if row.has("light"): m.set_shader_parameter("wick", Vector3(row.light[0], row.light[1], row.light[2]))
	if row.has("girth"): m.set_shader_parameter("girth", row.girth)
	m.set_meta("full", on)
	return _keep(key, m)
