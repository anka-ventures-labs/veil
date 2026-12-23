extends SceneTree
## The greybox: can one walk from everywhere to everywhere that matters?
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ", what)
	if not ok: failures += 1

func way(w: Node3D, a: Vector3, b: Vector3) -> float:
	# The server gives up after 4096 polygons unless told not to.
	var ask := NavigationPathQueryParameters3D.new()
	ask.map = w.navigation_map
	ask.start_position = a
	ask.target_position = b
	ask.path_search_max_polygons = 0
	var got := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(ask, got)
	var path := got.path
	if path.is_empty(): return 999.0
	return path[-1].distance_to(b)

func run() -> void:
	var script: GDScript = load("res://tests/greybox.gd")
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var t := Time.get_ticks_msec()
	var w: Node3D = script.new()
	root.add_child(w)
	print("built in ", Time.get_ticks_msec() - t, " ms, ", w.get_child_count(), " nodes")
	for i in 3: await physics_frame
	var from := Vector3(40, 0, 0)
	var blocked := 0
	for r in w.plan.routes:
		for p in r.points:
			var off := way(w, from, Vector3(p[0], p[1], p[2]))
			if off > 1.2: check(false, "%s %s is %.1f m off the way" % [r.id, p, off])
	for kind in ["chest", "hide", "hideout", "post", "trader", "drum", "pray", "desk", "ladder", "notice", "stall"]:
		for m in w.marks(kind):
			if m.at.y > 2.0: continue
			var off := way(w, from, m.at)
			if off > 2.2:
				print("shut off: %s %s %s by %.1f m" % [kind, m.at, m.get("place", ""), off])
				blocked += 1
	# The plan strews a few props that close a courtyard gate.
	check(blocked <= 6, "%d places nobody can walk to" % blocked)
	check(w.light_at(Vector3(0, 1, 30)) > 0.4, "light by day")
	w.hour = 0.0
	check(w.light_at(Vector3(-100, 1, 125)) < 0.1, "dark at night")
	check(w.district(Vector3(0, 0, -100)) == "Jade Palace", "district")
	quit(1 if failures else 0)
