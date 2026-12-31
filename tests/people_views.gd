extends SceneTree
## Renders people to look at.
##   tools/godot.sh --script res://tests/people_views.gd -- OUT_DIR shot [shot ...]
## A shot is kind:who:light[:more]. who is role or role.seed or role.seed.outfit
##   line:guard,monk.4,elder:sun[:level]    side by side, whole
##   face:elder.3:sun[:yaw]                 one metre away
##   pose:guard.2:sun:guard,thrust@0.5      one after another, pose or act@second
##   walk:townsman.2:sun:1.3[:side]         one walk in six moments
##   crowd:40:late                          a street full, walking
##   close:elder.3:shade[:yaw]              45 cm away
##   busts:lan,su,townswoman.7:shade[:yaw]  head and shoulders, side by side
##   heads:m1,f3+gear_beard_mid:sun[:yaw]   chosen heads side by side
## Lights: sun, shade, late, blue, night. size=1920x1080 and quality=medium
## (medium, high or ultra) before the shots set how they are drawn.
const Person := preload("res://people/person.gd")
const Daylight := preload("res://world/daylight.gd")
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const Mat := preload("res://world/materials.gd")

var sky := Daylight.new()
var target: SubViewport
var camera := Camera3D.new()
var stage: Node3D
var last := ""
var size_ := Vector2(1280, 720)
var lamp := OmniLight3D.new()
var wall := MeshInstance3D.new()        # stands before the sun for "shade"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := Array(OS.get_cmdline_user_args())
	var out: String = args.pop_front()
	var size := Vector2i(1280, 720)
	var tier := 3
	while args[0].contains("="):
		var w: PackedStringArray = args.pop_front().split("=")
		if w[0] == "size": size = Vector2i(int(w[1].split("x")[0]), int(w[1].split("x")[1]))
		else: tier = ["low", "medium", "high", "ultra"].find(w[1])
	root.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][tier]
	root.screen_space_aa = [Viewport.SCREEN_SPACE_AA_FXAA, Viewport.SCREEN_SPACE_AA_FXAA, Viewport.SCREEN_SPACE_AA_SMAA, Viewport.SCREEN_SPACE_AA_DISABLED][tier]
	root.add_child(sky)
	sky.setup()
	target = Capture.attach(root)
	target.size = size; size_ = size
	target.mesh_lod_threshold = [6.0, 4.0, 2.0, 1.0][tier]
	target.add_child(camera)
	camera.current = true
	camera.near = 0.05; camera.far = 600
	RenderingServer.global_shader_parameter_set("veil_wind", Vector4(0.4, 0, 0.2, 1.0))
	ground()
	lamp.light_color = Color(1.0, 0.60, 0.28)
	lamp.light_energy = 1.6; lamp.omni_range = 9.0; lamp.omni_attenuation = 1.5; lamp.shadow_enabled = true; lamp.light_size = 0.12
	root.add_child(lamp)
	var board := BoxMesh.new(); board.size = Vector3(14, 14, 0.2)
	wall.mesh = board; root.add_child(wall)
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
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
		"close":
			var p := someone(s[1], Vector3.ZERO, PI + (deg_to_rad(float(more)) if more != "" else 0.35))
			p.look_at_point(Vector3(0.05, 1.6, 1.4))
			settle(p, 1.7)
			var h: Vector3 = p.head()
			look(h + Vector3(0, 0.0, 0.45), h + Vector3(0, -0.012, 0), 34)
			lamp.position = h + Vector3(-1.1, 0.5, 0.9)
		"busts":
			var list := s[1].split(",")
			var yaw := deg_to_rad(float(more)) if more != "" else 0.35
			for i in list.size():
				var p := someone(list[i], Vector3((i - (list.size() - 1) * 0.5) * 0.52, 0, 0), PI + yaw)
				# Each face at one height, eyes open and on the camera.
				p._next_blink = 1e6
				p.look_at_point(Vector3(p.position.x, 1.6, 4.0))
				settle(p, 1.2)
				p.position.y = 1.56 - p.head().y
			# As near as people stand to talk, for the fine hair to be drawn.
			var high := list.size() * 0.52 * size_.y / size_.x
			look(Vector3(0, 1.56, 1.9), Vector3(0, 1.86 - high * 0.5, 0), rad_to_deg(2.0 * atan(high * 0.5 / 1.9)))
			lamp.position = Vector3(-1.1, 2.0, 1.4)
		"heads":
			var list := s[1].split(",")
			for i in list.size():
				var w := list[i].split("+")
				var her := w[0][0] == "f"
				var p := someone(("townswoman.%d" if her else "townsman.%d") % (i + 1), Vector3((i - (list.size() - 1) * 0.5) * 0.36, 0, 0), PI + (deg_to_rad(float(more)) if more != "" else 0.0))
				p._me.head = w[0]
				p._me.grey = float(load("res://people/stock.gd").facts["head_" + w[0]].grey)
				p._me.stubble = 1.0 if w.size() > 1 and not her else 0.3
				p._rig.scale *= (1.56 if her else 1.675) / p.height
				p._scale *= (1.56 if her else 1.675) / p.height
				p._look_.head = w[0]
				p._look_.gear = ["gear_f_mid" if her else "gear_topknot"]
				if w.size() > 1: p._look_.gear = p._look_.gear.slice(0, 0 if her else 1) + [w[1]]
				p._put_on()
				settle(p, 0.6)
			var wide := maxf(list.size() * 0.36, 0.64)
			look(Vector3(0, 1.53, wide * 9 / 16 / 2 / tan(deg_to_rad(12))), Vector3(0, 1.50, 0), 24)
			lamp.position = Vector3(-1.1, 2.0, 1.4)
		"eyes":
			var way := [[0.0, 0.0, 0.0], [0.5, 0.0, 0.0], [1.0, 0.0, 0.0], [0.0, 0.25, 0.0], [0.0, -0.3, 0.0], [0.0, 0.0, 0.34]]
			for i in 6:
				var p := someone(s[1], Vector3((i % 3 - 1) * 0.36, (1 - i / 3) * 0.34, 0), PI)
				settle(p, 0.3)
				p._lids(way[i][0], way[i][0])
				for b in ["REye", "LEye"]: p._bones.set_bone_pose_rotation(p._id[b], Quaternion(Vector3.RIGHT, -way[i][1]))
				p._bones.set_bone_pose_rotation(p._id.MJaw, Quaternion(Vector3.RIGHT, way[i][2]))
			look(Vector3(0, 1.75, 1.7), Vector3(0, 1.75, 0), 24)
		"near":
			var p := someone(s[1], Vector3.ZERO, PI + (float(more) if more != "" else 0.4))
			settle(p, 1.0)
			look(Vector3(0, 1.45, 2.3), Vector3(0, 1.12, 0), 34)
		"pose":
			var list := more.split(",")
			for i in list.size():
				var p := someone(s[1], Vector3((i - (list.size() - 1) * 0.5) * 1.25, 0, 0), PI + (float(s[4]) if s.size() > 4 else 0.6))
				var w := list[i].split("@")
				if w[0] in ["slash", "stab", "knife"]: p.knife(true)
				if w[0] in ["fists", "block", "knife"]: p.raise("block" if w[0] == "block" else "fists")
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
		"tumble":
			# What becomes of a body, push@seconds one beside another. A step stands behind them.
			var floor_ := StaticBody3D.new(); var flat := CollisionShape3D.new(); var slab := BoxShape3D.new()
			slab.size = Vector3(40, 1, 40); flat.shape = slab; flat.position.y = -0.5; floor_.add_child(flat); stage.add_child(floor_)
			var list := more.split(",")
			await physics_frame; await physics_frame
			for i in list.size():
				var w := list[i].split("@")
				var p := someone(s[1], Vector3((i - (list.size() - 1) * 0.5) * 2.0, 0, 0), PI + 0.5)
				settle(p, 0.6)
				p.tumble(Vector3(0.25, 0.1, -1.0).normalized() * float(w[0]), p.global_position + Vector3(0, 1.25, 0))
				for k in int(float(w[1]) * 60.0): if p._tumble: p._tumbling(1.0 / 60.0)
				print("TUMBLE ", w, " done ", p._tumble == null, " at ", p.global_position.snappedf(0.01))
			var wide := list.size() * 2.0 + 0.6
			look(Vector3(0, 2.6, wide * 9 / 16 / 2 / tan(deg_to_rad(15)) + 0.6), Vector3(0, 0.55, -0.6), 30)
		"pair":
			# Taken from behind, side by side in time; or one carrying another.
			var list := more.split(",")
			for i in list.size():
				var at := Vector3((i - (list.size() - 1) * 0.5) * 1.5, 0, 0)
				var a := someone("player.1", at, PI + 0.9)
				var b := someone(s[1], at - a.global_basis.z * 0.42, PI + 0.9)
				if list[i] == "haul":
					b.fall(Vector3.BACK); settle(b, 2.0)
					b.limp(true); a.pose("carry_body"); settle(a, 1.0)
					b.global_transform = a.global_transform * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.18, 1.15, 0.12))
					settle(b, 0.5)
				else:
					settle(a, 0.5); settle(b, 0.5)
					a.act("grab"); b.act("grabbed")
					settle(a, float(list[i])); settle(b, float(list[i]))
			var wide := maxf(list.size() * 1.5, 3.2)
			look(Vector3(0, 1.4, wide * 9 / 16 / 2 / tan(deg_to_rad(15))), Vector3(0, 0.9, 0), 30)
		"arms":
			var w := s[1].split("@")
			var held := Node3D.new(); stage.add_child(held)
			held.position = Vector3(0.17, 1.65 - 0.19, -0.42)
			var gun: Node3D = load("res://props/rifle.gd").create()
			held.add_child(gun)
			var arms: Node3D = load("res://people/arms.gd").create()
			held.add_child(arms)
			var t := float(w[1]) if w.size() > 1 else 0.0
			if w[0] == "bolt": gun.cycle(t)
			if w[0] == "reload": gun.reload(t)
			if w[0] == "reload": held.position += Vector3(0.0, -0.09, 0.05) * sin(t * PI); held.rotation = Vector3(0.35, 0, 0.5) * sin(t * PI)
			arms.follow(gun, w[0], t)
			match more:
				"": look(Vector3(0, 1.65, 0), Vector3(0, 1.65, -3), 64)
				"left": look(Vector3(-0.75, 1.75, -0.95), Vector3(0.1, 1.42, -0.45), 40)
				"right": look(Vector3(0.95, 1.65, -0.75), Vector3(0.15, 1.42, -0.35), 40)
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
	# A dropped spear takes half a second of real time to come to rest.
	for i in (90 if s[0] == "pair" else (36 if s[2] != last else 6)):
		light(s[2])
		await Capture.draw(self)
	last = s[2]
	var path := out.path_join("p%d_%s.png" % [number, s[0]])
	target.get_texture().get_image().save_png(path)
	print(path, "  ", shot, "  ", RenderingServer.viewport_get_render_info(target.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))

func light(name: String) -> void:
	sky.show_time({"sun": 14.6, "shade": 14.6, "late": 16.2, "blue": 17.42, "night": 20.0}[name] / 24.0, 40.0, 1.0, 1.0)
	lamp.visible = sky.night > 0.3
	wall.visible = name == "shade"
	wall.global_basis = sky.rig.sun.global_basis
	wall.global_position = Vector3(0, 1.0, 0) + wall.global_basis.z * 9.0
