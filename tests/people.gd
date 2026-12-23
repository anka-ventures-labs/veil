extends SceneTree
## Headless check of people/person.gd and people/arms.gd: every role, outfit,
## prop, pose and act; that hips, feet and head stay where a body has them;
## and that a planted foot keeps its place on the ground.
##   tools/godot.sh --headless --script res://tests/people.gd
const Person := preload("res://people/person.gd")
const Arms := preload("res://people/arms.gd")
const PROPS := ["spear", "crossbow", "sword", "lantern", "basket", "pole", "broom", "fan", ""]
var bad := 0

func _init() -> void:
	run.call_deferred()

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("FAIL ", what)

func bone(p: Node3D, name: String) -> Vector3:
	return p._world() * p._bones.get_bone_global_pose(p._bones.find_bone(name)).origin

func rest(p: Node3D, name: String) -> float:
	var b: int = p._bones.find_bone(name)
	return p._bones.get_bone_global_rest(b).origin.y * p._scale

func go(p: Node3D, seconds: float) -> void:
	for i in roundi(seconds * 60): p._process(1.0 / 60)

# How far the lower foot is above where a sole would touch.
func gap(p: Node3D) -> float:
	var least := INF
	for b in ["L Foot", "R Foot", "L Toe0", "R Toe0"]: least = minf(least, bone(p, b).y - rest(p, b))
	return least

func run() -> void:
	for role in Person.ROLES:
		for seed in [3, 4]:
			var p := Person.create(role, seed)
			root.add_child(p)
			p.set_process(false)
			go(p, 1.0)
			var tall: float = p.head().y
			check(tall > 1.32 and tall < 1.75, "%s head at %.2f" % [role, tall])
			check(absf(gap(p)) < 0.035, "%s stands %.3f off the ground" % [role, gap(p)])
			var there := {}
			p.act_done.connect(func(n: String) -> void: there[n] = true)
			for pose in Person.POSES:
				p.pose(pose)
				go(p, 0.8)
				if pose == "sit": check(absf(bone(p, "Pelvis").y - 0.55) < 0.12, "%s sits at %.2f" % [role, bone(p, "Pelvis").y])
				if pose in ["idle", "guard", "talk", "listen", "sweep", "work", "aim", "ready"]: check(absf(gap(p)) < 0.05, "%s %s %.3f off the ground" % [role, pose, gap(p)])
			p.pose("idle")
			for a in Person.ACTS:
				var length: float = p.act(a)
				check(length > 0.1, "%s act %s" % [role, a])
				if seed == 3: go(p, length + 0.1); check(there.has(a), "%s act %s never ends" % [role, a])
			p.pose("idle"); go(p, 1.0)
			p.look_at_point(p.head() + p.global_basis * Vector3(2, 0, -2))
			go(p, 1.5)
			var eyes: Vector3 = p._bones.get_bone_global_pose(p._bones.find_bone("Head")).basis.z
			check(eyes.x < -0.35, "%s does not turn to look (%.2f)" % [role, eyes.x])
			p.look_at_point(null)
			for l in [1, 2, 0]: p.detail(l); go(p, 0.1)
			check(p.grip("R") != null, role + " has no right hand")
			p.fall(Vector3(0, 0, 1 if seed == 3 else -1))
			go(p, 3.0)
			check(bone(p, "Pelvis").y < 0.30, "%s fell to %.2f" % [role, bone(p, "Pelvis").y])
			check(bone(p, "Head").y > -0.02, "%s lies in the ground" % role)
			p.limp(); go(p, 0.2)
			p.limp(false); go(p, 0.2)
			check(bone(p, "Pelvis").y < 0.30, role + " is not laid down")
			p.queue_free()
		await process_frame
	var one := Person.create("player", 1)
	root.add_child(one); one.set_process(false)
	for outfit in Person.ROLES:
		one.wear(outfit)
		for l in [1, 2, 0]: one.detail(l)
		go(one, 0.1)
	for prop in PROPS:
		one.hold(prop); go(one, 0.4)
		check(prop in ["", "sword"] or one._prop_node != null, "no %s in the hands" % prop)
	one.free()
	slide()
	arms()
	hold()
	print("people: ", "ok" if bad == 0 else "%d failures" % bad)
	quit(mini(bad, 100))

# Someone taken from behind is held against the other, not inside them.
func hold() -> void:
	for victim in ["guard", "townsman", "townswoman", "imperial"]:
		for seed in [1, 4]:
			var a := Person.create("player", 1)
			var b := Person.create(victim, seed)
			for p in [a, b]: root.add_child(p); p.set_process(false)
			b.position = -a.global_basis.z * 0.42
			for p in [a, b]: go(p, 0.5)
			a.act("grab"); b.act("grabbed")
			var least := INF
			var reach := INF
			for i in 128:
				for p in [a, b]: p._process(1.0 / 60)
				least = minf(least, a.head().distance_to(b.head()))
				reach = minf(reach, bone(a, "R Hand").distance_to(bone(b, "Neck")))
			check(least > 0.19, "heads %.2f m apart when a %s is taken" % [least, victim])
			check(reach < 0.24, "the arm stays %.2f m from the neck of a %s" % [reach, victim])
			a.free(); b.free()


# Walks each gait and measures how a foot moves while it bears the weight.
func slide() -> void:
	for row: Array in [["townsman", 0.9, false], ["townsman", 1.3, false], ["townsman", 1.7, false], ["townsman", 3.4, false], ["townsman", 5.0, false], ["townsman", 0.9, true],
			["townswoman", 1.1, false], ["townswoman", 3.2, false], ["elder", 0.8, false], ["guard", 1.2, false], ["guard", 3.6, false]]:
		var p := Person.create(row[0], 3)
		root.add_child(p); p.set_process(false)
		if row[0] == "guard": p.hold("spear")
		var v := Vector3(0, 0, -row[1])
		p.move(v, row[2])
		go(p, 1.5)
		var slip := 0.0
		var many := 0
		var was := {}
		for i in 180:
			p.position += v / 60.0
			p._process(1.0 / 60)
			for s in ["L", "R"]:
				var ball := bone(p, s + " Toe0")
				var down: bool = ball.y - rest(p, s + " Toe0") < 0.012
				if down and was.has(s): slip += Vector2(ball.x - was[s].x, ball.z - was[s].z).length() * 60; many += 1
				if down: was[s] = ball
				else: was.erase(s)
		var share: float = slip / maxf(many, 1) / row[1]
		print("  %-10s %.1f m/s %-14s planted foot moves at %2d%% of it" % [row[0], row[1], p._clip, roundi(share * 100)])
		check(many > 20 and share < 0.25, "%s slides at %.1f m/s" % [row[0], row[1]])
		p.free()

# The hands stay on the weapon through a whole bolt and magazine.
func arms() -> void:
	var gun := Node3D.new()
	for n: Array in [["grip", Vector3(0, -0.115, 0.075)], ["support", Vector3(0, -0.034, -0.27)]]:
		var m := Marker3D.new(); m.name = n[0]; m.position = n[1]; gun.add_child(m)
	var a := Arms.create()
	root.add_child(gun); root.add_child(a)
	for doing in ["", "bolt", "reload"]:
		for i in 11:
			a.follow(gun, doing, i / 10.0)
			for s in ["L", "R"]:
				var hand: Vector3 = a._bones.transform * a._bones.get_bone_global_pose(a._bones.find_bone(s + " Hand")).origin
				check(hand.is_finite() and hand.length() < 0.6, "%s hand at %s in %s" % [s, hand, doing])
	gun.free(); a.free()
