extends Node3D
## A courier's packet laid open on the shrine step. The sketch is
## copied from the command hall, even if Tang saw the case there.
const Props := preload("res://game/sets/props.gd")
const INK := "493423"


func present() -> void:
	var paper := Props.new()
	paper.box(Vector3(.78,.39,.54), Vector3(0,-.207,0), "695545")
	paper.box(Vector3(.806,.064,.56), Vector3(0,-.053,0), "9a8462")
	paper.box(Vector3(.68,.014,.441), Vector3(.0,-.011,0), "643022")
	paper.box(Vector3(.65,.011,.416), Vector3(.0,-.005,0), "a46a44")
	# Folds, a tie and one broken wax seal.
	paper.box(Vector3(.53,.003,.352), Vector3.ZERO, "e5c990")
	for x: float in [-.182,.007,.16]:
		paper.box(Vector3(.002,.0006,.348),Vector3(x,.0017,0),"bfa578")
		paper.box(Vector3(.001,.0005,.345),Vector3(x-.002,.0017,0),"efd29c")
	for i in 2:
		var root := Vector3(.29,.003,-.045)
		paper.disc(root+Vector3(.002*i,.002*i,.045*i),.021,.004,"9f3524")
		paper.cone(root,Vector3(.36,.002,-.12+.14*i),.002,"dda25f")
	for x in [-.246,.246]:
		paper.box(Vector3(.001,.001,.212),Vector3(x,.002,-.05),"896745")
	for y in [-.156,.056]:
		paper.box(Vector3(.492,.001,.001),Vector3(0,.002,y),"896745")
	for i in 12:
		var a := -.211 + i*.0383
		for side: float in [-1.,1.]:
			var b := Vector3(a+.0105*side,.0032,-.085)
			paper.bar(b,Vector3(b.x,b.y,.028),.0018,.0005,INK,Vector3.UP)
			paper.bar(b,b+Vector3(-.004*side,0,-.015),.0016,.0005,INK,Vector3.UP)
			paper.bar(b+Vector3(-.004*side,0,-.015),b+Vector3(-.004*side,0,-.038),.0017,.0005,INK,Vector3.UP)
		for y: float in [.021,.029,-.123]:
			paper.box(Vector3(.014 if y<0. else .024,.0007,.002),Vector3(a,.0032,y),INK)
	# A thread running from the margin to the copied inscription.
	paper.box(Vector3(.056,.003,.027),Vector3(-.208,.004,.126),"9e3224")
	paper.build(self)
	var copy := Props.ink(self,"We can’t make these here.\nStop sending boys to test them.",Vector3(.014,.005,.106),INK,.025,Vector3(-PI/2.,.032,0.))
	var hand := FontVariation.new()
	hand.base_font = preload("res://fonts/NotoSerifDisplay-Regular.ttf")
	hand.variation_transform = Transform2D(Vector2(1.,0.),Vector2(-.16,1.),Vector2.ZERO)
	copy.font=hand
	copy.line_spacing=5
