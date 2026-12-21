extends CanvasLayer

var summon_cells = []  # S1-S4, para sa tattoo summoning

func _ready():
	# Isang hilera ng 20 sa kaliwang ibaba
	var frame = PanelContainer.new()
	frame.anchor_top = 1.0
	frame.anchor_bottom = 1.0
	frame.offset_left = 10
	frame.offset_top = -8
	frame.offset_bottom = -8
	frame.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(frame)

	var bar = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 2)
	frame.add_child(bar)
	for i in 10:
		bar.add_child(make_cell(str((i + 1) % 10)))
	for i in 10:
		var cell = make_cell("S" + str((i + 1) % 10))
		cell.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bar.add_child(cell)
		if i < 4:
			summon_cells.append(cell)

func make_cell(number):
	var cell = Button.new()
	cell.custom_minimum_size = Vector2(52, 52)
	cell.focus_mode = Control.FOCUS_NONE

	var label = Label.new()
	label.text = number
	label.position = Vector2(4, 1)
	label.add_theme_font_size_override("font_size", 14)
	cell.add_child(label)
	return cell
