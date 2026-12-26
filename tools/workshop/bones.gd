extends SceneTree
## Where the bones are during a motion, as numbers, for bones.py to draw. A
## motion can be judged from the side in seconds, where pictures take minutes.
##   bash tools/godot.sh --headless --fixed-fps 60 --script res://tools/workshop/bones.gd -- OUT.json
##   python3 tools/workshop/bones.py OUT.json OUT.png

const Person := preload("res://people/person.gd")
const B := ["Pelvis","Spine2","Neck","Head","L UpperArm","L Forearm","L Hand","R UpperArm","R Forearm","R Hand","L Thigh","L Calf","L Foot","L Toe0","R Thigh","R Calf","R Foot","R Toe0"]
func _initialize() -> void: run.call_deferred()
func bones(p: Node3D) -> Dictionary:
	var out := {}
	for n: String in B:
		var i: int = p._bones.find_bone(n)
		if i < 0: continue
		var v: Vector3 = p.global_transform.affine_inverse() * (p._bones.global_transform * p._bones.get_bone_global_pose(i)).origin
		out[n] = [v.x, v.y, v.z]
	return out
func run() -> void:
	var all := {}
	for row: Array in [["kick", "act", 0.78], ["spin", "act", 0.92], ["sweep_low", "act", 0.9], ["crouch", "crouch", 1.2], ["crouch_walk", "walk", 1.4], ["crouch_walk_bow", "bow", 1.4], ["frisk", "pose", 1.6], ["fists", "act", 1.6], ["hook", "act", 0.62]]:
		var p: Node3D = Person.create("player", 1)
		root.add_child(p)
		p.detail(0)
		if row[1] == "bow": p.hold("crossbow")
		if row[1] == "act": p.raise("fists")
		if row[1] == "pose": p.pose(row[0])
		var go := Vector3(0, 0, -1.7) if row[1] in ["walk", "bow"] else Vector3.ZERO
		for i in 60:
			p.move(go, row[1] in ["walk", "bow", "crouch"])
			await physics_frame
			await process_frame
		if row[1] == "act": p.act(row[0])
		var list := []
		var n := 10
		for k in n:
			list.append(bones(p))
			for i in maxi(1, roundi(row[2] / (n - 1) * 60.0)):
				p.move(go, row[1] in ["walk", "bow", "crouch"])
				await physics_frame
				await process_frame
		all[row[0]] = list
		p.queue_free()
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify(all))
	quit()
