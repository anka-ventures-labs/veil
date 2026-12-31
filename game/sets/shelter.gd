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
var _light:Light3D
var _window:SpotLight3D
var _bowl:Node3D
var _grain:MultiMeshInstance3D
var _grain_shadow:MultiMeshInstance3D
var _stalks:Array[Transform3D]=[]
var _rise:=.0
var _time:=.0
var _rng:=RandomNumberGenerator.new()
var _sleeper:Node3D
var _steam:=ShaderMaterial.new()
var _bed:Node3D
var _pillow:MeshInstance3D
static var _quilt_albedo: ImageTexture
static var _quilt_normal: ImageTexture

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
				if _grain_shadow: _grain_shadow.multimesh.set_instance_transform(i,soil)
	else:
		# A fire of straw: slow swells, and now and then a stalk that catches.
		var lick:=.5*sin(_time*5.62)+.3*sin(_time*11.3+1.)+.2*sin(_time*17.16)
		_light.light_energy=3.6*(1.+.10*lick)
		_light.position.x=1.75+.02*lick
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


## A leaf of millet: a long blade that rises, folds over and hangs.
func _blade(g:Props,from:Vector3,round_:float,long:float,wide:float,rise:float,tint:Color,steps:=9) -> void:
	var way:=Vector3(cos(round_),0,sin(round_))
	var side:=way.cross(Vector3.UP)
	var start:int=g._points.size()
	for i in steps+1:
		var t:=i/float(steps)
		var at:=from+way*long*(t-.18*t*t)+Vector3.UP*(rise*t-(rise+long*.62)*pow(t,2.4))
		at+=side*.05*long*sin(t*5.+round_*3.)
		var w:=wide*pow(sin(PI*clampf(.12+t*.88,0.,1.)),.6)*(1. if t<.995 else .05)
		var up:=(Vector3.UP*(1.-t*.4)+way*t*1.1).normalized()
		var dye:=tint.darkened(.24*t).lerp(Color("5f4a2a"),.45*smoothstep(.72,1.,t))
		for j in 3:
			var v:=j-1.
			# A gutter runs along the middle of it.
			g.point(at+side*w*v+up*absf(v)*w*.42,(up+side*v*-.45).normalized(),dye if j!=1 else dye.lightened(.16))
			if i==steps or j==2:continue
			var k:=start+i*3+j
			for n:int in [k,k+1,k+3,k+3,k+1,k+4]:g._indices.append(n)


