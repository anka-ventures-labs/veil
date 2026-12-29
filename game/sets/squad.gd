extends RefCounted
## Wardrobe for the convoy and its survivors. The head, vest and wrist move with
## the underlying skeleton. The belt is threaded through the rear seat.
const Props := preload("res://game/sets/props.gd")
const CAST := {"me":"lead","dolan":"p024","pike":"p071","owens":"p028"}
const TRIM := {"me":"4a635f","vega":"785f4a","pike":"656550","dolan":"403e32","owens":"78735d"}
const CLOTH := {"me":"5d7065","vega":"948569","pike":"6d7055","dolan":"5c5446","owens":"878066"}
const BAND := "33372c"
const PLATE := "222725"
const LEATHER := "494839"
const TAPE := "b2a17d"
const RADIO := "242a25"
const HELM := "5c624a"

static func _link(actor:Node3D,bone:String) -> Node3D:
	var socket:=BoneAttachment3D.new()
	actor._bones.add_child(socket)
	socket.bone_name=bone
	return socket


# A cloth at his forehead leads into a kerchief. His modern haircut
# would stand out at the gate. Each disguise keeps its own silhouette.
const ROAD_HATS := {"townsman":"gear_scarf","player":"gear_hood","guard":"gear_helmet",
	"servant":"gear_scarf","merchant":"gear_sixcap","monk":""}


static func on_road(p:Node3D, outfit:String, wrapped:bool) -> void:
	var injured:=outfit=="townsman" and wrapped
	var hat:String="" if injured else ROAD_HATS.get(outfit, "gear_scarf")
	for part:BoneAttachment3D in p.get_meta("field_wrap", []):
		part.hide()
		part.queue_free()
	p.remove_meta("field_wrap")
	for part:BoneAttachment3D in p.get_meta("field_watch", []):
		part.hide()
		part.queue_free()
	p.remove_meta("field_watch")
	if p._v25_body:
		# Do not recreate the movement driver when changing clothes.
		p._v25_hat=hat
		p.wear(outfit)
	else:
		p.outfit=outfit
		p.fit_market_actor("lead",hat)
	if injured:
		var head:=_link(p,"Head")
		_clean_dressing(p,head)
		if p._groom: p._groom.material_override.set_shader_parameter("wrapped", true)
		p.set_meta("field_wrap",[head])
	elif outfit=="player": cuffs(p,false)
	# Whatever coat he borrows, the watch stays on. The cuff hides most of it.
	if outfit!="player":
		var arm:=_link(p,"L Forearm")
		_wristwatch(arm)
		p.set_meta("field_watch",[arm])
	# The crowd's combined shadow proxy includes old head and hand
	# shapes. Use the actual fitted silhouette for the lead.
	p._far.hide()
	for m:MeshInstance3D in p._near:
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON


static func dress(p: Node3D, who: String, sleeping:=false, watch:=true) -> void:
	if sleeping:
		p.outfit="townsman"
		p.fit_market_actor(CAST[who],"")
		if p._groom:
			_clean_dressing(p,_link(p,"Head"))
			p._groom.material_override.set_shader_parameter("wrapped", true)
		else:
			_bandage(_link(p,"Head"))
		_collar(_link(p,"Neck"),Color("b9a882"),who=="me")
		return
	if who in CAST: p.fit_market_actor(CAST[who], "")
	var kit: Dictionary=p._look_
	kit.gear=[]
	kit.main=Color(CLOTH[who])
	kit.sash=Color("252921")
	kit.shoe=Color("42382a")
	kit.legs=Color(CLOTH[who]).darkened(.092)
	kit.under=Color("242720")
	kit.extra=Color("615c43")
	kit.trim=Color(TRIM[who])
	kit.band=Color("282a21")
	p._put_on()
	if p._groom: p._groom.hide() # Helmet and ear seals enclose the crown.
	cuffs(p,false)
	for m:MeshInstance3D in p._near:
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Helmet is off once he wakes. A wrap replaces it while the wound closes.
	var cap:=_link(p,"Head")
	_comms(cap,who)
	_kit(_link(p,"Spine2"),who)
	if who=="me" and watch:_timepiece(_link(p,"L Forearm"))


