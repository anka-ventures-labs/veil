extends SceneTree
## Drive the actual campaign book through the keyboard, including switching
## from an open map, interrupted reading and a changed binding.
const Library := preload("res://game/fieldbook.gd")
const Keys := preload("res://game/controls.gd")
var game: Node3D
var b: Control
var passed := 0
var failed := 0
var screen := DisplayServer.get_name()!="headless"


func _initialize() -> void:
	RenderingServer.render_loop_enabled=false
	call_deferred("run")


func check(ok:bool, text:String) -> void:
	if ok: passed+=1
	else:
		printerr("FAIL ",text)
		failed+=1


func take(name_:String)->void:
	if not screen: return
	for i in 2: await process_frame
	RenderingServer.render_loop_enabled=true
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	img.save_jpg(OS.get_environment("STUDY")+"/"+name_+".jpg",.96)
	RenderingServer.render_loop_enabled=false


func press(code:Key, text:=0) -> void:
	var e:=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	e.physical_keycode=code
	e.unicode=text
	game._unhandled_input(e)
	e.pressed=false
	game._unhandled_input(e)


func run() -> void:
	if not OS.get_environment("HOME").contains("veil-test") and not OS.get_user_data_dir().contains("veil-test"):
		quit(1)
		return
	preload("res://game/saves.gd").apart = "journal_%d_"%Time.get_ticks_usec()
	game=load("res://main.tscn").instantiate()
	game.testing=true
	game.greybox=true
	root.add_child(game)
	game.settings.change("quality","Low")
	game.settings.apply(root,game.world)
	for i in 8: await physics_frame
	game.new_campaign("marksman")
	game.player.puppet=true
	game.missions.begin("warm_room")
	b=game.ui.book
	for i in 24: await physics_frame
	press(KEY_K)
	check(game.page=="map" and b.leaf==5,"K opens lessons")
	var lesson:RefCounted=game.lessons.notes
	check(lesson.all.size()>=41 and lesson.by.size()==lesson.all.size(),"six sections and no duplicate topics")
	var keymap:={}
	var rx:=RegEx.new()
	rx.compile("\\{(\\w+)\\}")
	for r:Dictionary in lesson.all:
		check(not game.missions.row(r.mission).is_empty(),"real mission for "+r.id)
		check(r.lines.size()>=3 and r.tip!="" and r.where!="","lesson steps "+r.id)
		for t:RegExMatch in rx.search_all(str(r)):
			var key:=t.get_string(1)
			check(Keys.ACTIONS.has(key),"known binding "+key)
			keymap[key]=true
	for input:String in Keys.ACTIONS: check(keymap.has(input),"covered "+input)
	check(not game.fight.can_counter() and not game.bolts.learned(),"reading grants no late skill")
	await take("first")
	press(KEY_3)
	press(KEY_DOWN)
	check(b.field.rows[b.at].id=="balance","keyboard sections")
	await take("balance")
	press(KEY_SLASH)
	for word:String in ["t","h","r","o","w"]: press(OS.find_keycode_from_string(word),word.unicode_at(0))
	press(KEY_ENTER)
	check(b.field.query=="throw" and b.field.rows.any(func(r:Dictionary)->bool:return r.id=="cast"), "find a throw")
	await take("search")
	press(KEY_ESCAPE)
	check(b.field.query=="" and game.page=="map","escape clears filter")
	press(KEY_ESCAPE)
	check(game.page=="","close notes")
	press(KEY_I)
	check(game.page=="bag" and game.ui.bag.leaf==0,"open bag")
	press(KEY_O)
	check(game.page=="clothes" and game.ui.bag.leaf==3,"switch to clothes")
	press(KEY_B)
	check(game.page=="craft" and game.ui.bag.leaf==4,"switch to recipes")
	press(KEY_B)
	check(game.page=="","same key closes")
	game.state.missions.at.erase("warm_room")
	game.state.missions.done.append("warm_room")
	game.missions.begin("roll_call")
	game.story.apply(["paper team_list"])
	for i in 54: await physics_frame
	check(lesson.learning_book(),"convoy card now in hand")
	press(KEY_J)
	check(b.leaf==1 and Library.position(game.state)==0,"journal alone cannot replace map")
	press(KEY_M)
	check(b.leaf==0 and Library.position(game.state)==1,"actual map first")
	await take("step1")
	press(KEY_J)
	check(game.page=="map" and b.leaf==1 and Library.position(game.state)==2,"J from M shows Missions")
	await take("step2")
	press(KEY_ESCAPE)
	for i in 41:await physics_frame
	check(lesson.learning_book(),"closing early does not skip papers")
	var data:Dictionary=game.packed()
	game.begin(data)
	game.player.puppet=true
	lesson=game.lessons.notes
	for i in 32:await physics_frame
	check(lesson.learning_book() and Library.position(game.state)==2,"resume halfway through a page lesson")
	press(KEY_J)
	for i in 3:press(KEY_E)
	check(game.page=="map" and b.leaf==4 and b._papers[b.at]=="team_list" and Library.position(game.state)==3,"open evidence in Papers")
	await take("step3")
	press(KEY_K)
	check(b.leaf==5 and b.field.rows[b.at].id=="notes" and Library.position(game.state)==4,"return to the right lesson")
	await take("step4")
	if screen:
		print("SIZE ", b.size, " TEXT ",game.settings.of("text"))
		for n in [1.,1.25]:
			game.settings.change("text",n)
			for i in Library.GROUPS.size():
				b.field.select(i)
				for j in b.field.rows.size():
					var r:Dictionary=b.field.rows[j]
					b.at=j
					await take(("zoom-" if n>1. else "normal-")+r.id)
					check(not b.field.clipped,"fits "+r.id+" "+str(n))
			if "short" in OS.get_cmdline_user_args():break
	press(KEY_K)
	for i in 41: await physics_frame
	check(game.missions.step_of("roll_call").get("id","")=="date","receipt follows all pages")
	press(KEY_K)
	for i in Library.GROUPS.size():
		b.field.select(i)
		check(b.field.rows.size()>0,"each category has lessons")
		for j in b.field.rows.size()+2: b.move(Vector2i(0,1))
		check(b.at==2,"category wraps")
	press(KEY_K)
	check(not game.fight.can_counter() and not game.bolts.learned(),"reference never unlocks abilities")
	print("COVERAGE ",keymap.size()," actions / ",lesson.all.size()," topics, ",passed," held, ",failed," did not")
	if screen:RenderingServer.render_loop_enabled=true
	game.queue_free()
	for i in 7:await process_frame
	quit(1 if failed else 0)
