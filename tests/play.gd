extends SceneTree
var game
var count=0
var failures=0
func _initialize():
	call_deferred("run")

func check(test,desc):
	if test:
		count+=1
		print("PASS ",desc)
	else:
		print("FAIL ",desc)
		failures+=1

func key(code):
	var k=InputEventKey.new()
	k.physical_keycode=code
	k.pressed=true
	game._unhandled_input(k)

func mouse(button,pressed=true):
	var m=InputEventMouseButton.new()
	m.button_index=button
	m.pressed=pressed
	game._unhandled_input(m)

func run():
	if not OS.get_user_data_dir().contains("veil-test"):
		printerr("Use the test runner in tests/check.sh to isolate test saves.")
		quit(1)
		return
	seed(821)
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.testing=true
	game.set_physics_process(false)
	await physics_frame
	await physics_frame
	game.open("")
	game._physics_process(.02)
	check(game.page=="" and not game.armed and game.rig.node.visible,"third person on entry")
	check(game.near_item.type=="tower","tower interaction")
	key(KEY_F)
	game.view(0)
	check(game.armed and not game.rig.node.visible and game.hands.visible,"first person rifle")
	game.armed=false
	mouse(MOUSE_BUTTON_RIGHT)
	if not game.scoped: mouse(MOUSE_BUTTON_RIGHT)
	game.view(0)
	check(game.scoped and game.camera.fov<20,"zoom")
	mouse(MOUSE_BUTTON_WHEEL_UP)
	game.view(0)
	check(game.camera.fov<10,"8x zoom")
	var target=game.crowd.people[0]
	var dir=(target.node.position+Vector3.UP*1.35-game.camera.position).normalized()
	game.pitch=asin(dir.y)
	game.yaw=atan2(-dir.x,-dir.z)
	game.view(0)
	check(game.actor_at_crosshair()==target,"sightline from lookout")
	game.fire(false)
	check(game.rounds==4 and target.alive and game.crowd.alert==1,"bullet still on its way")
	var way=0.
	while game.flight.shots.size()>0 and way<1.:
		game.flight.tick(1./60.,game.get_world_3d().direct_space_state)
		way+=1./60.
	check(game.vacant[0] and not target.alive,"shot and vacancy")
	check(game.crowd.alert==2 and game.crowd.wave==2,"alarm and reinforcements")
	game.fire(false)
	check(game.rounds==4,"no second shot before the bolt is closed")
	for i in 70: game._physics_process(.0167)
	key(KEY_R)
	check(game.reload_time>0 and not game.scoped,"reload lowers scope")
	for i in 115: game._physics_process(.0167)
	check(game.rounds==6 and game.reserve==10,"reload fills the magazine and keeps the chambered round")
	key(KEY_F)
	game.player.position=Vector3(96,0,96)
	for i in 300: game._physics_process(.1)
	check(not game.crowd.alert,"escape search")
	game.player.position=Vector3(0,8,55)
	game.discover()
	game.interact()
	check(game.player.position.y==0,"descend")
	for i in [0,1]:
		game.player.position=game.city.caches[i].pos
		game.discover()
		game.interact()
	check(game.timber==8 and game.scrap==6,"supply chests")
	game.player.position=game.city.trader
	game.discover()
	game.interact()
	check(game.page=="shop" and game.recipe(2)[2]==-4,"levy lifted")
	game.choose(1)
	check(game.scrap==8,"buy salvage")
	game.open("")
	game.player.position=game.city.hideouts[0]+Vector3.BACK
	game.discover()
	game.interact()
	check(game.page=="base","build menu")
	game.choose(0)
	check(game.tier==1 and game.safe(),"shelter")
	game.timber+=14
	game.scrap+=11
	game.discover()
	game.interact()
	game.choose(0)
	check(game.tier==2 and game.safe(),"fortification")
	game.open("craft")
	var scrap=game.scrap
	game.choose(0)
	check(game.reserve==15 and game.scrap==scrap-1,"bunker ammo bonus")
	game.choose(1)
	check(game.charges==2,"charges")
	game.open("")
	check(game.trace(Vector3(17,1,5),Vector3(17,1,25),1).size()>0,"buildings block sight and shots")
	game.player.position=Vector3(0,0,-54)
	game.pitch=-.75
	game.armed=true
	game.cooldown=0.
	game.fire(true)
	check(game.charges==1 and game.crowd.alert==3,"blast and alarm")
	game.crowd.clear_alarm()
	for i in [1,2,3,4,5]: game.crowd.remove(game.crowd.people[i])
	check(game.vacant.count(true)==6 and game.crowd.people.size()>=111,"all court vacancies and martial law")
	game.save_progress(false)
	var old=game
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.load_progress()
	game.open("")
	check(game.vacant.count(true)==6 and game.tier==2 and game.charges==1,"campaign reload")
	game.hurt(200,Vector3.ZERO)
	game._physics_process(.02)
	check(game.health==100 and game.safe(),"respawn at bunker")
	game.discover()
	game.interact()
	game.choose(3)
	check(game.city.night>.99,"wait for moonrise")
	game.player.position=Vector3(0,0,20)
	game.armed=false
	game.vacant[1]=false
	game.crowd.people[31].node.position=game.player.position+Vector3.RIGHT
	game.crowd.update(.016)
	game.discover()
	check(game.blended and game.near_item.type=="talk","blend and speak to civilians")
	game.favor=1
	game.coins=4
	game.interact()
	game.choose(1)
	check(game.favor==2 and game.coins==1,"public aid and trust")
	game.open("")
	await physics_frame
	var dest=game.player.position+Vector3.UP
	game.shoot_bolt(dest+Vector3.BACK*4,dest)
	for j in 13: game.advance_bolts(.02)
	check(game.health==85,"guard bolt hits")
	game.shoot_bolt(dest+Vector3.BACK*4,dest)
	game.player.position+=Vector3.RIGHT*3
	await physics_frame
	for j in 13: game.advance_bolts(.02)
	check(game.health==85,"dodge incoming bolt")
	old.queue_free()
	print("Passed ",count," checks")
	await process_frame
	quit(1 if failures else 0)
