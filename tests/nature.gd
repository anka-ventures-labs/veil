extends SceneTree
## Headless: everything in the catalogues loads, stands on the ground and has
## a believable size.
##   tools/godot.sh --headless --script res://tests/nature.gd

var bad := 0
var seen := 0

func _init() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	seen += 1
	if not ok:
		bad += 1
		print("FAIL ", what)

func _run() -> void:
	_props()
	_trees()
	_hills()
	_rifle()
	print("nature: %d checks, %d failed" % [seen, bad])
	quit(1 if bad else 0)

func _props() -> void:
	const Props := preload("res://props/props.gd")
	for name: String in Props.table():
		var row: Dictionary = Props.table()[name]
		var mesh := Props.mesh(name)
		if mesh == null:
			_check(false, name + " has no mesh")
			continue
		var box := mesh.get_aabb()
		_check(box.size.distance_to(Props.size(name)) < 0.02, "%s is %s, the catalogue says %s" % [name, box.size, Props.size(name)])
		var long := maxf(box.size.x, maxf(box.size.y, box.size.z))
		_check(long > 0.03 and long < 8.0, "%s is %.2f m long" % [name, long])
		_check(absf(box.position.y) < 0.02, "%s does not stand on its base: %.3f" % [name, box.position.y])
		_check(mesh.get_surface_count() <= 2, "%s takes %d draws" % [name, mesh.get_surface_count()])
		for s in mesh.get_surface_count():
			_check(mesh.surface_get_material(s) != null, "%s surface %d has no material" % [name, s])
		_check(int(row.triangles) < 20000, "%s has %d triangles" % [name, row.triangles])
		_check(row.get("source", "") != "", name + " names no source")
		if row.get("solid", "none") != "none": _check(Props.solid(name) != null, name + " has no solid")
		var node := Props.make(name)
		_check(node != null, name + " cannot be made")
		if node: node.free()

func _trees() -> void:
	const Trees := preload("res://nature/trees.gd")
	_check(Trees.species().size() == 9, "nine species")
	for name: String in Trees.table():
		var row: Dictionary = Trees.table()[name]
		var kind := name.get_slice("_", 0)
		var which := int(name.get_slice("_", 1))
		_check(row.height > 2.0 and row.height < 22.0, "%s is %.1f m high" % [name, row.height])
		_check(row.girth > 0.0 and row.girth < 1.3, "%s has a stem of %.2f m" % [name, row.girth])
		_check(row.has("frame") and row.frame >= row.height, name + " was not photographed")
		for level: String in ["near", "mid"]:
			var mesh := Trees.mesh(kind, which, level)
			_check(mesh != null, "%s has no %s mesh" % [name, level])
			if mesh == null: continue
			var box := mesh.get_aabb()
			_check(absf(box.end.y - row.height) < 1.5, "%s %s is %.1f m high" % [name, level, box.end.y])
			_check(box.position.y < 0.0 and box.position.y > -1.5, "%s %s starts at %.2f" % [name, level, box.position.y])
			for s in mesh.get_surface_count(): _check(mesh.surface_get_material(s) != null, name + " has a bare surface")
	var records := []
	for kind: String in Trees.PLANTS:
		_check(Trees.plant(kind) != null, kind + " cannot be made")
		records.append({"kind": kind, "at": Vector3.ZERO})
	for kind in Trees.species(): records.append({"kind": kind, "at": Vector3(9, 0, 9)})
	var holder := Node3D.new()
	_check(Trees.scatter(holder, records).get_child_count() == Trees.PLANTS.size() + 9 * 3 + 1, "scatter makes the nodes it should")
	holder.free()

func _hills() -> void:
	const Hills := preload("res://nature/hills.gd")
	var hills := Hills.build()
	var box := AABB()
	var count := 0
	for node in hills.get_children():
		if node is MeshInstance3D:
			box = box.merge(node.get_aabb())
			count += node.mesh.surface_get_array_index_len(0) / 3
			var points: PackedVector3Array = node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for p in points:
				if absf(p.x) < 189.9 and absf(p.z) < 209.9:
					_check(false, "%s covers the town at %s" % [node.name, p])
					break
	_check(count > 100000 and count < 250000, "hills have %d triangles" % count)
	_check(box.size.x > 30000.0 and box.size.z > 30000.0, "hills are %s" % box.size)
	_check(box.end.y > 500.0 and box.end.y < 1200.0, "hills rise %.0f m" % box.end.y)
	var sunset := Vector3(sin(deg_to_rad(241.0)), 0, -cos(deg_to_rad(241.0)))
	_check(Hills.skyline(sunset) < deg_to_rad(3.0), "the sun has its gap")
	hills.free()

func _rifle() -> void:
	const Rifle := preload("res://props/rifle.gd")
	var r: Node3D = Rifle.create()
	var muzzle: Vector3 = r.point("muzzle").position
	_check(muzzle.z < -0.8 and muzzle.z > -1.2, "muzzle at %s" % muzzle)
	for name: String in Rifle.POINTS: _check(r.point(name) != null, "rifle has no " + name)
	var bolt: Node3D = r.model.find_child("Bolt", true, false)
	var magazine: Node3D = r.model.find_child("Magazine", true, false)
	var rest := bolt.position
	r.cycle(0.45)
	_check(bolt.position.z - rest.z > 0.09, "the bolt draws %.3f m" % (bolt.position.z - rest.z))
	r.cycle(1.0)
	_check(bolt.position.distance_to(rest) < 0.001, "the bolt goes home")
	r.cycle(0.0)
	var seat := magazine.position
	r.reload(0.5)
	_check(seat.y - magazine.position.y > 0.15, "the magazine comes out")
	r.reload(0.0)
	_check(magazine.position.distance_to(seat) < 0.001, "the magazine goes in")
	_check(not r.model.find_child("Bipod", true, false).visible, "the bipod is put away")
	r.free()
	var low: MeshInstance3D = Rifle.low()
	var count: int = low.mesh.surface_get_array_index_len(0) / 3
	_check(count > 3000 and count < 5000, "the light rifle has %d triangles" % count)
	_check(absf(low.mesh.get_aabb().size.z - 1.35) < 0.05, "the light rifle is %.2f m" % low.mesh.get_aabb().size.z)
	low.free()
	var spent: MeshInstance3D = Rifle.spent()
	_check(absf(spent.mesh.get_aabb().size.y - 0.0665) < 0.001, "a .300 case is 66.5 mm")
	spent.free()
