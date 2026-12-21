extends CanvasLayer

# Kapag bukas ang Bag o World Map, doon lang ang focus: madilim at hindi mapipindot ang nasa likod
const DIM_LAYER = 2
const WINDOW_LAYER = 3
const ALLOWED_KEYS = [KEY_I, KEY_K, KEY_ESCAPE]  # pagbukas at pagsara ng window

@onready var bag = $"../Bag"
@onready var world = $"../WorldMap"

var dim = ColorRect.new()

func _ready():
	layer = DIM_LAYER
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_force_pass_scroll_events = false  # hindi mag-zoom ang camera
	dim.visible = false
	add_child(dim)
	# Mga window sa ibabaw ng dilim (kasama ang Skill Book na katabi ng Bag)
	bag.layer = WINDOW_LAYER
	$"../SkillBook".layer = WINDOW_LAYER
	world.window.get_parent().layer = WINDOW_LAYER

func is_open():
	return bag.panel.visible or world.window.visible

func _process(_delta):
	dim.visible = is_open()

# Harangin ang mga hot key ng laro habang may bukas; Esc para isara
func _input(event):
	if not (event is InputEventKey and event.pressed and is_open()):
		return
	if event.keycode == KEY_ESCAPE:
		bag.panel.visible = false
		world.close()
	if event.keycode == KEY_ESCAPE or not event.keycode in ALLOWED_KEYS:
		get_viewport().set_input_as_handled()
