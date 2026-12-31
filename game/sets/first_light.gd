extends Node3D
## The opening and the return to the convoy. Dialogue, camera and the
## actors all run from Cinema's shot clock. A cut or skip owns the audio
## as well, so a line never trails into the next speaker or a loaded game.
const Squad:=preload("res://game/sets/squad.gd")
const Props:=preload("res://game/sets/props.gd")
const Hands:=preload("res://game/sets/hands.gd")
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
var _voices:Dictionary
var _audio:=AudioStreamPlayer.new()
var _bed:=AudioStreamPlayer.new()
var _air:Array[Node]=[]
## What rang out a shot ago dies away instead of being cut off.
var _dying:Array[Node]=[]
## The bed gives way by this much under a voice, and comes back after it.
var _under:=0.
var _level:=0.
var _saved:Dictionary
var _speaker:=""
var _start:=.0
var _jaw:Array=[]
var _round:Array=[]
var _playing:=false
var _age:=.0
var _role:=""
var _action:=.0
var _scale:=.0
var _farm:Node3D
var _actors:Dictionary
var _sleeves:Dictionary
var _former_near:=.05
var _former_far:=6000.
var _lens:ShaderMaterial
var _glass:MeshInstance3D
var _last_focal := -1.0
var _last_iris := -1.0
var _last_grade := -1.0
var _last_shear := -1.0
var _last_after := -1.0
var contact:Dictionary={}
## How each hand lies on what it holds, so that it is worked out once.
var _fingers:Dictionary={}

func setup(unit:Node) -> void:
	cinema=unit
	_returning=cinema.id=="end_weather_home"
	_scene="storm" if _returning else cinema.id
	_cast=cinema._cast
	_voices=cinema.game.story.read("performances")
	global_transform=cinema._frame
	_former_near=cinema._camera.near
	cinema._camera.near=.018
	_former_far=cinema._camera.far
	cinema._camera.far=760. if _scene=="storm" else (68. if _scene=="found" else 16.)
	if DisplayServer.get_name()!="headless":
		_glass=preload("res://game/sets/film.gd").pane(cinema._camera,cinema.game.settings.values.quality)
		_lens=_glass.material_override
	level=true
	add_child(_audio)
	add_child(_bed)
	_audio.bus=&"Voices"
	_bed.bus=&"World"
	_audio.volume_db=-1.75
	_playing=DisplayServer.get_name()!="headless"
	if _scene=="storm":
		car=cinema._set._car
		Squad.rear_belt(car)
		_breathe("hum",-25. if _returning else -12.)
		if cinema._set.convoy._watch:
			# The man on the wall has his left hand under the stock, not beside it.
			var watch:Node3D=cinema._set.convoy._watch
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
			Squad.dress(p,tag,_scene=="wake",not _returning or not cinema.game.state.know("levy.paid"))
		if tag=="zhou" or (tag=="lan" and _scene=="found"):
			_sleeves[tag]=p._near[0].mesh
			Squad.cuffs(p,true,true,.074 if tag=="zhou" else .055)
		p.perform=_face.bind(tag)
		p.seat=_sit.bind(tag)
		_actors[tag]={"smile":.0,"purse":.0,"mouth":.0}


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
	var speech:=_audio.playing and _speaker!=""
	_under=lerpf(_under,-4.5 if speech else 0.,1.-exp(-(11. if speech else 2.6)*dt))
	_bed.volume_db=move_toward(_bed.volume_db,_level+_under,34.*dt)
	for i in range(_dying.size()-1,-1,-1):
		var a:=_dying[i]
		a.volume_db-=70.*dt
		if a.volume_db>-52. and a.playing:continue
		a.stop()
		a.queue_free()
		_dying.remove_at(i)


func say(tag:String,key:String) -> float:
	_start=cinema._time
	_speaker=tag
	var track:Array=_voices.get(key,[])
	_jaw=track[1] if track.size()>=3 else []
	_round=track[2] if track.size()>=3 else []
	if _playing:
		var path:="res://game/sets/lines/%s.ogg"%key
		if ResourceLoader.exists(path):
			_audio.stream=load(path)
			_audio.play()
		elif FileAccess.file_exists(path):
			_audio.stream=AudioStreamOggVorbis.load_from_file(path)
			_audio.play()
	var span:float=float(track[0]) if track.size()>=1 else maxf(.2,_shot.time-_start-.12)
	return minf(_shot.time-_start-.08,span+.09)