## Keep the medic's chin out of the collar as she checks the GPS.
## A rolled cuff exposes the fingers around the bowl and at Tang's pulse.
static func cuffs(p:Node3D,rolled:bool) -> void:
	var coat:MeshInstance3D=p._near[0]
	var a:=coat.mesh.surface_get_arrays(0)
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var dye:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	for i in v.size():
		var at:=v[i]
		if rolled:
			if roundi(dye[i].x)!=16 or absf(at.x)<.17 or at.y<.61 or at.y>1.14:continue
			var t:=smoothstep(.167,.247,absf(at.x))*(1.-smoothstep(.81,1.096,at.y))
			at.y+=.082*t
			at.x=lerpf(at.x,.255*signf(at.x),.103*t)
			at.z=lerpf(at.z,.024,.096*t)
		elif roundi(dye[i].x)==19:
			var t:=smoothstep(1.456,1.592,at.y)
			at.y-=t*(.096 if p._me.sex=="f" else .042)
			at.z*=1.-t*.26
		v[i]=at
	# The modern uniform includes its own skinned gloves. The fitted
	# cast already has hands. Keep their sleeves, webbing and boots.
	if not rolled and p._v25_body:
		var src:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		var bare:=PackedInt32Array()
		for start in range(0,src.size(),3):
			var pt:=v[src[start]]
			var code:=roundi(dye[src[start]].x)
			if absf(pt.x)>.21 and pt.y>.57:
				if code==117 and pt.y<1.01:continue
				if code==229 and pt.y<.963:continue
			for j in 3:bare.append(src[start+j])
		a[Mesh.ARRAY_INDEX]=bare
	a[Mesh.ARRAY_VERTEX]=v
	var adjusted:=ArrayMesh.new()
	adjusted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	coat.mesh=adjusted


## A strip of the household's own undyed cloth, wound twice round the
## neck and tucked into the collar. It lies on the skin and follows it.
static func _collar(on:Node3D, cloth:Color, lead:bool) -> void:
	var g:=Props.new()
	for layer in 2:
		var base:int=g._points.size()
		for i in 49:
			var phi:=TAU*i/48.
			var c:=cos(phi)
			var s:=sin(phi)
			var n:=Vector3(s,.0,c)
			# Each turn climbs a little as it goes round, then crosses itself.
			var h:=-.004+.015*layer+.006*sin(phi+1.9*layer)+.0025*sin(3.*phi+layer)
			for row in 6:
				var f:=row/5.
				var puff:=.0016*sin(f*PI)+.0012*layer
				var at:=Vector3(s*(.0585+puff),h+lerpf(-.011,.011,f),.012+c*(.063+puff))
				var fold:=sin(f*PI*3.+phi*2.+layer)
				g._points.append(at+n*(.0005*fold))
				g._normals.append((n+Vector3.UP*(f-.5)*.9).normalized())
				var dye:=cloth.darkened(.05*layer+.045*fold+(.16 if row==0 or row==5 else .0))
				g._colours.append(dye.srgb_to_linear())
				if row==5 or i==48: continue
				var k:=base+i*6+row
				for tri:int in [k,k+1,k+6,k+6,k+1,k+7]:g._indices.append(tri)
	var made:=g.build(on)
	if lead: made.scale=Vector3(1.26,1.,1.19)
	made.mesh.surface_get_material(0).cull_mode=BaseMaterial3D.CULL_DISABLED


static func _comms(on:Node3D,who:String) -> void:
	var g:=Props.new()
	var outer:String=TRIM[who] if who!="owens" else "92825c"
	# High-cut helmet, webbing, side rails and ear seals.
	g.oval(Vector3(0,.164,-.008),Vector3(.117,.087,.136),outer,Vector3(.045,0,0),24)
	g.oval(Vector3(0,.176,-.004),Vector3(.116,.078,.128),CLOTH[who],Vector3(.085,0,0),24)
	g.oval(Vector3(0,.158,.054),Vector3(.118,.026,.104),outer,Vector3(-.035,0,0),20)
	g.oval(Vector3(0,.151,.048),Vector3(.119,.019,.103),BAND,Vector3(-.035,0,0),20)
	g.box(Vector3(.075,.039,.018),Vector3(0,.191,.122),PLATE,Vector3(.28,0,0))
	g.box(Vector3(.049,.035,.018),Vector3(0,.196,.131),outer,Vector3(.22,0,0))
	g.box(Vector3(.027,.023,.016),Vector3(0,.193,.141),BAND,Vector3(.22,0,0))
	g.box(Vector3(.074,.022,.059),Vector3(0,.245,-.047),BAND,Vector3(.28,0,0))
	for s:float in [-1.,1.]:
		g.oval(Vector3(.096*s,.102,.001),Vector3(.028,.061,.052),PLATE)
		g.oval(Vector3(.112*s,.097,.004),Vector3(.026,.054,.042),outer)
		g.box(Vector3(.014,.037,.049),Vector3(.133*s,.098,.003),BAND)
		g.box(Vector3(.015,.022,.105),Vector3(s*.115,.153,-.006),LEATHER)
		for i in range(6):
			g.box(Vector3(.015,.026,.008),Vector3(.118*s,.152,.037-i*.016),PLATE)
		g.bar(Vector3(.108*s,.131,.039),Vector3(.071*s,.018,.071),.014,.007,BAND)
		g.bar(Vector3(.071*s,.018,.071),Vector3(.013*s,-.003,.088),.016,.009,LEATHER)
		g.cone(Vector3(.127*s,.15,.03),Vector3(.133*s,.101,-.012),.003,"676753")
		g.cone(Vector3(.045*s,.215,.071),Vector3(.081*s,.223,-.036),.007,outer)
		g.cone(Vector3(.081*s,.223,-.036),Vector3(.066*s,.151,-.12),.007,outer)
		g.cone(Vector3(.088*s,.179,.059),Vector3(.105*s,.181,-.047),.0045,TAPE)
	g.cone(Vector3(.128,.085,.012),Vector3(.126,.061,.084),.004,PLATE)
	g.cone(Vector3(.126,.061,.084),Vector3(.051,.046,.135),.0036,PLATE)
	g.oval(Vector3(.042,.045,.135),Vector3(.021,.010,.01),RADIO)
	g.build(on)


