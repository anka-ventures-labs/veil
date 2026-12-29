extends RefCounted
# A private build pins every resource hash in the game, separate from the
# optional server downloads. Public builds run with the original cast.
const FILE := "res://people/v32/installed.json"
static var packs: Dictionary = _load_index()

static func _load_index() -> Dictionary:
	if not FileAccess.file_exists(FILE): return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return data if data is Dictionary else {}
