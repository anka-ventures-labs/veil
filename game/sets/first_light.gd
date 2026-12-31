extends Node3D
## The opening and the return to the convoy. Dialogue, camera and the
## actors all run from Cinema's shot clock. A cut or skip owns the audio
## as well, so a line never trails into the next speaker or a loaded game.
const Squad:=preload("res://game/sets/squad.gd")
const Props:=preload("res://game/sets/props.gd")
const Speech:=preload("res://game/sets/speech.gd")
const Lips:=preload("res://game/sets/lips.gd")
const Hands:=preload("res://game/sets/hands.gd")
const Cutaways:=preload("res://game/sets/cutaways.gd")
const Drop:=preload("res://game/sets/drop.gd")
const SEATS:={"me":Vector3(-.632,.862,-1.012),"owens":Vector3(.65,.845,-.157),
	"dolan":Vector3(-.637,.889,-.157),"pike":Vector3(0,.866,-1.284),"vega":Vector3(.655,.858,-1.02)}
## The upright of the front passenger seat that whoever sits behind it holds on
## to: a place on it, and which way it runs.
const POST := [Vector3(-.408,1.384,-.470), Vector3(0.,.992,-.130)]
## Where a noise comes from, in metres of the scene.
const SOURCES:={"diesel":Vector3(0,.7,1.9),"halt":Vector3(.4,.3,1.6),"buckle":Vector3(.15,1.05,-1.02),
	"radio":Vector3(-.12,1.2,.62),"keys":Vector3(-.12,1.2,.62),"toll":Vector3(8.,3.,26.),"crossing":Vector3(-.34,1.42,-.69),
	"fall":Vector3(0,-.6,0),"rustle":Vector3(1.6,.6,1.2),"bowl":Vector3(.277,.75,-.51)}
var cinema
var level:=false
var car:Node3D
var _scene:String
var _returning:=false
var _shot:Dictionary
var _cast:Dictionary
## Whoever speaks: the recordings, the mouths and the one clock for both.
var speech:=Speech.new()
var _bed:=AudioStreamPlayer.new()
var _air:Array[Node]=[]
## What rang out a shot ago dies away instead of being cut off.
var _dying:Array[Node]=[]
## The bed gives way by this much under a voice, and comes back after it.
var _under:=0.
const UNDER:=4.5
var _level:=0.
var _saved:Dictionary
var _playing:=false
var _age:=.0
## How far the shot had come: one that was skipped ends its line with it.
var _last:=.0
var _role:=""
## The close view that is on the screen, by its name in cutaways.gd, and since when.
var _cut:=""
var _cut_for:=.0
var _action:=.0
## Since when the wall has been there to be seen, or less than nothing.
var _sight:=-1.
## From the hand he looks at to the end of the storm: Eli, and nobody else.
const FALLEN:=["vanish","drop","danny","empty"]
var _drop:Drop
## Where he looks for each of them when he calls: from his seat, where they sat.
const CALLED:=[Vector3(1.5,1.5,3.2),Vector3(2.8,1.0,-2.4),Vector3(.45,.25,3.0),Vector3(-.2,2.5,3.8)]
## When he calls whom, in seconds of the shot.
var _calls:Array=[]
var _scale:=.0
var _farm:Node3D
var _sleeves:Dictionary
var _former_near:=.05
var _former_far:=6000.
var _lens:ShaderMaterial
var _glass:MeshInstance3D
var _white:MeshInstance3D
var _last_focal := -1.0
var _last_iris := -1.0
var _last_grade := -1.0
var _last_shear := -1.0
var _last_after := -1.0
var contact:Dictionary={}
## The shots from the first look at the wall until they have to mind the road again,
## and how long after the first look each begins.
const WALL:={"clock":0.,"stare":4.,"wall":7.5,"gate":12.,"castle":16.,"nowhere":19.,"watcher":22.,"desert":25.}
## When each of them sees it, in seconds of `_sight`.
const SEES:={"dolan":.55,"me":4.25,"pike":4.7,"vega":5.15,"owens":5.6}
## How each hand lies on what it holds, so that it is worked out once.
var _fingers:Dictionary={}

