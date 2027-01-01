extends SceneTree
## Every character the game shows has to be in its own three fonts. On a
## desktop a missing one is borrowed from the system and nobody notices; in a
## browser there is nothing to borrow from and an empty box stands there.
##
## Read here: every string in the game's scripts and scenes, and every value
## in its tables. Not read: comments, the Mandarin in sound/ (the lines are
## heard and the titles of their sources kept, neither is ever drawn), the
## recipe the sound bank is built from (the game never loads it), and what the
## game draws by hand: the seal characters of ui/ink.gd and the arrow of a
## ledger cell in ui/artifact.gd.

const FONTS := ["res://fonts/NotoSans-Regular.ttf", "res://fonts/NotoSans-Bold.ttf", "res://fonts/NotoSerifDisplay-Regular.ttf"]
const SKIP := [".godot", "tests", "tools", "node_modules", "docs", "art"]
const BY_HAND := ["res://ui/ink.gd", "res://ui/artifact.gd"]
const UNSEEN := ["res://sound/recipe.json"]
const Ink := preload("res://ui/ink.gd")
const Artifact := preload("res://ui/artifact.gd")

var fonts: Array[Font] = []
## Character -> where it was first met.
var missing := {}
var read := 0
var passed := 0
var failed := 0


func _initialize() -> void:
	for path: String in FONTS: fonts.append(load(path))
	print("Fonts")
	# A character of Apple's own, in no free font: were the system asked, a
	# Mac would have it and this test would see nothing.
	check(fonts.all(func(f: Font) -> bool: return not f.has_char(0xF8FF)), "a character the fonts lack is seen to be lacking")
	check(fonts.all(func(f: Font) -> bool: return f.has_char(0x2013) and f.has_char(0x00D7) and f.has_char(0x00B7)), "– × · are in all three")
	_folder("res://")
	print("Shown text")
	check(read > 200, "the game's scripts and tables were read", read)
	var worst := missing.keys()
	worst.sort()
	for c: String in worst: print("        U+%04X  %s  %s" % [c.unicode_at(0), c, missing[c]])
	check(missing.is_empty(), "every character shown is in all three fonts", "%d are not" % missing.size() if missing.size() else null)
	print("Drawn by hand")
	var drawn := true
	for row: Array in Ink.SEALS.values(): for word: String in row: for c: String in word: drawn = drawn and Ink.GLYPHS.has(c)
	check(drawn, "every seal character has its strokes")
	print("%d held, %d did not" % [passed, failed])
	quit(1 if failed else 0)


func check(ok: bool, what: String, seen: Variant = null) -> void:
	if ok: passed += 1
	else: failed += 1
	print("  ok    " if ok else "  FAIL  ", what, "" if seen == null else "  (%s)" % str(seen))


func _folder(path: String) -> void:
	for name_: String in DirAccess.get_directories_at(path):
		if name_ not in SKIP and not name_.begins_with("."): _folder(path.path_join(name_))
	for name_: String in DirAccess.get_files_at(path):
		var file := path.path_join(name_)
		if file in UNSEEN: continue
		match name_.get_extension():
			"gd", "tscn", "tres":
				read += 1
				var by_hand := file in BY_HAND
				for said: String in _strings(FileAccess.get_file_as_string(file)): _see(said, file, by_hand)
			"json":
				read += 1
				_value(JSON.parse_string(FileAccess.get_file_as_string(file)), file, "")


## What stands between quotes in a script, comments left out. An escape such
## as \u2192 is not followed: write the character itself where it is shown.
func _strings(source: String) -> PackedStringArray:
	var out := PackedStringArray()
	var i := 0
	var n := source.length()
	while i < n:
		var c := source[i]
		if c == "#":
			i = source.find("\n", i)
			if i < 0: break
		elif c == "\"" or c == "'":
			var quote := source.substr(i, 3) if source.substr(i, 3) in ["\"\"\"", "'''"] else c
			var j := i + quote.length()
			var from := j
			while j < n and source.substr(j, quote.length()) != quote: j += 2 if source[j] == "\\" else 1
			out.append(source.substr(from, j - from))
			i = j + quote.length()
		else:
			i += 1
	return out


func _value(v: Variant, file: String, key: String) -> void:
	if key == "chinese" or (key == "credits" and file.begins_with("res://sound/")): return
	if v is String:
		# A ledger's arrow is drawn, see Artifact._arrowed.
		_see(v.replace(Artifact.ARROW, "") if key == "cells" else v, file, false)
	elif v is Dictionary:
		for k: Variant in v: _value(v[k], file, str(k))
	elif v is Array:
		for x: Variant in v: _value(x, file, key)


func _see(said: String, file: String, by_hand: bool) -> void:
	for c: String in said:
		var code := c.unicode_at(0)
		if code < 0x20 or missing.has(c): continue
		if by_hand and (Ink.GLYPHS.has(c) or c == Artifact.ARROW): continue
		if not fonts.all(func(f: Font) -> bool: return f.has_char(code)): missing[c] = file
