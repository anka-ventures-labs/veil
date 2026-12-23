extends Node3D
const Figures=preload("res://figures.gd")
const City=preload("res://city.gd")
const Population=preload("res://population.gd")
const Interface=preload("res://interface.gd")
const Flight=preload("res://addons/anka_world/weapons/flight.gd")
const Action=preload("res://addons/anka_world/weapons/action.gd")
const Recoil=preload("res://addons/anka_world/weapons/recoil.gd")
const SAVE="user://mandate_1.save"
var sheet=rifle_sheet()
var gun=Action.new(sheet)
var kick=Recoil.new(sheet.hold)
var flight=Flight.new()
var chance=RandomNumberGenerator.new()
var elevation=flight.zero(sheet.load,sheet.body.zero,sheet.body.sight)
var city=City.new()
var crowd=Population.new()
var player=CharacterBody3D.new()
var camera=Camera3D.new()
var rig
var hands
var ui=Interface.new()
var yaw=0.
var pitch=-.2
var armed=false
var scoped=false
var zoom=4
var running=false
var crouched=false
var blended=false
var health=100
var rounds:
	get: return gun.count()
	set(n): gun=Action.new(sheet,n)
var reserve=12
var charges=1
var coins=8
var timber=2
var scrap=2
var favor=3
var vacant=[false,false,false,false,false,false]
var tracking=0
var camp_index=-1
var tier=0
var page="title"
var selected=0
var notice=""
var notice_time=0.
var cooldown=0.
var reload_time:
	get: return sheet.feed.reload_time*(1.-gun.phase()) if gun.doing=="reload" else 0.
var damage_flash=0.
var clock=0.
var trade_timer=0.
var near_item={}
var aim={}
var rumor=""
var bolts=[]
var footstep=0.
var music={}
var respawn=false
var burst=[]
var can_load=false
var confirm_new=false
var hint_time=18.
var last_save=0.
var mouse_speed=.0021
var testing=false
var closing=false

func _ready():
	get_tree().auto_accept_quit=false
	add_child(city)
	city.generate()
	# A winter evening.
	flight.air=Flight.air_at(2.)
	flight.reach=600.
	elevation=flight.zero(sheet.load,sheet.body.zero,sheet.body.sight)
	flight.struck.connect(bullet_hit)
	player.name="Operator"
	player.collision_layer=4
	player.collision_mask=1
	add_child(player)
	var collision=CollisionShape3D.new()
	var capsule=CapsuleShape3D.new()
	capsule.radius=.32
	capsule.height=1.86
	collision.position.y=.93
	collision.shape=capsule
	player.add_child(collision)
	rig=Figures.person(player,"player",Color.WHITE)
	player.position=Vector3(0,8.02,55)
	add_child(camera)
	camera.near=.035
	camera.far=480.
	hands=Figures.hands(camera)
	hands.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crowd.create(self)
	var canvas=CanvasLayer.new()
	add_child(canvas)
	ui.game=self
	canvas.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	can_load=FileAccess.file_exists(SAVE)
	selected=0
	setup_audio()
	view(0.)

func rifle_sheet():
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://addons/anka_world/weapons/sheets/bolt_300wm.json"))
	# Veil's own pace, and a standing marksman, who is moved more than one lying down.
	data.feed.bolt_time=1.04
	data.feed.reload_time=1.65
	data.hold={"shoulder":18.,"aim":8.,"lever":.07}
	return data

func trace(a:Vector3,b:Vector3,mask:=3):
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,mask))

