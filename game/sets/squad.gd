extends RefCounted
## Wardrobe for the convoy and its survivors. The head, vest and wrist move with
## the underlying skeleton.
const Props := preload("res://game/sets/props.gd")
const Tailor := preload("res://people/v25/tailor.gd")
const Mobile := preload("res://game/mobile.gd")
## Whose face each of them has is written down once, in people/v32/cast.gd.
const Performers := preload("res://people/v32/cast.gd")
const CAST := {"me":"lead","dolan":Performers.SQUAD.dolan,"pike":Performers.SQUAD.pike,"owens":Performers.SQUAD.owens}
const TRIM := {"me":"787757","vega":"94805f","pike":"7f7857","dolan":"6d6349","owens":"958461"}
const CLOTH := {"me":"969271","vega":"b8a47c","pike":"9d926e","dolan":"8a7c5f","owens":"b8a377"}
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
	# shapes. Use the actual fitted silhouette for the lead on desktop;
	# on phones keep the lightweight _far shadow proxy to avoid 10+ shadow draws.
	if not Mobile.on():
		p._far.hide()
		for m:MeshInstance3D in p._near:
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON


static func dress(p: Node3D, who: String, sleeping:=false, watch:=true, clock:="0504") -> void:
	if sleeping:
		p.outfit="townsman"
		p.fit_market_actor(CAST[who],"")
		if p._groom:
			_clean_dressing(p,_link(p,"Head"))
			p._groom.material_override.set_shader_parameter("wrapped", true)
		else:
			_bandage(_link(p,"Head"))
		_collar(_link(p,"Neck"),Color("b9a882"),who=="me")
		if who=="me":_timepiece(_link(p,"L Forearm"),clock,true)
		return
	if who in CAST: p.fit_market_actor(CAST[who], "")
	else: p.wear_own(Performers.SQUAD[who])
	var kit: Dictionary=p._look_
	kit.gear=[]
	kit.main=Color(CLOTH[who])
	kit.sash=Color("6f654a")
	kit.shoe=Color("42382a")
	kit.legs=Color(CLOTH[who]).darkened(.092)
	kit.under=Color("75694c")
	kit.extra=Color("615c43")
	kit.trim=Color(TRIM[who])
	kit.band=Color("6b6147")
	p._put_on()
	if p._groom: p._groom.hide() # Helmet and ear seals enclose the crown.
	# What the ear seals leave of the others' own hair, at the temples and the nape.
	elif p._v25_body and Performers.HAIR.has(p._v25_body.get_meta("actor")): p._show_nape()
	cuffs(p,false)
	var mobile := Mobile.on()
	if not mobile:
		for m:MeshInstance3D in p._near:
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	elif p._far:
		p._far.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p._far.hide()
	if who=="vega" and p.cast_mesh:
		var plait:MeshInstance3D=p._put(_braid(p.Stock.mesh("gear_f_plait")),p.Stock.cloth)
		plait.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if mobile else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		p._near.append(plait)
	# Helmet is off once he wakes. A wrap replaces it while the wound closes.
	var cap:=_link(p,"Head")
	_comms(cap,who)
	var spine:=_link(p,"Spine2")
	_kit(spine,who)
	var neck:=_link(p,"Neck")
	_collar(neck,Color({"me":"8b7d5c","vega":"7d6e52","pike":"7c7355","dolan":"6f6650","owens":"9a865f"}[who]),who in ["me","dolan"])
	var arm:Node3D = null
	if who=="me" and watch:
		arm = _link(p,"L Forearm")
		_timepiece(arm,clock)
	if mobile:
		for sock:Node3D in [cap, spine, neck, arm]:
			if sock == null: continue
			for gi in sock.find_children("*", "GeometryInstance3D", true, false):
				(gi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static var _tail:ArrayMesh
## Vega's braid from the rim of the helmet down, out over the collar and into
## the vest. What is above the rim would come through the shell.
static func _braid(whole:ArrayMesh) -> ArrayMesh:
	if _tail:return _tail
	var a:=whole.surface_get_arrays(0)
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var all:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var kept:=PackedInt32Array()
	for i in range(0,all.size(),3):
		if maxf(v[all[i]].y,maxf(v[all[i+1]].y,v[all[i+2]].y))>1.596:continue
		for j in 3:kept.append(all[i+j])
	a[Mesh.ARRAY_INDEX]=kept
	_tail=ArrayMesh.new()
	_tail.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return _tail


## Keep the medic's chin out of the collar as she checks the GPS.
## A rolled cuff exposes the fingers around the bowl and at Tang's pulse.
## Sleeves `pushed` up to the middle of the forearm: Lan has come from the
## field, and her hand has to be seen at the collar of a man on his back.
## `stop` is where on the forearm they end, and `down` where they end once they
## are pulled down again (the blend shape "down").
static func cuffs(p:Node3D,rolled:bool,pushed:=false,room:=.055,stop:=.58,down:=.0,least:=.042) -> void:
	var coat:MeshInstance3D=p._near[0]
	var a:=coat.mesh.surface_get_arrays(0)
	var longer:=coat.mesh.surface_get_arrays(0) if down>.0 else []
	if pushed:
		for s:String in ["L","R"]:
			var arm:=_arm_of(p,coat.skin,s)
			Tailor.gather(a,arm[0],arm[1],arm[2],stop,room+.015,room,least)
			if down>.0:Tailor.gather(longer,arm[0],arm[1],arm[2],down,room+.015,room,least)
		if not p._v25_body:
			for m:MeshInstance3D in p._near:
				if m.mesh!=p.Stock.mesh("hands_"+p._me.sex):continue
				var skin:=m.mesh.surface_get_arrays(0)
				for s:String in ["L","R"]:
					var arm:=_arm_of(p,m.skin,s)
					Tailor.skin_up(skin,arm[0],arm[1],signf(arm[1].x))
				m.mesh=_remade(skin)
	elif not rolled:
		# The end of a uniform sleeve lies at the wrist, not over the hand.
		for s:String in ["L","R"]:
			var arm:=_arm_of(p,coat.skin,s)
			Tailor.gather(a,arm[0],arm[1],arm[2],.84,.058,.048,.044)
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var dye:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	for i in (0 if pushed else v.size()):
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
	coat.mesh=_remade(a,longer)


## Elbow, wrist, and the upper arm, forearm, sleeve and cuff by their number in `bind`.
static func _arm_of(p:Node3D,bind:Skin,side:String) -> Array:
	var at:={}
	for i in bind.get_bind_count():at[bind.get_bind_bone(i) if bind.get_bind_bone(i)>=0 else p._bones.find_bone(bind.get_bind_name(i))]=[i,bind.get_bind_pose(i).affine_inverse().origin]
	var row:=[]
	for part:String in [side+" UpperArm",side+" Forearm","Sleeve "+side,"Cuff "+side]:row.append(at[p._bones.find_bone(part)])
	return [row[1][1],at[p._bones.find_bone(side+" Hand")][1],row.map(func(r:Array)->int:return r[0])]


static func _remade(a:Array,longer:=[]) -> ArrayMesh:
	var made:=ArrayMesh.new()
	made.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var shapes:=[]
	if not longer.is_empty():
		made.add_blend_shape("down")
		var to:=[]
		to.resize(Mesh.ARRAY_MAX)
		for k:int in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT]:to[k]=longer[k]
		shapes=[to]
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,shapes)
	return made