func cut(s:Dictionary) -> void:
	_audio.stop()
	_shot=s
	_speaker=""
	_jaw=[]
	_round=[]
	_role=s.get("beat",s.get("voice",""))
	_scale=.0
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
	_scale=clampf(cinema._time/float(_shot.time),0.,1.)
	if _scene=="storm":
		if _role=="cake":cinema._set.convoy._visor.visible=cinema._time>=1.68
		var goal:float=-32. if _role in ["keys","eli","vanish","danny","empty","title"] else -14.
		if _role in ["cross","two","gps"]:goal=-18.
		if _returning: goal=-25.
		_mix(goal,16.,dt)
	else:_mix(-14. if _scene=="found" else -26.,16.,dt)
	if _farm:_farm.tick(_role,cinema._time,_scale)
	if _role=="empty" and _cast.has("me"):
		# Tang's hand was braced against the seat. For the first
		# instant after the flash there is nothing underneath him.
		var at:float=cinema._time
		_cast.me.node.position.y=cinema._frame.origin.y-2.3*pow(maxf(0.,at-.32),2.)


func tremor() -> Vector3:
	if not _scene=="storm" or _shot.get("calm",false):return Vector3.ZERO
	var t:=_age
	var weight:float=smoothstep(0.,15.,float(cinema._set._now.speed))*.002
	if _role in ["brake","stop","ends"]: weight+=.024*exp(-3.8*absf(float(cinema._time)-.45))
	return Vector3(sin(16.*t),sin(t*9.2)+cos(25.*t),cos(18.*t))*weight*float(cinema.game.settings.of("shake"))


func _target(tag:String) -> Vector3:
	var at:Variant=_shot.get("eyes_on",{}).get(tag,null)
	if at is String and _cast.has(at):return _cast[at].person.head()
	if at is Array:return global_transform*Vector3(at[0],at[1],at[2])
	if _scene!="storm":return _farm.gaze(tag)
	var hip:Vector3=SEATS[tag]
	var front:Vector3=hip+Vector3(.014,.656,5.)
	if _role in ["vanish","eli"]:
		if tag=="me":front=Vector3(-.339,1.423,-.68)
		if tag=="vega":front=Vector3(-.5,1.45,-.827)
	elif _role in ["thread","belt","knife"]:
		if tag=="pike":front=Vector3(.14,1.294,-.444)
	elif _role in ["two","third"] and tag=="pike":front=Vector3(2.,1.7,-1.4)
	elif _role in ["clock","wall","gate","desert"]:front=Vector3(1.8,2.61,6.)
	return global_transform*front