func setup(unit:Node) -> void:
	cinema=unit
	_returning=cinema.id=="end_weather_home"
	_scene="storm" if _returning else cinema.id
	_cast=cinema._cast
	global_transform=cinema._frame
	_former_near=cinema._camera.near
	cinema._camera.near=.018
	_former_far=cinema._camera.far
	cinema._camera.far=980. if _scene=="storm" else (68. if _scene=="found" else 16.)
	if DisplayServer.get_name()!="headless":
		_glass=preload("res://game/sets/film.gd").pane(cinema._camera,cinema.game.settings.values.quality)
		_lens=_glass.material_override
	level=true
	add_child(speech)
	speech.setup(cinema,cinema.book[cinema.id],{"storm":"Cabin","found":"Field","wake":"Room"}[_scene])
	add_child(_bed)
	_bed.bus=&"World"
	_playing=DisplayServer.get_name()!="headless"
	if _scene=="storm":
		car=cinema._set._car
		_breathe("hum",-25. if _returning else -12.)
		if cinema._set.convoy._watch:
			# The man on the wall has his left hand under the stock, not beside it.
			var watch:Node3D=cinema._set.convoy._watch
			Squad.tuck(watch)
			watch.perform=func(_dt:float) -> void:
				if watch._prop_node==null or not watch.is_visible_in_tree():return
				var bow:Transform3D=watch._prop_node.global_transform.orthonormalized()
				var memo:Dictionary=_fingers.get_or_add("watch",{})
				var low:float=memo.get_or_add("low",Hands.underside(watch._prop_node,.19)*watch._prop_node.global_basis.get_scale().y)
				Hands.lay(watch,"L",bow*Vector3(0,low,.19),-bow.basis.y,bow.basis*Vector3(-1.,0,.5),Hands.rod(bow*Vector3(0,low+.022,.19),bow.basis.z,.022),1.,Vector3(.5,-.8,-.2),memo)
	else:
		_farm=preload("res://game/sets/shelter.gd").new()
		add_child(_farm)
		_farm.setup(self,_scene)
		_breathe("field",-14. if _scene=="found" else -26.)
	for tag:String in _cast:
		var p:Node3D=_cast[tag].person
		_saved[tag]=[p.seat,p.perform]
		p.detail(0)
		if _scene=="storm" or tag=="me":
			Squad.dress(p,tag,_scene=="wake",not _returning or not cinema.game.state.know("levy.paid"),"1712" if _scene=="storm" and not _returning else "0504")
		if tag=="zhou" or (tag=="lan" and _scene=="found") or (tag=="me" and _scene=="wake"):
			_sleeves[tag]=p._near.map(func(m:MeshInstance3D)->Array:return [m,m.mesh])
			# Tang's is a borrowed one: short of the watch, until he pulls it over.
			if tag=="me":Squad.cuffs(p,true,true,.054,.70,.96,.047)
			else:Squad.cuffs(p,true,true,.058 if tag=="zhou" else .055)
		p.perform=_face.bind(tag)
		p.seat=_sit.bind(tag)
		Lips.fit(p)


func _sound(cue:String) -> AudioStreamOggVorbis:
	return load("res://game/sets/lines/%s.ogg"%cue)


func _breathe(name_:String,volume:float) -> void:
	if not _playing:return
	var stream:AudioStreamOggVorbis=_sound(name_).duplicate()
	stream.loop=true
	_bed.stream=stream
	_level=volume
	# Up out of nothing over the first second, under the fade of the picture.
	_bed.volume_db=volume-24.
	_bed.play()


func effect(row:Array) -> void:
	if not _playing:return
	# Panned to where it is in the picture. The level is the one that was mixed.
	var a:=AudioStreamPlayer3D.new()
	a.bus=&"World"
	a.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
	a.panning_strength=.55
	a.stream=_sound(row[1])
	a.volume_db=float(row[2]) if row.size()>=3 else -12.
	a.pitch_scale=float(row[3]) if row.size()>=4 else 1.
	add_child(a)
	a.position=SOURCES.get(row[1],Vector3(0,1.2,1.))
	_air.append(a)
	a.play()


## The mix: speech first. A bed is ducked by a few decibels in a tenth of a
## second when somebody speaks and creeps back in half of one.
func _mix(goal:float,rate:float,dt:float) -> void:
	_level=move_toward(_level,goal,rate*dt)
	var talk:=speech.talking()
	_under=lerpf(_under,-UNDER if talk else 0.,1.-exp(-(11. if talk else 2.6)*dt))
	_bed.volume_db=move_toward(_bed.volume_db,_level+_under,34.*dt)
	for i in range(_dying.size()-1,-1,-1):
		var a:=_dying[i]
		a.volume_db-=70.*dt
		if a.volume_db>-52. and a.playing:continue
		a.stop()
		a.queue_free()
		_dying.remove_at(i)


func say(tag:String,key:String) -> float:
	return minf(_shot.time-cinema._time-.03,speech.say(tag,key))