## The man on the wall holds up his bow in front of the lens: the end of his
## sleeve goes back under the guard on his forearm.
static func tuck(p:Node3D) -> void:
	var coat:MeshInstance3D=p._near[0]
	var a:=coat.mesh.surface_get_arrays(0)
	for s:String in ["L","R"]:
		var arm:=_arm_of(p,coat.skin,s)
		Tailor.tuck(a,arm[0],arm[1],arm[2],16,.90,.040)
	coat.mesh=_remade(a)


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


## The shell of a high-cut helmet, in the frame of the head. `round_` is the
## bearing from the brow, `down` runs from 0 at the crown to 1 at the rim.
static func _shell_at(round_:float,down:float,out:=.0) -> Vector3:
	var side:=absf(wrapf(round_,-PI,PI))
	# Level over the brow, cut away above the ears, low on the nape.
	var rim:=lerpf(.121,.150,smoothstep(.75,1.30,side))
	rim=lerpf(rim,.074,smoothstep(1.95,2.55,side))
	var middle:=.142
	var top:=.121+out
	var y:=lerpf(middle+top,rim-out*.4,1.-pow(1.-down,1.75) if down<1. else 1.)
	var up:=clampf((y-middle)/top,-1.,1.)
	# Straight walls under the widest part, and a small flare at the edge.
	var wide:=sqrt(maxf(0.,1.-up*up)) if up>0. else 1.-.10*up*up
	wide+=.012*smoothstep(.90,1.,down)
	var rx:=.1175+out
	var rz:=(.134 if cos(round_)>0. else .139)+out
	return Vector3(sin(round_)*rx*wide,y,-.006+cos(round_)*rz*wide)