func _face(dt:float,tag:String) -> void:
	var p:Node3D=_cast[tag].person
	var target:=_target(tag)
	p.look_at_point(target if target!=Vector3.INF else null)
	var mouth:=.0
	var purse:=.0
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
	var state:Dictionary=_actors[tag]
	if _speaker==tag and not _jaw.is_empty():
		var elapsed:float=cinema._time-_start
		var index:=floori(elapsed*30.+.92)
		if index>=0 and index<_jaw.size():
			mouth=.0081*_jaw[index]
			purse=.0058*_round[index]
	state.mouth=lerpf(state.mouth,mouth,1.-exp(-39.*dt))
	state.purse=lerpf(state.purse,purse,1.-exp(-29.*dt))
	state.smile=lerpf(state.smile,smile,1.-exp(-3.8*dt))
	var gap:float=state.mouth
	var hinge:=.119
	if p._v25_face:
		hinge=p._v25_face.mesh.get_meta("hinge", .119)
		p._v25_face.set_blend_shape_value(2,gap)
		p._v25_face.set_blend_shape_value(3,state.smile*(1.-gap*.57))
		p._v25_face.set_blend_shape_value(4,state.purse)
	p._bones.set_bone_pose_rotation(p._id.MJaw,Quaternion(Vector3.RIGHT,hinge*gap+.003))
	_hands(p,tag)
	if _scene=="found" and tag=="me":p._lids(.982,.22)
	if _scene=="wake" and tag=="me":
		if _role=="bowl":p._lids(1.-smoothstep(.74,2.,cinema._time),.04)
		if _role=="easy":p._lids(.47*exp(-9.*absf(cinema._time-1.08)),.17)
	if p._v25_face:
		var stress:=.0
		if _scene=="storm": stress=cinema._set._now.storm
		else:stress=.27 if _scene=="wake" else .65
		p._v25_face.set_blend_shape_value(1,clampf(stress*.39+gap*.128,.0,.87))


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
			# One hand on his thigh, short of the quilt.
			Hands.lap(p,"L",memo,.40)
			Hands.ease(p,"R")
		return
	if _scene=="found":
		if tag=="me":
			for s:String in ["L","R"]:Hands.ease(p,s,.9)
		if tag=="lan" and _role=="feel":
			# Her palm on his breastbone, over the cloth. It follows the chest on
			# each breath instead of keeping still in space.
			var patient:Node3D=_cast.me.person
			var chest:Transform3D=patient._world()*patient._bones.get_bone_global_pose(patient._id.Spine2)
			var b:=chest.basis.orthonormalized()
			var to:=chest*Vector3(.012,.050,.172)
			var out:=b*Vector3(0,.11,1.)
			var w:=smoothstep(.55,1.40,cinema._time)
			var gap:float=Hands.lay(p,"L",to,out,b*Vector3(.90,.30,0),Hands.flat(to,out),.30,Vector3(.62,-.35,-.7),memo,w)
			if w<=.5:Hands.ease(p,"L",.8)
			if w>=1.:contact.pulse=gap
			Hands.ease(p,"R")
		return
	Hands.sleeves(p)
	if not car.visible or _role in ["danny","empty"]:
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
			elif _role=="vanish":Hands.ease(p,"L",.45)
			else:Hands.lap(p,"L",memo)
		"pike":
			# Both hands on the box in front of him, the left one at the buckle of
			# the belt that has caught him.
			for s:String in ["L","R"]:
				var on:=cab*Vector3(.222 if s=="L" else -.17,1.036,-1.105 if s=="L" else -1.135)+cab.basis*Vector3(0,0,(.010*sin(_scale*TAU*2.) if _role=="thread" and s=="L" else 0.))
				Hands.lay(p,s,on,cab.basis.y,cab.basis*Vector3(.12,0,1.),Hands.flat(on,cab.basis.y),.5,Vector3(.7 if s=="L" else -.7,-.5,-.5),memo)
		"vega":
			Hands.lap(p,"L",memo)
			if _role in ["ears","chopper","call","fridge","why","cake","four","candles","gps","two"]:Hands.ease(p,"R")
			else:Hands.lap(p,"R",memo)


func _sit(tag:String) -> Dictionary:
	if _scene!="storm": return _farm.seat(tag)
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
			if _role in ["brake","stop","bell","net","signal","keys","eli","vanish","danny","empty"]:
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
	if _role in ["danny","empty"]:
		source=global_transform
		var gone:float=cinema._time
		hip+=Vector3(.0,.32,.0)
		if _role=="empty":
			hip.y-=minf(.857,.5*9.8*pow(maxf(0.,gone-.31),2.))
			lean-=minf(.93,gone*.66)
		left=hip+Vector3(.346,.41,.307)
		right=hip+Vector3(-.347,.14,.374)
		lf=hip+Vector3(.221,-.479,.477)
		rf=hip+Vector3(-.14,-.342,.667)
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
		tear=smoothstep(.04,1.,_scale)
	var iris:=lerpf(.98,.17,smoothstep(1.75,9.,distance))
	if _role in ["cake","candles","clock","thread","gate","bowl","home_promise","home_elapsed","home_visit"]:iris*=.38
	var focal := maxf(.12,distance-.04)
	var grade_val := .0 if _scene=="storm" else 1.
	var after_val := .82*(1.-smoothstep(.0,.62,cinema._time)) if _role=="danny" else .0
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


func close() -> void:
	if _glass:
		_glass.hide()
		_glass.queue_free()
	cinema._camera.far=_former_far
	cinema._camera.near=_former_near
	for tag:String in _saved:
		var c:Dictionary=_cast[tag]
		if is_instance_valid(c.person):
			if tag in _sleeves: c.person._near[0].mesh=_sleeves[tag]
			c.person.seat=_saved[tag][0]
			c.person.perform=_saved[tag][1]
			c.person.look_at_point(null)
	_audio.stop()
	_bed.stop()
	for a in _air+_dying:a.stop()
	if _farm:_farm.close()