func cut(s:Dictionary) -> void:
	speech.cut(s,not _shot.is_empty() and _last>=float(_shot.time)-.05)
	_shot=s
	_role=s.get("beat",s.get("voice",""))
	_scale=.0
	_cut=""
	_cut_for=.0
	if _scene=="storm":_sight=maxf(_sight,WALL[_role]) if WALL.has(_role) and not _returning else -1.
	if _role=="stare":_sight=WALL.stare
	# Past the dust on the glass, or the thing they all see could not be seen.
	if _scene=="storm":cinema._set._glass.set_shader_parameter("amount",.4 if _role=="wall" else 1.)
	if _role in FALLEN and _drop==null and _scene=="storm" and _cast.has("me"):
		var row:Array=speech.book.get("danny",[])
		var called:Array=row[-1].words if row else []
		_drop=Drop.new(SEATS.me,global_transform,_cast.me.node.global_transform,cinema.book[cinema.id].shots,called)
		_calls=_drop.calls
	# A hard cut is allowed within the same ambient take. Drop one-shot
	# effects whose sources are now far behind us after skipping a shot.
	for i in range(_air.size()-1,-1,-1):
		var a:=_air[i]
		if not a.playing or (s.get("mute",false) and a.stream.resource_path.get_file()!="toll.ogg"):
			_air.remove_at(i)
			_dying.append(a)
	if _scene=="storm":
		contact.clear()
		cinema._set.show_shot(s.get("set",{}),.0,.0)
	if _farm:
		contact.clear()
		_farm.cut(_role)


func beat(dt:float) -> void:
	_age+=dt
	if _sight>=.0:_sight+=dt
	_last=cinema._time
	_scale=clampf(cinema._time/float(_shot.time),0.,1.)
	var now:String=Cutaways.at(cinema.id,_shot,cinema._time,cinema._length(_shot)).name
	_cut_for=_cut_for+dt if now==_cut else 0.
	_cut=now
	if _scene=="storm":
		if _role=="cake":cinema._set.convoy._visor.visible=cinema._time>=float(_shot.insert.at)
		var goal:float=-32. if _role in ["keys","eli","vanish","danny","empty","title"] else -60. if _role=="drop" else -14.
		if _role in ["cross","two","gps"]:goal=-18.
		if _returning: goal=-25.
		# The foot comes off the pedal, and then there is only the wind.
		goal-=17.*float(cinema._set._now.get("hush",0.))
		if car.visible and not _returning:_bed.pitch_scale=lerpf(.66,1.,clampf(float(cinema._set._now.speed)/17.,0.,1.))
		_mix(goal,16.,dt)
	else:_mix(-14. if _scene=="found" else -26.,16.,dt)
	if _farm:_farm.tick(_role,cinema._time,_scale)
	if _drop and _role in ["drop","danny","empty"]:
		var at:=_drop.when(_role,cinema._time)
		_cast.me.node.global_transform=_drop.body(_role,at)
		cinema._set.hold(at<_drop.HELD,at>=_drop.LANDS,at-_drop.LANDS)
		if _role=="drop" and at>=_drop.LANDS and at-dt<_drop.LANDS:
			cinema._set.burst(global_transform*Vector3(SEATS.me.x,.05,SEATS.me.z-.1))


## Where the things are that the close views are of. The storm is filmed from
## the frame of the truck, which rides its springs.
func thing(name_:String) -> Vector3:
	if _scene!="storm":return _farm.thing(name_)
	var p:Node3D=_cast.pike.person
	var at:Vector3=p._world()*p._bones.get_bone_global_pose(p._id.Spine2)*Squad.CLIP
	return cinema._frame*(car.global_transform.affine_inverse()*at)


func tremor() -> Vector3:
	if not _scene=="storm" or _shot.get("calm",false):return Vector3.ZERO
	var t:=_age
	var weight:float=smoothstep(0.,15.,float(cinema._set._now.speed))*.002
	if _role in ["brake","stop","ends"]: weight+=.024*exp(-3.8*absf(float(cinema._time)-.45))
	return Vector3(sin(16.*t),sin(t*9.2)+cos(25.*t),cos(18.*t))*weight*float(cinema.game.settings.of("shake"))


func _target(tag:String) -> Vector3:
	var at:Variant=_shot.get("eyes_on",{}).get(tag,null)
	# Pike lifts his face for the joke, as far as his stoop allows, so that it is seen.
	if _role=="thread" and tag=="pike" and cinema._time>float(_shot.insert.at)-.55:at=[-.42,2.05,-.42]
	if at is String and _cast.has(at):return _cast[at].person.head()
	if at is Array:return global_transform*Vector3(at[0],at[1],at[2])
	if _scene!="storm":return _farm.gaze(tag)
	var hip:Vector3=SEATS[tag]
	var front:Vector3=hip+Vector3(.014,.656,5.)
	if _role in ["vanish","eli"]:
		if tag=="me":front=hip+Drop.HAND
		if tag=="vega":front=Vector3(-.5,1.45,-.827)
	elif _role in ["thread","belt","knife"]:
		if tag=="pike":front=Vector3(.14,1.294,-.444)
	elif _role in ["two","third"] and tag=="pike":front=Vector3(2.,1.7,-1.4)
	elif _sight>=.0:
		var wall:Vector3=cinema._set.convoy.gate.to_global(Vector3(0.,9.,0.))
		if tag=="owens" and _sight>SEES.owens:
			# He has to drive as well: twice he looks back to see whether there is still a road.
			var back:=_sight-SEES.owens
			if back>.75 and back<1.25 or _role=="desert" and cinema._time>.9 and cinema._time<1.5:return global_transform*front
			if _role=="desert" and cinema._time>1.5 and cinema._time<2.6:return _cast.dolan.person.head()
			return wall
		if tag=="pike" and _role=="nowhere" and cinema._time>.2 and cinema._time<1.3:return _cast.me.person.head()
		if _sight>SEES[tag]:return wall
		if tag=="me":return _cast.dolan.person.head() if _role=="stare" or _sight>1.5 else _cast.pike.person.head()
		if tag=="pike":front=Vector3(.14,1.294,-.444)
		elif tag=="vega":front=hip+Vector3(-.10,.30,.60)
	elif tag=="me" and _drop and _role in ["drop","danny","empty"]:
		return _seeks()
	elif tag!="owens":
		# He who drives keeps his eyes on the road, and nobody turns right round.
		var who:=speech.turned_to(tag)
		if who and SEATS[who].z>hip.z-.2:return _cast[who].person.head()
	return global_transform*front


