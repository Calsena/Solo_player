extends Camera3D

@onready var player = $"../Player"

var yaw = 0.0
var pitch = deg_to_rad(45)
var distance = 14.14

func _unhandled_input(event):
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		yaw -= event.relative.x * 0.01
		pitch = clamp(pitch + event.relative.y * 0.01, deg_to_rad(20), deg_to_rad(75))

func _process(_delta):
	var offset = Vector3(0, sin(pitch), cos(pitch)) * distance
	position = player.position + offset.rotated(Vector3.UP, yaw)
	look_at(player.position)
