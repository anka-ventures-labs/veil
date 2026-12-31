extends SubViewport
## One still, lit independently of the hour in the street. Reuse the
## campaign's casting order even after the player leaves someone's city.

const Person := preload("res://people/person.gd")
var _id := ""
var _actor: Node3D
var _camera := Camera3D.new()


func _ready() -> void:
	size = Vector2i(272, 296)
	own_world_3d = true
	render_target_update_mode = UPDATE_DISABLED
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("384348")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffe7ca")
	env.ambient_light_energy = .68
	_camera.environment = env
	_camera.fov = 30.
	add_child(_camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, -35, 0)
	sun.light_energy = 2.
	add_child(sun)


func sit(game: Node3D, row: Dictionary) -> void:
	if _id == row.id: return
	_id = row.id
	if _actor: _actor.free()
	var number := 100
	for entry: Dictionary in game.story.court + game.story.folk:
		number = int(entry.get("number", number))
		if entry.id == row.id: break
		number += 1
	_actor = Person.create(row.role, number)
	add_child(_actor)
	_actor.rotation.y = PI + .3
	_actor.set_process(false)
	_actor._next_blink = 1e6
	_actor.look_at_point(Vector3(.04, 1.6, 1.5))
	for i in 5: _actor._advance(.033)
	var head: Vector3 = _actor.head()
	_camera.position = head + Vector3(0, 0, 1.02)
	_camera.look_at(head - Vector3(0, .055, 0))
	render_target_update_mode = UPDATE_ONCE
