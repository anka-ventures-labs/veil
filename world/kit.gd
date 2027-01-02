extends RefCounted
## The building files of art/city, loaded once each.

const Materials := preload("res://world/materials.gd")
const Mobile := preload("res://game/mobile.gd")
const PhoneMesh := preload("res://people/phone_mesh.gd")
const Dir := "res://art/city/"

class Piece:
	var name: String
	var mesh: Mesh
	var solid: Mesh
	var faces: PackedVector3Array
	## {mesh, at: Transform3D, door: int, side: 1 or -1}
	var leaves: Array[Dictionary] = []
	var info: Dictionary

static var _pieces := {}
static var _paper: ShaderMaterial


static func has(kind: String) -> bool:
	return ResourceLoader.exists(Dir + kind + ".glb")


static func piece(kind: String) -> Piece:
	if _pieces.has(kind):
		var cached: Piece = _pieces[kind]
		if cached.faces.is_empty() and cached.solid != null:
			cached.faces = cached.solid.get_faces()
		return cached
	var p := Piece.new()
	p.name = kind
	p.info = JSON.parse_string(FileAccess.get_file_as_string(Dir + kind + ".json"))
	var root: Node = (load(Dir + kind + ".glb") as PackedScene).instantiate()
	for node: Node in root.find_children("*", "MeshInstance3D", true, false) + ([root] if root is MeshInstance3D else []):
		var it := node as MeshInstance3D
		var tag := String(it.name)
		if tag == "solid":
			p.solid = it.mesh
			p.faces = it.mesh.get_faces()
			continue
		var m := it.mesh
		if Mobile.on() and m is ArrayMesh:
			m = PhoneMesh.fix_paper_lods(m as ArrayMesh)
		_dress(m)
		if tag.begins_with("door_"):
			p.leaves.append({"mesh": m, "at": it.transform, "door": tag.get_slice("_", 1).to_int(), "side": -1 if tag.ends_with("_l") else 1})
		elif tag == "mesh": p.mesh = m
	root.free()
	if not p.mesh or not p.solid: push_error("%s.glb lacks mesh or solid" % kind)
	_pieces[kind] = p
	return p


## Drops raw collision face arrays once ConcavePolygonShape3Ds have been built.
static func clear_faces() -> void:
	for p: Piece in _pieces.values():
		p.faces = PackedVector3Array()


## Releases all cached building meshes and solid hulls on world teardown.
static func clear() -> void:
	_pieces.clear()
	_paper = null


## Lets go of all but these, when another place is put up: a town's meshes
## take some hundred megabytes on the graphics card.
static func keep(kinds: Dictionary) -> void:
	for kind: String in _pieces.keys(): if not kinds.has(kind): _pieces.erase(kind)


static func paper() -> ShaderMaterial:
	if _paper == null:
		_paper = Materials.dress(load("res://world/paper.gdshader"))
	return _paper


static func _dress(mesh: Mesh) -> void:
	for i in mesh.get_surface_count():
		var was := mesh.surface_get_material(i)
		mesh.surface_set_material(i, paper() if was and was.resource_name.begins_with("paper") else Materials.surface())