func view(dt:float):
	var dir=Basis.from_euler(Vector3(pitch,yaw,0))
	var eye=player.position+Vector3.UP*(1.08 if crouched else 1.61)
	rig.node.visible=not armed
	hands.visible=armed and not scoped
	if page=="title":
		camera.position=Vector3(-1.82,10.44,58.27)
		camera.rotation=Vector3(-.128,-.08,0)
		camera.fov=53
		return
	camera.rotation=Vector3(pitch+kick.rise,yaw-kick.turn,0)
	if armed:
		camera.position=eye
		camera.fov=rad_to_deg(2*atan(tan(deg_to_rad(32.))/zoom)) if scoped else 64.
		var tilt=sin(reload_time*PI/1.65)
		hands.position=Vector3(.267,-.366,-.752+kick.back)+Vector3(.015,-.12,.056)*tilt
		hands.rotation=Vector3(.098+kick.rise*3.+tilt*.4,.149,.6*tilt)
		if player.velocity.length()>1: hands.position.y+=sin(clock*10)*.009
	else:
		camera.fov=62.
		var dest=eye+dir.z*3.52+dir.x*1.01+Vector3.UP*.34
		var wall=trace(eye,dest,1)
		camera.position=wall.position+(eye-dest).normalized()*.21 if wall else dest
		rig.node.visible=eye.distance_to(camera.position)>.87
	if not armed:
		for n in crowd.people:
			if n.alive:
				var head=n.node.position+Vector3.UP*1.43
				n.node.visible=Geometry3D.get_closest_point_to_segment(head,camera.position,eye).distance_to(head)>.71
	else:
		for n in crowd.people: n.node.visible=n.alive
	aim=trace(camera.position,camera.position-camera.basis.z*230)
	if dt>0: kick.tick(dt)

func open(menu:String):
	page=menu
	selected=0
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if page=="" else Input.MOUSE_MODE_VISIBLE
	if page!="": scoped=false
	ui.queue_redraw()

func event(s:String,t:=3.3):
	notice=s
	notice_time=t

func _unhandled_input(e):
	if closing: return
	if e is InputEventKey and e.pressed and not e.echo:
		var key=e.physical_keycode
		if key==KEY_F11:
			get_window().mode=Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			return
		if page!="":
			if key==KEY_ESCAPE and page=="title": confirm_new=false
			elif key==KEY_ESCAPE: open("")
			elif key in [KEY_TAB,KEY_M,KEY_J] and page=="book": open("")
			elif key==KEY_B and page=="craft": open("")
			elif key in [KEY_UP,KEY_W]: selected=posmod(selected-1,options().size())
			elif key in [KEY_DOWN,KEY_S]: selected=(selected+1)%options().size()
			elif key==KEY_ENTER or key==KEY_SPACE: choose(selected)
			elif key>=KEY_1 and key<=KEY_9 and key-KEY_1<options().size(): choose(key-KEY_1)
			ui.queue_redraw()
			return
		match key:
			KEY_ESCAPE: open("pause")
			KEY_TAB,KEY_M,KEY_J: open("book")
			KEY_B: open("craft")
			KEY_F:
				armed=not armed
				scoped=false
			KEY_C,KEY_CTRL: crouched=not crouched
			KEY_SPACE:
				if player.is_on_floor():
					player.velocity.y=6.65
					crouched=false
			KEY_E: interact()
			KEY_R: reload_weapon()
			KEY_G: fire(true)
			KEY_F5: save_progress()
	if e is InputEventMouseMotion:
		if page=="" and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
			var sens=mouse_speed/(zoom if scoped else 1)
			yaw-=e.relative.x*sens
			pitch=clampf(pitch-e.relative.y*sens,-1.37,1.31)
		elif page!="":
			var hover=ui.hit(e.position)
			if hover>=0:
				selected=hover
				ui.queue_redraw()
	if e is InputEventMouseButton:
		if page!="":
			if e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
				var choice=ui.hit(e.position)
				if choice>=0: choose(choice)
			return
		if e.pressed and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name()!="headless":
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
			return
		if e.button_index==MOUSE_BUTTON_RIGHT:
			if e.pressed and reload_time<=0:
				armed=true
				scoped=true
			else: scoped=false
		if e.pressed:
			if e.button_index==MOUSE_BUTTON_LEFT:
				if armed: fire(false)
				else: armed=true
			if e.button_index==MOUSE_BUTTON_WHEEL_UP: zoom=8
			if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom=4

