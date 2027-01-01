extends Node3D
## The answer to the emergency call. Each line belongs to one shot.
## Receive and transmit share the field set used on the ridge. Dolan
## is on the air. Don't turn Tang toward a hidden actor on the farm.
const Props := preload("res://game/sets/props.gd")
const Squad := preload("res://game/sets/squad.gd")
const Speech := preload("res://game/sets/speech.gd")
const Lips := preload("res://game/sets/lips.gd")
var unit: Node
var speech := Speech.new()
var air := AudioStreamPlayer.new()
var person: Node3D
var player: Node3D
var radio: Node3D
var _green: MeshInstance3D
var _red: MeshInstance3D
var _old: Callable
var _hold := .0
var _age := .0
var _shot: Dictionary
var _last := .0
var contact := 0.
## The lamps of a truck that stands where there is no road, on the day of the storm.
var _lights: Node3D
const THERE := Vector3(33.8, 0., 22.6)
## How far the upper lids stay down, and what an open jaw is allowed
## to do to the corners of the mouth.
const LIDS := .3
const LEVEL := -.22


func setup(c: Node) -> void:
	unit = c
	add_child(speech)
	speech.setup(unit, unit.book[unit.id], "Field")
	add_child(air)
	air.bus = &"World"
	if unit._set: return
	person = unit._cast.me.person
	player = unit._cast.me.node
	person.detail(0)
	Lips.fit(person)
	_old = person.perform
	person.perform = _act
	_handset()
	if unit.book[unit.id].shots.any(func(s: Dictionary) -> bool: return s.has("lights")): _truck()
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


## Two headlamps in the haze over the field, and what they do to the air about them.
func _truck() -> void:
	_lights = Node3D.new()
	add_child(_lights)
	var dot := GradientTexture2D.new()
	dot.width = 96
	dot.height = 96
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(.5, .5)
	dot.fill_to = Vector2(.5, .0)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([.0, .07, .22, .55, 1.])
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, .85), Color(1, 1, 1, .24), Color(1, 1, 1, .06), Color(1, 1, 1, 0)])
	dot.gradient = g
	for row: Array in [[-.80, 1.9, 1.], [.80, 1.9, 1.], [.0, 9., .30]]:
		var card := QuadMesh.new()
		card.size = Vector2(row[1], row[1])
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.disable_fog = true
		m.albedo_texture = dot
		m.albedo_color = Color(.93, .96, 1., row[2])
		card.material = m
		var lamp := MeshInstance3D.new()
		lamp.mesh = card
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lights.add_child(lamp)
		lamp.position.x = row[0]
	_lights.hide()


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
	speech.cut(shot, not _shot.is_empty() and _last >= float(_shot.time) - .05)
	_shot = shot
	# Stood anew at each cut: the far field may not have its ground yet when the scene begins.
	if _lights and shot.has("lights"):
		var ahead: Vector3 = (unit._frame.basis * Vector3(-.84, 0, -.54)).normalized()
		_lights.global_transform = Transform3D(Basis(Vector3.UP.cross(ahead), Vector3.UP, ahead), unit._on_ground([THERE.x, THERE.z]) + Vector3.UP * 1.12)


## Dolan is on the air: a narrow band and the hiss of it. Tang stands in the open.
func say(who: String, line: String) -> float:
	var shown := speech.say(who, line, "Radio" if who == "dolan" else "")
	return minf(float(_shot.get("time", 2.)) - unit._time - .03, shown)


func beat(dt: float) -> void:
	_last = unit._time
	if _lights:
		# It is not all here: it comes and goes, as his voice does.
		_lights.visible = _shot.has("lights")
		_lights.scale = Vector3.ONE * float(_shot.get("lights", 1.)) * (1. + .05 * sin(_age * 23.) * sin(_age * 3.1))
	# The wind gives way to whoever speaks.
	if air.playing: air.volume_db = move_toward(air.volume_db, -26. if speech.talking() else -18., (40. if speech.talking() else 10.) * dt)


func _act(dt: float) -> void:
	_age += dt
	var p := person
	var speaking := speech.speaker()
	var tx := speaking == "me"
	var said := speech.pose(p, "me", dt, 0., .9)
	Speech.nod(p, said)
	if p._v25_face:
		# A tired man on a radio, not a startled one. The lids rest on the
		# iris, the brow lets go, and the corners of the mouth stay level
		# while the jaw does the talking.
		var face: MeshInstance3D = p._v25_face
		# He does not blink through the few words that matter most ("open").
		face.set_blend_shape_value(0,clampf(face.get_blend_shape_value(0),LIDS,LIDS+.06 if _shot.has("open") else 1.))
		face.set_blend_shape_value(1,.10*said.lean)
		face.set_blend_shape_value(3,LEVEL*minf(1.,said.open/.08)*(1.-said.shut))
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
	_green.visible = speaking != "" and not tx
	var eyes: Array = _shot.get("watch",[])
	if eyes.size()==3: p.look_at_point(unit._frame*Vector3(eyes[0],eyes[1],eyes[2]))
	elif _shot.get("check",false): p.look_at_point(at)
	else: p.look_at_point(null)


func close() -> void:
	speech.close()
	air.stop()
	if is_instance_valid(person):
		person.perform = _old
		person.look_at_point(null)
		Lips.undo(person)
		Lips.forget()
	hide()
