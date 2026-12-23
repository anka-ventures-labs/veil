extends SceneTree
## Bakes where people can walk, from the town's contact meshes, into
## city/navigation.res. Run after any change to the plan or the kit:
##   tools/godot.sh --headless --script res://tools/navigate.gd

func _initialize() -> void: call_deferred("_run")


func _run() -> void:
	var world: Node3D = load("res://world/world.gd").new()
	root.add_child(world)
	world.set_process(false)
	if world.city.missing: push_warning("Not built yet: %s" % world.city.missing)
	var mesh := NavigationMesh.new()
	mesh.cell_size = 0.2
	mesh.cell_height = 0.2
	mesh.agent_radius = 0.4
	mesh.agent_height = 1.8
	mesh.agent_max_climb = 0.4
	mesh.agent_max_slope = 40.0
	# Recast may otherwise leave the surface a metre off the floor.
	mesh.detail_sample_distance = 6.0
	mesh.detail_sample_max_error = 0.4
	mesh.region_min_size = 24.0
	mesh.filter_baking_aabb = AABB(Vector3(-160, -1.0, -180), Vector3(320, 14.0, 360))
	var source := NavigationMeshSourceGeometryData3D.new()
	source.add_faces(world.ground.mesh.get_faces(), Transform3D.IDENTITY)
	for stuff: String in world.city.solids: source.add_faces(world.city.solids[stuff], Transform3D.IDENTITY)
	var began := Time.get_ticks_msec()
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	print("%d walkable polygons in %d ms" % [mesh.get_polygon_count(), Time.get_ticks_msec() - began])
	var bad := ResourceSaver.save(mesh, "res://city/navigation.res", ResourceSaver.FLAG_COMPRESS)
	quit(1 if bad else 0)
