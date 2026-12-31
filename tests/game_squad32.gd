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
		if p._v25_has_sight:
			var out_by := iris_out(p)
			check(out_by > 0.0, "%s can look down and aside" % who, "%.2f mm" % out_by)
		check(p._near.all(func(m: MeshInstance3D) -> bool: return m.mesh != null), "every part of %s is there" % who)
		p.free()
	return out


## Where a surface of the body lies in the frame of the head, bones and all.
func laid(p: Node3D, mesh: ArrayMesh, skin: Skin, surface: int, step: int) -> PackedVector3Array:
	var a := mesh.surface_get_arrays(surface)
	var into: Transform3D = p._bones.get_bone_global_pose(p._b_head).affine_inverse()
	var out := PackedVector3Array()
	for j in range(0, a[Mesh.ARRAY_VERTEX].size(), step):
		var b: int = a[Mesh.ARRAY_BONES][j * 4]
		var bone := skin.get_bind_bone(b)
		if bone < 0: bone = p._bones.find_bone(skin.get_bind_name(b))
		out.append(into * p._bones.get_bone_global_pose(bone) * skin.get_bind_pose(b) * a[Mesh.ARRAY_VERTEX][j])
	return out


## The least that the iris stands out of the eyeball, in millimetres, wherever
## this one looks.
func iris_out(p: Node3D) -> float:
	var mesh: ArrayMesh = p.cast_mesh if p.cast_mesh else p._v25_body
	var skin: Skin = p._v25_face.skin
	var least := 99.0
	for turn: Vector2 in [Vector2.ZERO, Vector2(8, -10), Vector2(12, 0), Vector2(8, 23), Vector2(-8, 0), Vector2(0, -23)]:
		p._turn_eyes(Quaternion.from_euler(Vector3(deg_to_rad(turn.x), deg_to_rad(turn.y), 0)))
		var ball := laid(p, mesh, skin, 1, 1)
		var middle: Vector3 = p._eyeball * Vector3(signf(ball[0].x), 1, 1)
		var iris := laid(p, mesh, skin, 2, 30)
		var pupil := Vector3.ZERO
		for v in iris: pupil += v / iris.size()
		for v in iris:
			# Its rim is under the lids.
			if v.distance_to(pupil) > .0035: continue
			var way := (v - middle).normalized()
			var near := -1.0
			var white := 0.0
			for w in ball:
				var along := (w - middle).normalized().dot(way)
				if along > near:
					near = along
					white = (w - middle).length()
			least = minf(least, ((v - middle).length() - white) * 1000.0)
	p._turn_eyes(Quaternion.IDENTITY)
	return least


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
		for key: String in Cast.SQUAD.values():
			var body: ArrayMesh = Cast.own(key)[0]
			var skins := []
			var teeth := 0
			for i in body.get_surface_count():
				var mat := body.surface_get_material(i) as StandardMaterial3D
				if mat and mat.albedo_color.is_equal_approx(Color(Cast.SKIN.get(key, body.get_meta("tone")))): skins.append(i)
				if mat and mat.albedo_color.is_equal_approx(Color("d4c4ab")) and body.surface_get_arrays(i)[Mesh.ARRAY_BONES][0] == 7: teeth += 1
			var face: ArrayMesh = Cast.own(key)[1]
			var still := true
			for i in face.get_surface_count():
				var rest: PackedVector3Array = face.surface_get_arrays(i)[Mesh.ARRAY_NORMAL]
				for shape: Array in face.surface_get_blend_shape_arrays(i):
					for j in range(0, rest.size(), 97): still = still and rest[j].dot(shape[Mesh.ARRAY_NORMAL][j]) > .99
			check(still, "the light on the face stays as he speaks: " + key)
			check(skins.size() == 3 and teeth == 0, "neck, ears and hands of one skin, no loose teeth: " + key, [skins.size(), teeth])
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
