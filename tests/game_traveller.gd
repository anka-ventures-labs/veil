extends SceneTree
## Continuity across costume changes, mission boundaries, and two
## different discoveries. Uses the same wardrobe and scenes as play.
var game: Node3D
var failed := 0
var passed := 0


func check(ok: bool, label: String) -> void:
	if ok: passed += 1
	else:
		failed += 1
		printerr("FAIL ", label)


func _initialize() -> void:
	call_deferred("journey")


func frames(n: int) -> void:
	for i in n: await physics_frame




func journey() -> void:
	if not OS.get_environment("HOME").contains("veil-test") and not OS.get_user_data_dir().contains("veil-test"):
		printerr("Use Check.sh with an isolated profile.")
		quit(1)
		return
	seed(8876)
	preload("res://game/saves.gd").apart = "road_%d_" % Time.get_ticks_usec()
	game = load("res://main.tscn").instantiate()
	game.greybox = true
	game.testing = true
	root.add_child(game)
	await frames(8)
	game.new_campaign("marksman")
	game.missions.begin("warm_room")
	await frames(39)
	var me: Node3D = game.player
	var host: Node3D = game.court.who("zhou")
	var off: Vector3 = host.global_position - me.global_position
	off.y = 0.
	print("Room ", off, " yaw ", me.yaw, " ", me.person.rotation.y, " ", game.reach.use.get("label",""), " ", game.beacon.inside)
	check(me.forward().dot(off.normalized()) > .83 and (Basis(Vector3.UP, me.person.rotation.y) * Vector3.FORWARD).dot(off.normalized()) > .98, "looking toward Zhou")
	check(game.beacon.inside and not game.beacon.visible and game.reach.wanted(game.reach.use), "a voice instead of a light by the table")
	var p: Node3D = me.person
	check(p._v25_body != null and p.has_meta("field_wrap"), "same soldier back in play")
	var driver: RefCounted = p._flow
	var face: Resource = p._v25_head
	check(face.get_meta("cast_version", 0) == 32 and p._groom.visible, "Lead wears the fitted V32 groom")
	check(p._flow.body.mat.get_shader_parameter("pigment").get_size() == Vector2(1280,1280), "Lead pigment atlas")
	var shapes := []
	for i in face.get_blend_shape_count(): shapes.append(face.get_blend_shape_name(i))
	check(shapes == [&"Blink", &"Brace", &"Speech", &"Smile", &"Round"], "dialogue and fight channels")
	check(not p._player.has_animation_library("lead"), "no second upper body over the stock run")
	check(p._groom.get_child_count() == 1 and p._groom.get_child(0).is_visible_in_tree(), "dark scalp under the strands")
	var old = p.get_meta("field_wrap", [null])[0]
	for i in 2:
		for name_: String in game.story.goods.clothes:
			me.dress(name_)
			p.detail(2)
			await frames(2)
			check(driver == p._flow and p._level == 0 and face == p._v25_head, "same face and motion in " + name_)
			check(p.outfit == game.story.goods.clothes[name_].wear and p._v25_face.mesh == face and p._v25_face.visible, "visible as " + name_)
			check(p.has_meta("field_wrap") == (name_ == "townsman"), "stitches / disguise " + name_)
			check(p._groom.visible == (name_ == "townsman"), "groom clears disguise " + name_)
	check(not is_instance_valid(old), "dressing removed")
	me.dress("townsman")
	me.yaw = 1.86
	var data: Dictionary = game.packed()
	game.begin(data)
	await frames(26)
	check(game.player.person.has_meta("field_wrap") and absf(angle_difference(game.player.yaw,1.86)) < .02, "midday restore keeps wound and camera")
	game.state.missions.done.append("open_hand")
	game.player.dress("townsman")
	check(not game.player.person.has_meta("field_wrap") and game.player.person._v25_hat == "gear_scarf", "kerchief after practice")
	var pike: Node3D = game.make_person("pike", 3)
	pike.detail(1)
	check(pike._v25_body != null and pike._level == 0 and pike._v25_body.get_meta("actor") in ["p071", "p045"], "Pike at the pier")
	check(not pike._groom and not pike._player.has_animation_library("lead"), "Pike keeps his own rig")
	pike.free()
	game.beacon.show()
	game.open("scene")
	check(not game.beacon.visible, "marker gone before the first frame")
	game.cinema.play("end_open_hand")
	await frames(16)
	check(not game.beacon.visible and game.cinema._cast.me.person._v25_body != null, "same man on the doorstep")
	game.cinema.finish()
	await _case()
	await _return(false)
	await _return(true)
	print("%s held, %s did not" % [passed, failed])
	quit(1 if failed else 0)