static func _shell_out(round_:float,down:float) -> Vector3:
	var e:=.012
	var d:=clampf(down,.02,.98)
	var across:=_shell_at(round_+e,d)-_shell_at(round_-e,d)
	var along:=_shell_at(round_,d+e)-_shell_at(round_,d-e)
	return along.cross(across).normalized()


## A strip laid on the shell from one bearing and height to another.
static func _laid(g:Props,from:Vector2,to:Vector2,width:float,high:float,tint:String,steps:=8) -> void:
	for i in steps:
		var a:=from.lerp(to,i/float(steps))
		var b:=from.lerp(to,(i+1.)/steps)
		g.bar(_shell_at(a.x,a.y,high*.5),_shell_at(b.x,b.y,high*.5),width,high,tint,_shell_out((a.x+b.x)*.5,(a.y+b.y)*.5))


static func _helmet(g:Props,cover:String,who:String) -> void:
	g.of="camo"
	var rows:=26
	var sides:=64
	var start:int=g._points.size()
	for i in sides+1:
		var phi:=TAU*i/sides
		for j in rows+1:
			var t:=j/float(rows)
			# The cover is drawn over the shell in gores, and puckers at its cord.
			var seam:=pow(absf(sin(phi*2.5)),26.)
			var pucker:=.0007*sin(phi*31.)*smoothstep(.72,1.,t)+.0006*sin(phi*7.+t*9.)
			var at:=_shell_at(phi,maxf(t,.012),.0025+pucker-.0011*seam*smoothstep(.1,.3,t))
			g.point(at,(_shell_out(phi,t)+Vector3(sin(phi*31.),0,cos(phi*31.))*.10*smoothstep(.72,1.,t)).normalized() if j>0 else Vector3.UP,Color(cover).darkened(.16*seam))
			if i==sides or j==rows:continue
			var k:=start+i*(rows+1)+j
			for n:int in [k,k+1,k+rows+1,k+rows+1,k+1,k+rows+2]:g._indices.append(n)
	# The rim is as thick as a thumb, bound in rubber, dark inside.
	g.of="rubber"
	for i in sides:
		var a:=_shell_at(TAU*i/sides,1.,.0005)
		var b:=_shell_at(TAU*(i+1)/sides,1.,.0005)
		g.cone(a,b,.0052,"24241f",1.,8)
	g.of="cloth"
	start=g._points.size()
	for i in sides+1:
		var phi:=TAU*i/sides
		for j in 6:
			g.point(_shell_at(phi,1.-j*.12,-.0085),-_shell_out(phi,1.-j*.12),Color("201f1b"))
			if i==sides or j==5:continue
			var k:=start+i*6+j
			for n:int in [k,k+1,k+6,k+6,k+1,k+7]:g._indices.append(n)
	# Hook-and-loop at the crown and flanks, and a cord round the whole.
	g.of="web"
	_laid(g,Vector2(PI,.30),Vector2(PI,.62),.058,.0032,TAPE if who=="owens" else "4a4b3a",5)
	for s:float in [-1.,1.]:_laid(g,Vector2(s*.95,.44),Vector2(s*1.5,.44),.040,.0032,"47483a",5)
	for i in 30:
		var phi:=TAU*i/30.
		g.cone(_shell_at(phi,.80,.0055),_shell_at(phi+TAU/30.,.80,.0055),.0021,"1f211c",1.,6)
	# The bracket for goggles, screwed over the brow.
	g.of="moulded"
	var front:=_shell_out(0.,.66)
	var face:=Basis(Vector3.RIGHT,front.cross(Vector3.RIGHT).normalized(),front)
	var bolt:=_shell_at(0.,.66,.006)
	for piece:Array in [[Vector3(.054,.046,.010),Vector3.ZERO,PLATE],[Vector3(.034,.054,.012),Vector3(0,.001,.004),"2c302c"],[Vector3(.021,.026,.012),Vector3(0,-.003,.011),"15181a"]]:
		var block:=BoxMesh.new()
		block.size=piece[0]
		g._append(block,bolt+face*piece[1],piece[2],face)
	g.of="bare"
	for sx:float in [-1.,1.]:
		for sy:float in [-1.,1.]:
			var at:=bolt+face*Vector3(sx*.020,sy*.017,.005)
			g.cone(at,at+front*.0024,.0034,"77766c",1.,8)
	# Rails above the ears, with their slots.
	for s:float in [-1.,1.]:
		g.of="moulded"
		_laid(g,Vector2(s*.92,.86),Vector2(s*2.02,.86),.021,.010,"23261f",9)
		_laid(g,Vector2(s*1.0,.83),Vector2(s*1.94,.83),.004,.0135,"3a3d33",9)
		g.of="bare"
		for i in 4:
			var phi:float=s*(1.04+i*.29)
			var at:=_shell_at(phi,.90,.0095)
			g.cone(at,at+_shell_out(phi,.90)*.002,.0030,"6b6a60",1.,8)
	# A lamp on the crown, the battery at the back.
	g.of="moulded"
	var nape:=_shell_out(PI,.72)
	var rear:=Basis(Vector3.LEFT,nape.cross(Vector3.LEFT).normalized(),nape)
	var pack:=BoxMesh.new()
	pack.size=Vector3(.062,.036,.022)
	g._append(pack,_shell_at(PI,.72,.012),"34372d",rear)
	g.oval(_shell_at(PI,.16,.010),Vector3(.021,.011,.030),"3f4236",Vector3(-.12,0,0),16)
	if who in ["owens","dolan"]:_eyewear(g)