func close_game():
	if closing: return
	closing=true
	set_physics_process(false)
	for sound in music.values():
		sound.stop()
		sound.stream=null
	# Allow the audio thread to release active playbacks before shutdown.
	await get_tree().create_timer(.12).timeout
	get_tree().quit()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready(): close_game()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and page=="" and not testing:
		open("pause")

func reload_weapon():
	if gun.doing!="" or gun.magazine==sheet.feed.rounds: return
	if reserve<=0:
		event("No reserve rounds. Open the field kit with B.")
		return
	reserve=gun.reload(reserve)
	armed=true
	scoped=false
	play_sound("bolt")

func actor_at_crosshair():
	if aim and aim.collider.has_meta("actor"): return crowd.people[aim.collider.get_meta("actor")]
	return null

func fire(explosive:bool):
	if cooldown>0 or gun.doing!="": return
	if explosive and charges==0:
		event("No thunder charges. Craft more with B.")
		return
	if not explosive and rounds==0:
		reload_weapon()
		return
	if explosive and not armed:
		armed=true
		view(0)
		event("Aim within 30 m and press G again for a thunder charge.")
		return
	view(0)
	var pos=player.position
	var impact=aim.position if aim else camera.position-camera.basis.z*142.
	if explosive:
		if pos.distance_to(impact)>30.:
			event("Thunder charge out of range    /    30 m maximum")
			return
		charges-=1
		play_sound("boom")
		sparks(impact,true)
		for n in crowd.people:
			var center=n.node.position+Vector3.UP
			if n.alive and center.distance_to(impact)<5.7 and trace(impact+aim.normal*.09,center,1).is_empty(): crowd.remove(n)
		if pos.distance_to(impact)<4.5: hurt(54,impact)
	else:
		gun.trigger()
		gun.work()
		kick.kick(sheet.load,sheet.body.mass,sheet.body.length,chance.randf_range(-.4,.4))
		play_sound("shot")
		# The barrel lies under the scope and points up a little, to meet its line at the zero.
		var sight=camera.global_basis
		var bore=(-sight.z).rotated(sight.x,elevation)
		flight.fire(camera.global_position-sight.y*sheet.body.sight,Flight.scatter(bore,sheet.body.group,chance),sheet.load,3)
	cooldown=sheet.feed.bolt_time
	crowd.raise_alarm(3 if explosive else 1,pos)
	save_after_action()

func bullet_hit(_shot,hit):
	sparks(hit.position,false)
	if not hit.collider.has_meta("actor"): return
	var victim=crowd.people[hit.collider.get_meta("actor")]
	if not victim.alive: return
	crowd.remove(victim)
	# The shot has already called the watch. A body only makes them surer.
	crowd.alert=mini(5,crowd.alert+1)
	crowd.alarm_time=10.+crowd.alert*5.
	if victim.index==5: crowd.alert=5
	save_after_action()

func sparks(at:Vector3,large:bool):
	var g=preload("res://geometry.gd").new()
	for i in (43 if large else 10):
		var d=Vector3(randf_range(-1,1),randf_range(-.4,1.4),randf_range(-1,1))
		g.beam(d*.49,d*.85,.044,Color("ffc56c") if i%2 else Color("ff6625"))
	var node=g.build(self,true)
	node.position=at
	burst.append([node,0.,large])

func shoot_bolt(source:Vector3,target:Vector3):
	var g=preload("res://geometry.gd").new()
	g.beam(Vector3.ZERO,Vector3.BACK*.95,.038,Color("e9b460"))
	g.beam(Vector3.BACK*.76,Vector3.BACK*.94,.079,Color("eb4225"))
	var bolt=g.build(self,true)
	bolt.position=source
	bolt.look_at(target)
	bolts.append({"node":bolt,"dir":source.direction_to(target),"ttl":1.95})
	play_sound("twang")

