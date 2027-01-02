extends SceneTree
## Takes the two painted maps out of a fitted face, and puts mended ones back.
##   godot --headless --script res://people/make/face_maps.gd -- out FACE.res DIR
##   godot --headless --script res://people/make/face_maps.gd -- in FACE.res DIR
const MAPS := ["pigment", "detail"]


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var mesh: ArrayMesh = ResourceLoader.load(a[1], "", ResourceLoader.CACHE_MODE_IGNORE)
	var mat: ShaderMaterial = mesh.surface_get_material(0)
	for map: String in MAPS:
		var file := a[2].path_join(map + ".png")
		if a[0] == "out":
			var image: Image = mat.get_shader_parameter(map).get_image()
			if image.is_compressed(): image.decompress()
			print(map, " ", mat.get_shader_parameter(map).get_class(), " ", image.get_size(), " ", image.get_format(), " ", image.has_mipmaps())
			image.save_png(file)
		else:
			var was: Image = mat.get_shader_parameter(map).get_image()
			var image := Image.load_from_file(file)
			image.convert(was.get_format())
			if was.has_mipmaps(): image.generate_mipmaps()
			var texture := PortableCompressedTexture2D.new()
			texture.keep_compressed_buffer = true # or it is saved empty
			texture.create_from_image(image, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
			mat.set_shader_parameter(map, texture)
	if a[0] == "in": print("saved ", error_string(ResourceSaver.save(mesh, a[1], ResourceSaver.FLAG_COMPRESS)))
	quit()
