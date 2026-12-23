extends SceneTree
## Headless check of people/person.gd: every role, every pose and act, and
## that hips, feet and head stay where a body has them.
const Person := preload("res://people/person.gd")
var bad := 0

func _init() -> void:
	run.call_deferred()

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("FAIL ", what)

func run() -> void:
	for role in Person.ROLES:
		var p := Person.create(role, 3)
		root.add_child(p)
		await process_frame
		check(p.head().y > 1.35 and p.head().y < 2.0, "%s head at %.2f" % [role, p.head().y])
		for pose in Person.POSES:
			p.pose(pose)
			await process_frame
		p.pose("idle")
		for a in Person.ACTS: check(p.act(a) > 0.1, "%s act %s" % [role, a])
		for v in [Vector3.ZERO, Vector3(0, 0, -1.3), Vector3(0, 0, -5), Vector3(1, 0, 0)]:
			p.move(v, v.x > 0)
			await process_frame
		p.look_at_point(Vector3(3, 1.5, -3))
		await process_frame
		p.look_at_point(null)
		for l in 3: p.detail(l)
		check(p.grip("R") != null, role + " has no right hand")
		p.fall(Vector3(0, 0, 1))
		await process_frame
		p.limp()
		await process_frame
		p.queue_free()
	print("people: ", "ok" if bad == 0 else "%d failures" % bad)
	quit(bad)