func advance_bolts(dt):
	for shot in bolts.duplicate():
		var start=shot.node.position
		var end=start+shot.dir*dt*23.
		var impact=trace(start,end,5)
		shot.ttl-=dt
		if impact or shot.ttl<=0.:
			if impact and impact.collider==player: hurt(15,start)
			shot.node.queue_free()
			bolts.erase(shot)
		else: shot.node.position=end

func hurt(amount:int,_from:Vector3):
	if respawn: return
	health=maxi(0,health-amount)
	damage_flash=1.
	play_sound("hit")
	if health==0: respawn=true

func safe():
	return tier>0 and player.position.distance_to(city.hideouts[camp_index])<(5.6 if tier==2 else 3.1) and not armed and crowd.grace<=0

func discover():
	var pos=player.position
	near_item={}
	var closest=4.2
	for i in city.caches.size():
		var c=city.caches[i]
		if c.until>0 and c.until<=clock:
			c.mesh.visible=true
			c.detail.visible=true
			c.until=0
		var d=pos.distance_to(c.pos)
		if c.until<=0 and d<minf(closest,2.9):
			near_item={"label":"Search supply chest","type":"loot","id":i}
			closest=d
	if pos.distance_to(city.trader)<closest and trade_timer<=0:
		near_item={"label":"Trade with the caravan","type":"shop"}
		closest=pos.distance_to(city.trader)
	for i in city.hideouts.size():
		var d=pos.distance_to(city.hideouts[i])
		if d<closest:
			near_item={"label":"Use hideout" if tier>0 else "Build a hideout","type":"base","id":i}
			closest=d
	for p in city.towers:
		var up=pos.y<4
		var d=pos.distance_to(p if up else p+Vector3.UP*8)
		if d<closest:
			near_item={"label":"Climb lookout" if up else "Descend lookout","type":"tower","to":p+(Vector3.UP*8.06 if up else Vector3.BACK*3.7)}
			closest=d

	if not near_item and not armed and not crowd.alert:
		for n in crowd.people:
			if n.alive and n.role=="civilian" and n.node.position.distance_to(pos)<2.35:
				near_item={"label":"Listen to townsfolk","type":"talk","id":n.id}
				break

func street_news():
	var news=[]
	var changes=[
		"“With Shen gone, the tax man no longer takes half the timber money. My son can finally buy his own boat.”",
		"“They shuttered the hospice after Qiao died. No one will risk hiding a stranger now.”",
		"“Every merchant has salt to sell today. Even the caravan has lowered its prices.”",
		"“Without the general, half the watch turns up late. The other half never comes.”",
		"“The censor used to burn the informants’ lists. Now the watch has eyes on every street.”",
		"“Four clans, four heirs, and twice as many soldiers. Who sits on the throne tomorrow?”"
	]
	for i in vacant.size():
		if vacant[i]: news.append(changes[i])
	if not news.is_empty(): return news.pick_random()
	return [
		"“They say a man fell from the sky near the south lookout. If he dresses like us and walks beside us, who would know?”",
		"“Shen takes our winter grain. The timber merchants pay his levy too. You’ll find him around the Silk Market.”",
		"“My sister saw a green flag by the south road. Build there. Take what you need from the chests with gold clasps.”",
		"“Jin controls the salt roads. Break his hold on the caravans and every buyer in the market saves a coin.”",
		"“The watch sees poorly by moonlight. The commander's patrols still know every street from here to the palace.”"
	].pick_random()

func interact():
	if not near_item: return
	match near_item.type:
		"talk":
			rumor=street_news()
			open("talk")
		"tower":
			player.position=near_item.to
			player.velocity=Vector3.ZERO
			discover()
		"loot":
			var c=city.caches[near_item.id]
			c.until=clock+105.
			c.mesh.visible=false
			c.detail.visible=false
			scrap+=2
			timber+=3
			coins+=2
			play_sound("coin")
			event("+3 timber     +2 salvage     +2 coin")
			discover()
		"base":
			if tier and camp_index!=near_item.id: event("You already have a hideout. Its position is on your map.")
			else: open("base")
		"shop":
			if crowd.alert and not blended: event("Lose the watch before approaching the trader.")
			else: open("shop")

