extends SceneTree
## Bakes where people can walk, from contact meshes. Run after any change to
## the plan, the kit or the country:
##   tools/godot.sh --headless --script res://tools/navigate.gd [-- place=ID] [town | outside]
## The town goes into city/navigation.res. The country outside goes into
## city/navigation_outside.res, coarser and by gentler slopes, so that people
## keep to the ways and the map stays small. The two meet at x 160 and z 180,
## on the causeways, where world.gd lets the engine join their edges.
## A place whose land runs through under its houses says in `baked` how far the
## fine map goes. The coarse one of the country begins there.

const Trees := preload("res://nature/trees.gd")
const Props := preload("res://props/props.gd")
const Dressing := preload("res://world/dressing.gd")
const Country := preload("res://world/country.gd")
const Places := preload("res://places/places.gd")

var site: Dictionary
## Where the town's own map ends.
var town: Rect2

func _initialize() -> void: call_deferred("_run")


func _run() -> void:
	var asked := Array(OS.get_cmdline_user_args())
	site = Places.row(Places.first())
	for a: String in asked: if a.begins_with("place="): site = Places.row(a.trim_prefix("place="))
	asked = asked.filter(func(a: String) -> bool: return not a.begins_with("place="))
	town = Places.box(site.baked)
	var world: Node3D = load("res://world/world.gd").new()
	world.site = site
	world.keep_solids = true
	root.add_child(world)
	world.set_process(false)
	if world.city.missing: push_warning("Not built yet: %s" % world.city.missing)
	var bad := 0
	if asked.is_empty() or "town" in asked: bad += _town(world)
	if asked.is_empty() or "outside" in asked: bad += _outside(world)
	quit(1 if bad else 0)


func _town(world: Node3D) -> int:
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
	mesh.filter_baking_aabb = AABB(Vector3(town.position.x, -1.0 if site.streets else -4.0, town.position.y), Vector3(town.size.x, site.ways_high + 1.0 if site.streets else 17.0, town.size.y))
	var source := NavigationMeshSourceGeometryData3D.new()
	source.add_faces(world.ground.mesh.get_faces() if site.streets else world.country.around(town.grow(4.0)), Transform3D.IDENTITY)
	# Lingzhou also has collision shapes on its barrels, lamps and gate
	# lions. Both the gold line and walkers need to go round them.
	_stand(world, source, true)
	for stuff: String in world.city.solids: source.add_faces(world.city.solids[stuff], Transform3D.IDENTITY)
	# Nobody is led onto ground that is sealed for now.
	for s: Dictionary in site.sealed:
		# With `ways` they are laid all the same, for the day when it opens.
		if s.get("ways", false) or not s.has("box"): continue
		var b: Array = s.box
		source.add_projected_obstruction(PackedVector3Array([Vector3(b[0], 0, b[1]), Vector3(b[2], 0, b[1]), Vector3(b[2], 0, b[3]), Vector3(b[0], 0, b[3])]), -2.0, 40.0, true)
	var bad := _bake(mesh, source, site.navigation[0])
	if site.ground.is_empty(): return bad
	return _prune(world, mesh, site.navigation[0])


## A large town has roofs and ledges by the hundred that no way leads to. The
## engine looks through every polygon to find where somebody stands, so only
## those stay on which the plan puts anybody.
func _prune(world: Node3D, mesh: NavigationMesh, path: String) -> int:
	var parent := {}
	var top := func(a: int) -> int:
		while parent[a] != a: a = parent[a]
		return a
	for i in mesh.get_polygon_count():
		var p := mesh.get_polygon(i)
		for a in p: if not parent.has(a): parent[a] = a
		for a in p: parent[top.call(a)] = top.call(p[0])
	var near := {}
	var points := mesh.vertices
	for a: int in parent:
		var cell := Vector2i(floori(points[a].x / 4.0), floori(points[a].z / 4.0))
		if not near.has(cell): near[cell] = []
		near[cell].append(a)
	var wanted: Array = []
	for r: Dictionary in world.plan.routes: for p: Array in r.points: wanted.append(Vector3(p[0], p[1], p[2]))
	for s: Dictionary in world.plan.spots: wanted.append(Vector3(s.at[0], s.at[1], s.at[2]))
	for m: Dictionary in world.city.marks + world.plan.marks:
		if m.kind in ["post", "drum", "perch", "start", "chest", "trader", "stall", "seat", "home", "hideout"]: wanted.append(m.at if m.at is Vector3 else Vector3(m.at[0], m.at[1], m.at[2]))
	var kept := {}
	for at: Vector3 in wanted:
		var best := -1
		var least := 4.0
		for dx in 3:
			for dz in 3:
				for a: int in near.get(Vector2i(floori(at.x / 4.0) + dx - 1, floori(at.z / 4.0) + dz - 1), []):
					var far := points[a].distance_to(at)
					if far < least:
						least = far
						best = a
		if best >= 0: kept[top.call(best)] = true
	var polygons: Array = []
	for i in mesh.get_polygon_count(): if kept.has(top.call(mesh.get_polygon(i)[0])): polygons.append(mesh.get_polygon(i))
	mesh.clear_polygons()
	var to := {}
	var out := PackedVector3Array()
	for p: PackedInt32Array in polygons:
		for k in p.size():
			if not to.has(p[k]):
				to[p[k]] = out.size()
				out.append(points[p[k]])
			p[k] = to[p[k]]
	mesh.vertices = out
	for p: PackedInt32Array in polygons: mesh.add_polygon(p)
	print("  of these %d are on ground that somebody can be on" % polygons.size())
	return ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)