static func _bandage(on:Node3D) -> void:
	var g:=Props.new()
	g.oval(Vector3(0,.139,-.026),Vector3(.102,.09,.123),"231e1a",Vector3.ZERO,24)
	for i in 11:
		var t:=i-5.
		g.oval(Vector3(t*.014,.192-.00116*t*t,-.008),Vector3(.025,.044,.089),"2c241e",Vector3(-.19,.09,.0),12)
	for i in 5:
		var seam:=g
		for part in 20:
			var a:=TAU*part/20.
			var b:=TAU*(part+1)/20.
			var off:=Vector3(0,.124+.0071*i,-.006)
			var v:=Vector3(.104*sin(a),.019*cos(a)+.006*sin(a),.125*cos(a))
			var u:=Vector3(.104*sin(b),.019*cos(b)+.006*sin(b),.125*cos(b))
			seam.cone(off+v,off+u,.0062,"d7c39e" if i%2 else "dfcfb3",1.,6)
	g.build(on)


static func _kit(on:Node3D,who:String) -> void:
	var g:=Props.new()
	var trim:String=TRIM[who]
	var width:=.145 if who=="vega" else .158
	g.box(Vector3(width*2.,.293,.103),Vector3(0,-.085,.120),trim,Vector3(-.11,0,0))
	g.box(Vector3(width*1.93,.202,.031),Vector3(0,-.104,.173),BAND,Vector3(-.11,0,0))
	for s:float in [-1.,1.]:
		g.bar(Vector3(.131*s,-.121,.178),Vector3(.098*s,.115,.058),.065,.029,LEATHER)
		g.bar(Vector3(.098*s,.115,.058),Vector3(.092*s,.093,-.13),.065,.021,BAND,Vector3.UP)
		g.box(Vector3(.058,.059,.019),Vector3(.108*s,.046,.139),PLATE,Vector3(-.39,0,0))
		g.box(Vector3(.048,.029,.016),Vector3(.108*s,.046,.151),TAPE,Vector3(-.39,0,0))
	for i in 4:
		g.box(Vector3(.298,.023,.022),Vector3(0,-.056-i*.04,.19+i*.004),trim)
		for j in range(-3,4):
			g.box(Vector3(.006,.023,.002),Vector3(j*.04,-.056-i*.04,.2015+i*.004),BAND)
	for j in [-1,0,1]:
		var a:=Vector3(.089*j,-.196,.215)
		g.box(Vector3(.078,.134,.055),a,LEATHER)
		g.box(Vector3(.072,.062,.068),a+Vector3(0,.039,.005),trim)
		g.box(Vector3(.023,.042,.01),a+Vector3(0,.008,.042),BAND)
	g.box(Vector3(.146,.039,.023),Vector3(0,.008,.1733),TAPE)
	g.box(Vector3(.06,.1,.05),Vector3(-.132,.018,.178),RADIO)
	for i in range(6):
		g.box(Vector3(.043,.004,.007),Vector3(-.132,.052-.01*i,.205),"65655a")
	g.cone(Vector3(-.137,.051,.17),Vector3(-.16,.19,.099),.0085,RADIO)
	if who=="vega":
		g.box(Vector3(.042,.04,.014),Vector3(.122,-.054,.216),"eadaba")
		for m:float in [1.,-1.]:g.box(Vector3(.029,.008,.009),Vector3(.122,-.054,.224),"833727",Vector3(0,0,m*PI*.25))
	g.build(on)
	Props.ink(on,"TANG" if who=="me" else who.to_upper(),Vector3(0,.009,.186),"232921",.025)


