extends RefCounted
## Atum bind order, with the main chains shared by the period wardrobe.
## Extra joints retain their own skin influences. No duplicate character.
const Atlas = preload("res://people/v25/atlas.gd")
const Response = preload("res://people/v25/response.gd")
var skin := Skin.new()
var rig: Skeleton3D
var index := {}
var build: Array
var arms := []
var tissue := []
var effort := Vector2.ZERO
var brace := 0.0
var press := 0.0
var mat: ShaderMaterial

func _init(who):
	rig = who._bones
	if who._v25_body:
		var actor: String = who._v25_body.get_meta("actor")
		build = Atlas.BUILD[actor] if Atlas.BUILD.has(actor) else who._v25_body.get_meta("build")
	else:
		# Stock characters keep their own weights. Derive stance width
		# from their frame and evaluate the same effort/impact curves.
		var wide:float=who._me.wide
		build = [42.*wide,101.*wide,79.*wide,96.*wide,0.,0.]
	for i in Atlas.BIND.size():
		var slot: Array = Atlas.BIND[i]
		var name: String = slot[0]
		var k := rig.find_bone(slot[3]) if slot[3] != "" else rig.find_bone(name)
		if k < 0:
			var parent: int = skin.get_bind_bone(slot[1])
			var local: Vector3 = slot[2] - Atlas.BIND[slot[1]][2]
			# Express a roll joint as a fraction of the fitted segment.
			if " roll " in name:
				local = rig.get_bone_rest(rig.get_bone_children(parent)[0]).origin * [.0,.30,.60][int(name.get_slice(".",0).right(1))-1]
			var side := name.right(1)
			if name.begins_with("Carpus"): local = rig.get_bone_rest(rig.find_bone(side+" Hand")).origin
			if name.begins_with("Elbow"): local = rig.get_bone_rest(rig.find_bone(side+" Forearm")).origin
			if name.begins_with("Thenar"): local = rig.get_bone_rest(rig.find_bone(side+" Finger0")).origin
			if name.begins_with("Palm"): local = rig.get_bone_rest(rig.find_bone(side+" Finger2")).origin*.69
			k = rig.add_bone(name)
			rig.set_bone_parent(k,parent)
			rig.set_bone_rest(k,Transform3D(Basis.IDENTITY,local))
			rig.reset_bone_pose(k)
		index[name] = k
		skin.add_bind(k,rig.get_bone_global_rest(k).affine_inverse())
	for s in [".L",".R"]:
		var group := []
		for spec in Response.TABLE: group.append(Response.Bundle.new(spec,s))
		arms.append(group)
	for zone in ["head","head","body","guard","guard"]:
		tissue.append(Response.Patch.new(zone))

func hit(power: float, high: bool, side: float) -> void:
	var i := (0 if side > 0. else 1) if high else 2
	tissue[i].bind(null,Vector3.ZERO,Vector3.BACK,clampf(power*4.,1.,10.),brace)

func tick(dt: float, load: float, grip: float, recoil: float, sn: float) -> void:
	if dt <= 0.:return
	dt = minf(dt,.10)
	for patch in tissue:patch.advance(dt)
	if mat:
		mat.set_shader_parameter("compression",Vector2(tissue[0].depth,tissue[1].depth).limit_length(.006))
		mat.set_shader_parameter("flush",Vector2(tissue[0].strain,tissue[1].strain))
	press = clampf(tissue[2].depth,-.012,.012)
	brace = lerpf(brace,maxf(grip,load),1.-exp(-19.*dt))
	for i in 2:
		var s := ".L" if i==0 else ".R"
		var f := rig.get_bone_pose_rotation(index["Forearm"+s])
		var elbow := minf(f.get_angle(),TAU-f.get_angle())
		var flex := clampf(elbow/2.35,0.,1.)
		var thrust := load if (sn < 0.) == (i==0) else .22*load
		var drive := [.17+.47*flex+.53*grip,.11+thrust*(1.-.55*flex),.18+.58*flex,.26+.7*thrust,.11+.43*grip,.14+.84*grip+.53*load,.12+.65*load,.14+.73*thrust,.11+.65*thrust,.12+.43*grip,.16+.63*load,.11+.57*load+recoil]
		var excursion := [1.-2.*flex,2.*flex-1.,1.-2.*flex,-thrust,grip,-grip,grip,-thrust,-thrust,-grip,-load,-load]
		for n in arms[i].size():
			var fibre = arms[i][n]
			fibre.advance(dt,drive[n],fibre.l0*.128*excursion[n],false)
		effort[i] = arms[i][3].fullness
		var radius: float = 1.+.048*arms[i][5].fullness
		var roll := rig.get_bone_pose_rotation(index["Hand"+s])
		var axis := rig.get_bone_rest(index["Hand"+s]).origin.normalized()
		var component := Vector3(roll.x,roll.y,roll.z).project(axis)
		var q := Quaternion(component.x,component.y,component.z,roll.w)
		if q.length_squared() < .000001:q=Quaternion.IDENTITY
		q=q.normalized()
		for j in 3:
			var k: int = index["Forearm roll "+str(j+1)+s]
			rig.set_bone_pose_rotation(k,Quaternion.IDENTITY.slerp(q,[.1,.43,.76][j]))
			rig.set_bone_pose_scale(k,Vector3(radius,1.,radius))
		rig.set_bone_pose_rotation(index["Carpus"+s],Quaternion.IDENTITY.slerp(roll,.78))
		rig.set_bone_pose_rotation(index["Thenar"+s],Quaternion.IDENTITY.slerp(rig.get_bone_pose_rotation(index["Thumb1"+s]),.57))
		rig.set_bone_pose_rotation(index["Palm"+s],Quaternion(Vector3.BACK,(-.085 if i==0 else .085)*arms[i][5].active))