func _face(dt:float,tag:String) -> void:
	var p:Node3D=_cast[tag].person
	var target:=_target(tag)
	p.look_at_point(target if target!=Vector3.INF else null)
	var smile:=.0
	if _scene=="storm":
		if tag=="owens":
			match _role:
				"ears","chopper","fridge": smile=.307
				"why","cake": smile=.548
				"four","candles": smile=.149
		elif tag=="me" and _role in ["call","fridge","cake","four","candles"]: smile=.328
		elif tag=="pike" and _role in ["ears","chopper","why","cake"]: smile=.211
		elif tag=="dolan" and _role=="cake": smile=.115
		if _role=="driver" and tag=="owens":smile=.24
		if _role=="captain" and tag=="dolan":smile=.30*smoothstep(.7,1.5,cinema._time)
		if _role=="ears" and tag=="vega":smile=.36
	var awe:=_awe(tag)
	if _scene=="storm":speech.gape[tag]=awe*({"pike":.27,"vega":.17}.get(tag,.12) as float)
	var said:Dictionary=speech.pose(p,tag,dt,smile)
	Speech.nod(p,said)
	var gap:float=said.open
	_hands(p,tag)
	if _scene=="found" and tag=="me":p._lids(.982,.22)
	if _drop and _role=="empty" and tag=="me":
		var shut:=_drop.value("shut",_drop.when(_role,cinema._time))
		if shut>.0:p._lids(shut*.96,.10)
	if _scene=="wake" and tag=="me":
		if _role=="bowl":p._lids(1.-smoothstep(.74,2.,cinema._time),.04)
		if _role=="easy":p._lids(.47*exp(-9.*absf(cinema._time-1.08)),.17)
	if p._v25_face:
		var stress:=.0
		if _scene=="storm": stress=cinema._set._now.storm
		else:stress=.27 if _scene=="wake" else .65
		p._v25_face.set_blend_shape_value(1,clampf(stress*.39+gap*.09+said.lean*.10,.0,.87)*(1.-.75*awe))
		if _scene=="storm":Lips.stare(p,awe*(1.3 if tag=="pike" else 1.))


## How much of a shock it is to him just now, 0 to 1.
func _awe(tag:String) -> float:
	if _scene!="storm":return .0
	if _role=="drop":return smoothstep(.10,.40,cinema._time)
	if _role=="danny":return .55
	if _role=="empty":return .55*(1.-smoothstep(.0,.8,cinema._time))
	if _sight<.0:return .35*(1.-smoothstep(.0,1.2,cinema._time)) if _role=="third" else .0
	var since:float=_sight-SEES[tag]
	return smoothstep(.12,.62,since)*lerpf(1.,.72,smoothstep(3.,9.,since))


## Where Eli looks from the flash on: at his hand, down past his knees, and up
## again when he falls; then to where each of them sat, a moment before the name.
func _seeks() -> Vector3:
	var at:=_drop.when(_role,cinema._time)
	var from:=Vector3(SEATS.me.x,.0,SEATS.me.z)
	if _role=="drop":
		if at>_drop.LANDS+.5:return global_transform*(from+Vector3(.9,2.4,-.2))
		var hand:=SEATS.me+Drop.HAND+Vector3(0,Drop.LIFT,0)
		return global_transform*hand.lerp(from+Vector3(.10,.1,.75),smoothstep(.14,.44,at)) if at<_drop.HELD+.12 else global_transform*(from+Vector3(.2,1.6,3.))
	var to:Vector3=from+CALLED[0]
	for i in _calls.size():to=to.lerp(from+CALLED[i],smoothstep(_calls[i]-.55,_calls[i]-.05,at))
	if _role=="empty" and cinema._time>.15:return Vector3.INF
	return global_transform*to