static func _timepiece(on:Node3D) -> void:
	var p:=Props.new()
	var wrist:=Vector3(.02589,-.263322,.05821)
	p.cone(wrist*.824,wrist*.965,.048,PLATE,.93,20)
	var at:=wrist*.899+Vector3(.046,.0,.0)
	p.box(Vector3(.015,.049,.043),at,BAND,Vector3(-.206,.0,.064))
	p.box(Vector3(.004,.036,.033),at+Vector3.RIGHT*.008,"74888b",Vector3(-.206,.0,.064))
	for z:float in [-.019,.019]:
		p.cone(at+Vector3(.004,.012,z),at+Vector3(.009,.012,z),.003,LEATHER)
	p.build(on)


static func _wristwatch(on:Node3D) -> void:
	var p:=Props.new()
	var at:=Vector3(.02589,-.263322,.05821)*1.13
	p.disc(at,.0325,.0034,BAND,Vector3(-.206,.0,.064))
	p.box(Vector3(.006,.03,.028),at+Vector3(.035,.0,.0),PLATE,Vector3(-.206,.0,.064))
	p.box(Vector3(.0016,.022,.02),at+Vector3(.0385,.0,.0),"74888b",Vector3(-.206,.0,.064))
	p.build(on)


static func rear_belt(on:Node3D) -> void:
	var p:=Props.new()
	var path:=[Vector3(-.172,1.36,-1.401),Vector3(-.142,1.30,-1.135),Vector3(.056,1.16,-1.023),Vector3(.182,1.014,-1.04),Vector3(.219,.965,-1.153),Vector3(.22,.94,-1.359)]
	for i in range(path.size()-1):
		var a:Vector3=path[i]
		var b:Vector3=path[i+1]
		p.bar(a,b,.061,.009,"191d20")
		var d:Vector3=(b-a).normalized()
		var cross:=d.cross(Vector3.BACK).normalized()
		var front:=cross.cross(d)
		for s:float in [-1.,1.]:
			var x:=.021*s*cross+front*.005
			p.bar(a+x*1.32,b+x*1.32,.002,.002,"404144")
			for j in floori(a.distance_to(b)/.012):
				var stitch:=a+x+d*(.012*j)
				p.cone(stitch,stitch+d*.007,.0013,"f58024",1.,6)
	p.box(Vector3(.085,.054,.019),Vector3(.163,1.048,-1.017),"c2bda8",Vector3(.16,0,.61))
	p.box(Vector3(.059,.033,.018),Vector3(.163,1.047,-1.012),"161b1c",Vector3(.16,0,.61))
	p.build(on)



## Solve each hand around the thing it is holding. A rotated palm
## changes where the wrist must go. Re-evaluate it at the new bend.
static func hold(p:Node3D,side:String,centre:Vector3,axis:Vector3,pin:=false) -> float:
	var joint:=preload("res://people/v25/joints.gd")
	var local:Transform3D=p._world().affine_inverse()
	var target:=local*centre
	var shaft:Vector3=(local.basis*axis).normalized()
	var hand:Dictionary=p.Stock.facts.hands[side]
	var s:Skeleton3D=p._bones
	var a:=s.find_bone(side+" UpperArm")
	var b:=s.find_bone(side+" Forearm")
	var w:=s.find_bone(side+" Hand")
	var base:=s.get_bone_global_pose(a).origin
	var upper:=s.get_bone_rest(b).origin
	var lower:=s.get_bone_rest(w).origin
	var pole:=Vector3(.52 if side=="L" else -.52,-.76,-.51)
	var request:Vector3=target-s.get_bone_global_pose(w).basis*hand.palm
	var twist:=Basis.IDENTITY
	var bone:Array
	for j in range(7):
		bone=p.Fight._limb(base,request,upper,lower,pole,Vector3.FORWARD)
		twist=joint.hold(bone[1],hand.own,shaft,pin)
		request=target-twist*hand.palm
	var clav:=s.get_bone_global_pose(s.get_bone_parent(a)).basis.orthonormalized()
	s.set_bone_pose_rotation(a,(clav.inverse()*bone[0]).get_rotation_quaternion())
	s.set_bone_pose_rotation(b,(bone[0].inverse()*bone[1]).get_rotation_quaternion())
	s.set_bone_pose_rotation(w,(bone[1].inverse()*twist).get_rotation_quaternion())
	return centre.distance_to(p._world()*p._hand(side).origin)