func options():
	match page:
		"title":
			if confirm_new: return ["Keep campaign","Start over & replace save"]
			return ["Continue","New campaign","Quit"] if can_load else ["Enter the city","Quit"]
		"pause": return ["Resume","City & court","Field kit","Save campaign","Save & quit"]
		"book":
			var a=[]
			for row in Population.COURT: a.append(row[1])
			return a+["Caravan trader","Hideout","Return"]
		"craft": return ["Pack 5 reserve rounds","Assemble thunder charge","Dress wounds   +40 HP","Return"]
		"base": return ["Build field shelter" if tier==0 else ("Fortify into a bunker" if tier==1 else "Bunker complete"),"Rest & recover","Open field kit","Wait until dusk" if city.night>.5 else "Wait for moonrise","Return"]
		"talk": return ["Ask for news","Offer aid","Return"]
		"shop": return ["Buy 3 timber","Buy 2 salvage","Sell 2 timber","Buy 5 reserve rounds","Return"]
	return []

func recipe(i:int):
	# Costs are abstract inventory tokens. Negative costs represent income.
	var discount=1 if vacant[2] else 0
	if page=="shop": return [[-3,0,3-discount],[0,-2,4-discount],[2,0,-4 if vacant[0] else -2],[0,0,6-discount]][i]
	if page=="craft": return [[0,1 if tier==2 and safe() else 2,0],[1,3,0],[1,1,0]][i]
	return [7,4,0] if tier==0 else [12,8,0]

func choose(i:int):
	play_sound("coin")
	var opt=options()[i]
	notice_time=0
	match page:
		"title":
			if opt=="Quit": close_game()
			elif opt=="New campaign" or opt=="Keep campaign":
				confirm_new=opt=="New campaign"
				selected=0
			else:
				if opt=="Continue": load_progress()
				elif confirm_new: save_progress(false)
				open("")
				event("Delta Force  /  No comms. No extraction. The future is yours.",5.)
		"pause":
			match i:
				0: open("")
				1: open("book")
				2: open("craft")
				3: save_progress()
				4:
					if save_progress(): close_game()
		"book":
			if i<8:
				if i<6 and vacant[i]:
					event("This office is vacant.")
					return
				tracking=i
			open("")
		"talk":
			if i==2: open("")
			elif i==0: rumor=street_news()
			elif favor>=3: event("The city already trusts you.")
			elif coins<3: event("You need 3 coin to help this family.")
			else:
				coins-=3
				favor+=1
				event("A household accepts your gift. Public trust rises.")
				save_after_action()
		"craft","shop","base":
			if opt=="Return": open("")
			elif page=="base" and i==3:
				if tier==0 or crowd.alert: event("Build a shelter and lose the watch to wait here.")
				else:
					city.time_offset=(0. if city.night>.5 else 210.)-clock
					city.cycle=-1
					city.sunset(clock)
					open("")
					save_progress(false)
			elif page=="base" and i==2: open("craft")
			elif page=="base" and i==1:
				if tier==0 or crowd.alert>0: event("Build a shelter and lose the watch to rest.")
				else:
					health=100
					open("")
					save_progress()
					event("Rested. Health restored and campaign saved.")
			else:
				if page=="base" and tier==2: return
				if page=="craft" and i==2 and health==100:
					event("Already at full health.")
					return
				var cost=recipe(i)
				if timber<cost[0] or scrap<cost[1] or coins<cost[2]:
					event("Insufficient supplies.")
					return
				timber-=cost[0]
				scrap-=cost[1]
				coins-=cost[2]
				if page=="craft":
					if i==0: reserve+=5
					if i==1: charges+=1
					if i==2: health=mini(100,health+40)
				if page=="shop" and i==3: reserve+=5
				if page=="base":
					camp_index=near_item.id
					tier+=1
					city.camp(camp_index,tier)
					open("")
				event(opt+"   /   Done")
				save_after_action()
	ui.queue_redraw()