## One stalk, as it stands dry in the first week of winter. The near ones have
## every seed and drops of dew; those beyond the focus have neither.
func _millet(kind:int,near:bool) -> ArrayMesh:
	var g:=Props.new()
	g.dusty=.08
	g.of="straw"
	var chance:=RandomNumberGenerator.new()
	chance.seed=41+kind
	var tall:=chance.randf_range(.74,1.02)
	var lean:=Vector3(chance.randf_range(-.11,.11),0,chance.randf_range(-.11,.11))
	var stem:=Color(["8f7c4f","998455","7d6d49"][kind%3])
	var last:=Vector3.ZERO
	var joints:=5
	for i in joints:
		var t:=(i+1.)/joints
		var next:=lean*t*t+Vector3.UP*tall*t+Vector3(.008*sin(i*2.1),0,.008*cos(i*1.7))
		g.cone(last,next,.0050*(1.-.12*i),stem.to_html(false),.9,7 if near else 4)
		if near:g.oval(next,Vector3(.0058,.004,.0058)*(1.-.1*i),stem.darkened(.25).to_html(false),Vector3.ZERO,7)
		if i<4:_blade(g,last.lerp(next,.55),chance.randf()*TAU,chance.randf_range(.20,.34),chance.randf_range(.0055,.0095),chance.randf_range(.05,.13),Color(["9c8a59","a8945f","86764e","8d8a5b"][(i+kind)%4]),9 if near else 4)
		last=next
	# The ear bows over with its own weight.
	var hang:=(lean.normalized() if lean.length()>.03 else Vector3.RIGHT)
	var at:=last
	var n:=9 if near else 8
	for i in n:
		var t:=(i+.5)/n
		var dir:=(Vector3.UP*(1.-1.7*t)+hang*(.35+.8*t)).normalized()
		var to:=at+dir*.155/n
		if near:
			for j in 11:
				var a:=j*2.4+i*1.1
				var side:=dir.cross(Vector3(.3,.2,.9)).normalized()
				var out:=(side*cos(a)+dir.cross(side)*sin(a))*(.0105*sin(PI*(.18+.72*t))+.001*(j%3))
				g.oval(at.lerp(to,j/11.)+out,Vector3(.0037,.0045,.0037),["a98f58","bca267","8b7343","9b8350"][(i+j)%4],Vector3(a,0,0),6)
		else:g.oval(at.lerp(to,.5),Vector3(.0125,.027,.0125)*sin(PI*(.22+.66*t)),"a48b56" if i%2 else "8f7747",Vector3(0,0,-hang.x*t),6)
		at=to
	if near:
		# Dew on the undersides, one drop and another.
		g.of="screen"
		for i in 16:
			var p:Vector3=g._points[chance.randi_range(0,g._points.size()-1)]
			if p.y<.12:continue
			var r:=chance.randf_range(.0013,.0024)
			g.oval(p-Vector3.UP*r*.8,Vector3(r,r*1.15,r),"e9efec",Vector3.ZERO,7)
	return g.mesh()


func _beam(from:Vector3,to:Vector3,tint:String,power:float,angle:float,reach:float,fog:float) -> SpotLight3D:
	var l:=SpotLight3D.new()
	l.spot_angle=angle
	l.spot_range=reach
	l.spot_attenuation=.75
	l.spot_angle_attenuation=.8
	l.light_color=Color(tint)
	l.light_energy=power
	l.light_specular=.6
	l.light_size=.12
	l.shadow_enabled=true
	l.shadow_bias=.025
	l.shadow_blur=2.
	l.light_volumetric_fog_energy=fog
	add_child(l)
	l.position=from
	l.basis=Basis.looking_at(to-from,Vector3.UP)
	return l