## What each hand is on. Everything goes from the thing to the hand, in
## hands.gd, whatever the arm, and for as long as the shot lasts.
func _hands(p:Node3D,tag:String) -> void:
	var memo:Dictionary=_fingers.get_or_add(tag,{})
	if _scene=="wake":
		if tag=="zhou":
			# The bowl sits in both hands: the palms under its flank, the fingers
			# together round the foot of it, the thumbs up along the wall.
			var bowl:Transform3D=_farm._bowl.global_transform.orthonormalized()
			Hands.sleeves(p)
			for s:String in ["L","R"]:
				var z:=1. if s=="L" else -1.
				var at:=Vector3(.25,0,z*.968)*.082+Vector3.UP*.028
				var out:=Vector3(.25,0,z*.968)*.46+Vector3.DOWN*.89
				contact[s]=Hands.lay(p,s,bowl*at,bowl.basis*out,bowl.basis*Vector3(-.66,-.05,-.62*z),Hands.bowl(bowl),1.,Vector3(z*.62,-.7,-.45),memo)
		elif tag=="me":
			# One hand on his thigh, short of the quilt. When he is told to hide
			# the light the other one draws the sleeve over it, and stays there.
			# The son's trousers stand off the leg.
			Hands.lap(p,"L",memo,.40+.17*_farm._reach(),.112)
			Hands.ease(p,"L",.18)
			var over:float=_farm.covered()
			p._near[0].set_blend_shape_value(0,over)
			_shade(p,over)
			if _role=="watch":
				var arm:Transform3D=p._world()*p._bones.get_bone_global_pose(p._id["L Forearm"])
				var b:=arm.basis.orthonormalized()
				var down:=(b*Vector3(.0958,-.9729,.2151)).normalized()
				var at:=arm.origin+down*lerpf(.165,.225,over)
				# From above, across the arm, the thumb on this side of it. The elbow is
				# high, or the forearm goes away from the lens and the wrist ends bare.
				var out:=(Vector3(0,.35,0)+global_basis*Vector3(-.15,.55,.75)).slide(down).normalized()
				var gap:float=Hands.lay(p,"R",at+out*.052,out,(global_basis*Vector3(1.,-.05,-.25)).slide(out),Hands.rod(at,down,.050),.6,Vector3(-.8,.6,.3),memo,smoothstep(-1.1,-.35,_farm.since_sleeve()))
				if _farm.since_sleeve()>-.3:contact.cuff=gap
			else:Hands.ease(p,"R")
		return
	if _scene=="found":
		if tag=="me":
			# His left hand lies where he pressed it, on his belly, with the watch up.
			var trunk:Transform3D=p._world()*p._bones.get_bone_global_pose(p._id.Spine1)
			var b:=trunk.basis.orthonormalized()
			var on:=trunk*Vector3(.030,-.075,.135)
			var out:=b*Vector3(.20,-.10,1.)
			Hands.lay(p,"L",on,out,b*Vector3(-1.,-.22,0),Hands.rod(on-out.normalized()*.16,b.y,.16),.7,Vector3(.8,-.3,-.5),memo)
			Hands.ease(p,"R",.9)
		if tag=="lan" and _role=="feel":
			# Her palm on his breastbone, over the cloth. It follows the chest on
			# each breath instead of keeping still in space.
			var patient:Node3D=_cast.me.person
			var chest:Transform3D=patient._world()*patient._bones.get_bone_global_pose(patient._id.Spine2)
			var b:=chest.basis.orthonormalized()
			var to:=chest*Vector3(-.022,.050,.226)
			var out:=b*Vector3(0,.11,1.)
			var w:=smoothstep(.55,1.40,cinema._time)
			var gap:float=Hands.lay(p,"L",to,out,b*Vector3(.90,.30,0),Hands.flat(to,out),.30,Vector3(.62,-.35,-.7),memo,w)
			if w<=.5:Hands.ease(p,"L",.8)
			if w>=1.:contact.pulse=gap
			Hands.ease(p,"R")
		if tag=="lan" and _role in ["wrist","omen"]:_wonder(p,memo)
		if tag=="tian" and _farm._knees()>.0:_finger(p,memo)
		return
	Hands.sleeves(p)
	if _drop and tag=="me" and _role in FALLEN:
		_drop.hands(p,_role,_drop.when(_role,cinema._time),memo)
		_drop.trail(p,_role,_drop.when(_role,cinema._time))
		return
	if not car.visible:
		for s:String in ["L","R"]:Hands.ease(p,s)
		return
	var cab:Transform3D=car.global_transform
	match tag:
		"owens":
			var wheel:Node3D=cinema._set.convoy.wheel
			for s:String in ["L","R"]:
				var at:=Vector3(.168 if s=="L" else -.168,.054,.0)
				contact[s]=Hands.grip(p,s,wheel.to_global(at),wheel.global_basis*Vector3(-at.y,at.x,0.)*signf(at.x),.016,Vector3(.55 if s=="L" else -.55,-.75,-.4),memo)
		"dolan":
			if _returning:
				for s:String in ["L","R"]:Hands.ease(p,s)
				return
			Hands.lap(p,"L",memo)
			if _role in ["two","line","net","signal","keys"]:
				# He keys the radio on his chest.
				var chest:Transform3D=p._world()*p._bones.get_bone_global_pose(p._id.Spine2)
				var b:=chest.basis.orthonormalized()
				var on:=chest*Vector3(-.126,.040,.196)
				Hands.lay(p,"R",on,b*Vector3(-.10,0,1.),b*Vector3(.72,.69,0),Hands.flat(on,b*Vector3(-.10,0,1.)),.6,Vector3(-.72,-.66,.1),memo)
			else:Hands.lap(p,"R",memo)
		"me":
			if _returning:
				for s:String in ["L","R"]:Hands.ease(p,s)
				return
			Hands.lap(p,"R",memo)
			if _role in ["brake","stop","bell","net","signal","keys","eli"]:
				# The tube of the seat in front of him.
				var tube:Array=POST
				Hands.grip(p,"L",cab*(tube[0] as Vector3),cab.basis*(tube[1] as Vector3),.0125,Vector3(.6,-.75,-.3),memo)
			else:Hands.lap(p,"L",memo)
		"pike":
			# Both hands on the box in front of him. When he shows the carabiner the
			# keys lie in his left one, and the right has hold of the collar.
			for s:String in ["L","R"]:
				var on:=cab*Vector3(.222 if s=="L" else -.17,1.036,-1.105 if s=="L" else -1.135)
				if _role=="thread" and s=="L":
					var clip:Transform3D=p._world()*p._bones.get_bone_global_pose(p._id.Spine2)
					var c:=clip.basis.orthonormalized()
					var under:=clip*(Squad.CLIP+Vector3(.022,-.112,.002+.004*sin(_scale*TAU*2.)))
					Hands.lay(p,s,under,c*Vector3(.10,-1.,.16),c*Vector3(-1.,.10,.55),Hands.flat(under,c*Vector3(.10,-1.,.16)),.35,Vector3(.75,-.6,-.3),memo)
				else:Hands.lay(p,s,on,cab.basis.y,cab.basis*Vector3(.12,0,1.),Hands.flat(on,cab.basis.y),.5,Vector3(.7 if s=="L" else -.7,-.5,-.5),memo)
		"vega":
			Hands.lap(p,"L",memo)
			if _role in ["ears","chopper","call","fridge","why","cake","four","candles","gps","two"]:Hands.ease(p,"R")
			else:Hands.lap(p,"R",memo)


