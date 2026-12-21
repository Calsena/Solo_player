extends Node3D

# Galaw ng aura, wings, at spirit
var kind = ""

func _process(_delta):
	var time = Time.get_ticks_msec() / 1000.0
	if kind == "wing":
		rotation.y = get_meta("side") * (0.15 + sin(time * 3.0) * 0.2)
	elif kind == "spirit":
		position = Vector3(cos(time * 1.5) * 0.7, 1.7 + sin(time * 3.0) * 0.12, sin(time * 1.5) * 0.7)
	elif kind == "aura":
		# Nananatili sa lupa kahit nakaupo ang character
		position.y = 0.05 - get_parent().position.y
		var size = 1.0 + sin(time * 4.0) * 0.08
		scale = Vector3(size, 1, size)
