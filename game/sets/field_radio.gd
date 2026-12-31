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
## Made with the picture: a player that never enters the tree is never freed.
var _noise: AudioStreamPlayer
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
	environment.ambient_light_energy=.30
	environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	Props.lamp(self,Vector3(.29,.32,-.18),"ffd6a4",1.24,.46)
	Props.lamp(self,Vector3(-.35,.31,.24),"9dbfdc",1.15,.40)
	_shelf()
	_unit()
	_send=_static(.28,36)
	_receive=_static(.85,45)
	_noise=AudioStreamPlayer.new()
	add_child(_noise)
	_noise.bus=&"World"


func _exit_tree() -> void:
	for n in _restore:
		if is_instance_valid(n): n.visible=true


func _shelf() -> void:
	var p:=Props.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=1309
	p.dusty=.16
	# The split bench, the scuffed webbing of the case and a red thread.
	p.of="wood"
	for j in range(-5,6):
		var z:=float(j)*.124
		# No two boards lie quite level or quite true, and light finds the gap.
		p.box(Vector3(1.66,.044,.1205),Vector3(0,-.022-rng.randf_range(.0,.0016),z),["4a3628","42301f","4e3a2a"][posmod(j,3)],Vector3(rng.randf_range(-.006,.006),rng.randf_range(-.002,.002),0))
		# Checks along the grain, as thin as they are in old boards.
		for i in 7:
			p.box(Vector3(rng.randf_range(.05,.19),.0005,rng.randf_range(.0003,.0008)),Vector3(rng.randf_range(-.38,.38),-.0001,z+rng.randf_range(-.05,.05)),"1d1510",Vector3(0,rng.randf_range(-.03,.03),0))
	p.of="steel"
	for z: float in [-.186,.062]:
		for x: float in [-.262,.36]:
			p.cone(Vector3(x,-.002,z+.03),Vector3(x,.0011,z+.03),.0042,"3a3430",.8,14)
	p.of="web"
	for j in range(6):
		p.box(Vector3(.043,.026,.55),Vector3(.189+j*.044,.013,-.094),"59604b" if j%2 else "4c5749")
	p.box(Vector3(.282,.005,.047),Vector3(.309,.029,-.045),"797655")
	for i in 43:
		p.box(Vector3(.003,.001,.001),Vector3(.174+.006*i,.032,-.063),"b69e6e")
		p.box(Vector3(.003,.001,.001),Vector3(.174+.006*i,.032,-.027),"b69e6e")
	p.of="moulded"
	p.box(Vector3(.024,.012,.063),Vector3(.21,.036,-.045),"2b3132")
	p.of="bare"
	for z: float in [-.075,-.015]:
		p.box(Vector3(.033,.006,.005),Vector3(.195,.039,z),"b29a64")
	p.of="cloth"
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
	p.dusty=.07
	p.of="moulded"
	p.box(Vector3(.106,.055,.203),Vector3(0,.028,0),"242a2b")
	p.of="steel"
	p.box(Vector3(.094,.013,.184),Vector3(0,.058,-.005),"4a4d3b")
	p.of="moulded"
	for side: int in [-1,1]:
		p.box(Vector3(.009,.013,.2),Vector3(side*.048,.059,0),"292f2f")
		for i in 11:
			p.of="rubber"
			p.box(Vector3(.003,.032,.005),Vector3(.053*side,.027,-.059+i*.012),"3c453f")
		for z: float in [-.082,-.045,.023,.088]:
			var c:=Vector3(side*.041,.0649,z)
			p.of="bare"
			p.cone(c,c+UP*.0019,.0029,"8f8a78",.9,18)
			p.box(Vector3(.001,.0007,.0041),c+UP*.0021,"37342b",Vector3(0,z*83,0))
	p.of="rubber"
	p.box(Vector3(.112,.012,.017),Vector3(0,.064,-.097),"202626")
	p.box(Vector3(.112,.012,.017),Vector3(0,.06,.094),"262a25")
	p.box(Vector3(.111,.03,.057),Vector3(0,.023,.089),"292f2a")
	# Stub aerial, connector and two ribbed selectors.
	for i in 3:
		var a:=Vector3((i-1)*.033,.032,-.103)
		p.of="bare"
		p.cone(a,a+Vector3.FORWARD*.009,.014,"8a7a58",.87,32)
		p.of="moulded"
		p.cone(a+Vector3.FORWARD*.009,a+Vector3.FORWARD*.026,.012,"191e22",1.,32)
		for j in 17:
			var b:=a+Vector3(cos(TAU*j/17),sin(TAU*j/17),0)*.012
			p.cone(b+Vector3.FORWARD*.012,b+Vector3.FORWARD*.025,.001,"323b3b")
		p.of="rubber"
		if i==0:
			p.cone(a+Vector3.FORWARD*.025,a+Vector3.FORWARD*.068,.012,"1a2020",.48,28)
			p.cone(a+Vector3.FORWARD*.068,a+Vector3.FORWARD*.33,.006,"222825",.55,28)
		else:
			p.of="paint"
			p.box(Vector3(.0016,.0012,.009),a+Vector3(0,.0123,-.021),"b8ab84")
	# Loudspeaker, bezel, LCD and rubber keypad, all on the top face.
	p.of="moulded"
	p.box(Vector3(.063,.003,.033),Vector3(-.007,.066,-.065),"252b28")
	for i in 7:
		p.box(Vector3(.057,.0022,.0018),Vector3(-.007,.0676,-.077+.004*i),"101413")
	p.box(Vector3(.074,.006,.042),Vector3(0,.067,-.019),"171c1c")
	p.of="screen"
	p.box(Vector3(.066,.002,.034),Vector3(0,.0704,-.019),"56654a")
	_channel=Props.ink(self,"CH  02",Vector3(-.003,.0726,-.023),"192820",.014,TEXT)
	for i in 9:
		p.box(Vector3(.004,.0003,.002),Vector3(-.027+i*.007,.0716,-.0084),"3a4a38")
	for j in 4:
		for i in 3:
			var pos:=Vector3((i-1)*.022,.066,.02+j*.016)
			p.of="rubber"
			p.box(Vector3(.019,.005,.012),pos,"262d29" if i+j!=5 else "7a3a28")
			Props.ink(self,"123456789*0#"[j*3+i],pos+UP*.0028,"c9bea0",.0064,TEXT)
	p.of="moulded"
	p.box(Vector3(.018,.033,.037),Vector3(-.052,.032,-.045),"24282a")
	p.of="rubber"
	p.box(Vector3(.004,.027,.029),Vector3(-.061,.032,-.045),"6e422b")
	p.of="bare"
	p.cone(Vector3(.031,.064,-.065),Vector3(.031,.0695,-.065),.0085,"4b4d46",.94,32)
	p.build(self)
	var meter:=Props.new()
	meter.box(Vector3(.046,.0009,.0037),Vector3.ZERO,"172521")
	_level=meter.build(self,Vector3(-.007,.073,-.008))
	var position_:=Vector3(.031,.071,-.065)
	var dot:=Props.new()
	dot.oval(Vector3.ZERO,Vector3(.0056,.003,.0056),"93cf68")
	_led.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	dot.build(self,position_).material_override=_led
	_reflect=Props.lamp(self,position_+UP*.008,"a2e08e",.04,.0)
	_lit(false,false)


func _lit(live: bool, transmitting: bool) -> void:
	var lamp:Color=Color(1.35,.24,.07) if transmitting else Color(.34,1.12,.27)
	_led.albedo_color=lamp if live else Color("223225")
	# A bulb the size of a lentil: it shows in its own rim and no further.
	_reflect.light_color=Color("ff8a55") if transmitting else Color("a2e08e")
	_reflect.light_energy=.028 if live else 0.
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
	if _channel==null or _noise==null: return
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
