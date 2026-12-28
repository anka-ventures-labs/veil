extends Node3D
## An insert at the shrine. The squelch popping open, the meter and the
## light use the same three intervals. No channel plays on after a skip.
const Props := preload("res://game/sets/props.gd")
const UP := Vector3.UP
const TEXT := Vector3(-PI/2,0,0)
const SIGNAL := [[.54,1.39],[1.87,2.72],[3.2,3.47]]
var environment := Environment.new()
var _restore: Array[Node] = []
var _led := StandardMaterial3D.new()
var _reflect: OmniLight3D
var _channel: Label3D
var _level: MeshInstance3D
var _playing := false
var _noise := AudioStreamPlayer.new()
var _receive: AudioStreamWAV
var _send: AudioStreamWAV


func setup(game: Node3D) -> void:
	if DisplayServer.get_name() == "headless": return
	var day = game.world.get("daylight")
	if day:
		for n: Node in [day.rig.sun, day.moon]:
			if n.visible:
				n.visible = false
				_restore.append(n)
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("151b23")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("aabdcc")
	environment.ambient_light_energy=.49
	environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	Props.lamp(self,Vector3(.29,.32,-.18),"ffdc9d",1.24,.89)
	Props.lamp(self,Vector3(-.35,.31,.24),"98c6e6",1.15,.58)
	_shelf()
	_unit()
	_send=_static(.28,36)
	_receive=_static(.85,45)
	add_child(_noise)
	_noise.bus=&"World"


func _exit_tree() -> void:
	for n in _restore:
		if is_instance_valid(n): n.visible=true


func _shelf() -> void:
	var p:=Props.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=1309
	# The split bench, the scuffed webbing of the case and a red thread.
	for j in range(-5,6):
		var z:=float(j)*.124
		p.box(Vector3(1.66,.044,.121),Vector3(0,-.022,z),["6d5140","695043","70523a"][posmod(j,3)])
		for i in 62:
			p.box(Vector3(rng.randf_range(.016,.214),.0004,rng.randf_range(.00015,.00145)),Vector3(rng.randf_range(-.38,.38),.00023,z+rng.randf_range(-.06,.06)),"503c32" if i%4 else "876a4c")
	for j in range(6):
		p.box(Vector3(.043,.026,.55),Vector3(.189+j*.044,.013,-.094),"59604b" if j%2 else "4c5749")
	p.box(Vector3(.282,.005,.047),Vector3(.309,.029,-.045),"797655")
	for i in 43:
		p.box(Vector3(.003,.001,.001),Vector3(.174+.006*i,.032,-.063),"b69e6e")
		p.box(Vector3(.003,.001,.001),Vector3(.174+.006*i,.032,-.027),"b69e6e")
	p.box(Vector3(.024,.012,.063),Vector3(.21,.036,-.045),"2b3132")
	for z: float in [-.075,-.015]:
		p.box(Vector3(.033,.006,.005),Vector3(.195,.039,z),"b29a64")
	# Loose ends of the lashing. The post at Danny's grave had the same thread.
	var a:=Vector3(-.096,.003,.017)
	for i in 54:
		var t:=float(i)/53
		var b:=Vector3(-.096-.113*t+.023*sin(8.8*t),.0031,.017+.141*t+.034*sin(6.1*t))
		p.cone(a,b,.00128,"ba3722")
		a=b
	p.disc(Vector3(-.129,.003,.036),.036,.0014,"b72b1c")
	p.build(self)