func _outside(world: Node3D) -> int:
	var mesh := NavigationMesh.new()
	mesh.cell_size = 0.3
	mesh.cell_height = 0.2
	# A hand more than a body, so that nobody is led along the very edge of a path.
	mesh.agent_radius = 0.6
	mesh.agent_height = 1.8
	mesh.agent_max_climb = 0.2
	mesh.agent_max_slope = 33.0
	mesh.edge_max_error = 1.3
	mesh.edge_max_length = 0.0
	mesh.detail_sample_distance = 10.0
	mesh.detail_sample_max_error = 1.4
	mesh.region_min_size = 40.0
	mesh.region_merge_size = 60.0
	var reach: Rect2 = world.country.reach
	mesh.filter_baking_aabb = AABB(Vector3(reach.position.x + 2.0, -4.0, reach.position.y + 2.0), Vector3(reach.size.x - 4.0, 140.0, reach.size.y - 4.0))
	var source := NavigationMeshSourceGeometryData3D.new()
	if site.streets: source.add_faces(world.country.faces(), Transform3D.IDENTITY)
	else:
		# The land less what the fine map has.
		var all: PackedVector3Array = world.country.faces(56.0, 20.0)
		var kept := PackedVector3Array()
		for i in range(0, all.size(), 3):
			if not town.has_point(Vector2((all[i].x + all[i + 1].x + all[i + 2].x) / 3.0, (all[i].z + all[i + 1].z + all[i + 2].z) / 3.0)): kept.append_array([all[i], all[i + 1], all[i + 2]])
		source.add_faces(kept, Transform3D.IDENTITY)
	# The town's ground beyond the town's map: the causeways and the strip past the moat.
	for box: Array in [] if not site.streets else site.joins:
		var a := Vector3(box[0], 0, box[1])
		var c := Vector3(box[2], 0, box[3])
		source.add_faces(PackedVector3Array([a, Vector3(c.x, 0, a.z), c, a, c, Vector3(a.x, 0, c.z)]), Transform3D.IDENTITY)
	var inner := town.grow(-3.0 if site.streets else -0.5)
	for stuff: String in world.city.solids:
		var all: PackedVector3Array = world.city.solids[stuff]
		var kept := PackedVector3Array()
		for i in range(0, all.size(), 3):
			if not inner.has_point(Vector2(all[i].x, all[i].z)): kept.append_array([all[i], all[i + 1], all[i + 2]])
		if not kept.is_empty(): source.add_faces(kept, Transform3D.IDENTITY)
	_stand(world, source)
	return _bake(mesh, source, site.outside, func(p: Vector3) -> float:
		# Few triangles over rough ground: at least their corners lie on it.
		var g: float = world.country.height(p.x, p.z)
		return g + 0.2 if absf(p.y - g) < 2.5 else p.y)


