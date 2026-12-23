extends SceneTree
## Photographs every tree from eight sides for the far cards.
##   tools/godot.sh --script res://nature/make/photograph.gd -- <raw dir> [species ...]
## Then nature/make/far.py packs what this leaves in <raw dir>.

const SIDE := 1024
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const Trees := preload("res://nature/trees.gd")

func _init() -> void: _run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	var view := SubViewport.new()
	view.size = Vector2i(SIDE, SIDE)
	view.own_world_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 80.0
	view.add_child(camera)
	var shader: Shader = load("res://nature/make/photo.gdshader")
	var tree := MeshInstance3D.new()
	view.add_child(tree)
	var frames := {}
	for name: String in Trees.table():
		var kind := name.get_slice("_", 0)
		var t: Dictionary = Trees.table()[name]
		var side := maxf(float(t.height) * 1.02, float(t.spread) * 1.04)
		frames[name] = side
		if args.size() > 1 and not kind in args.slice(1): continue
		tree.mesh = load(Trees.FOLDER + name + ".res")
		var materials := []
		for s in tree.mesh.get_surface_count():
			var m := ShaderMaterial.new()
			m.shader = shader
			m.set_shader_parameter("bark_albedo", load(Trees.FOLDER + "bark_albedo.webp"))
			m.set_shader_parameter("sprig_albedo", load(Trees.FOLDER + "sprigs_albedo.webp"))
			m.set_shader_parameter("sprig_relief", load(Trees.FOLDER + "sprigs_relief.webp"))
			m.set_shader_parameter("leaf", tree.mesh.surface_get_name(s) != "bark")
			m.set_shader_parameter("twig", tree.mesh.surface_get_name(s) == "twig")
			tree.set_surface_override_material(s, m)
			materials.append(m)
		camera.size = side
		for k in 8:
			var a := TAU * k / 8.0
			var middle := Vector3(0, side * 0.5 - 0.01 * side, 0)
			camera.position = middle + Vector3(sin(a), 0, cos(a)) * 40.0
			camera.look_at(middle)
			for p in 3:
				for m: ShaderMaterial in materials: m.set_shader_parameter("pass_", p)
				await Capture.draw(self)
				view.get_texture().get_image().save_png("%s/%s_%d_%d.png" % [args[0], name, k, p])
		print(name)
	var out := FileAccess.open(args[0] + "/frames.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(frames))
	quit()
