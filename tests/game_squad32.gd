extends SceneTree
## Who plays whom, and that a copy without the private faces is none the worse.
## Runs anywhere. Where the squad is installed (tools/play_cast.sh --squad) it
## looks at the installed four as well.
const Cast := preload("res://people/v32/cast.gd")
const Index := preload("res://people/v32/manifest.gd")
const Person := preload("res://people/person.gd")
const Squad := preload("res://game/sets/squad.gd")
const SEEDS := {"dolan": 4, "owens": 9, "pike": 15, "vega": 1, "me": 1}
var passed := 0
var failed := 0


func _initialize() -> void:
	call_deferred("play")


func check(ok: bool, what: String, seen: Variant = null) -> void:
	if ok: passed += 1
	else: failed += 1
	if not ok: print("  FAIL  ", what, "" if seen == null else "  (%s)" % str(seen))


## As the truck seats him: a soldier, the player's own uniform, then the kit.
func seated(who: String) -> Node3D:
	var p: Node3D = Person.create({"me": "player", "vega": "vega"}.get(who, "soldier"), SEEDS[who])
	root.add_child(p)
	Cast.role_for(p)
	p.wear("player")
	p.detail(0)
	Squad.dress(p, who)
	p._advance(.02)
	return p


func face_of(p: Node3D) -> String:
	if p.cast_mesh: return p.cast_mesh.get_meta("actor")
	return p._v25_body.get_meta("actor") if p._v25_body else "head_" + p._look_.head


func five() -> Dictionary:
	var out := {}
	for who: String in SEEDS:
		var p := seated(who)
		out[who] = face_of(p)
		check(p._near.all(func(m: MeshInstance3D) -> bool: return m.mesh != null), "every part of %s is there" % who)
		p.free()
	return out


func play() -> void:
	var installed: Dictionary = Index.packs
	print("the table")
	check(Cast.SQUAD.size() == 4 and Squad.CAST.me == "lead", "Eli keeps his face")
	var faces: Array = Cast.SQUAD.values() + [Squad.CAST.me]
	check(faces.all(func(k: String) -> bool: return faces.count(k) == 1), "five different people", faces)
	for who: String in Cast.SQUAD:
		check(Cast.PRINCIPALS[who] == Cast.SQUAD[who] and Squad.CAST.get(who, Cast.SQUAD[who]) == Cast.SQUAD[who], "%s is one person everywhere" % who)
	var all: Array = Cast.PRINCIPALS.values()
	for who: String in Cast.PRINCIPALS: check(all.count(Cast.PRINCIPALS[who]) == 1, "nobody shares the face of " + who, Cast.PRINCIPALS[who])
	var everybody: Array = all + Cast.CROWD.m + Cast.CROWD.f + ["p095"]
	for key: String in everybody: check(everybody.count(key) == 1, "cast once: " + key)
	check(everybody.size() == 99, "all 99 have a part", everybody.size())
	for key: String in Cast.STAND_INS: check(ResourceLoader.exists("res://people/v25/%s_face.res" % Cast.STAND_INS[key]), "the stand-in for %s ships" % key)

	print("without the private files")
	Index.packs = {}
	Cast._kept.clear()
	var base := {"me": "lead", "dolan": "p024", "owens": "p028", "pike": "p071", "vega": "head_f12"}
	var seen := five()
	check(seen == base, "the faces that ship", seen)
	var pier := Person.create("pike", 3)
	pier.fit_market_actor("p071", "gear_scarf")
	check(face_of(pier) == "p071", "Pike on the pier")
	pier.free()

	print("a list, and no files behind it")
	for key: String in Cast.SQUAD.values(): Index.packs[key] = {"sex": "f" if key == "lucia" else "m", "bytes": 1, "sha256": "0".repeat(64)}
	seen = five()
	check(seen == base, "still the faces that ship", seen)
	Index.packs = installed
	Cast._kept.clear()

	if Cast.SQUAD.values().all(func(k: String) -> bool: return installed.has(k)):
		print("with the squad installed")
		seen = five()
		var wanted: Dictionary = Cast.SQUAD.duplicate()
		wanted.me = "lead"
		check(wanted.keys().all(func(w: String) -> bool: return seen[w] == wanted[w]), "the chosen faces", seen)
		pier = Person.create("pike", 3)
		Cast.role_for(pier)
		pier.fit_market_actor("p071", "gear_scarf")
		check(face_of(pier) == Cast.SQUAD.pike and not pier.is_in_group(Cast.GROUP), "Pike on the pier is the man from the back seat", face_of(pier))
		pier.free()
		if installed.size() == 4:
			for n in 60:
				var p := Person.create(["townsman", "townswoman", "guard", "soldier"][n % 4], n)
				Cast.role_for(p)
				check(p.cast_key == "", "the street stays as it was", n)
				p.free()
	var git := []
	if OS.execute("git", ["ls-files"], git) == 0:
		var mine: Array = String(git[0]).split("\n")
		check(mine.all(func(f: String) -> bool: return not f.begins_with("build/") and not f.ends_with("installed.json") and not Cast.SQUAD.values().any(func(k: String) -> bool: return f.get_file().begins_with(k))), "no private file is in the repository")
	print("%d held, %d did not" % [passed, failed])
	quit(1 if failed or passed == 0 else 0)
