extends "res://tests/game_lab.gd"
## The first build must be possible after losing everything. The lesson also
## has to resume with the cache already gone and in a pre-existing shelter.

func stroke(k: Key) -> void:
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = k
	e.physical_keycode = k
	game._unhandled_input(e)
	e.pressed = false
	game._unhandled_input(e)


func take(label:String) -> void:
	if DisplayServer.get_name()=="headless" or OS.get_environment("STUDY")=="": return
	RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(OS.get_environment("STUDY")+"/"+label+".jpg", .94)
	RenderingServer.render_loop_enabled = false


func play() -> void:
	RenderingServer.render_loop_enabled = false
	await _building()
	await _tips()
	await _old_city()
	RenderingServer.render_loop_enabled = true


func _building() -> void:
	await fresh(10.)
	game.state.bag = {}
	game.missions.begin("camp")
	game.missions.follow("camp")
	await seconds(.7)
	var chest: Vector3 = game.guide.goal().at
	var door: Vector3 = game.find({"hideout":"hermitage"})
	check(game.scenes.stages.has("repair_cache") and door.distance_to(chest)>7., "a real chest away from the empty site", [chest,door])
	await put(door+Vector3.RIGHT)
	game.open_hideout(3)
	check(game.page=="" and game.state.tier==0,"first find materials")
	await put(chest+Vector3.BACK*1.65)
	await seconds(.65)
	check(game.reach.use.get("label","")=="Take the shelter supplies","a single prompt at chest", game.reach.use)
	await take("chest")
	stroke(KEY_E)
	await seconds(2.4)
	check(game.has_building_supplies() and game.missions.step_of("camp").id=="count" and not game.scenes.stages.has("repair_cache"),"supplies, then inventory",game.missions.step_of("camp").id)
	check(not game.state.has("timber") and not game.state.has("salvage"),"cannot sell or craft away a required stack")
	check(game.save("slot2") and game.load_save("slot2"),"save and reload before counting")
	game.player.puppet=true
	await seconds(.8)
	check(game.has_building_supplies() and not game.scenes.stages.has("repair_cache"),"no second chest on load")
	stroke(KEY_I)
	var bag: Control = game.ui.bag
	stroke(KEY_3)
	await seconds(.1)
	check(game.page=="bag" and bag.leaf==2 and bag.things()[0].name=="Shelter supplies","Supplies tab, reserved timber and fittings", [game.page,bag.leaf])
	await take("count")
	stroke(KEY_ENTER)
	await seconds(.6)
	check(game.state.know("camp.counted") and not game.state.know("camp.1") and game.page=="", "count the boards and close inventory")
	check(game.missions.step_of("camp").get("id")=="build" and game.guide.goal().at.distance_to(door)<1.0,"a new route leads to the site", game.guide.goal())
	await put(door+Vector3.RIGHT)
	await seconds(.5)
	check(game.reach.use.get("label","")=="Look over this place","look over the site",game.reach.use)
	stroke(KEY_E)
	await seconds(.3)
	check(game.page=="hideout" and game.state.tier==0,"preview the build before spending")
	await take("shelter")
	stroke(KEY_ENTER)
	await seconds(.8)
	check(game.missions.done("camp") and game.state.tier==1 and not game.has_building_supplies(),"confirm once builds a safe shelter", [game.state.tier,game.page])
	check(not game.build() and game.state.tier==1,"no extra materials")
	check(game.save("slot2") and game.load_save("slot2"),"save after building")
	await seconds(.3)
	check(game.state.tier==1 and not game.has_building_supplies() and not game.scenes.stages.has("repair_cache"),"shelter survives load")
	await fresh()
	game.state.tier=1
	game.state.base=2
	game.state.facts["camp.1"]=true
	game.missions.begin("camp")
	await seconds(1.4)
	check(game.missions.done("camp") and not game.has_building_supplies() and game.state.base==2, "previous home is respected")


func _tips() -> void:
	await fresh(10.)
	var tips: RefCounted = game.lessons
	for r: Dictionary in tips.rows:
		for key: String in r.get("at", []):
			var route: Dictionary = game.missions.row(key.get_slice("/",0))
			check(not route.is_empty() and route.steps.any(func (s:Dictionary)->bool:return s.id==key.get_slice("/",1)), "relevant place for %s" % r.id, key)
	game.missions.begin("warm_room")
	await seconds(.3)
	check(tips.row.get("id","")=="look", "look around when you wake up")
	game.missions.go("warm_room","carry")
	await seconds(.25)
	check(tips.row.get("id","")!="look", "instructions end with their task")
	game.missions.begin("mountain_kept")
	game.missions.go("mountain_kept","zero")
	game.settings.change("lessons",false)
	game.rifle.load_gun(0)
	game.state.bag.rounds=0
	await seconds(.35)
	check(tips.row.is_empty() and game.rifle.spare()==5 and game.missions.step_of("mountain_kept").id=="zero","missed shots do not skip the exercise, even with hints off")
	game.settings.change("lessons",true)
	await seconds(.25)
	check(tips.row.get("id","")=="firing_line" and game.guide.goal().kind=="go","reach a clear line of sight first")
	await put(Vector3(486,64,-151))
	await seconds(.25)
	game.guide.look()
	check(game.guide.route.is_empty() and game.guide.goal().kind=="shoot","keep the player on the shooting line")
	check(tips.row.get("id","")=="draw","next step follows weapon selection")
	game.equip("rifle")
	await seconds(1.1)
	check(tips.row.get("id","")=="reload","prompt for an empty rifle", tips.row)
	game.rifle.load_gun(5)
	await seconds(.35)
	check(tips.row.get("id","")=="aim","raise sights after loading", tips.row)
	stroke(KEY_ENTER)
	await seconds(.5)
	check(tips.row.get("id","")=="breath","a separate steadying instruction",tips.row)
	game.state.facts["lesson.breath"]=true
	await seconds(.25)
	check(tips.row.get("id","")=="fire","fire when settled")
	game.notices.clear()
	game.note("Press {dress} for your new coat.")
	check("{" not in game.notices[0].text and game.Controls.hint("dress") in game.notices[0].text,"notices show the bound key")
	var life:float=game.notices[0].left
	game.open("pause")
	game._process(life+1.)
	check(not game.notices.is_empty() and game.notices[0].left==life,"unread notices wait behind a page")
	game.open("")
	game.player.scoped=false
	game.player.armed=false
	game.missions.go("mountain_kept","radio")
	await seconds(.4)
	check(not tips.row.has("range"),"range directions do not follow you to the radio")



func _old_city() -> void:
	for next:String in ["crowd","listen","ma"]:
		await fresh()
		game.missions.begin("barrow")
		game.missions.go("barrow",next)
		game.state.facts["did.listened"]=true
		game.state.facts["did.blended"]=true
		game.begin(game.packed())
		check(game.state.know("market.hidden")==(next!="crowd") and game.state.know("market.heard")==(next=="ma"),"loaded checkpoint in market queue",next)