## Dust goggles pushed up over the cover.
static func _eyewear(g:Props) -> void:
	g.of="web"
	for i in 32:
		var a:=.52+(TAU-1.04)*i/32.
		var b:=.52+(TAU-1.04)*(i+1)/32.
		g.bar(_shell_at(a,.60,.0055),_shell_at(b,.60,.0055),.021,.0026,"3b3a30",_shell_out(a,.6))
	for piece:Array in [["rubber",.0135,.034,"1d1d1a"],["screen",.0195,.026,"3a2614"]]:
		g.of=piece[0]
		var start:int=g._points.size()
		for i in 25:
			var phi:=lerpf(-.60,.60,i/24.)
			var mid:=_shell_at(phi,.60,piece[1])
			var n:=_shell_out(phi,.60)
			var up:=n.cross(Vector3(cos(phi),0,-sin(phi))).normalized()
			if up.y<0.:up=-up
			var h:float=piece[2]*pow(maxf(.0,1.-pow(absf(phi)/.63,4.)),.5)*(1.-.32*exp(-pow(phi/.10,2.))*.5)
			for j in 7:
				var v:=lerpf(-1.,1.,j/6.)
				g.point(mid+up*h*v-n*.012*v*v*(1. if piece[0]=="rubber" else .5),(n+up*v*.5).normalized(),Color(piece[3]))
				if i==24 or j==6:continue
				var k:=start+i*7+j
				for t:int in [k,k+1,k+7,k+7,k+1,k+8]:g._indices.append(t)


