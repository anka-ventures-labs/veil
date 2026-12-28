extends RefCounted
## The primary opponent belongs to the input controller. For a wheel,
## leg sweep or pair of blades, let the part actually passing a second
## fighter determine whether, where and when they are struck.
const FLAT := Vector3(1,0,1)
const Y := Vector3.UP
var live := false
var take := -1
var move := ""
var sharp := false
var radius := .0
var harm := .0
var previous: Array[Vector3] = []
var met := {}

func clear() -> void:
	live = false
	previous.clear()
	met.clear()

func enter(body, target, strength:float, distance:float) -> void:
	clear()
	if not is_instance_valid(target): return
	move = body._flow.form
	if not move in ["twin","spin","sweep_low"]: return
	live = true
	sharp = move=="twin"
	take = body._flow.count
	met[target.get_instance_id()] = true
	radius = distance
	harm = strength*.7

func endpoints(body) -> Array[Vector3]:
	var points:Array[Vector3]=[]
	if sharp:
		for side:String in ["R","L"]:
			if side=="L" and not body._other: continue
			var weapon:Transform3D=body._world()*body._grip(side)
			# The second sword is mounted the other way up.
			var edge:=weapon.basis.y*(.775 if side=="R" else -.775)
			points.append(weapon.origin+edge*.19)
			points.append(weapon.origin+edge)
	else:
		var ankle:Vector3=body.limb("R Foot")
		var knee:Vector3=body.limb("R Calf")
		# Two segments follow the real boot and lower shin. In a
		# spinning kick the toe is almost perpendicular to the shin.
		var sole:Transform3D=body._world()*body._bones.get_bone_global_pose(body._flow.ids["R Foot"])
		points.append(knee.lerp(ankle,.32))
		points.append(ankle)
		points.append(sole*Vector3(.0,-.088,-.047))
		points.append(sole*Vector3(.0,-.066,.182))
	return points

func near(from:Vector3, to:Vector3, a:Vector3, b:Vector3, width:float) -> Vector3:
	var points:=Geometry3D.get_closest_points_between_segments(from,to,a,b)
	if points[0].distance_squared_to(points[1])>width*width:return Vector3.INF
	return points[0]

func touches(body, from:Vector3, to:Vector3) -> Vector3:
	if move=="sweep_low":
		for side:String in ["L","R"]:
			var point:=near(from,to,body.limb(side+" Foot"),body.limb(side+" Calf"),.181)
			if point!=Vector3.INF:return point
		return Vector3.INF
	var core:Vector3=body.limb("Spine2")
	var point:=near(from,to,core,body.head(),.164 if sharp else .242)
	if point!=Vector3.INF:return point
	return near(from,to,body.limb("Pelvis"),core,.201 if sharp else .266)

func contact(body, next:Array[Vector3]) -> Vector3:
	for j in range(0,next.size(),2):
		var a:=next[j]
		var b:=next[j+1]
		var start:=a
		var end:=b
		if previous.size()==next.size():
			start=previous[j]
			end=previous[j+1]
		# Subdivide the arc, including the space between the two
		# ends of the blade. Do not tunnel through a shin at 30 Hz.
		var gap:=maxf(start.distance_to(a),end.distance_to(b))
		var count:=clampi(ceili(gap/.105),1,13)
		for k in range(1,count+1):
			var u:=float(k)/count
			var point:=touches(body,start.lerp(a,u),end.lerp(b,u))
			if point!=Vector3.INF:return point
	return Vector3.INF

func sample(f) -> void:
	if not live:return
	var game=f.game
	var body=game.player.person
	var m=body._flow
	if not m or m.count!=take or m.form!=move or body.dead or m.spent>m.until_hit+.228:
		clear()
		return
	if m.phase<(.405 if sharp else .685):return
	var next:=endpoints(body)
	for g:Node3D in game.around(body.global_position,radius+.19):
		var id:=g.get_instance_id()
		if met.has(id) or not f.after(g) or not f._eligible(g): continue
		if not g.has_method("struck_by_hand") or game.friendly(g): continue
		var point:=contact(g.person,next)
		if point==Vector3.INF or not f._reachable(g):continue
		met[id]=true
		var out:Vector3=((g.global_position-body.global_position)*FLAT).normalized()
		g.person.prepare_combat()
		g.struck_on=point
		var how:String=g.struck_by_hand(harm,true,sharp,out)
		if how=="blocked" or how=="rallied":
			game.cues.play("parry",point)
			continue
		f._scored(1)
		if how=="down":
			var push:=out*2.2+Y*.3
			if sharp:game.killed(g,push,"knife")
			else:game.knocked(g,push)
		elif how=="hit":
			f._besides(g,out)
			f._react(g,move,out,1.4)
		game.fx.impact_at(point,out,.91)
		game.cues.strike(move,point,.76,sharp,how=="down")
	previous=next