func destination():
	if tracking<0: return null
	if tracking<6: return crowd.people[tracking].node.position+Vector3.UP*2.62
	if tracking==6: return city.trader+Vector3.UP*3
	var nearest=city.hideouts[0]
	for p in city.hideouts:
		if p.distance_to(player.position)<nearest.distance_to(player.position): nearest=p
	return (city.hideouts[camp_index] if tier else nearest)+Vector3.UP*2.5

func district():
	var p=player.position
	if p.z < -55 and abs(p.x)<27: return "Jade Palace"
	if p.x < -38 and abs(p.z)<27: return "Bell Temple"
	if p.x > 38 and abs(p.z)<27: return "Red Barracks"
	if p.z < -16: return "Archive Ward"
	if p.x > 23: return "East Exchange"
	if p.z>62: return "South Gate"
	return "Silk Market" if p.x>-25 else "West Gardens"
func _physics_process(dt):
	if page!="": return
	if respawn:
		respawn=false
		health=100
		crowd.clear_alarm()
		for shot in bolts: shot.node.queue_free()
		bolts.clear()
		coins=maxi(0,coins-5)
		player.position=city.hideouts[camp_index]+Vector3.BACK*2 if tier else Vector3(0,8.06,55)
		player.velocity=Vector3.ZERO
		armed=false
		scoped=false
		rounds=maxi(rounds,2)
		event("The watch seized up to 5 coin. You slipped away.",5.)
	clock+=dt
	city.sunset(clock)
	notice_time-=dt
	hint_time-=dt
	damage_flash=maxf(0,damage_flash-dt*1.55)
	cooldown=maxf(0,cooldown-dt)
	if trade_timer>0:
		trade_timer-=dt
		if trade_timer<=0: crowd.spawn("trader",Vector3(8,0,35),Color("168277"))
	var was=gun.doing
	gun.tick(dt)
	if was=="reload" and gun.doing!="reload": play_sound("bolt")
	flight.tick(dt,get_world_3d().direct_space_state)
	for fx in burst.duplicate():
		fx[1]+=dt
		fx[0].scale=Vector3.ONE*(fx[1]*(15 if fx[2] else 4)+.06)
		if fx[1]>.31:
			burst.erase(fx)
			fx[0].queue_free()
	var input=Vector3(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),0,int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
	running=input.length()>0 and Input.is_physical_key_pressed(KEY_SHIFT) and not crouched and not scoped
	var speed=1.55 if scoped else (2.48 if crouched else (7.7 if running else 4.57))
	var move=Basis(Vector3.UP,yaw)*input.normalized()*speed
	player.velocity.x=move.x
	player.velocity.z=move.z
	if not player.is_on_floor(): player.velocity.y-=20.*dt
	player.move_and_slide()
	if player.position.y < -4: player.position=Vector3(0,8.1,55)
	rig.node.rotation.y=lerp_angle(rig.node.rotation.y,atan2(-move.x,-move.z) if move.length()>0 else yaw,dt*12.)
	Figures.animate(rig,move.length()*dt,crouched)
	discover()
	crowd.update(dt)
	advance_bolts(dt)
	footstep-=dt
	if footstep<=0 and player.is_on_floor() and move.length()>0:
		footstep=1.82/speed
		music_step()
	view(dt)
	if clock-last_save>45 and not crowd.alert: save_progress(false)
	ui.queue_redraw()

func save_after_action():
	if not crowd.alert: save_progress(false)