## What lies under him: broken clods, chaff, stalks trodden flat.
func _ground() -> void:
	var soil:=Props.new()
	soil.dusty=.12
	soil.of="soil"
	for i in 420:
		var x:=_rng.randf_range(-1.7,1.9)
		var z:=_rng.randf_range(-1.35,1.25)
		var r:=_rng.randf_range(.006,.032)*(.6+.7*_rng.randf())
		soil.oval(Vector3(x,x*.042-.004+r*.15,z),Vector3(r*_rng.randf_range(.8,1.5),r*_rng.randf_range(.5,.85),r),["66503a","735b41","584531","7d6448"][i%4],Vector3(_rng.randf()*TAU,_rng.randf()*TAU,0),7)
	soil.of="straw"
	for i in 330:
		var x:=_rng.randf_range(-1.6,1.8)
		var z:=_rng.randf_range(-1.25,1.2)
		var a:=_rng.randf()*TAU
		var long:=_rng.randf_range(.03,.17)
		var at:=Vector3(x,x*.042+.008+_rng.randf()*.010,z)
		if i%3==0:_blade(soil,at,a,long*1.5,_rng.randf_range(.004,.008),.02,Color(["9b8757","85744a","a99462"][i%3]),5)
		else:soil.cone(at,at+Vector3(cos(a)*long,_rng.randf_range(-.004,.016),sin(a)*long),_rng.randf_range(.0014,.0036),["a08c5d","8b7a50","b09c6c"][i%3],.8,5)
	soil.build(self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _field() -> void:
	# The sun comes low through the stalks, behind whoever kneels. The bounce
	# off the bank is all there is on this side of a face.
	_light=Props.lamp(self,Vector3(-1.5,1.35,-1.1),"ffecd6",3.6,1.05)
	_beam(Vector3(3.3,2.05,3.1),Vector3(-.25,.62,.2),"ffcf96",4.4,30.,9.,.5)
	_beam(Vector3(-3.4,1.75,2.7),Vector3(.2,.8,.4),"ffdfb8",1.9,30.,8.,.2)
	Props.lamp(self,Vector3(.3,1.75,-.75),"fff0dc",2.6,.60)
	_ground()
	_grain=MultiMeshInstance3D.new()
	_grain.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	_grain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grain.multimesh=MultiMesh.new()
	_grain.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	_grain.multimesh.mesh=_millet(0,true)
	add_child(_grain)
	# Near stalks cast shadows with their matching silhouette mesh so 1.5 mm dew
	# drops and individual seeds do not inflate four shadow-map passes.
	_grain_shadow=MultiMeshInstance3D.new()
	_grain_shadow.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	_grain_shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_grain_shadow.multimesh=MultiMesh.new()
	_grain_shadow.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	_grain_shadow.multimesh.mesh=_millet(0,false)
	add_child(_grain_shadow)
	# Use a much cheaper stalk beyond camera focus. Split stalks outside the
	# lit clearing so out-of-range background stalks skip shadow-map passes.
	var mesh_a := _millet(1,false)
	var mesh_b := _millet(5,false)
	var inner_a:Array[Transform3D]=[]
	var inner_b:Array[Transform3D]=[]
	var outer_a:Array[Transform3D]=[]
	var outer_b:Array[Transform3D]=[]
	var patch_idx := 0
	for i in range(1500):
		var x:=_rng.randf_range(-5.2,5.2)
		var z:=_rng.randf_range(-1.81,3.6)
		if absf(x)<1.59 and z<1.08: continue
		if absf(x)<2.63 and z<-.67:continue
		var at:=Vector3(x,-.016+x*.042,z)
		var cross:=(Basis(Vector3(cos(x*9.),0,sin(x*9.)),_rng.randf_range(-.16,.16))*Basis(Vector3.UP,_rng.randf()*TAU)).scaled(Vector3.ONE*_rng.randf_range(.634,1.273))
		if _stalks.size()<69 and absf(x)<2.49:_stalks.append(Transform3D(cross,at))
		else:
			var xform := Transform3D(cross,at)
			var in_lit := absf(x) <= 3.1 and z <= 2.4
			if (patch_idx & 1) == 0:
				if in_lit: inner_a.append(xform)
				else: outer_a.append(xform)
			else:
				if in_lit: inner_b.append(xform)
				else: outer_b.append(xform)
			patch_idx += 1
	_grain.multimesh.instance_count=_stalks.size()
	_grain_shadow.multimesh.instance_count=_stalks.size()
	for i in _stalks.size():
		_grain.multimesh.set_instance_transform(i,_stalks[i])
		_grain_shadow.multimesh.set_instance_transform(i,_stalks[i])
	for batch: Array in [[mesh_a, inner_a, true], [mesh_b, inner_b, true], [mesh_a, outer_a, false], [mesh_b, outer_b, false]]:
		var list: Array = batch[1]
		if list.is_empty(): continue
		var node := MultiMeshInstance3D.new()
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if batch[2] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = batch[0]
		mm.instance_count = list.size()
		for i in list.size(): mm.set_instance_transform(i, list[i])
		node.multimesh = mm
		add_child(node)


const QUILT:=Vector3(-.473,.0,.141)

static func _puff(cell:Vector2) -> float:
	return smoothstep(.0,.2,minf(absf(cell.x-roundf(cell.x)),absf(cell.y-roundf(cell.y))))


static func _rise(x:float,z:float) -> float:
	var u:=x/.47
	var v:=z/.5
	var r:=pow(pow(absf(u),3.2)+pow(absf(v),3.2),1./3.2)
	var body:=sqrt(maxf(.0,1.-pow(minf(r,1.),2.6)))
	var rumple:=.021*sin(x*15.+z*6.)+.014*sin(z*21.-x*8.+1.3)+.03*v
	return .432+(.262+rumple+.016*_puff(Vector2(x+.031,z+.017)/.118))*body


## The top of the quilt at a place in the room.
func heap(x:float,z:float) -> float:
	return _rise(x-QUILT.x,z-QUILT.z)


## Zhou's patched quilt, thrown back in a heap: stitched squares of three
## old dyes that puff between the seams, in a coarse homespun weave.
func _quilt() -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tints:=[Color("375358"),Color("536969"),Color("575f54"),Color("44595a")]
	var n:=44
	for j in n+1:
		for i in n+1:
			var x:=(i/float(n)*2.-1.)*.47
			var z:=(j/float(n)*2.-1.)*.5
			var cell:=Vector2(x+.031,z+.017)/.118
			var puff:=_puff(cell)
			var y:=_rise(x,z)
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
	if _quilt_albedo == null:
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
		_quilt_albedo = ImageTexture.create_from_image(cloth)
		_quilt_normal = ImageTexture.create_from_image(relief)
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.albedo_texture=_quilt_albedo
	m.normal_enabled=true
	m.normal_texture=_quilt_normal
	m.normal_scale=.8
	m.roughness=.93
	m.metallic_specular=.16
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	var made:=MeshInstance3D.new()
	made.mesh=st.commit()
	made.material_override=m
	made.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	made.position=QUILT
	add_child(made)


func _house() -> void:
	# Fire low on one side, the first of the day in at the window on the other.
	_light=_beam(Vector3(1.75,1.15,-1.75),Vector3(-.35,1.02,-.45),"ffb87c",3.6,44.,5.4,.25)
	_window=_beam(Vector3(-2.2,2.75,.15),Vector3(-.1,.78,-.62),"ece6de",2.1,24.,6.2,.7)
	Props.lamp(self,Vector3(-.2,1.75,1.55),"f3e4d2",4.2,.80)
	Props.lamp(self,Vector3(.95,.42,-1.25),"ffa160",2.4,.4)
	Props.lamp(self,Vector3(.25,1.3,.35),"ffe2c2",2.9,.90)
	# What the lamplit wall gives back to a face bent over the bowl.
	Props.lamp(self,Vector3(-.12,1.42,-.18),"ffbe88",1.15,.42)
	var warm:=Props.new()
	warm.dusty=.18
	warm.of="wood"
	warm.box(Vector3(1.024,.076,2.07),Vector3(-.477,.227,-.53),"6d4a2e")
	warm.of="straw"
	warm.box(Vector3(.985,.112,2.018),Vector3(-.477,.315,-.53),"8f7d55")
	warm.of="web"
	warm.box(Vector3(.958,.102,1.94),Vector3(-.477,.383,-.53),"a8946a")
	warm.of="wood"
	for x:float in [-.92,-.024]:
		for z:float in [.44,-1.496]:
			warm.box(Vector3(.097,.327,.091),Vector3(x,.165,z),"5d422c")
		warm.box(Vector3(.07,.067,1.97),Vector3(x,.285,-.53),"7a5436")
	# The door was used as the stretcher. Leave its strap hinges and
	# the pin holes visible at the foot of the makeshift bed.
	for i in range(7):
		warm.box(Vector3(.124,.034,2.119),Vector3(-.853+.126*i,.263,-.502),"7d5638" if i%2 else "855d3d")
	warm.of="bare"
	for z:float in [-1.284,.367]:
		warm.box(Vector3(.367,.048,.069),Vector3(-.865,.263,z),"3a3a35")
	warm.of="wood"
	for i in range(3):
		var off:=Vector3(.68,.142,-.58)
		warm.box(Vector3(.25,.064,.38),off+Vector3(.0,.133,0.),"604026")
		warm.box(Vector3(.06,.228,.068),off+Vector3(-.037,0,.144*(1.-i)),"5e3f27")
	warm.build(self)
	var roll:=Props.new()
	roll.of="web"
	roll.dusty=.1
	roll.oval(Vector3.ZERO,Vector3(.39,.154,.228),"7e8c8b",Vector3.ZERO,36)
	_pillow=roll.build(self,Vector3(-.477,.528,-1.278))
	_quilt()
	# A deep bowl in the brown glaze of the country kilns, bare at the foot,
	# where the potter's fingers held it as it was dipped.
	var cup:=Props.new()
	cup.dusty=.05
	cup.of="soil"
	cup.lathe([[.0,-.002],[.046,-.002],[.052,.0],[.053,.012],[.050,.016]],Vector3.ZERO,"8a6446",Basis.IDENTITY,40)
	cup.of="glaze"
	cup.lathe([[.050,.014],[.068,.022],[.092,.041],[.112,.066],[.1235,.092],[.1265,.103],[.1262,.1062],[.1240,.1072],[.1222,.1055]],Vector3.ZERO,"3d2415",Basis.IDENTITY,56)
	cup.lathe([[.1262,.1050],[.1252,.1078],[.1228,.1074]],Vector3.UP*.0004,"a9784a",Basis.IDENTITY,56)
	cup.lathe([[.1228,.1062],[.1205,.098],[.115,.082]],Vector3.ZERO,"5a3a22",Basis.IDENTITY,56)
	# Millet porridge: a skin that has begun to set, thick with grain, a ring
	# of thin liquor at the wall, and chopped spring onions.
	var rings:=[[.0,.0958],[.02,.0966],[.045,.0955],[.07,.0962],[.095,.0950],[.110,.0944],[.1170,.0952],[.1192,.0965]]
	var skin:=[]
	for r:Array in rings:skin.push_front(r)
	cup.of="paper"
	cup.lathe(skin,Vector3.ZERO,"a98246",Basis.IDENTITY,48)
	_bowl=cup.build(self,Vector3(.277,.726,-.514))
	# Microscopic grains and spring onions sit inside the opaque ceramic bowl,
	# so they never cast external shadows into the room lights.
	var grains:=Props.new()
	grains.dusty=.05
	for i in 760:
		var az:=_rng.randf_range(.0,TAU)
		var r:=sqrt(_rng.randf())*.113
		var at:=Vector3(cos(az)*r,.0957+_rng.randf_range(-.0006,.0007),sin(az)*r)
		if i%30==0:
			grains.of="straw"
			grains.disc(at+Vector3.UP*.0014,_rng.randf_range(.0028,.0042),.0009,"66803a" if i%60 else "4d6630",Vector3(_rng.randf_range(-.4,.4),0,_rng.randf_range(-.4,.4)))
		else:
			grains.of="paper"
			var q:=_rng.randf_range(.0013,.0019)
			grains.oval(at,Vector3(q*1.12,q*.72,q),["b48e4c","bd9a5a","a98341","c4a466"][i%4],Vector3(0.,az,.0),6)
	grains.build(_bowl).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var steam:=MeshInstance3D.new()
	var curtain:=QuadMesh.new()
	curtain.size=Vector2(.46,.52)
	steam.mesh=curtain
	_steam.shader=preload("res://game/sets/steam.gdshader")
	# Thin, and gone before it reaches her chin: it greys whatever is behind it.
	_steam.set_shader_parameter("thick",.62)
	_steam.set_shader_parameter("rise",.62)
	steam.material_override=_steam
	steam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	steam.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	steam.position=Vector3(.0,.345,.0)
	_bowl.add_child(steam)


func close()->void:
	pass

