extends Node3D
## A lidded tea pail hangs from Tang's palm. Keep the body vertical
## under the loose bamboo handle as the actor shifts his weight.
const Props := preload("res://game/sets/props.gd")
var actor: Node3D


func carry(person: Node3D) -> void:
	actor = person
	var p := Props.new()
	var red := "9d301a"
	var lip := "c28e46"
	var wood := "512716"
	p.cone(Vector3(0,-.345,0),Vector3(0,-.158,0),.099,red,1.08,36)
	for y:float in [-.34,-.296,-.211,-.158]:
		var r:=.103+(y+.34)*.048
		p.disc(Vector3(0,y,0),r,.012,wood)
		p.disc(Vector3(0,y+.002,0),r+.0015,.004,lip)
	p.disc(Vector3(0,-.142,0),.11,.022,"5c2111")
	p.disc(Vector3(0,-.129,0),.107,.005,lip)
	p.cone(Vector3(0,-.128,0),Vector3(0,-.113,0),.09,red,.44,32)
	p.oval(Vector3(0,-.106,0),Vector3(.027,.014,.027),wood)
	for sign_:float in [-1.,1.]:
		var base:=Vector3(0,-.194,sign_*.106)
		var joint:=Vector3(0,-.032,sign_*.125)
		p.oval(base,Vector3(.021,.021,.013),lip)
		p.cone(base,joint,.0095,"985d31")
		p.cone(joint,Vector3(0,0,sign_*.099),.01,wood)
		for i in 3:
			var y:float=-.037-i*.008
			p.cone(Vector3(0,y,sign_*(.126-i*.001)),Vector3(0,y-.004,sign_*(.126-i*.001)),.011,lip)
	p.cone(Vector3(0,0,-.103),Vector3(0,0,.103),.013,wood)
	for i in range(-8,9):
		p.cone(Vector3(0,0,i*.008),Vector3(0,0,i*.008+.006),.014,"ca9049")
	p.build(self)
	_follow()


func _follow() -> void:
	if not is_instance_valid(actor) or not actor.is_inside_tree(): return
	var hand: Vector3 = actor._world() * actor._hand("R").origin
	global_transform = Transform3D(actor.global_basis.orthonormalized(),hand)


func _process(_delta: float) -> void:
	if not visible: return
	if not is_instance_valid(actor) or not actor.is_visible_in_tree():
		hide()
		return
	_follow()