## Lan at the light and at the shell: her fingers go toward them, stop short and
## draw back. She has never seen a light that is not warm. In the end she shuts
## her hand on it.
func _wonder(p:Node3D,memo:Dictionary) -> void:
	var b:=_cast.me.person.global_basis.orthonormalized() as Basis
	var up:=global_basis.y
	var watch:Vector3=_farm.thing("watch")
	var shy:=.5+.5*sin(_age*1.9)
	if _cut=="cover":
		var shut:=smoothstep(.0,.55,_cut_for)
		var on:=watch+up*lerpf(.075,.010,shut)
		Hands.lay(p,"R",on,up,global_basis*Vector3(-.10,0,-1.),Hands.rod(watch-up*.040,global_basis*Vector3(1.,0,.25),.045),lerpf(.35,.8,shut),Vector3(-.7,-.6,.2),memo)
	elif _cut=="shell":
		Hands.ease(p,"R",.8)
		var shell:Vector3=_farm.thing("shell")
		var from:=global_basis*Vector3(.12,.35,1.).normalized()
		Hands.lay(p,"L",shell+from*(.135+.030*shy)+global_basis*Vector3(.03,0,0),from,global_basis*Vector3(-.10,.12,-1.),Hands.flat(shell,from),.22,Vector3(.7,-.5,-.3),memo)
	else:
		var on:=watch+up*(.078+.028*shy)+global_basis*Vector3(-.02,0,.045)
		Hands.lay(p,"R",on,up,global_basis*Vector3(.16,-.10,-1.),Hands.flat(watch+up*.03,up),.26,Vector3(-.7,-.6,.2),memo)
	if _cut!="shell":Hands.ease(p,"L",.8)


