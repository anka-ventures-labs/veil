extends RefCounted
const Figures=preload("res://figures.gd")
# Position, name, office, district, intelligence, and the effect of a vacancy.
const COURT=[
	[Vector3(-2,0,29),"Shen Wei","Tax magistrate","Silk Market","His winter levy takes a third of each harvest. He also keeps the south road clear.","The winter levy falls. Traders pay more for salvaged timber."],
	[Vector3(-60,0,1),"Abbess Qiao","Keeper of the hospice","Bell Temple","Her kitchens feed the poor. Villagers there offer shelter to strangers.","The hospice closes. Civilian cover is lost throughout the city."],
	[Vector3(34,0,31),"Jin Luo","Salt monopolist","East Exchange","A family monopoly sets the price of every caravan that enters the city.","The salt guild breaks up. All market purchases cost one coin less."],
	[Vector3(63,0,-4),"General Wu","Imperial commander","Red Barracks","A veteran commander drills the city watch. His troops know every alley.","The watch loses its commander. Pursuit slows and fewer reserves arrive."],
	[Vector3(-32,0,-38),"Lin Yue","Grand censor","Archive Ward","She keeps the emperor’s agents in check, sometimes at the cost of her own safety.","The secret police take office. Guards recognize suspects from farther away."],
	[Vector3(1,0,-71),"Emperor Zhao","Son of Heaven","Jade Palace","His fragile truce holds four clans together. A vacant throne will bring martial law.","The four clans claim the throne. Martial law doubles the standing watch."]
]
var people=[]
var game
var next_id=0
var alarm_time=0.
var last_seen=Vector3.ZERO
var spotted=false
var wave=0
var alert=0
var grace=0.

func create(world):
	game=world
	var colors=["8a2554","e9872e","255b73","c33623","368779","ffb820"]
	for i in COURT.size():
		var q=COURT[i][0]
		spawn("noble",q,Color(colors[i]),i)
	for i in range(-2,3):
		for j in [-1,1]:
			spawn("guard",Vector3(i*32+2,0,j*32-6),Color("942e28"))
			spawn("guard",Vector3(i*32-2,0,j*63+4),Color("942e28"))
	for q in [Vector3(-3,0,16),Vector3(3,0,13),Vector3(0,0,-56),Vector3(-6,0,-68),Vector3(8,0,-70)]:
		spawn("guard",q,Color("942e28"))
	for i in 54:
		var q=Vector3(randi_range(-2,2)*32+randf_range(-3,3),0,randi_range(-88,91))
		if i<17: q=Vector3(randf_range(-4.5,4.5),0,randf_range(9,47))
		spawn("civilian",q,Color(["63869a","7a5c63","b78350","6d7354","715137","b46440"][i%6]))
	spawn("trader",Vector3(8,0,35),Color("168277"))

func spawn(role:String,p:Vector3,color:Color,index:=-1,reinforcement:=false):
	var rig=Figures.person(game,role,color)
	rig.node.position=p
	var body=StaticBody3D.new()
	body.collision_layer=2
	body.collision_mask=0
	var shape=CollisionShape3D.new()
	var bounds=CapsuleShape3D.new()
	bounds.radius=.354
	bounds.height=1.95
	shape.shape=bounds
	shape.position.y=.975
	body.add_child(shape)
	rig.node.add_child(body)
	body.set_meta("actor",next_id)
	var n={"id":next_id,"collider":body,"rig":rig,"node":rig.node,"role":role,"index":index,"home":p,"alive":true,"path":[],"delay":randf()*1.5,"attack":1.6,"reserve":reinforcement,"target":p,"windup":false}
	people.append(n)
	next_id+=1
	return n

func name_of(n):
	if n.role=="noble": return COURT[n.index][1]
	return {"guard":"Imperial guard","trader":"Caravan trader","civilian":"Townsfolk"}[n.role]

func node_for(p:Vector3):
	var cell=Vector2i(clampi(roundi(p.x),-105,105),clampi(roundi(p.z),-105,105))
	var grid=game.city.grid
	if not grid.is_point_solid(cell): return cell
	for r in range(1,13):
		for dx in range(-r,r+1):
			for dz in range(-r,r+1):
				var q=cell+Vector2i(dx,dz)
				if grid.is_in_boundsv(q) and not grid.is_point_solid(q): return q
	return Vector2i.ZERO

func route(n,goal:Vector3):
	var a=node_for(n.node.position)
	var b=node_for(goal)
	var path=game.city.grid.get_id_path(a,b)
	n.path.clear()
	for j in range(1,path.size()): n.path.append(Vector3(path[j].x,0,path[j].y))
	n.target=goal

