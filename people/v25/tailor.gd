extends RefCounted
## Keep the same period fabrics as the district. The protagonist wears a
## shorter work jacket and bound trousers so the two legs and the lifted
## heel are readable at distance. His madder sash marks the pelvis.
static func dress(who,palette:Dictionary) -> void:
	if who.outfit!="townsman":return
	var actor:String=who._v25_body.get_meta("actor")
	if actor=="lead":
		palette.merge({
			"dress":"labour", "main":Color("41698a"), "trim":Color("172734"),
			"under":Color("e1ceaa"), "legs":Color("29394a"), "shoe":Color("221c1c"),
			"sash":Color("b04431"), "band":Color("922f26"),"hat":Color("372428"),
			"extra":Color("503732"), "worn":.246, "dirt":.122
		},true)
	else:
		# The fabric colour and trim still come from Veil's seeded wardrobe.
		if actor in ["p095","p024"]:
			palette.dress="labour"
			palette.sash=Color("4e3426") if actor=="p095" else Color("bc9068")
			palette.legs=Color("5b4638") if actor=="p095" else Color("544c41")
		elif actor=="p028":palette.dress="padded"
		else:palette.dress="towns"
		# The dark-blue hue belongs to the lead. Keep the other
		# silhouettes distinct in both sunlight and the shade of a shop.
		if actor=="p024":
			palette.main=Color("733e3b") if who.seed%2 else Color("674046")
			palette.trim=Color("392930")
		if actor=="p071":
			palette.main=Color("61765e") if who.seed%2 else Color("646b63")
			palette.legs=Color("343531")
		elif actor=="p028":
			palette.main=Color("414c4d")
			palette.legs=Color("40362e")
		elif palette.main.b>palette.main.r*1.06 and palette.main.r>.18:
			palette.main=Color("7b5245") if who.seed%2 else Color("5c6154")

# Shorten the two long market coats in bind space. In a wide stance
# their original hems form a sheet joining both knees. Keep the open
# padded vest and dyed outer cloth over independent bound trousers.
static var short := {}
static var _leggings: ArrayMesh


# These ankle-length robes were modelled with only the slippers beneath
# the hem. Keep bound leggings under both robes as the skirt lifts over
# a step, saddle or kick. They use the stock cloth skin and shoe dyes.
static func under_robe(work:ArrayMesh) -> ArrayMesh:
	if _leggings: return _leggings
	var a:=work.surface_get_arrays(0)
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var dye:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var triangles:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var keep:=PackedInt32Array()
	for i in range(0, triangles.size(), 3):
		var n:=triangles[i]
		if roundi(dye[n].x) not in [1,4] or v[n].y>.92: continue
		keep.append(n)
		keep.append(triangles[i+1])
		keep.append(triangles[i+2])
	for i in v.size():
		var pt:=v[i]
		var t:=.23+.21*smoothstep(.07,.21,pt.y)
		pt.x=lerpf(pt.x,signf(pt.x)*.092,t)
		pt.z=lerpf(pt.z,.039,t)
		if roundi(dye[i].x)==1: dye[i].x=4.
		v[i]=pt
	a[Mesh.ARRAY_TEX_UV2]=dye
	a[Mesh.ARRAY_INDEX]=keep
	a[Mesh.ARRAY_VERTEX]=v
	_leggings=ArrayMesh.new()
	_leggings.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	if preload("res://game/mobile.gd").on():
		_leggings = preload("res://people/phone_mesh.gd").add_static_lods(_leggings)
	return _leggings

static func cloth(style: String, coat: ArrayMesh, work: ArrayMesh) -> ArrayMesh:
	if not style in ["towns","padded","labour"]:return coat
	if short.has(style):return short[style]
	var a:=coat.surface_get_arrays(0)
	if style!="labour":_cropped(style,a,work)
	_fit(a,style=="padded")
	var result:=ArrayMesh.new()
	var mobile: bool = preload("res://game/mobile.gd").on()
	var lods: Dictionary = preload("res://people/phone_mesh.gd").surface_lods(coat, 0) if (mobile and style == "labour") else {}
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],lods)
	if mobile and style != "labour":
		result = preload("res://people/phone_mesh.gd").add_static_lods(result)
	short[style]=result
	return result

