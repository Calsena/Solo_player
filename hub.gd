extends CanvasLayer

@onready var stats = $"../Player/Stats"

var info = Label.new()
var hp_label = Label.new()
var sp_label = Label.new()
var exp_label = Label.new()
var hp_bar = ProgressBar.new()
var sp_bar = ProgressBar.new()
var exp_bar = ProgressBar.new()
var status = PanelContainer.new()
var panel = PanelContainer.new()
var title_label = Label.new()
var points_label = Label.new()
var rows = {}
var derived_labels = {}
var gear = preload("res://gear.gd")
var models = []  # mga kopya ng character sa portrait at stats window
var preview_model  # kopya sa stats window
var preview_camera
var view_yaw = 0.0
var view_pitch = 0.0

func _ready():
	make_status()
	make_character_frame()
	stats.changed.connect(refresh)
	refresh()

# Character frame sa kaliwang ibaba
func make_status():
	status.anchor_top = 1.0
	status.anchor_bottom = 1.0
	status.offset_left = 10
	status.offset_top = -75  # nasa itaas ng action bar
	status.offset_bottom = -75
	status.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(status)

	var row = HBoxContainer.new()
	status.add_child(row)

	# Portrait ng mukha
	var holder = SubViewportContainer.new()
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var view = SubViewport.new()
	view.size = Vector2i(72, 72)
	view.own_world_3d = true
	holder.add_child(view)
	row.add_child(holder)

	var camera = Camera3D.new()
	camera.position = Vector3(0, 1.75, 1.5)
	camera.fov = 40
	view.add_child(camera)
	view.add_child(DirectionalLight3D.new())

	var look = get_node_or_null("../Player/Look")
	if look != null:
		var model = look.duplicate(0)
		model.position = Vector3.ZERO
		model.rotation = Vector3.ZERO
		view.add_child(model)
		models.append(model)

	# Pangalan at mga bar
	var box = VBoxContainer.new()
	box.custom_minimum_size.x = 170
	row.add_child(box)
	box.add_child(info)
	for pair in [[hp_label, hp_bar, Color("2faa4a")], [sp_label, sp_bar, Color("2e6fd1")], [exp_label, exp_bar, Color("a24fd1")]]:
		var fill = StyleBoxFlat.new()
		fill.bg_color = pair[2]
		pair[1].add_theme_stylebox_override("fill", fill)
		pair[1].show_percentage = false
		pair[1].custom_minimum_size.y = 6
		pair[0].add_theme_font_size_override("font_size", 11)
		box.add_child(pair[0])
		box.add_child(pair[1])

# Stats window na lumalabas sa gitna kapag na-left click ang character frame
func make_character_frame():
	panel.visible = false
	add_child(panel)

	var main = VBoxContainer.new()
	panel.add_child(main)
	var header = HBoxContainer.new()
	main.add_child(header)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	var close = Button.new()
	close.text = "X"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(toggle_stats)
	header.add_child(close)
	panel.mouse_force_pass_scroll_events = false

	var content = HBoxContainer.new()
	main.add_child(content)
	content.add_child(make_preview())

	var list = VBoxContainer.new()
	content.add_child(list)
	list.add_child(points_label)
	for key in stats.attributes:
		var row = HBoxContainer.new()
		var text = Label.new()
		text.custom_minimum_size.x = 100
		var button = Button.new()
		button.text = "+"
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(stats.add_point.bind(key))
		row.add_child(text)
		row.add_child(button)
		list.add_child(row)
		rows[key] = [text, button]
	var reset = Button.new()
	reset.text = "Reset stats"
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect(stats.reset_points)
	list.add_child(reset)

	# Hiwalay na column para sa mga kinuwentang stat
	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 0)
	content.add_child(grid)
	for key in stats.derived():
		var title = Label.new()
		title.text = key
		var value = Label.new()
		value.custom_minimum_size.x = 48
		for label in [title, value]:
			label.add_theme_font_size_override("font_size", 12)
			grid.add_child(label)
		derived_labels[key] = value

