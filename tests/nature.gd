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
