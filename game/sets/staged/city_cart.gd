extends "res://game/sets/seed_cart.gd"
## The village woman's handcart: the carter's, seen near, and none of its
## sacks is Auntie Zhou's.


func _sack(foot: Vector3, _marked: bool) -> void:
	p.of = "cloth"
	super(foot, false)


func _cart() -> void:
	p.of = "wood"
	super()