static func _comms(on:Node3D,who:String) -> void:
	var g:=Props.new()
	g.dusty=.30
	var outer:String={"me":"959471","pike":"9f916c","dolan":"988966","owens":"c3aa78","vega":"b39b6d"}[who]
	_helmet(g,outer,who)
	for s:float in [-1.,1.]:
		# Sealed cups on a wire, a foam ring against the skin.
		var tip:=Basis(Vector3.BACK,-s*PI*.5)*Basis(Vector3.UP,0.)
		g.of="rubber"
		g.oval(Vector3(.092*s,.094,.004),Vector3(.018,.047,.038),"191a18",Vector3.ZERO,24)
		g.of="moulded"
		g.lathe([[.036,-.012],[.0415,-.006],[.0425,.006],[.039,.017],[.030,.0235],[.012,.0255],[.0,.0255]],Vector3(.104*s,.094,.004),"4d4c3c" if who!="owens" else "7c6e50",tip,28)
		g.lathe([[.021,.024],[.022,.027],[.017,.0285],[.0,.0285]],Vector3(.104*s,.094,.004),"2e3029",tip,24)
		g.of="bare"
		g.cone(Vector3(.121*s,.128,.018),_shell_at(s*1.35,.88,.014),.0019,"85847a",1.,8)
		g.cone(Vector3(.121*s,.128,-.010),_shell_at(s*1.62,.88,.014),.0019,"85847a",1.,8)
		# Chin strap in two legs, a sliding buckle and the cup under the chin.
		g.of="web"
		g.bar(_shell_at(s*1.0,.98,-.004),Vector3(.081*s,.036,.056),.0125,.0022,"5b5642",Vector3(s,0,.2))
		g.bar(_shell_at(s*2.15,.98,-.004),Vector3(.081*s,.036,.056),.0125,.0022,"5b5642",Vector3(s,0,-.2))
		g.bar(Vector3(.081*s,.037,.056),Vector3(.040*s,-.012,.086),.0145,.0026,"5b5642",Vector3(s*.7,-.3,.6))
		g.of="moulded"
		g.box(Vector3(.006,.017,.021),Vector3(.080*s,.034,.057),"1b1c19",Vector3(0,s*-.5,0))
	g.of="cloth"
	g.oval(Vector3(0,-.017,.088),Vector3(.041,.009,.016),"3b392d",Vector3(.25,0,0),16)
	# The boom, bent wire in a sleeve, and a foam ball on the microphone.
	g.of="moulded"
	var way:=[Vector3(.122,.082,.018),Vector3(.120,.064,.052),Vector3(.103,.050,.088),Vector3(.076,.043,.116),Vector3(.050,.041,.131)]
	for i in way.size()-1:g.cone(way[i],way[i+1],.0025,"1c1d1b",1.,8)
	g.lathe([[.009,-.006],[.0105,0],[.009,.006]],Vector3(.121,.082,.018),"2a2b27",Basis(Vector3.BACK,-PI*.5),14)
	g.of="cloth"
	g.oval(Vector3(.043,.041,.134),Vector3(.0125,.0085,.0085),"171816",Vector3(0,.5,0),14)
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


## Where Pike's carabiner hangs, from the middle of his chest.
const CLIP := Vector3(.099,-.082,.248)
## Where the clasps of the shoulder straps are, from the middle of the chest.
const CLASP := Vector3(.088,-.018,.206)


## A side-release clasp, shut: the box, the two prongs that stand out at its
## flanks, and the tongue with its slots, on the strap it closes.
static func _clasp(g:Props,at:Vector3,axes:Basis) -> void:
	var tilt:=axes.get_euler()
	g.of="web"
	g.box(Vector3(.027,.072,.003),at-axes.z*.004,"575440",tilt)
	g.box(Vector3(.027,.010,.007),at+axes*Vector3(0,.036,0),"4c4937",tilt)
	g.of="moulded"
	g.box(Vector3(.034,.026,.011),at+axes*Vector3(0,-.007,0),"20231f",tilt)
	g.box(Vector3(.026,.016,.013),at+axes*Vector3(0,-.007,.0005),"2f332d",tilt)
	g.box(Vector3(.034,.013,.009),at+axes*Vector3(0,.018,0),"262a25",tilt)
	g.box(Vector3(.024,.0032,.0105),at+axes*Vector3(0,.0215,0),"0f110f",tilt)
	for s:float in [-1.,1.]:
		g.box(Vector3(.0052,.021,.0085),at+axes*Vector3(.0178*s,.000,0),"3a3f37",Basis(axes*Basis(Vector3.BACK,.16*s)).get_euler())
		g.oval(at+axes*Vector3(.0192*s,.004,0),Vector3(.0030,.0058,.0045),"4b5047",tilt,8)