static func _cropped(style: String, a: Array, work: ArrayMesh) -> void:
	var b:=work.surface_get_arrays(0)
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var dye:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var ids:PackedInt32Array=a[Mesh.ARRAY_BONES]
	var quilt:=style=="padded"
	for i in v.size():
		var code:=roundi(dye[i].x)
		var at:=v[i]
		if code not in [16,18,71] or at.y>=1.06:continue
		# Leave cuffs, collars and upper-body stitching alone.
		var sleeve:=false
		for j in 4:
			var bone:=ids[i*4+j]
			if bone in [15,16,34,35,68,69,70,71]:sleeve=true
		if sleeve:continue
		var vest:=code!=16
		var hem:=.753 if vest else (.719 if quilt else .661)
		var old:=.565 if vest else (.206 if quilt else .278)
		var scale_y:=(1.06-hem)/(1.06-old)
		at.y=1.06+(at.y-1.06)*scale_y
		var skirt:=1.-smoothstep(hem,.98,at.y)
		at.x*=1.-(.109 if vest else .049)*skirt
		at.z*=1.+.192*skirt
		v[i]=at
		n[i]=(n[i]*Vector3(1.,1./scale_y,1.)).normalized()
		# A short hem follows the hips and thigh, never the calf.
		for j in 4:
			var k:=i*4+j
			if ids[k] in [61,63,65,67]:ids[k]-=1
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_BONES]=ids
	# Select complete triangles by dye channel, so hidden cloth
	# cannot pop through the trousers as the knee comes up.
	var idx:=PackedInt32Array()
	for source in [a,b]:
		var faces:PackedInt32Array=source[Mesh.ARRAY_INDEX]
		var uv:PackedVector2Array=source[Mesh.ARRAY_TEX_UV2]
		var base:=0 if is_same(a,source) else v.size()
		for i in range(0,faces.size(),3):
			var slot:=roundi(uv[faces[i]].x)
			if (base==0 and slot==20) or (base!=0 and slot not in [1,4]):continue
			for j in 3:idx.append(faces[i+j]+base)
	a[Mesh.ARRAY_INDEX]=idx
	for key in range(Mesh.ARRAY_INDEX):
		if a[key]!=null:a[key].append_array(b[key])


# Tailor the layers together in bind space. The inside shell, jacket
# and quilt share four moving panels below the belt. Independent twist
# weights on the outer leg used to tear the silhouette in a high stance.
static func _fit(a:Array, quilt:bool) -> void:
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var mask:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var ids:PackedInt32Array=a[Mesh.ARRAY_BONES]
	var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
	for i in v.size():
		var pt:=v[i]
		if pt.y>1.064 or pt.y<=.523 or absf(pt.x)>.29:continue
		var code:=roundi(mask[i].x)
		var vest:=quilt and code in [18,71]
		var leg:=code==4
		if not leg and not vest and code not in [0,16]:continue
		var k:=i*4
		var sleeve:=false
		for j in 4:
			if w[k+j]>.00001 and ids[k+j] in [15,16,34,35,68,69,70,71]:
				sleeve=true
		if sleeve:continue
		if leg:
			var ease:=.129*smoothstep(.52,.789,pt.y)
			pt.x=lerpf(pt.x,signf(pt.x)*.051,ease)
			pt.z=lerpf(pt.z,.011,ease)
			var tuck:=.20*smoothstep(.646,.769,pt.y)
			pt.x=lerpf(pt.x,signf(pt.x)*.073,tuck)
			pt.z=lerpf(pt.z,.022,tuck)
		else:
			var waist:=smoothstep(.841,1.026,pt.y)
			var width:=.214+(.013 if vest else .0)-.026*waist
			var depth:=.162+(.019 if vest else .0)-.034*waist
			var r:=Vector2(pt.x/width,(pt.z-.019)/depth).length()
			var radius:=maxf(1.,1.+.45*(r-1.))
			if quilt and not vest:radius=clampf(1.+.19*(r-1.),.925,1.006)
			var flare:=(radius/maxf(r,.05)-1.)*(1.-smoothstep(.87,1.053,pt.y))
			pt.x+=pt.x*flare
			pt.z+=(pt.z-.019)*flare
			var hem:=1.-smoothstep(.796,1.05,pt.y)
			pt.x*=1.+.09*hem
			pt.z*=1.+.126*hem+.017*smoothstep(.829,.969,pt.y)*(1.-smoothstep(1.02,1.07,pt.y))
		v[i]=pt
		# Keep the thigh on the femur. Fold the seam into the
		# coat only over the seat, just below the waistband.
		var replace:=smoothstep(.582,.819,pt.y) if leg else 1.-smoothstep(.972,1.015,pt.y)
		if replace<=.0001:continue
		var left:=smoothstep(-.019,.019,pt.x)
		var front:=smoothstep(-.111,.111,pt.z)
		var follow:=1.-smoothstep(.756,.938,pt.y) if leg else 1.-smoothstep(.677,1.092,pt.y)
		var pull:=replace*follow
		# Index 1 is the pelvis. 60, 62, 64 and 66 are the four upper
		# cloth bones in the stock 74-joint clothing skin.
		var use:={1:replace-pull,60:pull*left*front,62:pull*left*(1.-front),
			64:pull*(1.-left)*front,66:pull*(1.-left)*(1.-front)}
		if replace<1.:
			for j in 4:
				var bone:=ids[k+j]
				use[bone]=use.get(bone,.0)+w[k+j]*(1.-replace)
		var total:=.0
		for j in 4:
			var best:=.0
			var id:=1
			for candidate:int in use:
				if use[candidate]>best:
					best=use[candidate]
					id=candidate
			ids[k+j]=id
			w[k+j]=best
			total+=best
			use.erase(id)
		for j in 4:w[k+j]/=maxf(total,.0001)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_BONES]=ids
	a[Mesh.ARRAY_WEIGHTS]=w


