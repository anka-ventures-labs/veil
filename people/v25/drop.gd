extends RefCounted
## A weapon knocked from a wrist has inertia of its own. It can hit
## scenery but can't shove people, occlude the camera or deal damage.
static func cast(home: Node, mesh: MeshInstance3D, from: Transform3D, out: Vector3, ground: float, sound: Callable) -> RigidBody3D:
	var bounds:=mesh.mesh.get_aabb()
	var body:=RigidBody3D.new()
	body.name="LooseWeapon"
	body.collision_layer=0
	body.collision_mask=1
	body.mass=1.43
	body.continuous_cd=true
	body.linear_damp=.84
	body.angular_damp=1.73
	var material:=PhysicsMaterial.new()
	material.friction=.86
	material.bounce=.128
	body.physics_material_override=material
	var centre:=from*bounds.get_center()
	var size:=bounds.size*from.basis.get_scale()
	var long:=size.y>1.5
	var y:=from.basis.orthonormalized().y
	var surface:float=ground+.045+absf(y.y)*size.y*.5
	var lift:=Vector3.UP*maxf(.0,surface-centre.y)
	var form:=CollisionShape3D.new()
	# A slender box can settle on its side. A perfectly round capsule
	# rolled along the whole street on even the gentlest grade.
	var block:=BoxShape3D.new()
	block.size=Vector3(.049 if long else .055,size.y,.049 if long else .033)
	form.shape=block
	body.add_child(form)
	home.add_child(body)
	body.global_transform=Transform3D(from.basis.orthonormalized(),centre+lift)
	body.add_child(mesh)
	mesh.global_transform=Transform3D(from.basis,from.origin+lift)
	body.linear_velocity=out*1.72+Vector3.UP*.34
	body.angular_velocity=Vector3.UP.cross(out)*(3.56 if long else 6.47)+y*.91
	if sound.is_valid():
		body.max_contacts_reported=1
		body.contact_monitor=true
		body.body_entered.connect(func(_collider:Node) -> void:
			if sound.is_valid():sound.call("parry" if not long else "bolt_hit",body.global_position,6.)
			body.set_deferred("contact_monitor",false)
		,CONNECT_ONE_SHOT)
	return body