static func _kit(on:Node3D,who:String) -> void:
	var g:=Props.new()
	g.dusty=.30
	var trim:String=TRIM[who]
	var width:=.145 if who=="vega" else .158
	var body:String={"me":"808061","pike":"8d8466","dolan":"837857","owens":"a89467","vega":"998661"}[who]
	var tilt:=Vector3(-.11,0,0)
	# The plate in its bag: padded, narrower at the shoulders.
	g.of="camo"
	g.oval(Vector3(0,-.085,.116),Vector3(width,.150,.058),body,tilt,28)
	g.box(Vector3(width*1.86,.250,.090),Vector3(0,-.088,.122),body,tilt)
	g.box(Vector3(width*1.40,.050,.082),Vector3(0,.052,.106),body,tilt)
	for s:float in [-1.,1.]:
		g.of="camo"
		g.bar(Vector3(.112*s,-.070,.166),Vector3(.098*s,.115,.058),.058,.022,body)
		g.bar(Vector3(.098*s,.115,.058),Vector3(.092*s,.093,-.13),.058,.019,body,Vector3.UP)
		g.of="web"
		g.bar(Vector3(.112*s,-.060,.180),Vector3(.099*s,.112,.071),.026,.0035,"4c4937")
		_clasp(g,Vector3(CLASP.x*s,CLASP.y,CLASP.z+(.024 if s>0. else 0.)),Basis(Vector3.RIGHT,-.50))
	# Rows of webbing, tacked down every inch and a half.
	for i in 4:
		g.of="web"
		g.box(Vector3(width*1.84,.022,.004),Vector3(0,-.050-i*.040,.1705+i*.0043),trim,tilt)
		g.of="cloth"
		for j in range(-3,4):
			g.box(Vector3(.0035,.024,.0022),Vector3(j*.038,-.050-i*.040,.1735+i*.0043),"2c2b22",tilt)
	# Three magazines under bungee, with their pull tabs.
	for j in [-1,0,1]:
		var a:=Vector3(.086*j,-.186,.207)
		g.of="camo"
		g.box(Vector3(.076,.118,.036),a,body,tilt)
		g.of="moulded"
		g.box(Vector3(.062,.040,.024),a+Vector3(0,.066,-.002),"23251f",tilt)
		g.box(Vector3(.066,.010,.028),a+Vector3(0,.088,-.004),"2d2f28",tilt)
		g.of="web"
		g.box(Vector3(.018,.110,.003),a+Vector3(0,.012,.020),"4c4937",tilt)
		g.oval(a+Vector3(0,.092,.012),Vector3(.010,.013,.004),"37352a",tilt,10)
	g.of="web"
	g.box(Vector3(.132,.032,.004),Vector3(0,.008,.1655),TAPE,tilt)
	# The radio in its pouch: keypad, knobs and a whip folded back.
	g.of="camo"
	g.box(Vector3(.062,.078,.044),Vector3(-.132,.000,.172),body)
	g.of="moulded"
	g.box(Vector3(.052,.064,.034),Vector3(-.132,.052,.174),RADIO)
	for i in 3:
		for j in 3:g.box(Vector3(.009,.006,.004),Vector3(-.145+.013*j,.068-.011*i,.192),"6c6d62")
	for x:float in [-.148,-.118]:g.cone(Vector3(x,.084,.172),Vector3(x,.097,.172),.0068,"151714",.9,12)
	g.of="rubber"
	g.cone(Vector3(-.134,.084,.166),Vector3(-.158,.205,.095),.0058,"161815",.7,10)
	if who=="vega":
		g.of="cloth"
		g.box(Vector3(.052,.050,.006),Vector3(.108,-.052,.182),"d9ccae",tilt)
		for m:Vector3 in [Vector3(.034,.010,.004),Vector3(.010,.034,.004)]:g.box(m,Vector3(.108,-.052,.186),"7c2b22",tilt)
	if who=="pike":
		# His carabiner, on the third row of webbing by a loop of tape.
		var hung:=Transform3D(Basis(Vector3.RIGHT,-.09),CLIP)
		preload("res://game/sets/token.gd").clip(g,hung)
		g.of="web"
		g.box(Vector3(.024,.030,.0035),hung*Vector3(0,.0525,.0062),"4c4937",Vector3(-.09,0,0))
		g.box(Vector3(.024,.0035,.024),hung*Vector3(0,.066,-.006),"4c4937",Vector3(-.09,0,0))
	g.build(on)
	Props.ink(on,"TANG" if who=="me" else who.to_upper(),Vector3(0,.0085,.1695),"232921",.0225,tilt)