func remove(n,record:=true):
	if not n.alive: return
	n.alive=false
	n.node.visible=false
	n.collider.collision_layer=0
	if n.index>=0:
		game.vacant[n.index]=true
		if record:
			game.event(COURT[n.index][5],6.)
			game.coins+=6
			if n.index==5: martial_law()
			if game.tracking==n.index: game.tracking=-1
	elif record:
		if n.role=="guard":
			game.coins+=2
			game.event("Imperial guard down    /    +2 coin")
		elif n.role=="civilian":
			game.favor=maxi(0,game.favor-1)
			game.event("A household mourns. Public trust falls.")
		else:
			game.event("The caravan closes until a new trader arrives.")
			game.trade_timer=75.

func martial_law():
	for i in 25:
		var point=people[i+6].home+Vector3(1.1,0,1.1)
		spawn("guard",point,Color("392941"))

func raise_alarm(amount:int,p:Vector3):
	alert=mini(5,alert+amount)
	last_seen=p
	alarm_time=10.+alert*5.
	grace=1.8
	var extra=1 if game.vacant[3] else 2
	for i in extra:
		if wave>=12: break
		var a=randf()*TAU
		var point=node_for(p+Vector3(cos(a),0,sin(a))*randf_range(29,44))
		var guard=spawn("guard",Vector3(point.x,0,point.y),Color("852323"),-1,true)
		route(guard,last_seen)
		wave+=1

func clear_alarm():
	grace=0.
	alert=0
	alarm_time=0
	wave=0
	spotted=false
	for n in people:
		if n.reserve and n.alive: remove(n,false)
		elif n.alive and n.role=="guard":
			n.path.clear()
			n.delay=0.
			n.windup=false

func update(dt:float):
	var pos=game.player.position
	var eye=pos+Vector3.UP*(.98 if game.crouched else 1.43)
	var bystanders=0
	for n in people:
		if n.alive and n.role=="civilian" and pos.distance_squared_to(n.node.position)<31: bystanders+=1
	game.blended=not game.vacant[1] and game.favor>0 and bystanders>0 and not game.armed and not game.running and grace<=0.
	spotted=false
	grace=maxf(0,grace-dt)
	for n in people:
		if not n.alive or n.role=="trader": continue
		var p:Vector3=n.node.position
		var dist=p.distance_to(pos)
		var guard=n.role=="guard"
		var sight=0.
		var hunting=guard and alert>0 and (p.distance_to(last_seen)<28+alert*12 or n.reserve)
		var see=false
		n.delay-=dt
		if guard:
			sight=(30.+alert*3.+(12 if game.vacant[4] else 0))*(.53 if game.crouched else 1.)*(.12 if game.blended else 1.)
			sight*=1.-game.city.night*.31
			if game.safe(): sight=2.
			if dist<sight and (alert>0 or (game.armed and dist<12)):
				var facing=(-n.node.basis.z).dot((pos-p).normalized())
				if facing>-.14 or dist<7 or grace>0:
					see=game.trace(p+Vector3.UP*1.55,eye,1).is_empty()
			if see:
				if alert==0:
					raise_alarm(1,pos)
					game.event("The watch saw your weapon. Break line of sight.")
				hunting=true
				spotted=true
				last_seen=pos
				alarm_time=10.+alert*5.
			if see and dist<25:
				n.attack-=dt
				n.windup=n.attack<.72
				if n.attack<=0.:
					if dist>3: game.shoot_bolt(p+Vector3.UP*1.49,eye)
					else: game.hurt(24,p)
					n.attack=randf_range(2.1,3.4)
			else:
				n.windup=false
				n.attack=maxf(n.attack,1.25)
		if n.delay<=0.:
			if hunting:
				var dest=last_seen
				if not see and dest.distance_to(p)<10: dest+=Vector3(randf_range(-9,9),0,randf_range(-9,9))
				route(n,dest)
				n.delay=.66+randf()*.32
			elif n.path.is_empty() or (guard and n.target.distance_to(n.home)>31):
				var radius=4 if n.role=="noble" else 19
				var goal=n.home+Vector3(randf_range(-radius,radius),0,randf_range(-radius,radius))
				if n.index==0: goal.x=clampf(goal.x,-3,3)
				route(n,goal)
				n.delay=randf_range(3,7)
			else: n.delay=1.
		var stride=0.
		if not n.path.is_empty() and not (see and dist<4):
			var speed=1.37 if guard else 1.02
			if hunting: speed=3.35 if game.vacant[3] else 4.85
			if not guard and alert and p.distance_to(last_seen)<18: speed=3.22
			var q=p.move_toward(n.path[0],dt*speed)
			var dir=q-p
			if dir.length_squared()>.00001:
				n.node.rotation.y=atan2(-dir.x,-dir.z)
			n.node.position=q
			stride=q.distance_to(p)
			if q.distance_to(n.path[0])<.093: n.path.pop_front()
		if see: n.node.rotation.y=atan2(p.x-pos.x,p.z-pos.z)
		if dist<75 or game.scoped: Figures.animate(n.rig,stride)
	if alert>0 and not spotted:
		alarm_time-=dt*(2.25 if game.blended or game.safe() else 1.)
		if alarm_time<=0:
			clear_alarm()
			game.event("The watch has called off the search.")
