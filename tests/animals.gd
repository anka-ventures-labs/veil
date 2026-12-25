extends SceneTree
## Headless check of animals/horse.gd: that hooves which carry do not slide, come
## down in the order of the gait and as long as they should; that no joint bends
## the wrong way; that the saddle rides evenly; that every act and pose is there,
## ends, and leaves him on his feet.
##   tools/godot.sh --headless --script res://tests/animals.gd
const Horse := preload("res://animals/horse.gd")
const Stride := preload("res://animals/stride.gd")
const DT := 1.0 / 60
var bad := 0
var held := 0


func _init() -> void:
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	if ok: held += 1
	else:
		bad += 1
		printerr("  FAIL ", what)


func made(kind: String, number := 3) -> Node3D:
	var h := Horse.create(kind, number)
	root.add_child(h)
	h.set_process(false)
	return h


func step(h: Node3D, speed: float, turn := 0.0, dt := DT) -> void:
	h.rotation.y += turn * dt
	var way := -h.global_basis.z * speed
	h.position += way * dt
	h.move(way, turn)
	h._process(dt)


## How each joint is bent, degrees, more than 0 forward: local turns about X.
func bent(h: Node3D, bone: String) -> float:
	return rad_to_deg(h._bones.get_bone_pose_rotation(h._id[bone]).get_euler().x)


func run() -> void:
	for kind: String in Horse.KINDS:
		var h := made(kind)
		for i in 30: h._process(DT)
		var tall: float = h.size.withers
		check(h.size.length > tall * 1.2 and h.size.length < tall * 1.9 and h.size.width > 0.3 and h.size.width < 0.8, "%s size %s" % [kind, h.size])
		for f in 4: check(absf(h.sole(f).y) < 0.012, "%s foot %d stands at %.3f" % [kind, f, h.sole(f).y])
		going(h, kind)
		acting(h, kind)
		h.queue_free()
	ordered()
	stopped()
	asked()
	far_off()
	await hilly()
	dear()
	print("%d held, %d did not" % [held, bad])
	quit(1 if bad else 0)


