extends "res://tests/people_views.gd"
## Renders animals to look at.
##   tools/godot.sh --script res://tests/animal_views.gd -- OUT_DIR [size=WxH] [quality=low] shot [shot ...]
## A shot is kind:who:light[:more]. who is pony, war.3 (number) or courier.2.grey (coat); a + adds a second.
##   stand:pony.1,war.2:sun[:yaw]           side by side
##   head:courier.1:sun[:yaw]               the head from 1.2 m
##   gait:courier.1:sun:6.5[:turn]          one stride in six moments, from the side
##   pose:pony.1:sun:graze,rear@1.0[:yaw]   poses, or acts at a second
##   far:courier.1:sun                     one after another into the distance
##   beside:pony.1:sun:guard.2              somebody next to it, for size
## bare: before the light (bare-sun) takes saddle and bridle off.
const Horse := preload("res://animals/horse.gd")


func beast(who: String, at: Vector3, yaw := -PI / 2) -> Node3D:
	var w := who.split(".")
	var h := Horse.create(w[0], int(w[1]) if w.size() > 1 else 1, w[2] if w.size() > 2 else "")
	stage.add_child(h)
	h.position = at
	h.rotation.y = yaw
	h.set_process(false)
	return h


func pass_time(h: Node3D, seconds: float) -> void:
	for i in roundi(seconds * 60): h._process(1.0 / 60)


func take(shot: String, out: String, number: int) -> void:
	var s := shot.split(":")
	if stage: stage.free()
	stage = Node3D.new()
	root.add_child(stage)
	var more := s[3] if s.size() > 3 else ""
	var bare := s[2].begins_with("bare-")
	s[2] = s[2].trim_prefix("bare-")
	lamp.position = Vector3(-1.6, 2.6, 2.2)
	match s[0]:
		"stand", "beside":
			var list := s[1].split(",")
			var turn := deg_to_rad(float(more)) if s[0] == "stand" else 0.35
			var gap := lerpf(2.5, 1.5, absf(sin(turn)))
			for i in list.size():
				var h := beast(list[i], Vector3((i - (list.size() - 1) * 0.5) * gap, 0, 0), -PI / 2 - turn)
				h.tack(not bare)
				pass_time(h, 1.0)
			if s[0] == "beside": settle(someone(more, Vector3(-1.45, 0, 0.35)), 0.7)
			var wide := maxf(list.size() * gap + 0.3, 2.2 * 16 / 9)
			look(Vector3(0, 1.35, wide * 9 / 16 / 2 / tan(deg_to_rad(14))), Vector3(0, 0.86, 0), 28)
		"far":
			# A row going away: 6, 12, 25 and 50 metres.
			var away := [6.0, 12.0, 25.0, 50.0]
			for i in 4:
				var h := beast(s[1], Vector3((i - 1.5) * away[i] * 0.22, 0, 6.0 - away[i]), -PI / 2 - 0.4)
				h.detail([0, 0, 1, 1][i])
				pass_time(h, 1.0)
			look(Vector3(0, 1.7, 6.0), Vector3(0, 0.9, 0), 45)
		"head":
			var h := beast(s[1], Vector3.ZERO, -PI / 2 - (deg_to_rad(float(more)) if more != "" else 0.5))
			h.tack(not bare)
			pass_time(h, 1.5)
			var m: Vector3 = h._bone("Head").origin.lerp(h.mouth(), 0.45)
			look(m + Vector3(0, 0.08, 1.25), m, 34)
		"gait":
			var turn := float(s[4]) if s.size() > 4 else 0.0
			var speed := float(more)
			for i in 6:
				var h := beast(s[1], Vector3.ZERO)
				h.tack(not bare)
				var v := 0.0
				for k in int(60 * (speed / 3.0 + 2.0)): v = minf(speed, v + 0.05); step(h, v, turn, 1.0 / 60)
				var guard := 0
				while absf(h._phase - i / 6.0) > 0.012 and guard < 2000: step(h, v, turn, 1.0 / 240); guard += 1
				h.position = Vector3((i % 3 - 1) * 2.75, 0, -3.2 if i < 3 else 0.0)
				h.rotation.y = -PI / 2
			look(Vector3(0, 3.2, 12.5), Vector3(0, 0.45, -0.8), 34)
		"pose":
			var list := more.split(",")
			var turn := deg_to_rad(float(s[4])) if s.size() > 4 else 0.45
			for i in list.size():
				var h := beast(s[1], Vector3((i - (list.size() - 1) * 0.5) * 2.4, 0, 0), -PI / 2 - turn)
				h.tack(not bare)
				var w := list[i].split("@")
				if w.size() > 1:
					pass_time(h, 1.0)
					h.act(w[0])
					pass_time(h, float(w[1]))
				else:
					h.pose(w[0])
					pass_time(h, 5.0)
			var wide := maxf(list.size() * 2.4 + 0.3, 3.4 * 16 / 9)
			look(Vector3(0, 1.5, wide * 9 / 16 / 2 / tan(deg_to_rad(14))), Vector3(0, 1.0, 0), 28)
	light(s[2])
	for i in (14 if s[2] != last else 4):
		light(s[2])
		await Capture.draw(self)
	last = s[2]
	var path := out.path_join("a%d_%s.png" % [number, s[0]])
	target.get_texture().get_image().save_png(path)
	print(path, "  ", shot, "  ", RenderingServer.viewport_get_render_info(target.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))


func step(h: Node3D, v: float, turn: float, dt: float) -> void:
	h.rotation.y += turn * dt
	var way := -h.global_basis.z * v
	h.position += way * dt
	h.move(way, turn)
	h._process(dt)
