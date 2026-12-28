extends Node3D
## Both scenes take place at their real map coordinates. In the field
## the fixed datum avoids dragging the camera up the high bank. Indoors
## it keeps the camera at eye height even when a table is below it.
const Props:=preload("res://game/sets/props.gd")
var scene:Node3D
var where:=""
var role:=""
var clock:=.0
var fraction:=.0
var _light:OmniLight3D
var _bowl:Node3D
var _grain:MultiMeshInstance3D
var _stalks:Array[Transform3D]=[]
var _rise:=.0
var _time:=.0
var _rng:=RandomNumberGenerator.new()
var _sleeper:Node3D
var _steam:=ShaderMaterial.new()
var _bed:Node3D
var _pillow:MeshInstance3D

func setup(set_:Node3D,place:String) -> void:
	scene=set_
	where=place
	_rng.seed=774
	if scene._cast.has("me"):_sleeper=scene._cast.me.node
	if where=="found":_field()
	else:_house()


func cut(beat:String)->void:
	role=beat
	clock=.0
	fraction=.0


func tick(beat:String,t:float,s:float)->void:
	_time+=maxf(.0,t-clock)
	role=beat
	clock=t
	fraction=s
	if not _sleeper:return
	if where=="found":
		# The field runs down to the stream. Tang's head is on the lower side.
		_sleeper.global_transform=global_transform*Transform3D(Basis(Vector3.UP,-PI*.5)*Basis(Vector3.RIGHT,PI*.5+.063),Vector3(.99,.218,.0))
		if _grain:
			for i in mini(69,_stalks.size()):
				var soil:=_stalks[i]
				var arc:=.062*sin(_time*2.6+soil.origin.x*1.48+soil.origin.z*.82)+.036
				soil.basis=Basis(Vector3.BACK,arc)*soil.basis
				_grain.multimesh.set_instance_transform(i,soil)
	else:
		_light.light_energy=.946+.041*cos(_time*5.62)+.025*sin(_time*17.16)
		var up:=_sitting_up()
		var lifted:=smoothstep(.0,1.,_serve())
		var target:=Vector3(.277,.726,-.514).lerp(Vector3(.066,.861,-.497),lifted)
		_bowl.position=target+Vector3(.003*sin(_time*3.79),.006*cos(_time*2.7),.006)
		_bowl.rotation.x=.031*sin(_time*2.7)+lifted*.078
		_pillow.position.y=.528-.065*up
		_steam.set_shader_parameter("clock",_time)


func _sitting_up() -> float:
	if role=="bowl":return .0
	if role=="easy":return smoothstep(.0,1.61,clock)
	return 1.


func _serve() -> float:
	if role in ["name","name2"]:return smoothstep(.0,1.08,clock)*.53 if role=="name" else .53
	if role=="breakfast":return lerpf(.53,1.,smoothstep(.11,2.72,clock))
	return .0


func gaze(tag:String) -> Vector3:
	if where=="found":
		if tag=="me":return Vector3.INF
		if tag=="lan" and role in ["boots","brother","lift","door"]:
			return global_transform*Vector3(.57,1.52,.76)
		if tag=="tian" and role in ["lift","no","brother","door"]:
			return global_transform*Vector3(-.466,.828,.488)
		if tag=="lan" and role=="father" and clock<1.27:return global_transform*Vector3(1.33,1.51,.39)
		return global_transform*Vector3(-.625,.17,.0)
	if tag=="me":
		if role=="bowl":return Vector3.INF
		if role=="easy" and clock<1.02:return global_transform*Vector3(-.18,1.13,.717)
		if role=="breakfast":return _bowl.global_position
		if role in ["understand","mother","found","other","watch"]:return global_transform*Vector3(-1.636,1.55,.82)
		if role in ["home","what","five","truck","walk"]:return global_transform*Vector3(.8,1.553,.86)
		return global_transform*Vector3(.426,1.2,-.459)
	if tag=="lan" and role in ["found","watch"]:return global_transform*Vector3(-1.63,1.51,.82)
	if tag=="tian" and role=="walk":return global_transform*Vector3(.8,1.553,.86)
	return global_transform*Vector3(-.472,.98+_sitting_up()*.223,-.712)