## Old Tian and the cloth: he has the sleeve between thumb and fingers and rubs
## it as he would a bolt at the market. Then the clasps, that he only points at
## before he dares. When he takes fright he lets go of it at once.
func _finger(p:Node3D,memo:Dictionary) -> void:
	var x:=global_basis
	var grip:=1.
	if _role=="omen":grip=1.-smoothstep(.40,.62,cinema._time)
	if _cut=="clasps":
		var clasp:Vector3=_farm.thing("clasp")
		var push:=smoothstep(.35,.9,_cut_for)-.55*smoothstep(1.5,1.75,_cut_for)+.55*smoothstep(2.3,2.8,_cut_for)
		var out:=x*Vector3(.25,1.,.35).normalized()
		Hands.lay(p,"L",clasp+out*lerpf(.055,.022,push)+x*Vector3(.055,0,.035),out,x*Vector3(-.85,-.12,-.45),Hands.flat(clasp,out),.42,Vector3(.7,-.6,-.2),memo)
	elif grip>.0:
		var rub:=.006*sin(_age*5.2)
		var sleeve:Vector3=_farm.thing("cloth")
		var arm:Vector3=_cast.me.person._world().basis.orthonormalized()*Vector3(0,-1.,0)
		var out:=x*Vector3(.0,1.,.45).normalized()
		Hands.lay(p,"L",sleeve+out*.016+arm*rub,out,x*Vector3(-.35,-.10,-1.),Hands.rod(sleeve-out*.012,arm,.018),.85,Vector3(.7,-.6,-.2),memo,grip)
	else:Hands.ease(p,"L")
	Hands.ease(p,"R",.8)


## The sleeve is over the watch: nothing of it is to be seen.
func _shade(p:Node3D,over:float) -> void:
	var dial:Node3D=p._bones.find_child("Watch",true,false)
	if dial:dial.visible=over<.8


func _sit(tag:String) -> Dictionary:
	if _scene!="storm": return _farm.seat(tag)
	if _drop and tag=="me" and _role in FALLEN:return _drop.pose(_role,_drop.when(_role,cinema._time),_cast.me.person,speech.air(speech.now) if speech.now and _role=="danny" else Vector2.ZERO)
	var hip:Vector3=SEATS[tag]
	var t:=_age+float(SEATS.keys().find(tag))*.37
	var brake:float=cinema._set._now.get("brake",.0)
	var lean:=.044+sin(3.14*t)*.012+brake*.34
	var left:=hip+Vector3(.155,.164,.327)
	var right:=hip+Vector3(-.14,.12,.329)
	var lf:=hip+Vector3(.162,-.329,.46)
	var rf:=hip+Vector3(-.162,-.327,.46)
	var fist:=.46
	var twist:=.0
	var source:Transform3D=car.global_transform
	match tag:
		"owens":
			# Both hands brace on the rim. He resists the brake a
			# little sooner than the passengers in the rear of the truck.
			lean-=brake*.147
			var steering:Node3D=cinema._set.convoy.wheel
			var turn:Transform3D=source.affine_inverse()*steering.global_transform
			left=turn*Vector3(.166,.048,-.065)
			right=turn*Vector3(-.168,.044,-.065)
			fist=.77
			rf.z+=.085*(1.-brake)
		"pike":
			lean+=.173
			right=Vector3(-.153,1.166,-1.07)
			left=Vector3(.294,1.018,-1.099)
			if _role=="thread":
				right.x+=sin(_scale*TAU*2.)*.031
				left.y+=sin(_scale*TAU*2.)*.028
		"me":
			if _role in ["knife","belt","thread"]: twist=.298
			if _role in ["brake","stop","bell","net","signal","keys","eli"]:
				left=Vector3(-.283,1.385,-.687)
				left.x+=.047*sin(_age*2.45)
				left.y+=.058*sin(_age*2.14)
				fist=.11
		"vega":
			if _role in ["ears","chopper","call","fridge","why","cake","four","candles"]:
				lean+=.251
				twist=-.309
				right=Vector3(.386,1.149,-.677)
			elif _role in ["gps","two"]:right=hip+Vector3(-.21,.41,.252)
		"dolan":
			if _role in ["two","line","net","signal","keys"]:
				right=hip+Vector3(-.17,.437,.16)
				fist=.63
	if _sight>=.0:
		# They lean towards it: Dolan to the glass, Vega across from her side, the
		# two in the back to see past those in front.
		var in_:=smoothstep(.10,1.05,_sight-SEES[tag])
		match tag:
			"dolan":
				lean+=.30*in_
				twist+=.24*in_
			"vega":
				lean+=.36*in_
				twist-=.22*in_
				hip.x-=.09*in_
			"me":
				lean+=.24*in_
				twist+=.10*in_
			"pike":
				# Up out of his stoop and forward, with his chin out.
				lean+=.05*in_
				hip.z+=.05*in_
				hip.y+=.02*in_
			"owens":lean+=.13*in_
	if _returning:
		var reach:=1.-smoothstep(1.,3.36,_age)
		if tag=="me":
			lean+=reach*.25
			left=left.lerp(Vector3(-.32,1.327,-.725),reach)
			fist=.24
			if _role in ["home_buried","home_promise","home_visit"]:lean+=.105
		else:
			# Dolan braces against the empty driver's seat and turns
			# in the passenger seat, having heard Tang behind him.
			var away:=.58 if _role=="home_missing" else 1.
			var turn:=away*smoothstep(.46,2.71,_age)
			twist=turn*.79
			lean+=turn*.067
			left=left.lerp(hip+Vector3(.507,.388,-.119),turn)
			right=right.lerp(hip+Vector3(-.011,.161,.261),turn)
			fist=.28
	# The seat was set for a shorter man. Only his hips go down: whatever his
	# hands and boots rest on stays where it is.
	if tag=="dolan" and _cast[tag].person.height>1.75:hip.y-=.034
	return {"w":1.,"ahead":PI,"hip":source*hip,"lean":lean,"turn":.0,"twist":twist,"fist":fist,
		"tilt":.026*cos(.93*t),"nod":.016*sin(t*2.32)+_answer(tag),
		"L":source*left,"R":source*right,"lf":source*lf,"rf":source*rf,
		"le":Vector3(.38,-.86,-.73),"re":Vector3(-.38,-.86,-.73),"lk":Vector3(.24,.35,1.),"rk":Vector3(-.24,.35,1.)}