func _unit() -> void:
	var p:=Props.new()
	p.box(Vector3(.106,.055,.203),Vector3(0,.028,0),"242a2b")
	p.box(Vector3(.094,.013,.184),Vector3(0,.058,-.005),"535641")
	for side: int in [-1,1]:
		p.box(Vector3(.009,.013,.2),Vector3(side*.048,.059,0),"292f2f")
		for i in 11:
			p.box(Vector3(.003,.032,.005),Vector3(.053*side,.027,-.059+i*.012),"3c453f")
		for z: float in [-.082,-.045,.023,.088]:
			var c:=Vector3(side*.041,.0649,z)
			p.cone(c,c+UP*.0019,.0029,"a09775",.9)
			p.box(Vector3(.001,.0007,.0041),c+UP*.0021,"37342b",Vector3(0,z*83,0))
	p.box(Vector3(.112,.012,.017),Vector3(0,.064,-.097),"202626")
	p.box(Vector3(.112,.012,.017),Vector3(0,.06,.094),"262a25")
	p.box(Vector3(.111,.03,.057),Vector3(0,.023,.089),"292f2a")
	# Stub aerial, connector and two ribbed selectors.
	for i in 3:
		var a:=Vector3((i-1)*.033,.032,-.103)
		p.cone(a,a+Vector3.FORWARD*.009,.014,"897959",.87,24)
		p.cone(a+Vector3.FORWARD*.009,a+Vector3.FORWARD*.026,.012,"191e22",1.,26)
		for j in 17:
			var b:=a+Vector3(cos(TAU*j/17),sin(TAU*j/17),0)*.012
			p.cone(b+Vector3.FORWARD*.012,b+Vector3.FORWARD*.025,.001,"323b3b")
		if i==0:
			p.cone(a+Vector3.FORWARD*.025,a+Vector3.FORWARD*.068,.012,"1a2020",.48,20)
			p.cone(a+Vector3.FORWARD*.068,a+Vector3.FORWARD*.33,.006,"222825",.55,20)
		else: p.box(Vector3(.002,.002,.009),a+Vector3(0,.0125,-.021),"d4c291")
	# Loudspeaker, bezel, LCD and rubber keypad, all on the top face.
	p.box(Vector3(.063,.003,.033),Vector3(-.007,.066,-.065),"252b28")
	for i in 7:
		p.box(Vector3(.057,.003,.0018),Vector3(-.007,.068,-.077+.004*i),"101413")
	p.box(Vector3(.074,.006,.042),Vector3(0,.067,-.019),"171c1c")
	p.box(Vector3(.066,.002,.034),Vector3(0,.071,-.019),"80936e")
	_channel=Props.ink(self,"CH  02",Vector3(-.003,.0726,-.023),"192820",.014,TEXT)
	for i in 9:
		p.box(Vector3(.004,.00063,.002),Vector3(-.027+i*.007,.07233,-.0084),"3a4a38")
	for j in 4:
		for i in 3:
			var pos:=Vector3((i-1)*.022,.066,.02+j*.016)
			p.box(Vector3(.019,.005,.012),pos,"2c3731" if i+j!=5 else "8c422c")
			Props.ink(self,"123456789*0#"[j*3+i],pos+UP*.0028,"e8d9b4",.0068,TEXT)
	p.box(Vector3(.018,.033,.037),Vector3(-.052,.032,-.045),"24282a")
	p.box(Vector3(.004,.027,.029),Vector3(-.061,.032,-.045),"6e422b")
	p.cone(Vector3(.031,.064,-.065),Vector3(.031,.07,-.065),.0085,"2b3027",1.,20)
	p.build(self)
	var meter:=Props.new()
	meter.box(Vector3(.046,.0009,.0037),Vector3.ZERO,"172521")
	_level=meter.build(self,Vector3(-.007,.073,-.008))
	var position_:=Vector3(.031,.071,-.065)
	var dot:=Props.new()
	dot.oval(Vector3.ZERO,Vector3(.0056,.003,.0056),"93cf68")
	_led.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	dot.build(self,position_).material_override=_led
	_reflect=Props.lamp(self,position_+UP*.008,"7bf66a",.063,.0)
	_lit(false,false)


func _lit(live: bool, transmitting: bool) -> void:
	var lamp:Color=Color(2.1,.29,.05) if transmitting else Color(.37,2.41,.18)
	_led.albedo_color=lamp if live else Color("223225")
	_reflect.light_color=lamp
	_reflect.light_energy=.42 if live else 0.
	_level.visible=live


## Only radio hiss and the relay opening. The pulses are deliberately audible
## with subtitles off, and readable with sound off.
func _static(duration: float, salt: int) -> AudioStreamWAV:
	var audio:=AudioStreamWAV.new()
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate=24000
	var count:=int(duration*audio.mix_rate)
	var data:=PackedByteArray()
	data.resize(count*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=salt
	var slow:=0.
	var fast:=0.
	for i in count:
		var t:=float(i)/audio.mix_rate
		var sample:=rng.randf_range(-1.,1.)
		slow=lerpf(slow,sample,.16)
		fast=lerpf(fast,sample,.69)
		var hiss:float=(fast-slow)*(.078+.64*exp(-t*83.)+.29*exp(-(duration-t)*91.))
		data.encode_s16(i*2,int(hiss*21500))
	audio.data=data
	return audio


func show_shot(row: Dictionary, k: float, _dt: float) -> void:
	if _channel==null: return
	var listening: bool=row.get("rx",false)
	var live: bool=row.get("tx",false)
	var n:=0.
	if listening:
		var t:float=k*float(row.span)
		for pair: Array in SIGNAL:
			if t>=pair[0] and t<pair[1]:
				live=true
				n=t-pair[0]
	var voice: bool = row.get("voice",false)
	_channel.text="EMER   1" if listening or voice or row.get("hold",false) else "CH    02"
	if live!=_playing:
		_noise.stop()
		if live:
			_noise.stream=_receive if listening else _send
			_noise.volume_db=-5.
			_noise.play(n)
		_playing=live
	_lit(live or voice,not (listening or voice))
	_level.scale.x=.82+.15*sin(n*99. if not voice else k*78.)
