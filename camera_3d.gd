extends Camera3D

@onready var player = $"../Player"

const LOW = deg_to_rad(5)  # pinakamababang puwesto ng camera; lampas dito, tumitingala na lang

var yaw = 0.0
var pitch = deg_to_rad(45)
var distance = 14.14

func _unhandled_input(event):
	# Left click + drag: iikot ang camera
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		yaw -= event.relative.x * 0.01
		pitch = clamp(pitch + event.relative.y * 0.01, deg_to_rad(-60), deg_to_rad(75))

	# Scroll: zoom
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = max(distance - 1.0, 6.0)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = min(distance + 1.0, 22.0)

func _process(_delta):
	var height = maxf(pitch, LOW)  # hindi lulubog sa lupa
	var offset = Vector3(0, sin(height), cos(height)) * distance
	position = player.position + offset.rotated(Vector3.UP, yaw)
	look_at(player.position + Vector3(0, tan(maxf(LOW - pitch, 0.0)) * distance, 0))
