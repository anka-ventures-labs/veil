extends SceneTree
## Renders people to look at.
##   tools/godot.sh --script res://tests/people_views.gd -- OUT_DIR shot [shot ...]
## A shot is kind:who:light[:more]. who is role or role.seed or role.seed.outfit
##   line:guard,monk.4,elder:sun[:level]    side by side, whole
##   face:elder.3:sun[:yaw]                 one metre away
##   pose:guard.2:sun:guard,thrust@0.5      one after another, pose or act@second
##   walk:townsman.2:sun:1.3[:side]         one walk in six moments
##   crowd:40:late                          a street full, walking
## Lights: sun, late, blue, night.
const Person := preload("res://people/person.gd")
const Daylight := preload("res://world/daylight.gd")
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const Mat := preload("res://world/materials.gd")

var sky := Daylight.new()
var target: SubViewport
var camera := Camera3D.new()
var stage: Node3D
var last := ""
var lamp := OmniLight3D.new()

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := Array(OS.get_cmdline_user_args())
	var out: String = args.pop_front()
	root.msaa_3d = Viewport.MSAA_4X
	root.add_child(sky)
	sky.setup()
	target = Capture.attach(root)
	target.add_child(camera)
	camera.current = true
	camera.near = 0.05; camera.far = 600
	RenderingServer.global_shader_parameter_set("veil_wind", Vector4(0.4, 0, 0.2, 1.0))
	ground()
	lamp.light_color = Color(1.0, 0.60, 0.28)
	lamp.light_energy = 1.6; lamp.omni_range = 9.0; lamp.omni_attenuation = 1.5; lamp.shadow_enabled = true; lamp.light_size = 0.12
	root.add_child(lamp)
	for i in args.size(): await take(args[i], out, i)
	quit()

func ground() -> void:
	var g := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(300, 300); plane.subdivide_width = 4; plane.subdivide_depth = 4
	var a := plane.get_mesh_arrays()
	var uv := PackedVector2Array(); var kind := PackedVector2Array(); var tint := PackedColorArray()
	for v in a[Mesh.ARRAY_VERTEX]:
		uv.append(Vector2(v.x, v.z)); kind.append(Vector2(8, 0)); tint.append(Color(0.72, 0.68, 0.62, 1))
	a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = kind; a[Mesh.ARRAY_COLOR] = tint
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	g.mesh = mesh; g.material_override = Mat.surface()
	root.add_child(g)

func someone(who: String, at: Vector3, yaw := PI) -> Node3D:
	var w := who.split(".")
	var p := Person.create(w[0], int(w[1]) if w.size() > 1 else 1)
	stage.add_child(p)
	p.position = at; p.rotation.y = yaw
	if w.size() > 2: p.wear(w[2])
	if w[0] == "guard": p.hold("spear" if p.seed % 3 != 0 else "crossbow")
	if w[0] == "guard_captain": p.hold("sword")
	p.set_process(false)
	return p

func settle(p: Node3D, seconds: float) -> void:
	for i in maxi(1, roundi(seconds * 30)):
		if p._act_left > 0.0: p._act_left -= 1.0 / 30
		p._advance(1.0 / 30)

func look(eye: Vector3, to: Vector3, fov: float) -> void:
	camera.fov = fov
	camera.global_position = eye
	camera.look_at(to)

func take(shot: String, out: String, number: int) -> void:
	var s := shot.split(":")
	if stage: stage.free()
	stage = Node3D.new(); root.add_child(stage)
	var more := s[3] if s.size() > 3 else ""
	lamp.position = Vector3(-1.6, 2.6, 2.2)
	match s[0]:
		"line":
			var list := s[1].split(",")
			var gap := 0.95
			for i in list.size():
				var p := someone(list[i], Vector3((i - (list.size() - 1) * 0.5) * gap, 0, 0), PI + (i % 3 - 1) * 0.25)
				settle(p, 0.5 + i * 0.37)
				if more != "": p.detail(int(more))
			var wide := maxf(list.size() * gap + 0.4, 2.2 * 16 / 9)
			look(Vector3(0, 1.45, wide * 9 / 16 / 2 / tan(deg_to_rad(15))), Vector3(0, 0.93, 0), 30)
		"face":
			var p := someone(s[1], Vector3.ZERO, PI + deg_to_rad(float(more)) if more != "" else PI + 0.35)
			p.look_at_point(Vector3(0.05, 1.6, 1.4))
			settle(p, 1.7)
			var h: Vector3 = p.head()
			look(h + Vector3(0, 0.0, 1.0), h + Vector3(0, -0.03, 0), 27)
			lamp.position = h + Vector3(-1.1, 0.5, 0.9)
		"pose":
			var list := more.split(",")
			for i in list.size():
				var p := someone(s[1], Vector3((i - (list.size() - 1) * 0.5) * 1.25, 0, 0), PI + (float(s[4]) if s.size() > 4 else 0.6))
				var w := list[i].split("@")
				if w[0].begins_with("="): p._held = "x"; p.set_process(false); p._play(w[0].substr(1), 0.0); p._act_left = 1e6
				elif w[0] == "fall": p.fall(p.global_basis.z * (1.0 if i % 2 == 0 else -1.0))
				elif w[0] in Person.ACTS: settle(p, 0.6); p.act(w[0])
				else: p.pose(w[0])
				settle(p, float(w[1]) if w.size() > 1 else 1.5)
			var wide := list.size() * 1.25 + 0.5
			look(Vector3(0, 1.4, wide * 9 / 16 / 2 / tan(deg_to_rad(15))), Vector3(0, 0.9, 0), 30)
		"walk":
			for i in 6:
				var side := s.size() > 4
				var p := someone(s[1], Vector3((i - 2.5) * 1.15, 0, 0), PI * 0.5 if side else PI + 0.5)
				p.move(-p.global_basis.z * float(more))
				settle(p, 2.0 + i * 0.1833)
			look(Vector3(0, 1.3, 7.6), Vector3(0, 0.92, 0), 28)
		"crowd":
			var rng := RandomNumberGenerator.new(); rng.seed = 5
			var roles := ["townsman", "townswoman", "trader", "farmer", "servant", "elder", "merchant", "townsman", "townswoman", "guard", "monk"]
			for i in int(s[1]):
				var at := Vector3(rng.randf_range(-5.5, 5.5), 0, rng.randf_range(-26, 1.5))
				var p := someone("%s.%d" % [roles[i % roles.size()], i], at, (PI if rng.randf() < 0.6 else 0.0) + rng.randf_range(-0.4, 0.4))
				if rng.randf() < 0.75: p.move(-p.global_basis.z * rng.randf_range(0.8, 1.5))
				elif rng.randf() < 0.5: p.pose("talk")
				settle(p, rng.randf_range(0.5, 2.5))
				p.detail(0 if at.z > -8 else (1 if at.z > -18 else 2))
			look(Vector3(0.4, 1.62, 5.2), Vector3(-0.2, 1.25, -6), 45)
	light(s[2])
	for i in (36 if s[2] != last else 6):
		light(s[2])
		await Capture.draw(self)
	last = s[2]
	var path := out.path_join("p%d_%s.png" % [number, s[0]])
	target.get_texture().get_image().save_png(path)
	print(path, "  ", shot, "  ", RenderingServer.viewport_get_render_info(target.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))

func light(name: String) -> void:
	sky.show_time({"sun": 14.6, "late": 16.2, "blue": 17.42, "night": 20.0}[name] / 24.0, 40.0, 1.0, 1.0)
	lamp.visible = sky.night > 0.3
