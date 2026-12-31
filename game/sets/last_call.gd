extends Node3D
## The answer to the emergency call. Each line belongs to one shot.
## Receive and transmit share the field set used on the ridge. Dolan
## is on the air. Don't turn Tang toward a hidden actor on the farm.
const Props := preload("res://game/sets/props.gd")
const Squad := preload("res://game/sets/squad.gd")
var unit: Node
var tracks: Dictionary
var audio := AudioStreamPlayer.new()
var air := AudioStreamPlayer.new()
var person: Node3D
var player: Node3D
var radio: Node3D
var _green: MeshInstance3D
var _red: MeshInstance3D
var _old: Callable
var _speaker := ""
var _track: Array = []
var _time := .0
var _open := .0
var _round := .0
var _hold := .0
var _age := .0
var _shot: Dictionary
var contact := 0.
## How far the upper lids stay down, and what an open jaw is allowed
## to do to the corners of the mouth.
const LIDS := .3
const LEVEL := -.22
const SPEECH := .7


func setup(c: Node) -> void:
	unit = c
	tracks = unit.game.story.read("performances")
	add_child(audio)
	add_child(air)
	audio.bus = &"Voices"
	audio.volume_db = -1.75
	air.bus = &"World"
	if unit._set: return
	person = unit._cast.me.person
	player = unit._cast.me.node
	person.detail(0)
	_old = person.perform
	person.perform = _act
	_handset()
	if DisplayServer.get_name() != "headless":
		var wind: AudioStreamOggVorbis = load("res://game/sets/lines/field.ogg").duplicate()
		wind.loop = true
		air.stream = wind
		air.volume_db = -18.
		air.play()


func _handset() -> void:
	var p := Props.new()
	p.box(Vector3(.082,.182,.051),Vector3.ZERO,"292f32")
	p.box(Vector3(.074,.163,.011),Vector3(0,.005,.027),"4b5243")
	for side:float in [-1.,1.]:
		for i in 8:
			p.box(Vector3(.005,.004,.048),Vector3(.041*side,.044-i*.013,.0),"15191d")
		p.box(Vector3(.073,.006,.006),Vector3(0,side*.076,-.025),"69735e")
	for i in 6:
		p.box(Vector3(.051,.004,.004),Vector3(0,.016+.009*i,-.026),"12171a")
	p.box(Vector3(.059,.021,.005),Vector3(0,-.023,-.026),"7a915a")
	p.cone(Vector3(.026,.085,0),Vector3(.026,.119,0),.011,"101419",.84,14)
	p.cone(Vector3(.026,.117,0),Vector3(.036,.287,.017),.006,"1d221b",.65,12)
	p.cone(Vector3(-.021,.086,0),Vector3(-.021,.104,0),.014,"272617",1.,16)
	radio = p.build(self)
	_green = _led("71f380")
	_red = _led("fc441e")


func _led(tint: String) -> MeshInstance3D:
	var lamp:=Props.new()
	lamp.disc(Vector3(0,.094,0),.006,.005,tint)
	var node:=lamp.build(radio)
	var material:=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color=Color(tint)*1.65
	node.material_override=material
	node.visible=false
	return node


func cut(shot: Dictionary) -> void:
	audio.stop()
	_shot = shot
	_speaker = ""
	_track = []


func say(who: String, line: String) -> float:
	_speaker = who
	_track = tracks.get(line, [])
	_time = unit._time
	if DisplayServer.get_name() != "headless":
		var path := "res://game/sets/lines/%s.ogg" % line
		if ResourceLoader.exists(path):
			audio.stream = load(path)
			audio.play()
		elif FileAccess.file_exists(path):
			audio.stream = AudioStreamOggVorbis.load_from_file(path)
			audio.play()
	var span: float = float(_track[0]) if _track.size() >= 1 else maxf(.2, float(_shot.get("time", 2.0)) - _time - .12)
	return minf(float(_shot.get("time", span + _time + .12)) - _time - .08, span + .09)


func _act(dt: float) -> void:
	_age += dt
	var p := person
	var speaking: bool = not _track.is_empty() and unit._time >= _time and unit._time-_time < float(_track[0])
	var tx: bool = speaking and _speaker == "me"
	var bits := .0
	var purse := .0
	if tx:
		var index := floori((unit._time-_time)*30.+.92)
		if index>=0 and index<_track[1].size():
			bits=.0081*_track[1][index]
			purse=.0058*_track[2][index]
	_open = lerpf(_open,bits,1.-exp(-39.*dt))
	_round = lerpf(_round,purse,1.-exp(-29.*dt))
	var hinge:=.119
	if p._v25_face:
		hinge = p._v25_face.mesh.get_meta("hinge", .119)
		p._v25_face.set_blend_shape_value(2,_open*SPEECH)
		p._v25_face.set_blend_shape_value(4,_round)
		# A tired man on a radio, not a startled one. The lids rest on the
		# iris, the brow lets go, and the corners of the mouth stay level
		# while the jaw does the talking.
		var face: MeshInstance3D = p._v25_face
		face.set_blend_shape_value(0,maxf(face.get_blend_shape_value(0),LIDS))
		face.set_blend_shape_value(1,0.)
		face.set_blend_shape_value(3,LEVEL*minf(1.,_open/.05))
	p._bones.set_bone_pose_rotation(p._id.MJaw,Quaternion(Vector3.RIGHT,hinge*_open+.003))
	var b := player.global_basis.orthonormalized()
	var lifted: float = _shot.get("lift",.96 if tx else .64)
	if _shot.has("lower"): lifted *= 1.-smoothstep(.52,3.24,float(unit._time))
	_hold = lerpf(_hold,lifted,1.-exp(-5.4*dt))
	var low := Vector3(.312,.93,-.155)
	var high := Vector3(.165,1.414,-.325)
	var target := low.lerp(high,_hold) + Vector3(.004*sin(_age*3.),.009*sin(_age*2.3),-.05*sin(PI*_hold))
	var axes := b.rotated(b.x,.08+.17*_hold)
	var at := player.global_position + b*target
	contact = Squad.hold(p,"R",at,axes.y)
	radio.global_transform = Transform3D(axes, p._world()*p._hand("R").origin)
	_red.visible = tx
	_green.visible = speaking and not tx
	var eyes: Array = _shot.get("watch",[])
	if eyes.size()==3: p.look_at_point(unit._frame*Vector3(eyes[0],eyes[1],eyes[2]))
	elif _shot.get("check",false): p.look_at_point(at)
	else: p.look_at_point(null)


func close() -> void:
	audio.stop()
	air.stop()
	if is_instance_valid(person):
		person.perform = _old
		person.look_at_point(null)
	hide()
