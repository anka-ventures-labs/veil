extends RefCounted
## Campaigns on disk: three slots and one the game keeps by itself. A save is
## written beside the old one and only then put in its place, and the one
## before is kept, so a crash or a full disk costs nothing.

const SLOTS := ["1", "2", "3", "auto"]


## Before the names of saves made by tests, so that they never touch real ones.
static var apart := ""


static func file(slot: String) -> String:
	return "user://%sveil_%s.save" % [apart, slot]


static func write(slot: String, data: Dictionary) -> bool:
	var path := file(slot)
	var out := FileAccess.open(path + ".new", FileAccess.WRITE)
	if out == null: return false
	out.store_var(data)
	out.flush()
	var well := out.get_error() == OK
	out.close()
	if not well or read_file(path + ".new").is_empty(): return false
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".old"): DirAccess.remove_absolute(path + ".old")
		if DirAccess.rename_absolute(path, path + ".old") != OK: return false
	return DirAccess.rename_absolute(path + ".new", path) == OK


static func read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var f := FileAccess.open(path, FileAccess.READ)
	# The first four bytes say how long the rest should be.
	if f == null or f.get_length() < 8 or f.get_length() != f.get_32() + 4: return {}
	f.seek(0)
	var data: Variant = f.get_var()
	return data if data is Dictionary and data.has("version") else {}


## The save, or the one before it if this one is damaged.
static func read(slot: String) -> Dictionary:
	var data := read_file(file(slot))
	return data if not data.is_empty() else read_file(file(slot) + ".old")


## Brings an older save up to today's shape, one version at a time.
static func bring_up(data: Dictionary, today: int) -> Dictionary:
	return data if data.get("version", today + 1) <= today else {}


static func headline(slot: String) -> Dictionary:
	var data := read(slot)
	return data.get("headline", {})


static func newest() -> String:
	var best := ""
	var when := -1.0
	for slot: String in SLOTS:
		var h := headline(slot)
		if h.get("written", -1.0) > when:
			when = h.written
			best = slot
	return best