func save_progress(show:=true):
	var file=FileAccess.open(SAVE+".tmp",FileAccess.WRITE)
	if not file:
		event("Could not write save file.")
		return false
	var crates=[]
	for c in city.caches: crates.append(maxf(0,c.until-clock))
	var data={"vacant":vacant,"health":health,"coins":coins,"timber":timber,"scrap":scrap,"rounds":rounds,"reserve":reserve,"charges":charges,"camp_index":camp_index,"tier":tier,"tracking":tracking,"favor":favor,"yaw":yaw,"pitch":pitch,"trade_timer":trade_timer}
	data.time=clock+city.time_offset
	data.pos=player.position
	data.crates=crates
	data.alert=crowd.alert
	data.last_seen=crowd.last_seen
	file.store_var(data)
	file.flush()
	var error=file.get_error()
	file.close()
	if error!=OK or DirAccess.rename_absolute(SAVE+".tmp",SAVE)!=OK:
		event("Could not replace campaign save.")
		return false
	last_save=clock
	if show: event("Campaign saved.")
	return true

func load_progress():
	var file=FileAccess.open(SAVE,FileAccess.READ)
	if not file: return
	var data=file.get_var()
	if not data is Dictionary: return
	for k in ["vacant","health","coins","timber","scrap","rounds","reserve","charges","camp_index","tier","tracking","favor","yaw","pitch","trade_timer"]: set(k,data[k])
	city.time_offset=data.get("time",0.)
	player.position=data.pos
	for i in vacant.size():
		if vacant[i]: crowd.remove(crowd.people[i],false)
	if vacant[5]: crowd.martial_law()
	if trade_timer>0:
		for n in crowd.people:
			if n.role=="trader": crowd.remove(n,false)
	if tier: city.camp(camp_index,tier)
	if data.alert: crowd.raise_alarm(data.alert,data.last_seen)
	for i in data.crates.size():
		if data.crates[i]>0:
			var c=city.caches[i]
			c.until=data.crates[i]
			c.mesh.visible=false
			c.detail.visible=false

func music_step():
	if not music.has("step"): return
	music.step.pitch_scale=randf_range(.84,1.12)
	music.step.volume_db=-14. if crouched else (-4. if running else -8.)
	play_sound("step")

func setup_audio():
	if DisplayServer.get_name()=="headless" or testing: return
	var rng=RandomNumberGenerator.new()
	rng.seed=621
	for key in ["shot","boom","coin","bolt","hit","air","step","twang"]:
		var length={"shot":1.18,"boom":1.63,"coin":.44,"bolt":.41,"hit":.36,"air":6.,"step":.26,"twang":.37}[key]
		var stream=AudioStreamWAV.new()
		stream.format=AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate=22050
		var buf=PackedByteArray()
		var count=int(length*stream.mix_rate)
		buf.resize(2*count)
		var low=0.
		for i in count:
			var t=float(i)/stream.mix_rate
			var noise=rng.randf_range(-1.,1.)
			low=lerpf(low,noise,.055)
			var s=0.
			match key:
				"shot": s=(noise*.84+sin(539*t)*.4)*exp(-40*t)+(low*2.64+sin(306*t)*.26)*exp(-5.3*t)
				"boom": s=(low*3.+sin(207*t)*.5+noise*.22)*exp(-3.4*t)
				"coin": s=(sin(t*4660)+.25*sin(t*8792))*exp(-12*t)*.113
				"bolt": s=noise*(exp(-45*t)+exp(-abs(t-.21)*55))*.34
				"hit": s=(sin(520*t)+noise)*exp(-17*t)*.44
				"step": s=(low+noise*.09+sin(405*t)*.15)*exp(-29*t)
				"twang": s=(sin(t*(2560.-1820.*t))*.23+noise*.24)*exp(-12*t)
				"air": s=(low*.065+sin(461*t)*.008+sin(697*t)*.004)*sin(PI*t/length)
			buf.encode_s16(i*2,int(clampf(s,-1,1)*32766))
		stream.data=buf
		if key=="air":
			stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
			stream.loop_end=count
		var sound=AudioStreamPlayer.new()
		sound.stream=stream
		add_child(sound)
		music[key]=sound
	play_sound("air")

func play_sound(key):
	if music.has(key): music[key].play()

