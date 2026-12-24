extends SceneTree
## Writes the hills' mesh as plain numbers for city/country.py, which cuts the
## walkable country out of it:
##   tools/godot.sh --headless --script res://nature/make/unbake.gd

func _init() -> void:
	var mesh: Mesh = load("res://art/hills/hills.res")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/.src"))
	var out := FileAccess.open("res://art/.src/hills.bin", FileAccess.WRITE)
	out.store_32(mesh.get_surface_count())
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		out.store_32(a[Mesh.ARRAY_VERTEX].size())
		out.store_32(a[Mesh.ARRAY_INDEX].size())
		out.store_buffer(a[Mesh.ARRAY_VERTEX].to_byte_array())
		out.store_buffer(a[Mesh.ARRAY_INDEX].to_byte_array())
	quit()