static var _linen: ArrayMesh


## Zhou has redressed his forehead by the time he gets up. Clip short
## hair to his own scalp, then wrap two crossing strips over the wound.
static func _clean_dressing(p:Node3D, head:Node3D) -> void:
	if not _linen:
		var mesh:=Props.new()
		var skin:Skin=p._flow.body.skin
		var local:=skin.get_bind_pose(6)
		var a:Array=p._v25_head.surface_get_arrays(0)
		var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var tris:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		var added:={}
		var rng:=RandomNumberGenerator.new()
		rng.seed=92
		for i in verts.size():
			var v:=local*verts[i]
			if v.y<.025: continue
			var border:=.046+.062*smoothstep(-.041,.015,v.z)+.040*smoothstep(.04,.079,v.z)
			# Sideburn and the short curve along the ear.
			border-=.029*(1.-smoothstep(.004,.019,absf(v.z-.042)))
			border+=.009*maxf(.0,-v.x)*10.
			var length:=v.y-border
			if length<-.013: continue
			var blending:=smoothstep(-.01,.026,length)
			var fade:=smoothstep(.11,.206,v.y)
			var shift:=lerpf(-.004,.0055+.009*fade,blending)
			var normal:Vector3=local.basis*normals[i]
			var groom:=(v.x+.129*(v.y-.1))*.5+v.z*.047
			var lock:=sin(groom*726.)*.56+sin(groom*1398.+.8)*.32
			var noise:=rng.randf_range(-.44,.46)
			var pt:=v+normal*(shift+.0008*(noise+lock))
			added[i]=mesh._points.size()
			mesh._points.append(pt)
			mesh._normals.append((normal+Vector3((noise+lock)*.181,0,noise*.18)).normalized())
			var tint:=Color("211913").lerp(Color("483528"),clampf(.25+.25*(noise+lock)+.26*fade,.0,1.))
			mesh._colours.append(tint.srgb_to_linear())
		for i in range(0,tris.size(),3):
			if not (added.has(tris[i]) and added.has(tris[i+1]) and added.has(tris[i+2])): continue
			for j in 3: mesh._indices.append(added[tris[i+j]])
		for k in 3: _wrap_strip(mesh,k)
		mesh.oval(Vector3(-.079,.12,.001),Vector3(.0095,.019,.014),"c7b794",Vector3(.66,.15,.28))
		mesh.bar(Vector3(-.084,.113,.0),Vector3(-.082,.073,-.032),.016,.004,"dfcfad",Vector3.LEFT)
		mesh.bar(Vector3(-.082,.116,.002),Vector3(-.084,.085,-.041),.012,.005,"cdbf9d",Vector3.LEFT)
		_linen=mesh.mesh()
		_linen.surface_get_material(0).cull_mode=BaseMaterial3D.CULL_DISABLED
	var made:=MeshInstance3D.new()
	made.mesh=_linen
	head.add_child(made)


static func _wrap_strip(mesh:RefCounted, layer:int) -> void:
	var base:int=mesh._points.size()
	for i in 65:
		var phi:=TAU*i/64.
		var c:=cos(phi)
		var s:=sin(phi)
		var n:=Vector3(s,.0,c).normalized()
		var tilt:float=[.004,-.009,.002][layer]
		var h:=.126+.019*c+tilt*s+.004*sin(2.*phi+.39*layer)+(layer-1)*.0075
		var edge:=.001*sin(5.*phi+.86*layer)
		var thickness:=.00125*layer
		for row in 7:
			var f:=row/6.
			var y:=h+edge+lerpf(-.014,.014,f)
			var tension:=.00063*sin(f*PI)+thickness
			var at:=Vector3(s*(.082+tension),y,.016+c*(.103+tension))
			var fold:=sin(f*PI*3.+2.*edge+.24*c)
			mesh._points.append(at+n*(.00041*fold))
			mesh._normals.append((n+Vector3.UP*(f-.5+.12*fold)).normalized())
			var dye:=Color("e2d1af").darkened(.035*layer+.03*fold+(.12 if row==0 else .0))
			dye=dye.lerp(Color("97422d"),.24*(1.-smoothstep(.002,.019,absf(phi-5.62)))*(1.-absf(.5-f)))
			mesh._colours.append(dye.srgb_to_linear())
			if row==6 or i==64: continue
			var k:=base+i*7+row
			for tri: int in [k,k+1,k+7,k+7,k+1,k+8]:mesh._indices.append(tri)