func _sit(node:Node3D,hip:Vector3,l:Vector3,r:Vector3,lf:Vector3,rf:Vector3,lean:float,bend:float,weight:=1.) -> Dictionary:
	return {"w":weight,"ahead":node.global_rotation.y,"hip":global_transform*hip,
		"lean":lean,"turn":.0,"twist":bend,"fist":.26,"tilt":.032*cos(.87*_time),"nod":.024*sin(_time*2.03),
		"L":global_transform*l,"R":global_transform*r,"lf":global_transform*lf,"rf":global_transform*rf,
		"le":Vector3(.52,-.91,-.51),"re":Vector3(-.52,-.91,-.51),"lk":Vector3(.2,.81,.6),"rk":Vector3(-.2,.81,.6)}


func seat(tag:String) -> Dictionary:
	var c:Dictionary=scene._cast[tag]
	if where=="found":
		if tag=="lan":
			if role=="stalk" or role=="father":return {}
			var down:=smoothstep(.0,.84,clock) if role=="feel" else 1.
			var bow:float=.13+(.741 if role=="feel" else .21)
			var feel:=1. if role=="feel" else 1.-smoothstep(.0,1.,clock) if role=="boots" else .0
			return _sit(c.node,Vector3(-.408,.407-.087*feel,.598-.099*feel),Vector3(-.56,.394,.22).lerp(Vector3(-.418,.318,.094),feel),Vector3(-.181,.399,.28),Vector3(-.604,.101,.954),Vector3(-.147,.125,.347),bow,.0,down)
		return {}
	if tag=="me":
		var up:=_sitting_up()
		var hip:=Vector3(-.506,.533,-.621)
		return _sit(c.node,hip,Vector3(-.19,.64,-.364),Vector3(-.793,.53,-.655),Vector3(-.332,.489,.269),Vector3(-.696,.488,.298),lerpf(-1.28,-.24,up),.061)
	if tag=="zhou":
		var at:Vector3=_bowl.position
		return _sit(c.node,Vector3(.556,.471,-.626),at+Vector3(.02,.025,.139),at+Vector3(.014,.018,-.133),Vector3(.617,.101,-.345),Vector3(.56,.101,-.864),.33+.146*_serve(),.032)
	return {}


func _field() -> void:
	_light=Props.lamp(self,Vector3(-1.04,1.381,-.584),"fff0c9",3.6,1.57)
	Props.lamp(self,Vector3(.416,2.22,.779),"ffba6f",4.3,1.44)
	Props.lamp(self,Vector3(.512,1.85,-.267),"fff2cf",3.57,1.14)
	# Dry millet, broken down under the two people in the hollow.
	var stalk:=Props.new()
	var base:=Vector3.ZERO
	var top:=Vector3(-.072,.804,-.042)
	stalk.cone(base,top,.0064,"aa863b",.41,5)
	stalk.cone(top,top+Vector3(-.02,.162,0),.019,"bb893c",.32,6)
	for i in 4:
		var foot:=base.lerp(top,.115+.19*i)
		var end:=foot+Vector3(.184*(1. if i%2==1 else -1.),.146,.037)
		stalk.cone(foot,end,.01,"b6a04e",.64,5)
		stalk.cone(end,end+Vector3(.052*(1. if i%2==1 else -1.),-.081,.012),.0066,"918444",.14,4)
	for i in range(27):
		var at:=top+Vector3(.019*cos(i*2.4),.154*i/27.,.019*sin(i*2.4))
		stalk.oval(at,Vector3(.006,.014,.006),"dbaf55" if i%4 else "805326",Vector3.ZERO,5)
	_grain=MultiMeshInstance3D.new()
	_grain.multimesh=MultiMesh.new()
	_grain.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	_grain.multimesh.mesh=stalk.mesh()
	add_child(_grain)
	# Use a much cheaper stalk beyond camera focus.
	var far:=Props.new()
	far.cone(base,top,.006,"a88437",.45,5)
	for j in 5:
		var pt:=top+Vector3(-.009*j,.028*j,.004*j)
		var r:=.013+.005*cos((j-1)*.81)
		far.oval(pt,Vector3(r,.034,r),"ceac64" if j%2 else "b18e49",Vector3(.0,.0,.27),6)
	far.cone(top,top+Vector3(-.065,.214,.006),.0021,"caa75d",.04,5)
	for i in range(3):
		var a:=base.lerp(top,.16+.225*i)
		far.cone(a,a+Vector3(.16*(1 if i%2 else -1),.109,.014),.011,"958437",.15,5)
	var distant:=MultiMeshInstance3D.new()
	distant.multimesh=MultiMesh.new()
	distant.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	distant.multimesh.mesh=far.mesh()
	add_child(distant)
	var patches:Array[Transform3D]=[]
	for i in range(804):
		var x:=_rng.randf_range(-4.6,4.6)
		var z:=_rng.randf_range(-1.81,2.17)
		if absf(x)<1.59 and z<1.08: continue
		if absf(x)<2.63 and z<-.67:continue
		var at:=Vector3(x,-.016+x*.042,z)
		var cross:=Basis(Vector3.UP,_rng.randf()*TAU).scaled(Vector3.ONE*_rng.randf_range(.634,1.273))
		if _stalks.size()<69 and absf(x)<2.49:_stalks.append(Transform3D(cross,at))
		else:patches.append(Transform3D(cross,at))
	_grain.multimesh.instance_count=_stalks.size()
	for i in _stalks.size():_grain.multimesh.set_instance_transform(i,_stalks[i])
	distant.multimesh.instance_count=patches.size()
	for i in patches.size():distant.multimesh.set_instance_transform(i,patches[i])


