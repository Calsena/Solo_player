extends Node3D

# Galaw ng aura, wings, elemental (at effect nito), at guardian
var kind = ""

func _process(_delta):
	var time = Time.get_ticks_msec() / 1000.0
	if kind == "wing":
		rotation.y = get_meta("side") * (0.15 + sin(time * 3.0) * 0.2)
	elif kind == "elemental":
		position = Vector3(cos(time * 1.5) * 0.7, 1.7 + sin(time * 3.0) * 0.12, sin(time * 1.5) * 0.7)
	elif kind == "guardian":
		# Lumulutang sa likod; hindi bumababa kahit nakaupo ang character
		position = Vector3(0, 0.65 + sin(time * 2.0) * 0.1 - get_parent().position.y, -1.25)
	elif kind == "rocks" or kind == "wind":
		position.y = -get_parent().position.y
		rotation.y = time * (1.2 if kind == "rocks" else 5.0)
	elif kind == "vow":
		position.y = 1.15 + sin(time * 1.6) * 0.85 - get_parent().position.y
		rotation = Vector3(0.22, time * 2.5, 0)
	elif kind == "notes":
		position.y = 0.05 - get_parent().position.y
		var i = 0
		for note in get_children():
			var rise = fmod(time * 0.35 + i / 6.0, 1.0)
			var angle = TAU * i / 6.0 + time
			note.position = Vector3(cos(angle) * 0.75, 0.2 + rise * 2.0, sin(angle) * 0.75)
			i += 1
	elif kind == "title":
		position.y = get_meta("height") - get_parent().position.y  # hindi bumababa, gaya ng pangalan
	elif kind == "aura":
		# Nananatili sa lupa kahit nakaupo ang character
		position.y = 0.05 - get_parent().position.y
		var size = 1.0 + sin(time * 4.0) * 0.08
		scale = Vector3(size, 1, size)