## His watch: its face is lit, and it is the only light of that colour in the
## valley. In the truck it says what the clock there says, 17:12, and in the
## field 05:04. `bare` is on the skin, under a borrowed sleeve, not over his own cuff.
static func _timepiece(on:Node3D,clock:String,bare:=false) -> void:
	var all:=Node3D.new()
	all.name="Watch"
	on.add_child(all)
	on=all
	var p:=Props.new()
	p.of="moulded"
	p.dusty=.15
	var wrist:=Vector3(.02589,-.263322,.05821)
	var at:=wrist*.899+Vector3(.046,.0,.0)
	if bare:
		at=wrist*.93+Vector3(.0365,.0,.0)
		p.lathe([[.0350,-.0105],[.0368,-.009],[.0368,.009],[.0350,.0105]],wrist*.93,BAND,Basis(Quaternion(Vector3.UP,-wrist.normalized())),28)
	else:p.cone(wrist*.824,wrist*.965,.048,PLATE,.93,20)
	p.box(Vector3(.010 if bare else .015,.049,.043),at,BAND,Vector3(-.206,.0,.064))
	p.of="screen"
	p.box(Vector3(.004,.040,.036),at+Vector3.RIGHT*(.0045 if bare else .007),"0a0e10",Vector3(-.206,.0,.064))
	p.of="moulded"
	for z:float in [-.019,.019]:
		p.cone(at+Vector3(.004,.012,z),at+Vector3(.007 if bare else .009,.012,z),.003,LEATHER)
	p.build(on)
	if not _dials.has(clock):_dials[clock]=_lit_dial(clock)
	var face:=MeshInstance3D.new()
	face.mesh=_dials[clock]
	face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# What runs along the arm is read across: from the elbow to the hand.
	face.transform=Transform3D(Basis.from_euler(Vector3(-.206,.0,.064))*Basis(Vector3.DOWN,Vector3.FORWARD,Vector3.RIGHT),at+Vector3.RIGHT*(.0070 if bare else .0095))
	on.add_child(face)


static var _dials:={}


## Four figures and a ring, in light.
static func _lit_dial(clock:String) -> QuadMesh:
	var on:=Image.create(96,84,true,Image.FORMAT_RGB8)
	on.fill(Color("05090b"))
	var glow:=Color("8fe9ff")
	# Seven bars to a figure, by which of them are lit.
	var bars:=[Rect2i(2,0,10,3),Rect2i(11,2,3,11),Rect2i(11,15,3,11),Rect2i(2,25,10,3),Rect2i(0,15,3,11),Rect2i(0,2,3,11),Rect2i(2,12,10,3)]
	var figures:={"0":[0,1,2,3,4,5],"1":[1,2],"2":[0,1,3,4,6],"4":[1,2,5,6],"5":[0,2,3,5,6],"7":[0,1,2]}
	for k in 4:
		for i:int in figures[clock[k]]:on.fill_rect(Rect2i(bars[i].position+Vector2i([12,30,54,72][k],20),bars[i].size),glow)
	for y:int in [28,38]:on.fill_rect(Rect2i(47,y,3,3),glow)
	on.fill_rect(Rect2i(12,60,46,4),Color("4fd08a"))
	on.fill_rect(Rect2i(58,60,28,4),Color("16352a"))
	on.generate_mipmaps()
	var look:=StandardMaterial3D.new()
	look.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_texture=ImageTexture.create_from_image(on)
	look.albedo_color=Color(2.1,2.1,2.1)
	var face:=QuadMesh.new()
	face.size=Vector2(.040,.035)
	face.material=look
	return face


static func _wristwatch(on:Node3D) -> void:
	var p:=Props.new()
	var at:=Vector3(.02589,-.263322,.05821)*1.13
	p.disc(at,.0325,.0034,BAND,Vector3(-.206,.0,.064))
	p.box(Vector3(.006,.03,.028),at+Vector3(.035,.0,.0),PLATE,Vector3(-.206,.0,.064))
	p.box(Vector3(.0016,.022,.02),at+Vector3(.0385,.0,.0),"74888b",Vector3(-.206,.0,.064))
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
	var wrist:Quaternion=(bone[1].inverse()*twist).get_rotation_quaternion()
	var part:=preload("res://game/sets/hands.gd").share(p,side,wrist)
	s.set_bone_pose_rotation(a,(clav.inverse()*bone[0]).get_rotation_quaternion())
	s.set_bone_pose_rotation(b,(bone[0].inverse()*bone[1]).get_rotation_quaternion()*part)
	s.set_bone_pose_rotation(w,part.inverse()*wrist)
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