## Zhou's patched quilt, thrown back in a heap: stitched squares of three
## old dyes that puff between the seams, in a coarse homespun weave.
func _quilt() -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tints:=[Color("375358"),Color("536969"),Color("575f54"),Color("44595a")]
	var n:=44
	for j in n+1:
		for i in n+1:
			var u:=i/float(n)*2.-1.
			var v:=j/float(n)*2.-1.
			var r:=pow(pow(absf(u),3.2)+pow(absf(v),3.2),1./3.2)
			var body:=sqrt(maxf(.0,1.-pow(minf(r,1.),2.6)))
			var x:=u*.47
			var z:=v*.5
			var cell:=Vector2(x+.031,z+.017)/.118
			var seam:=minf(absf(cell.x-roundf(cell.x)),absf(cell.y-roundf(cell.y)))
			var puff:=smoothstep(.0,.2,seam)
			var rumple:=.021*sin(x*15.+z*6.)+.014*sin(z*21.-x*8.+1.3)+.03*v
			var y:=.432+(.262+rumple+.016*puff)*body
			var patch:=int(absf(floorf(cell.x)*7.+floorf(cell.y)*13.+floorf(cell.x)*floorf(cell.y)))%4
			st.set_color((tints[patch]*lerpf(.72,1.,puff)).srgb_to_linear())
			st.set_uv(Vector2(x,z)/.03)
			st.add_vertex(Vector3(x,y,z))
	for j in n:
		for i in n:
			var k:=j*(n+1)+i
			for at:int in [k,k+1,k+n+1,k+1,k+n+2,k+n+1]:st.add_index(at)
	st.generate_normals()
	st.generate_tangents()
	# Plain weave, two threads over and under, with its own relief.
	var cloth:=Image.create(32,32,true,Image.FORMAT_RGB8)
	for py in 32:
		for px in 32:
			var across:=sin(PI*(px%8+.5)/8.)
			var along:=sin(PI*(py%8+.5)/8.)
			var over:=(px/8+py/8)%2==0
			var h:=(across*(.55+.45*along)) if over else (along*(.55+.45*across))*.86
			cloth.set_pixel(px,py,Color(h,h,h))
	var relief:=cloth.duplicate() as Image
	relief.bump_map_to_normal_map(5.)
	for py in 32:
		for px in 32:
			var h:=cloth.get_pixel(px,py).r
			cloth.set_pixel(px,py,Color.from_hsv(.0,.0,.7+.3*h))
	cloth.generate_mipmaps()
	relief.generate_mipmaps(true)
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.albedo_texture=ImageTexture.create_from_image(cloth)
	m.normal_enabled=true
	m.normal_texture=ImageTexture.create_from_image(relief)
	m.normal_scale=.8
	m.roughness=.93
	m.metallic_specular=.16
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	var made:=MeshInstance3D.new()
	made.mesh=st.commit()
	made.material_override=m
	made.position=Vector3(-.473,.0,.141)
	add_child(made)