func going(h: Node3D, kind: String) -> void:
	var speeds := [0.9, 1.6, 3.0, 4.2, 6.5, 8.0, 12.0, 14.0]
	if kind in ["pony", "mule"]: speeds[-1] = 11.0
	if kind == "ox": speeds = [0.8, 1.3]
	for speed: float in speeds:
		for turn: float in ([0.0, 0.5] if speed < 9.0 else [0.0]):
			var what := "%s at %.1f turning %.1f" % [kind, speed, turn]
			var v := 0.0
			while v < speed: v = minf(speed, v + 4.0 * DT); step(h, v, turn)
			for i in 90: step(h, speed, turn)
			var was := []
			var on := [0, 0, 0, 0]
			var worst := 0.0
			var deep := 0.0
			var off := 0.0
			var seat := []
			var wrong := ""
			var last := []
			var jerk := 0.0
			var which := ""
			for i in 240:
				step(h, speed, turn)
				for f in 4:
					var at: Vector3 = h._legs[f].at
					if h.planted(f):
						on[f] += 1
						if was.size() == 4 and was[f][1]: worst = maxf(worst, Vector2(at.x - was[f][0].x, at.z - was[f][0].z).length())
						# Where the bones put the hoof, against the place it is pinned to. The hoof rolls over
						# its toe at the end and only then leaves its place.
						var along: float = h._along(f) / h._share
						if along < 0.70: off = maxf(off, h.sole(f).distance_to(at))
					deep = minf(deep, h.sole(f).y)
				was = range(4).map(func(f: int) -> Array: return [h._legs[f].at, h.planted(f)])
				# In himself: how the seat moves against the way he goes.
				seat.append(h.global_transform.affine_inverse() * h.saddle().origin)
				for n in ["FL", "FR"]:
					var knee := bent(h, n + "Cann")
					# At rest it is bent back by up to 7 degrees, as it stands in the mesh: 0 is that, not straight.
					if knee > 8.0 or knee < -140.0: wrong = "%sknee %.0f" % [n, knee]
				for n in ["HL", "HR"]:
					var hock := bent(h, n + "Shank")
					if hock < -40.0 or hock > 125.0: wrong = "%shock %.0f" % [n, hock]
					if bent(h, n + "Shin") > 40.0: wrong = "%sstifle %.0f" % [n, bent(h, n + "Shin")]
				var turns := range(h._bones.get_bone_count()).map(func(b: int) -> Quaternion: return h._bones.get_bone_pose_rotation(b))
				if last.size():
					for b in turns.size(): 
						if (last[b] as Quaternion).angle_to(turns[b]) > jerk:
							jerk = (last[b] as Quaternion).angle_to(turns[b])
							which = "%s %.2f %s" % [h._bones.get_bone_name(b), h._phase, h._legs.map(func(l: Object) -> float: return snappedf(l.u, 0.01))]
				last = turns
			check(h.gait == Stride.gait_for(speed, h.gait), "%s goes %s" % [what, h.gait])
			check(worst < 0.0001, "%s a pinned hoof slid %.4f m in a frame" % [what, worst])
			check(off < (0.035 if turn == 0.0 else 0.05), "%s the leg does not reach its hoof by %.3f m" % [what, off])
			check(deep > -0.05, "%s a hoof %.3f m in the ground" % [what, -deep])
			check(wrong == "", "%s bends wrongly: %s" % [what, wrong])
			check(jerk < 0.75 if speed < 9.0 else jerk < 1.0, "%s a joint jumps %.2f rad in a frame, %s" % [what, jerk, which])
			var share := 0.0
			for f in 4: share += on[f] / 960.0
			var due: float = Stride.down_share(h.gait, speed, h.size.withers)
			check(absf(share - due) < 0.05, "%s hooves are down %.2f of the time, not %.2f" % [what, share, due])
			var lo := Vector3.INF
			var hi := -Vector3.INF
			for p: Vector3 in seat: lo = lo.min(p); hi = hi.max(p)
			var most: float = {"walk": 0.09, "trot": 0.12, "canter": 0.17, "gallop": 0.15}[h.gait] * h.size.withers / 1.4
			check(hi.y - lo.y < most and hi.y - lo.y > 0.003, "%s the saddle rises and falls %.3f m" % [what, hi.y - lo.y])
			check(hi.x - lo.x < 0.07 and hi.z - lo.z < 0.09, "%s the saddle sways %.3f and goes to and fro %.3f m" % [what, hi.x - lo.x, hi.z - lo.z])
	for i in 200: step(h, 0.0)


func acting(h: Node3D, kind: String) -> void:
	var ends := {}
	h.act_done.connect(func(n: String) -> void: ends[n] = true)
	for a: String in Horse.ACTS:
		if a == "fall": continue
		var before := range(h._bones.get_bone_count()).map(func(b: int) -> Quaternion: return h._bones.get_bone_pose_rotation(b))
		var long: float = h.act(a)
		check(long > 0.5, "%s act %s" % [kind, a])
		var most := 0.0
		var low := 9.0
		for i in int(long / DT) + 2:
			h._process(DT)
			low = minf(low, h.mouth().y)
			for b in before.size(): most = maxf(most, (before[b] as Quaternion).angle_to(h._bones.get_bone_pose_rotation(b)))
		if kind != "ox": check(ends.has(a), "%s act %s never ends" % [kind, a])
		check(most > 0.05, "%s act %s cannot be seen" % [kind, a])
		if a in ["graze", "drink"]: check(low < 0.10, "%s %ss at %.2f m" % [kind, a, low])
		for i in 90: h._process(DT)
		for f in 4: check(absf(h.sole(f).y) < 0.02, "%s foot %d hangs at %.3f after %s" % [kind, f, h.sole(f).y, a])
	for p: String in Horse.POSES:
		h.pose(p)
		for i in 240: h._process(DT)
		if p == "graze": check(h.mouth().y < 0.10, "%s grazes at %.2f m" % [kind, h.mouth().y])
		if p in ["stand", "rest", "tied"]: check(h.mouth().y > 0.5, "%s pose %s, mouth at %.2f" % [kind, p, h.mouth().y])
		if p == "down": check(h.saddle().origin.y < 0.75 * h.size.saddle, "%s lies %.2f high" % [kind, h.saddle().origin.y])
	h.pose("stand")
	for i in 240: h._process(DT)
	check(absf(h.saddle().origin.y - h.size.saddle) < 0.05, "%s does not get up: saddle at %.2f" % [kind, h.saddle().origin.y])
	h.act("fall")
	for i in 240: h._process(DT)
	check(h.saddle().basis.y.y < 0.35, "%s is not on his side after a fall" % kind)
	check(h.act("rear") == 0.0, "%s rears lying dead" % kind)


