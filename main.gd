extends Node3D

# Para sa mga bagay na pang-buong laro (monsters, Host/Join)

func _ready():
	var sprite = preload("res://sprite2d.gd").new()
	sprite.name = "Sprite2DLook"
	add_child.call_deferred(sprite)
