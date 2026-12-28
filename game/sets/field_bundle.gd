extends Node3D
## Folded laundry on a bamboo mat. Nara ties the uniform with two red cords.
## The palace laundry is grey cotton, the kitchen note tucked under the cord.
const Props := preload("res://game/sets/props.gd")


func lay(at: Vector3, uniform: bool) -> void:
	position = at
	rotation.y = -.38 if uniform else .29
	var p := Props.new()
	var cloth := "35404a" if uniform else "788585"
	var edge := "8c4032" if uniform else "d9ceaf"
	for i in 17:
		p.box(Vector3(.736,.025,.036),Vector3(0,.013,.037*(i-8)),"976936" if i%2 else "c7a264")
	for i in 4:
		var y := .041 + i*.049
		var x := .019*sin(2.*i)
		var tint := ["3d3530",edge,cloth,cloth][i] as String
		p.box(Vector3(.536,.048,.375),Vector3(x,y+.02,0),tint)
		for s:float in [-1.,1.]:
			p.cone(Vector3(x-.268,y+.02,s*.187),Vector3(x+.268,y+.02,s*.187),.0245,tint,1.,10)
	if uniform:
		p.box(Vector3(.148,.01,.17),Vector3(0,.236,0),"903218")
		p.box(Vector3(.116,.013,.145),Vector3(0,.239,0),"b69352")
		for i in 3: p.disc(Vector3(-.034+.034*i,.247,.004),.012,.009,"71542a")
	else:
		p.box(Vector3(.23,.007,.16),Vector3(-.08,.236,.113),"e3c698",Vector3(0,-.22,0))
		p.disc(Vector3(-.033,.242,.156),.022,.006,"953428")
	for s: float in [-1.,1.]:
		var x:=s*.158
		var knot:= "aa2518" if uniform else "a69267"
		p.box(Vector3(.022,.012,.442),Vector3(x,.249,0),knot)
		for t:float in [-1.,1.]:
			p.box(Vector3(.022,.216,.012),Vector3(x,.139,t*.219),knot)
			p.oval(Vector3(x+t*.022,.261,0),Vector3(.028,.011,.014),knot,Vector3(0,t*.4,0))
	p.build(self)