# Kopya ng character na nakaharap sa iyo
func make_preview():
	var holder = SubViewportContainer.new()
	var view = SubViewport.new()
	view.size = Vector2i(140, 240)
	view.own_world_3d = true
	holder.add_child(view)

	preview_camera = Camera3D.new()
	preview_camera.fov = 45
	view.add_child(preview_camera)
	preview_camera.add_child(DirectionalLight3D.new())  # sumusunod ang ilaw sa tingin
	update_preview_camera()
	holder.gui_input.connect(turn_preview.bind(holder))
	holder.tooltip_text = "Left click + drag para iikot"

	var look = get_node_or_null("../Player/Look")
	if look != null:
		var model = look.duplicate(0)  # kopya na walang script
		model.position = Vector3.ZERO
		model.rotation = Vector3.ZERO
		view.add_child(model)
		models.append(model)
		preview_model = model
	return holder

# Left click + drag sa frame: iikot ang tingin sa character
func turn_preview(event, holder):
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		view_yaw -= event.relative.x * 0.01
		view_pitch = clamp(view_pitch + event.relative.y * 0.01, deg_to_rad(-20), deg_to_rad(60))
		update_preview_camera()
	if event is InputEventMouse:
		holder.accept_event()  # hindi gagalaw ang camera ng laro

func update_preview_camera():
	var bag = get_node_or_null("../Bag")
	var big = bag != null and bag.equipment["Guardian"] != ""  # umaatras para kasya ang anghel
	var away = Vector3(0, sin(view_pitch), cos(view_pitch)) * (8.0 if big else 4.2)
	preview_camera.position = Vector3(0, 2.2 if big else 1.1, 0) + away.rotated(Vector3.UP, view_yaw)
	preview_camera.basis = Basis.from_euler(Vector3(-view_pitch, view_yaw, 0))

func _process(_delta):
	if preview_model != null:
		gear.pose(preview_model, $"../Player/Rest".sitting)
	if panel.visible:
		# Laging nasa gitna
		panel.position = ((get_viewport().get_visible_rect().size - panel.size) / 2).floor()

# Left click sa character frame: buksan o isara ang stats window
func _input(event):
	var focus = get_node_or_null("../Focus")
	if focus != null and focus.is_open():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if status.get_global_rect().has_point(event.position):
			toggle_stats()
			get_viewport().set_input_as_handled()  # hindi iikot ang camera

func toggle_stats():
	panel.visible = not panel.visible
	var bag = get_node_or_null("../Bag")
	if panel.visible and bag != null:
		bag.panel.visible = false  # isa lang ang bukas sa gitna

func refresh():
	info.text = "%s  Lv. %d" % [stats.player_name, stats.level]
	title_label.text = info.text
	set_bar(hp_label, hp_bar, "HP", stats.hp, stats.max_hp())
	set_bar(sp_label, sp_bar, "SP", stats.sp, stats.max_sp())
	set_bar(exp_label, exp_bar, "EXP", stats.experience, stats.exp_needed())
	points_label.text = "Stat points: %d" % stats.points
	for key in rows:
		var extra = stats.gear.get(key, 0)
		rows[key][0].text = "%s: %d" % [key, stats.attributes[key]] + (" (+%d)" % extra if extra > 0 else "")
		rows[key][1].disabled = stats.points == 0

	var now = stats.derived()
	for key in derived_labels:
		var value = now[key]
		var text = str(value)
		if key in ["P.PEN", "M.PEN", "CRIT", "CRIT DMG", "CDR", "STEAL", "CRIT RES"] or key.ends_with("DMG") or key.ends_with("RES"):
			text = "%.1f%%" % value
		elif key in ["ATK SPD", "MOVE SPD"]:
			text = "%.2f" % value
		derived_labels[key].text = text

	# Itsura ng character
	var bag = get_node_or_null("../Bag")
	if bag != null:
		update_preview_camera()
		for model in models:
			gear.apply(model, bag.shown_equipment())

func set_bar(label, bar, title, value, maximum):
	label.text = "%s %d / %d" % [title, value, maximum]
	bar.max_value = maximum
	bar.value = value

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_X:
			stats.add_exp(50)  # pang-test lang
