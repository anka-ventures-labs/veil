extends "res://game/sets/ford_table.gd"
## At the weighing desk, a second page under the day's receipts.


func _kitchen() -> void:
	# Both shots are close enough to see only the writing surface.
	pass


func _service(_id: String) -> void:
	var pad:=Props.new()
	pad.box(Vector3(.403,.004,.386),Vector3(0,.003,0),"753a23")
	for n in 5:
		pad.box(Vector3(.274,.003,.352),Vector3(-n*.001,.006+n*.002,.002),"ba915c" if n%2 else "cab085",Vector3(0,-.021*n,0))
	for x: float in [.165,-.165]:
		var y:=.02
		pad.cone(Vector3(x,y,-.14),Vector3(x,y,.14),.009,"432b16",1.,16)
		pad.cone(Vector3(x,y,.151),Vector3(x,y,.14),.007,"dec299",1.,16)
		pad.cone(Vector3(x,y,-.14),Vector3(x,y,-.151),.007,"dec299",1.,16)
	pad.build(self,Vector3(0,TOP,0))
	var paper:=Props.new()
	paper.box(Vector3(.262,.004,.342),Vector3.ZERO,"f3d39b")
	var leaf:=paper.build(self,Vector3(-.008,TOP+.02,.002),Vector3(0,.038,0))
	_inscribe(leaf,preload("res://game/sets/xu_cart.svg"))
	var brush:=Props.new()
	brush.cone(Vector3(.029,0,-.131),Vector3(-.04,0,.11),.007,"b77834",.88,16)
	brush.cone(Vector3(-.037,0,.1),Vector3(-.043,0,.12),.007,"241c1c",1.,16)
	brush.cone(Vector3(-.043,0,.12),Vector3(-.049,0,.143),.006,"382727",.04,16)
	brush.build(self,Vector3(.251,TOP+.008,.021))