# Dolan answers the last question with a single deliberate nod.
func _answer(tag:String) -> float:
	if tag!="dolan" or _role!="home_answer":return 0.
	var t:float=cinema._time
	return .165*(smoothstep(.77,1.19,t)-smoothstep(1.24,1.97,t))


func lens(distance:float) -> void:
	if not _glass: return
	var cam:Camera3D=cinema._camera
	var tear:=.0
	if _role=="vanish" and _cast.has("me"):
		var p:Node3D=_cast.me.person
		var at:Vector3=p._world()*p._hand("L").origin
		if not cam.is_position_behind(at):
			var uv:Vector2=cam.unproject_position(at)/cam.get_viewport().get_visible_rect().size
			_lens.set_shader_parameter("hand",uv.clamp(Vector2(.09,.08),Vector2(.91,.92)))
		tear=.74*smoothstep(.04,.85,_scale)+.31*smoothstep(.855,.95,_scale)
	var iris:=lerpf(.98,.17,smoothstep(1.75,9.,distance))
	if _cut!="" or _role in ["cake","candles","clock","thread","gate","bowl","home_promise","home_elapsed","home_visit"]:iris*=.38
	var focal := maxf(.12,distance-.04)
	var grade_val := .0 if _scene=="storm" else 1.
	var after_val := 1.-smoothstep(.0,.20,cinema._time) if _role=="drop" else .0
	_blind(maxf(after_val,smoothstep(.74,1.03,tear)))
	if absf(focal - _last_focal) > 0.0005:
		_last_focal = focal
		_lens.set_shader_parameter("focal",focal)
	if absf(iris - _last_iris) > 0.0005:
		_last_iris = iris
		_lens.set_shader_parameter("aperture",iris)
	if grade_val != _last_grade:
		_last_grade = grade_val
		_lens.set_shader_parameter("grade",grade_val)
	if absf(tear - _last_shear) > 0.0001 or (tear == 0.0 and _last_shear != 0.0):
		_last_shear = tear
		_lens.set_shader_parameter("shear",tear)
	if absf(after_val - _last_after) > 0.0001 or (after_val == 0.0 and _last_after != 0.0):
		_last_after = after_val
		_lens.set_shader_parameter("after_light",after_val)
	_lens.set_shader_parameter("clock",_age)


## The flash also covers what is drawn after the lens: windows, sand.
func _blind(much:float) -> void:
	if _white==null:
		if much<=.0:return
		_white=MeshInstance3D.new()
		var card:=QuadMesh.new()
		card.size=Vector2(4.,3.)
		var of:=StandardMaterial3D.new()
		of.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		of.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		of.no_depth_test=true
		of.disable_fog=true
		of.render_priority=127
		card.material=of
		_white.mesh=card
		_white.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_white.position.z=-.3
		cinema._camera.add_child(_white)
	_white.visible=much>.0
	(_white.mesh as QuadMesh).material.albedo_color=Color(.91,.958,.986,much)


func close() -> void:
	if _white:_white.queue_free()
	if _drop:_drop.close()
	if _glass:
		_glass.hide()
		_glass.queue_free()
	cinema._camera.far=_former_far
	cinema._camera.near=_former_near
	for tag:String in _saved:
		var c:Dictionary=_cast[tag]
		if is_instance_valid(c.person):
			for was:Array in _sleeves.get(tag,[]):
				if is_instance_valid(was[0]):was[0].mesh=was[1]
			c.person.seat=_saved[tag][0]
			c.person.perform=_saved[tag][1]
			c.person.look_at_point(null)
			Lips.undo(c.person)
	Lips.forget()
	speech.close()
	_bed.stop()
	for a in _air+_dying:a.stop()
	if _farm:_farm.close()

