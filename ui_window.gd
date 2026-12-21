extends RefCounted

# Iisang design para sa mga window (Bag, Skill Book): frame, title, at X na pangsara
# Ibinabalik ang listahan kung saan ilalagay ang laman
static func build(panel, title, width, on_close):
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.13, 0.15, 0.95)
	style.border_color = Color("8a6a3a")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_force_pass_scroll_events = false  # para hindi mag-zoom ang camera kapag nag-scroll sa window

	var box = VBoxContainer.new()
	box.custom_minimum_size.x = width
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var header = HBoxContainer.new()
	box.add_child(header)
	var label = Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color("f2c94c"))
	header.add_child(label)

	var close = Button.new()
	close.text = "X"
	close.custom_minimum_size = Vector2(28, 28)
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(on_close)
	header.add_child(close)

	box.add_child(HSeparator.new())

	var list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	box.add_child(list)
	return list
