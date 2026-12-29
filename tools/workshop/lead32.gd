extends SceneTree
## Refit Veil's existing Lead meshes from the verified V32 app directory.
## tools/godot.sh --headless --script res://tools/workshop/lead32.gd -- /path/to/v32/app
const Stock := preload("res://people/stock.gd")
const DEST := "res://people/v32/"
const INPUTS := {
	"hairdata/lead2.res": "b99875e51c096000c5f8812ca33abfdaa52d6fc0615b735f32bcf44b2bdaf9c2",
	"hairdata/lead_silks26_1.res": "5bd0b08c85d223677378edcff83838ab306cbf2a6e221d2aef34112033f52369",
	"dermis25/lead.skin": "049f05529b2a589e079fe2815ce55761376b587a6c8f753fc9e8109314876578",
	"kinetics27/performances/lead-run.dyn": "ad4bdcfea05a5747b2c721baac14f79cffd6789a50aae4207bd4de6322f154d6",
}
var app: String


func _initialize() -> void:
	app = OS.get_cmdline_user_args()[0]
	for path in INPUTS:
		if FileAccess.get_sha256(app.path_join(path)) != INPUTS[path]:
			printerr("Missing or mismatched V32 input: ", path)
			quit(1)
			return
	Stock.open()
	var face: ArrayMesh = load("res://people/v25/lead_face.res")
	var body: ArrayMesh = load("res://people/v25/lead_body.res")
	var material := ShaderMaterial.new()
	material.shader = preload("res://people/v32/skin.gdshader")
	var maps := _maps()
	material.set_shader_parameter("pigment", maps[0])
	material.set_shader_parameter("detail", maps[1])
	material.set_shader_parameter("gain", Vector3(.9967, 1.011, 1.0068))
	material.set_shader_parameter("tone", body.get_meta("tone"))
	face.surface_set_material(0, material)
	face.set_meta("cast_version", 32)
	var groom := _groom()
	var run := _run()
	var eyes := _eyes(body)
	_save(face, "res://people/v25/lead_face.res")
	_save(eyes, "res://people/v25/lead_body.res")
	_save(groom, DEST + "lead_groom.res")
	_save(run, DEST + "lead_run.res")
	quit()


func _save(asset: Resource, path: String) -> void:
	var result := ResourceSaver.save(asset, path, ResourceSaver.FLAG_COMPRESS)
	assert(result == OK, path)


func _maps() -> Array:
	# dermis25/materials.gd::maps. Keep chart data linear and pigment sRGB.
	var file := FileAccess.open(app + "/dermis25/lead.skin", FileAccess.READ)
	var version := file.get_32()
	var w := file.get_32()
	var h := file.get_32()
	var size := file.get_32()
	var packed := file.get_32()
	assert(version == 26 and w == 1280 and h == 1280 and size + packed + 20 == file.get_length())
	var pigment := Image.new()
	var result := pigment.load_webp_from_buffer(file.get_buffer(size))
	assert(result == OK)
	var data := file.get_buffer(packed).decompress(w * h, FileAccess.COMPRESSION_DEFLATE)
	var detail := Image.create_from_data(w / 2, h / 2, false, Image.FORMAT_RGBA8, data)
	var maps := []
	for image: Image in [pigment, detail]:
		image.generate_mipmaps()
		var texture := PortableCompressedTexture2D.new()
		texture.keep_compressed_buffer = true
		texture.create_from_image(image, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
		maps.append(texture)
	return maps


func _eyes(body: ArrayMesh) -> ArrayMesh:
	var result := ArrayMesh.new()
	for key in body.get_meta_list(): result.set_meta(key, body.get_meta(key))
	var iris := ShaderMaterial.new()
	iris.shader = preload("res://people/v32/iris.gdshader")
	for i in body.get_surface_count():
		var a := body.surface_get_arrays(i)
		var part := body.surface_get_name(i)
		var mat := body.surface_get_material(i)
		if part.begins_with("Iris_"):
			var uv := PackedVector2Array()
			var centre := Vector2(.031026 if part == "Iris_L0" else -.031026, 1.687311)
			for v: Vector3 in a[Mesh.ARRAY_VERTEX]:
				uv.append((Vector2(v.x, v.y) - centre) / Vector2(.01207, .01243) + Vector2(.5,.5))
			a[Mesh.ARRAY_TEX_UV] = uv
			mat = iris
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		result.surface_set_name(i, part)
		result.surface_set_material(i, mat)
	return result


func _groom() -> ArrayMesh:
	# Short cut in the V25 skull frame. Move the chart's eye line to
	# Veil's fitted optical centres. The runtime attaches it to Head.
	var mesh := ArrayMesh.new()
	for id in ["lead2", "lead_silks26_1"]:
		var source: ArrayMesh = load(app + "/hairdata/" + id + ".res")
		var a := source.surface_get_arrays(0)
		var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in vertices.size():
			vertices[i] -= Vector3(0., 1.48375, -.01782)
		a[Mesh.ARRAY_VERTEX] = vertices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh


func _run(master := "lead") -> AnimationLibrary:
	# DY27 world rotations relative to rest, as in atum_motion/performance.gd.
	# Keep Veil's lower tracks, hip translation, sleeves and finger channels.
	var file := FileAccess.open(app + "/kinetics27/performances/" + master + "-run.dyn", FileAccess.READ)
	var magic := file.get_buffer(4).get_string_from_ascii()
	var version := file.get_32()
	var frames := file.get_32()
	var rate := file.get_float()
	var period := file.get_32()
	var count := file.get_32()
	assert(magic == "DY27" and version == 2 and frames == 361 and rate == 120. and period == 90)
	file.seek(56 + 12 * 22 + 44 * count)
	var data := file.get_buffer(frames * 176 * 4).to_float32_array()
	var bones := ["Pelvis","Spine","Spine1","Spine2","Neck","Head",
		"L Clavicle","L UpperArm","L Forearm","L Hand","R Clavicle","R UpperArm","R Forearm","R Hand"]
	var parents := [-1,0,1,2,3,4,3,6,7,8,3,10,11,12]
	var library := AnimationLibrary.new()
	for id in ["run", "run_fast"]:
		var clip: Animation = Stock.motions.get_animation(id).duplicate()
		# DY27's left leg leads at half-cycle. Match Stock._lead across gaits.
		var offset := roundi((.5 - Stock.facts.motion[id].phase) * period)
		for i in range(1, bones.size()):
			var path := NodePath("Skeleton3D:" + bones[i])
			var track := clip.find_track(path, Animation.TYPE_ROTATION_3D)
			assert(track >= 0)
			clip.remove_track(track)
			track = clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(track, path)
			for f in range(0, period + 1, 2):
				var start := posmod(f + offset, period) * 176 + 4
				var q := _q(data, start + 4 * int(parents[i])).inverse() * _q(data, start + 4 * i)
				clip.rotation_track_insert_key(track, clip.length * f / period, q.normalized())
		library.add_animation(id, clip)
	return library


func _q(data: PackedFloat32Array, i: int) -> Quaternion:
	return Quaternion(data[i], data[i+1], data[i+2], data[i+3]).normalized()