## Which foot follows which, from the hooves that are heard.
func ordered() -> void:
	var want := {1.5: ["3120", 4], 3.6: ["pairs", 2], 6.5: ["three", 3], 12.0: ["four", 4]}
	for speed: float in want:
		var h := made("courier")
		var beats := []
		h.hoof.connect(func(f: int, _at: Vector3, _hard: float) -> void: beats.append([f, h.get_meta("now")]))
		var v := 0.0
		var now := 0.0
		for i in 700:
			v = minf(speed, v + 4.0 * DT / 2)
			now += DT / 2
			h.set_meta("now", now)
			step(h, v, 0.0, DT / 2)
		var stride := 1.0 / Stride.rate(speed, h.size.withers)
		# The last whole stride, from the hind foot that begins it.
		var first: int = 3 if h._lead > 0 else 2
		var from := -1
		for i in beats.size() - 5: if beats[i][0] == first: from = i
		var feet := beats.slice(from, from + 4).map(func(b: Array) -> int: return b[0])
		var gaps := beats.slice(from, from + 5).map(func(b: Array) -> float: return (b[1] - beats[from][1]) / stride)
		var text := "%s %s" % [feet, gaps.map(func(g: float) -> float: return snappedf(g, 0.01))]
		var trail: int = 0 if h._lead < 0 else 1   # the forefoot that lands first
		var lead := trail ^ 1
		check(from >= 0 and absf(gaps[4] - 1.0) < 0.04, "%s stride does not come round: %s" % [h.gait, text])
		match h.gait:
			"walk":
				# Lateral sequence, four even beats: hind, fore of the same side, other hind, its fore.
				check(feet == [3, 1, 2, 0] or feet == [2, 0, 3, 1], "walk order " + text)
				for i in 4: check(absf(gaps[i + 1] - gaps[i] - 0.25) < 0.05, "walk beats " + text)
			"trot":
				# Fore and hind of opposite sides together, the other two half a stride later.
				var at := {}
				for i in 4: at[feet[i]] = gaps[i]
				check(at.size() == 4 and absf(wrapf(at[3] - at[0], -0.5, 0.5)) < 0.04 and absf(wrapf(at[1] - at[2], -0.5, 0.5)) < 0.04 and absf(fposmod(at[1] - at[3], 1.0) - 0.5) < 0.05, "trot pairs " + text)
			"canter":
				check([feet[1], feet[2]].has(first ^ 1) and [feet[1], feet[2]].has(trail) and feet[3] == lead and absf(gaps[2] - gaps[1]) < 0.06, "canter three beats " + text)
				check(1.0 - gaps[3] > Stride.down_share("canter", speed, h.size.withers), "canter has no moment in the air " + text)
			"gallop":
				check(feet == [first, first ^ 1, trail, lead], "gallop order " + text)
				check(1.0 - gaps[3] - Stride.down_share("gallop", speed, h.size.withers) > 0.10, "gallop has no moment in the air " + text)
		h.queue_free()


## From full speed to a stand and turned on the spot: every foot ends under him.
func stopped() -> void:
	var h := made("war")
	for i in 180: step(h, minf(12.0, i * 0.1))
	for i in 150: step(h, 0.0)
	for f in 4:
		var home: Vector3 = h.global_transform * h._legs[f].stand
		check(h.planted(f) and home.distance_to(h._legs[f].at) < 0.13, "stops with foot %d %.2f m out of place" % [f, home.distance_to(h._legs[f].at)])
	for i in 120: step(h, 0.0, 1.2)
	for i in 120: step(h, 0.0)
	for f in 4:
		var home: Vector3 = h.global_transform * h._legs[f].stand
		check(home.distance_to(h._legs[f].at) < 0.13, "turned on the spot, foot %d stayed %.2f m behind" % [f, home.distance_to(h._legs[f].at)])
	h.queue_free()