func _house() -> void:
	_light=Props.lamp(self,Vector3(.327,1.535,-.232),"ffd7a4",3.4,1.31)
	Props.lamp(self,Vector3(-.89,1.941,1.75),"acdcff",5.,2.49)
	Props.lamp(self,Vector3(-1.23,1.597,-1.314),"f6a858",2.9,1.61)
	var warm:=Props.new()
	warm.box(Vector3(1.024,.076,2.07),Vector3(-.477,.227,-.53),"653e22")
	warm.box(Vector3(.985,.112,2.018),Vector3(-.477,.315,-.53),"716147")
	warm.box(Vector3(.958,.102,1.94),Vector3(-.477,.383,-.53),"ad8a49")
	for x:float in [-.92,-.024]:
		for z:float in [.44,-1.496]:
			warm.box(Vector3(.097,.327,.091),Vector3(x,.165,z),"573b24")
		warm.box(Vector3(.07,.067,1.97),Vector3(x,.285,-.53),"825230")
	# The door was used as the stretcher. Leave its strap hinges and
	# the pin holes visible at the foot of the makeshift bed.
	for i in range(7):
		warm.box(Vector3(.124,.034,2.119),Vector3(-.853+.126*i,.263,-.502),"835432" if i%2 else "895936")
	for z:float in [-1.284,.367]:
		warm.box(Vector3(.367,.048,.069),Vector3(-.865,.263,z),"34352c")
	for i in range(3):
		var off:=Vector3(.68,.142,-.58)
		warm.box(Vector3(.25,.064,.38),off+Vector3(.0,.133,0.),"542f16")
		warm.box(Vector3(.06,.228,.068),off+Vector3(-.037,0,.144*(1.-i)),"5a3219")
	warm.build(self)
	var roll:=Props.new()
	roll.oval(Vector3.ZERO,Vector3(.39,.154,.228),"8ea2a2")
	_pillow=roll.build(self,Vector3(-.477,.528,-1.278))
	_quilt()
	var cup:=Props.new()
	cup.cone(Vector3.ZERO,Vector3.UP*.094,.068,"39281f",1.914,28)
	cup.cone(Vector3.UP*.083,Vector3.UP*.096,.126,"9b825c",1.05,28)
	cup.disc(Vector3.UP*.095,.134,.007,"cfb08b")
	cup.cone(Vector3.UP*.095,Vector3.UP*.0965,.126,"c6a778",1.,32)
	cup.disc(Vector3.UP*.015,.075,.005,"27261e")
	# A little millet from the same field, with chopped spring onions.
	for i in 412:
		var az:=_rng.randf_range(.0,TAU)
		var r:=sqrt(_rng.randf())*.116
		var at:=Vector3(cos(az)*r,.0967+_rng.randf_range(-.0007,.00049),sin(az)*r)
		if i%16==0:
			var tint:String="748341" if i%32 else "4b5b2c"
			cup.box(Vector3(.0037,.0012,.012),at+Vector3.UP*.0011,tint,Vector3(.16,az,.2))
		else:
			cup.oval(at,Vector3(.00217,.00151,.00413),["e5c681","f3dda2","eed8aa","ae8e55"][i%4],Vector3(0.,az*.51+i,.0),5)
	cup.disc(Vector3.UP*.098,.12,.00145,"efcf8b")
	for i in 3:
		var y:=.07+i*.006
		cup.disc(Vector3.UP*y,.068+.632*y,.00191,"966241")
	_bowl=cup.build(self,Vector3(.277,.726,-.514))
	var steam:=MeshInstance3D.new()
	var curtain:=QuadMesh.new()
	curtain.size=Vector2(.294,.28)
	steam.mesh=curtain
	_steam.shader=preload("res://game/sets/steam.gdshader")
	steam.material_override=_steam
	steam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	steam.position=Vector3(.0,.225,.0)
	_bowl.add_child(steam)
	Props.lamp(self,Vector3(-.142,.98,-.145),"ffda9c",1.04,.132)


func close()->void:
	pass