func _case() -> void:
	game.talking = {"id":"pike","name":"Pike","who":null,"node":"first","say":game.story.talks.pike.nodes.first.say}
	game.beacon.show()
	game.open("talk")
	check(not game.beacon.visible, "marker gone before the first dialogue")
	check(game.choices().size()==1 and game.choices()[0].to=="owens", "no evidence required")
	game.story.apply(["paper brass_case"])
	check(game.choices().size()==2 and game.choices()[0].to=="case", "spent case only")
	game.story.apply(["paper torn_webbing"])
	for key: String in ["buckle","wall","wave","owens"]:
		var c: Dictionary = game.choices()[0]
		check(c.to == key, "field evidence " + key)
		game.choose(c)
	check(game.state.know("pike.wall") and "lookout" in game.state.papers, "a new description of the sentry")
	game.talking.clear()
	game.open("")
	await frames(4)


func _return(paid: bool) -> void:
	var c = game.cinema
	game.story.apply(["fact levy.paid" if paid else "unfact levy.paid"])
	game.open("scene")
	c.play("end_weather_home")
	var stage: Node = c._prologue
	var me: Node3D = c._cast.me.person
	var watches := 0
	for bone in me._bones.get_children():
		if bone is BoneAttachment3D and bone.bone_name == "L Forearm": watches += 1
	check(stage._returning and me._v25_head != null and c._camera.current and not c._cast.has("owens"), "two men and an empty seat")
	check(watches == (0 if paid else 1), "the watch can be gone %s / %s" % [paid, watches])
	if paid:
		await frames(16)
		c.finish()
	else:
		var heard: Dictionary = {}
		var perf: Dictionary = game.story.read("performances")
		var nod := false
		var marked := false
		var clock := 0
		while c.id != "" and clock < 3000:
			await physics_frame
			clock += 1
			if c.id == "": break
			var s: Dictionary = stage._shot
			var name_: String = s.get("voice","")
			if name_ != "" and not heard.has(name_) and c.words != "":
				var path: String = "res://game/sets/lines/%s.ogg" % name_
				var track: Array = perf[name_]
				if ResourceLoader.exists(path):
					var audio: AudioStream = stage._sound(name_)
					check(c.words == s.says[0][1] and audio.get_length() + s.lead <= s.time, name_ + " subtitle and audio")
				else:
					check(not FileAccess.file_exists(path) and not stage._audio.playing, name_ + " silent speech")
					check(c.words == s.says[0][1] and float(track[0]) >= 1.59 and float(track[0]) + s.lead <= s.time + .005, name_ + " subtitle and timing")
				heard[name_] = true
			if stage._role == "home_promise" and c._time > .68: marked = c._set._now.visor > .5
			if stage._answer("dolan") > .15: nod = true
		print("Return ",clock, " frames, ",heard.size(), " spoken lines")
		check(clock > 1700 and clock < 2100 and heard.size() == 8 and marked and nod, "the drawing and Dolan's reply")
		if c.id != "": c.finish()
	await frames(5)
	check(not is_instance_valid(stage) and c._set == null and game.view.current and game.player.person.visible, "set released")
