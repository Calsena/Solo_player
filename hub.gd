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
var power_label = Label.new()
var rows = {}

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

# Stats window na lumalabas kapag naka-hover
func make_character_frame():
	panel.visible = false
	add_child(panel)

	var main = VBoxContainer.new()
	panel.add_child(main)
	main.add_child(title_label)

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
	list.add_child(power_label)

# Kopya ng character na nakaharap sa iyo
func make_preview():
	var holder = SubViewportContainer.new()
	var view = SubViewport.new()
	view.size = Vector2i(140, 240)
	view.own_world_3d = true
	holder.add_child(view)

	var camera = Camera3D.new()
	camera.position = Vector3(0, 1.1, 3.2)
	camera.fov = 45
	view.add_child(camera)
	view.add_child(DirectionalLight3D.new())

	var look = get_node_or_null("../Player/Look")
	if look != null:
		var model = look.duplicate(0)  # kopya na walang script
		model.position = Vector3.ZERO
		model.rotation = Vector3.ZERO
		view.add_child(model)
	return holder

# Buksan kapag nasa frame o stats window ang mouse
func _process(_delta):
	var mouse = get_viewport().get_mouse_position()
	var over_frame = status.get_global_rect().has_point(mouse)
	var over_panel = panel.visible and panel.get_global_rect().has_point(mouse)
	panel.visible = over_frame or over_panel
	if panel.visible:
		panel.position = status.position - Vector2(0, panel.size.y)

func refresh():
	info.text = "%s  Lv. %d" % [stats.player_name, stats.level]
	title_label.text = info.text
	set_bar(hp_label, hp_bar, "HP", stats.hp, stats.max_hp())
	set_bar(sp_label, sp_bar, "SP", stats.sp, stats.max_sp())
	set_bar(exp_label, exp_bar, "EXP", stats.experience, stats.exp_needed())
	points_label.text = "Stat points: %d" % stats.points
	for key in rows:
		rows[key][0].text = "%s: %d" % [key, stats.attributes[key]]
		rows[key][1].disabled = stats.points == 0

	# ATK at DEF kasama ang suot na equipment
	var atk = stats.attributes["STR"]
	var defense = stats.attributes["VIT"]
	var bag = get_node_or_null("../Bag")
	if bag != null:
		atk += bag.bonus.get(bag.equipment["Weapon"], 0)
		defense += bag.bonus.get(bag.equipment["Armor"], 0)
	power_label.text = "ATK: %d   DEF: %d" % [atk, defense]

func set_bar(label, bar, title, value, maximum):
	label.text = "%s %d / %d" % [title, value, maximum]
	bar.max_value = maximum
	bar.value = value

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_X:
			stats.add_exp(50)  # pang-test lang
