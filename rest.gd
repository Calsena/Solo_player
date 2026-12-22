extends Node

@onready var player = get_parent()
@onready var body = $"../Body"
@onready var stats = $"../Stats"

var sitting = false
var timer = 0.0

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_INSERT or event.keycode == KEY_V:
			set_sitting(not sitting)
		if event.keycode == KEY_Z:  # pang-test lang: bawas HP at SP
			stats.hp = max(stats.hp - 20, 1)
			stats.sp = max(stats.sp - 5, 0)
			stats.changed.emit()

	# Tatayo kapag nag-right click para lumakad
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		set_sitting(false)

func set_sitting(value):
	sitting = value
	timer = 0.0
	body.scale.y = 0.6 if sitting else 1.0
	body.position.y = 0.6 if sitting else 1.0
	if sitting:
		player.target = player.position  # hihinto sa paglakad
		player.marker.visible = false

# Habang nakaupo, bumabalik ang HP at SP kada 2 segundo
func _process(delta):
	if not sitting:
		return
	timer += delta
	if timer >= 2.0:
		timer = 0.0
		stats.hp = min(stats.hp + 10 + stats.derived()["HP REGEN"], stats.max_hp())
		stats.sp = min(stats.sp + 3 + stats.derived()["SP REGEN"], stats.max_sp())
		stats.changed.emit()