# Take a hanging sleeve in to the forearm, gathered into a band. `mine` is
# upper arm, forearm, sleeve and cuff by their number in the clothes' skin.
# `stop` is how far down the forearm the sleeve ends. No cloth comes nearer to
# the bone than `least`, where the skin would show through it.
static func gather(a: Array, elbow: Vector3, wrist: Vector3, mine: Array, stop := .90, wide := .074, tight := .049, least := .0) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ids: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var long := elbow.distance_to(wrist)
	var along := (wrist - elbow) / long
	var across := Vector3.UP.cross(along).normalized()
	var other := along.cross(across)
	var from := stop - .22
	for i in v.size():
		var arm := .0
		for j in 4:
			if ids[i * 4 + j] in mine: arm += w[i * 4 + j]
		if arm < .3: continue
		# Nothing swings: what hung from the wrist lies on the forearm.
		for j in 4:
			if ids[i * 4 + j] in [mine[2], mine[3]]: ids[i * 4 + j] = mine[1]
		var t := (v[i] - elbow).dot(along)
		var much := smoothstep(-.10, .05, t) * smoothstep(.3, .8, arm)
		if much <= .0: continue
		var out := v[i] - elbow - along * t
		var r := out.length()
		out /= maxf(r, .0001)
		var u := clampf(t / long, .0, 1.0)
		var room := lerpf(wide, tight, smoothstep(.0, stop - .05, u))
		# Full above the band, which is flat.
		room *= 1.0 + .16 * smoothstep(from - .18, from, u) * (1.0 - smoothstep(from + .02, from + .08, u))
		var pleat := 1.0 + .045 * sin(atan2(out.dot(across), out.dot(other)) * 9.0) * (1.0 - smoothstep(from, from + .06, u))
		var near := room * .62
		if r > near: r = near + (room * pleat - near) * (1.0 - exp(-(r - near) / (room - near)))
		if least > .0: r = maxf(r, lerpf(.030, least + .12 * r, smoothstep(.05, .35, u)))
		if t > long * stop: t = long * stop + .03 * (1.0 - exp(-(t - long * stop) / .10))
		v[i] = v[i].lerp(elbow + along * t + out * r, much)
		n[i] = n[i].lerp(out if n[i].dot(out) >= .0 else -out, .75 * much).normalized()
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_BONES] = ids
	a[Mesh.ARRAY_WEIGHTS] = w


# A sleeve longer than the guard on the forearm hangs out beyond it over the
# hand. Its end goes back under the guard, `stop` of the way to the wrist.
static func tuck(a: Array, elbow: Vector3, wrist: Vector3, mine: Array, cloth: int, stop: float, tight: float) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var dye: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var ids: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var long := elbow.distance_to(wrist)
	var along := (wrist - elbow) / long
	for i in v.size():
		if roundi(dye[i].x) != cloth: continue
		var arm := .0
		for j in 4:
			if ids[i * 4 + j] in mine: arm += w[i * 4 + j]
		var t := (v[i] - elbow).dot(along)
		if arm < .5 or t < long * (stop - .12): continue
		var out := v[i] - elbow - along * t
		var r := minf(out.length(), tight)
		v[i] = elbow + along * minf(t, long * stop) + out.normalized() * r
		for j in 4: # what hung from the wrist goes with the forearm
			if ids[i * 4 + j] in mine: ids[i * 4 + j] = mine[1]
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_BONES] = ids


# The skin of the hands is cut off half way up the forearm. Under a sleeve that
# is pushed up the cut would show: its edge goes on up toward the elbow.
static func skin_up(a: Array, elbow: Vector3, wrist: Vector3, side: float) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var long := elbow.distance_to(wrist)
	var along := (wrist - elbow) / long
	for i in v.size():
		if v[i].x * side < 0.: continue
		var t := (v[i] - elbow).dot(along)
		var much := 1. - smoothstep(.45, .62, t / long)
		if much <= 0.: continue
		var out := v[i] - elbow - along * t
		v[i] += along * -(.36 * long * much) - out * .32 * much
	a[Mesh.ARRAY_VERTEX] = v