func asked() -> void:
	var h := made("pony")
	for i in 60: h._process(DT)
	var sad: Transform3D = h.saddle()
	check(absf(sad.origin.y - h.size.saddle) < 0.05 and sad.basis.z.dot(h.global_basis.z) > 0.99, "saddle %s" % sad)
	for s: String in ["stirrup", "rein", "bit"]:
		check(h.call(s, "L").x < -0.03 and h.call(s, "R").x > 0.03 and h.call(s, -1).distance_to(h.call(s, "L")) < 0.001, "%s left %s right %s" % [s, h.call(s, "L"), h.call(s, "R")])
	check(sad.origin.y - h.stirrup(1).y > 0.45, "stirrup %.2f under the seat" % (sad.origin.y - h.stirrup(1).y))
	check(h.mouth().z < -0.7, "mouth %s" % h.mouth())
	h.tack(false)
	check(not h.tacked(), "tack stays on")
	h.look_at_point(Vector3(4, 1, 0.5))
	for i in 180: h._process(DT)
	check(h.mouth().x > 0.35, "does not look right: %s" % h.mouth())
	h.look_at_point(null)
	for c in ["bay", "chestnut", "black", "grey", "dun"]:
		h.wear(c)
		check(h.coat == c, "coat " + c)
	var seen := {}
	for i in 40:
		var o := Horse.create("pony", i)
		seen[o.coat] = true
		o.free()
	check(seen.size() >= 5, "ponies come in %s" % [seen.keys()])
	h.queue_free()


## Up a slope of 12 degrees every hoof stands on it and the trunk goes with it.
func hilly() -> void:
	var hill := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(20, 1, 200)
	shape.shape = slab
	shape.position.y = -0.5
	hill.add_child(shape)
	root.add_child(hill)
	hill.rotation.x = deg_to_rad(12.0)
	for i in 3: await physics_frame
	var h := made("pony")
	var worst := 0.0
	var tilt := 0.0
	for i in 420:
		h.position += Vector3(0, 0, -1.5 * DT)
		h.position.y = -h.position.z * tan(deg_to_rad(12.0))
		h.move(Vector3(0, 0, -1.5), 0.0)
		h._process(DT)
		if i > 200:
			tilt = rad_to_deg(asin(-h.saddle().basis.z.y * -1.0))
			for f in 4:
				var at: Vector3 = h._legs[f].at
				if h.planted(f): worst = maxf(worst, absf(at.y + at.z * tan(deg_to_rad(12.0))))
	check(worst < 0.02, "on a slope a hoof stands %.3f m off the ground" % worst)
	check(absf(absf(tilt) - 12.0) < 4.0, "on a slope of 12 degrees the trunk tilts %.1f" % tilt)
	hill.queue_free()
	h.queue_free()
	await process_frame


## Seldom updated and far away he still keeps his feet.
func far_off() -> void:
	var h := made("courier")
	h.detail(2)
	for i in 400: step(h, minf(6.0, i * 0.05))
	var slid := 0.0
	var was := []
	for i in 200:
		step(h, 6.0)
		if was.size() == 4:
			for f in 4: if h.planted(f) and was[f][1]: slid = maxf(slid, (h._legs[f].at as Vector3).distance_to(was[f][0]))
		was = range(4).map(func(f: int) -> Array: return [h._legs[f].at, h.planted(f)])
	check(slid < 0.0001, "far off a hoof slides %.3f" % slid)
	h.queue_free()


## What one costs, in triangles and in time to pose, beside a person.
func dear() -> void:
	var Person := load("res://people/person.gd")
	var h := made("war")
	var tris := 0
	for m: MeshInstance3D in h._meshes.values(): tris += m.mesh.surface_get_array_index_len(0) / 3
	check(tris < 40000, "%d triangles" % tris)
	var t := Time.get_ticks_usec()
	for i in 1000: step(h, 6.0)
	var horse := (Time.get_ticks_usec() - t) / 1000.0
	var p: Node3D = Person.create("guard", 3)
	root.add_child(p)
	p.set_process(false)
	t = Time.get_ticks_usec()
	for i in 1000: p.move(Vector3(0, 0, -1.5)); p._process(DT)
	print("  triangles %d; to pose, microseconds a frame on this machine: horse %.0f, person %.0f" % [tris, horse, (Time.get_ticks_usec() - t) / 1000.0])
	h.queue_free()
	p.queue_free()