## Stems, stones and goods beside the ways, to be walked round. The engine cuts
## them out after it has kept clear of walls, so they bring their own margin.
func _stand(world: Node3D, source: NavigationMeshSourceGeometryData3D, within := false) -> void:
	var round_ := func(at: Vector3, half: Vector2, yaw: float) -> void:
		var turn := Basis(Vector3.UP, yaw)
		var out := PackedVector3Array()
		for k: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: out.append(at + turn * Vector3(k[0] * half.x, 0, k[1] * half.y))
		source.add_projected_obstruction(out, at.y - 1.0, 4.0, true)
	# Within a town's streets there is less room to go round things.
	var room := 0.42 if within and site.streets else 0.7
	var outside := func(at: Array) -> bool: return town.has_point(Vector2(at[0], at[2])) == within
	for t: Dictionary in world.plan.trees:
		if outside.call(t.at): round_.call(Vector3(t.at[0], t.at[1], t.at[2]), Vector2.ONE * (Trees.solid(t.species, int(t.variant)).radius + room), 0.0)
	var by_way := {}
	var each: Dictionary = world.country.ways()
	for name: String in each:
		for p: Array in each[name].points:
			for a in 25:
				for b in 25: by_way[Vector2i(floori(p[0] / 4.0) + a - 12, floori(p[2] / 4.0) + b - 12)] = true
	for kind: String in world.plan.get("wood", {}):
		for t: Array in world.plan.wood[kind]:
			if by_way.has(Vector2i(floori(t[0] / 4.0), floori(t[2] / 4.0))): round_.call(Vector3(t[0], t[1], t[2]), Vector2.ONE * (Trees.solid(kind, int(t[5])).radius + room), 0.0)
	for s: Vector4 in world.rocks.solids: if town.has_point(Vector2(s.x, s.y)) == within: round_.call(Vector3(s.x, s.w - 0.5, s.y), Vector2.ONE * (s.z + room), 0.4)
	# Chests are marked separately from scenery. Keep the starting
	# spaces clear too, including the chest on the way from the
	# ferry steps to the muster book. Leave a shoulder's width.
	if within and site.streets:
		const Chest := preload("res://game/chests.gd")
		var half:=Vector2(Chest.BOX.x,Chest.BOX.z)*Chest.LARGE*.5+Vector2.ONE*(room+.14)
		for box:Dictionary in world.marks("chest"):
			if town.has_point(Vector2(box.at.x,box.at.z)):
				round_.call(box.at,half,box.yaw)
	for p: Dictionary in world.plan.props:
		var name: String = Dressing.ALSO.get(p.name, p.name)
		if not outside.call(p.at) or p.has("float") or not Props.has(name) or Props.solid(name) == null: continue
		var size := Props.size(name)
		if Props.table()[name].get("solid", "") == "post": size = Vector3(0.3, 1, 0.3)
		round_.call(Vector3(p.at[0], p.at[1], p.at[2]), Vector2(size.x, size.z) * 0.5 + Vector2(room + 0.05, room + 0.05), p.yaw)


func _bake(mesh: NavigationMesh, source: NavigationMeshSourceGeometryData3D, path: String, settle := Callable()) -> int:
	var began := Time.get_ticks_msec()
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	print("%s: %d walkable polygons in %d ms" % [path.get_file(), mesh.get_polygon_count(), Time.get_ticks_msec() - began])
	if settle.is_valid():
		var points := mesh.vertices
		for i in points.size(): points[i].y = settle.call(points[i])
		mesh.vertices = points
	# One map takes meshes of one cell only. The corners lie on both grids.
	mesh.cell_size = 0.2
	mesh.agent_radius = 0.4
	if path == "res://city/navigation.res": _clean_steps(mesh)
	return ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)


## At one stair Recast can lay a second surface across a finished one.
## Only discard a fan if all of its rim edges already meet two other
## triangles. Collapse coincident samples (a few millimetres apart)
## before counting. Never remove a lone triangle for being small.
func _clean_steps(mesh: NavigationMesh) -> void:
	var points: PackedVector3Array = mesh.vertices
	var at := {}
	var index: Array[int] = []
	var keep := PackedVector3Array()
	for v: Vector3 in points:
		var key := Vector3i((v * 100.).floor())
		if at.has(key) and v.distance_to(keep[at[key]]) < .01:
			index.append(at[key])
		else:
			at[key] = keep.size()
			index.append(keep.size())
			keep.append(v)
	var edges := {}
	var around := {}
	var triangles: Array[PackedInt32Array] = []
	for i in mesh.get_polygon_count():
		var face: PackedInt32Array = mesh.get_polygon(i)
		if face.size() != 3: return
		for k in 3: face[k] = index[face[k]]
		if face[0] == face[1] or face[1] == face[2] or face[2] == face[0]: continue
		for k in 3:
			var a := face[k]
			var b := face[(k + 1) % 3]
			var edge := Vector2i(mini(a,b), maxi(a,b))
			edges[edge] = edges.get(edge, 0) + 1
			if not around.has(a): around[a] = []
			around[a].append(triangles.size())
		triangles.append(face)
	var omit := {}
	for centre: int in around:
		if around[centre].size() < 3: continue
		var doubled := true
		for i: int in around[centre]:
			var face: PackedInt32Array = triangles[i]
			var k := face.find(centre)
			var a := face[(k + 1) % 3]
			var b := face[(k + 2) % 3]
			if edges[Vector2i(mini(a,b), maxi(a,b))] < 3 or edges[Vector2i(mini(a,centre),maxi(a,centre))] != 2:
				doubled = false
				break
		if doubled:
			for i: int in around[centre]: omit[i] = true
	mesh.clear_polygons()
	mesh.vertices = keep
	for i in triangles.size():
		if not omit.has(i): mesh.add_polygon(triangles[i])
	print("Market walkways: %d coincident points, %d duplicate faces, %d remaining" % [points.size()-keep.size(),omit.size(),mesh.get_polygon_count()])
