extends CanvasLayer

# World map: maliit sa kanang itaas; left click para bumukas sa gitna
# Sa malaking mapa: scroll o - / + para mag-zoom, right click para pumunta doon
const MAP_SIZE = preload("res://player.gd").MAP_SIZE
const WINDOW = preload("res://ui_window.gd")
const SMALL = 160.0  # laki ng mapa sa screen (pixel)
const BIG = 400.0
const GRID = 1000.0  # pagitan ng mga guhit sa mundo
const MAX_ZOOM = 16.0
const BORDER = Color("8a6a3a")
const GOLD = Color("f2c94c")

@onready var player = $"../Player"
@onready var look = $"../Player/Look"
@onready var bag = $"../Bag"
@onready var hud = $"../HUB"

var map = Control.new()
var big_map = Control.new()
var window = PanelContainer.new()
var position_label = Label.new()
var big_label = Label.new()
var zoom_label = Label.new()
var zoom = 1.0
var time = 0.0

func _ready():
	make_small()
	make_big()

func make_small():
	var frame = PanelContainer.new()
	frame.anchor_left = 1.0
	frame.anchor_right = 1.0
	frame.offset_left = -10
	frame.offset_right = -10
	frame.offset_top = 10
	frame.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	frame.mouse_force_pass_scroll_events = false  # hindi mag-zoom ang camera
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.13, 0.15, 0.95)
	style.border_color = BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	frame.add_theme_stylebox_override("panel", style)
	add_child(frame)

	var box = VBoxContainer.new()
	frame.add_child(box)
	var title = make_label("World Map", 14)
	title.add_theme_color_override("font_color", GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	map.custom_minimum_size = Vector2(SMALL, SMALL)
	map.clip_contents = true
	map.tooltip_text = "Left click para palakihin"
	map.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	map.draw.connect(draw_map.bind(map, SMALL, 1.0))
	map.gui_input.connect(click_small)
	box.add_child(map)

	position_label.add_theme_font_size_override("font_size", 11)
	position_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(position_label)

func make_big():
	var top = CanvasLayer.new()  # nasa ibabaw ng action bar at mga frame
	top.layer = 2
	add_child(top)
	var list = WINDOW.build(window, "World Map", BIG, close)
	window.visible = false
	top.add_child(window)

	big_map.custom_minimum_size = Vector2(BIG, BIG)
	big_map.clip_contents = true
	big_map.draw.connect(func(): draw_map(big_map, BIG, zoom))
	big_map.gui_input.connect(click_big)
	list.add_child(big_map)

	var footer = HBoxContainer.new()
	list.add_child(footer)
	big_label.add_theme_font_size_override("font_size", 11)
	big_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(big_label)
	footer.add_child(make_button("-", func(): set_zoom(zoom / 2)))
	zoom_label.custom_minimum_size.x = 40
	zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_child(zoom_label)
	footer.add_child(make_button("+", func(): set_zoom(zoom * 2)))
	list.add_child(make_label("Right click: pumunta  |  Scroll: zoom", 11))

func make_label(text, size):
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	return label

func make_button(text, action):
	var button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(28, 28)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button

func set_zoom(value):
	zoom = clamp(value, 1.0, MAX_ZOOM)

func open():
	window.visible = true
	hud.panel.visible = false  # isa lang ang bukas sa gitna
	bag.panel.visible = false

func close():
	window.visible = false

func click_small(event):
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			open()
		map.accept_event()

func click_big(event):
	if not event is InputEventMouseButton:
		return
	if event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				set_zoom(zoom * 2)
			MOUSE_BUTTON_WHEEL_DOWN:
				set_zoom(zoom / 2)
			MOUSE_BUTTON_RIGHT:
				player.move_to(to_world(event.position, BIG, zoom))
	big_map.accept_event()

# Gitna ng nakikitang bahagi: sumusunod sa character, hindi lalampas sa mapa
func center(level):
	var limit = MAP_SIZE / 2 - MAP_SIZE / level / 2
	return Vector2(player.position.x, player.position.z).clamp(Vector2(-limit, -limit), Vector2(limit, limit))

# Pataas sa mapa ang -Z (unang tingin ng camera)
func to_map(at, view, level):
	return (Vector2(at.x, at.z) - center(level)) * view * level / MAP_SIZE + Vector2(view, view) / 2

func to_world(point, view, level):
	var at = (point - Vector2(view, view) / 2) * MAP_SIZE / (view * level) + center(level)
	return Vector3(at.x, 0, at.y)

func _process(delta):
	time += delta
	if hud.panel.visible or bag.panel.visible:
		close()
	var text = "X %d   Z %d" % [roundi(player.position.x), roundi(player.position.z)]
	position_label.text = text
	map.queue_redraw()
	if window.visible:
		big_label.text = text
		zoom_label.text = "%dx" % zoom
		window.reset_size()
		window.position = ((get_viewport().get_visible_rect().size - window.size) / 2).floor()
		big_map.queue_redraw()

func draw_map(canvas, view, level):
	canvas.draw_rect(Rect2(0, 0, view, view), Color("1f3b34"))

	# Guhit kada GRID; mas pino habang naka-zoom
	var step = GRID / level
	var half = MAP_SIZE / 2
	for i in range(int(MAP_SIZE / step) + 1):
		var world = -half + i * step
		var at = to_map(Vector3(world, 0, world), view, level)
		var color = Color(1, 1, 1, 0.22 if is_zero_approx(world) else 0.09)
		if at.x >= 0 and at.x <= view:
			canvas.draw_line(Vector2(at.x, 0), Vector2(at.x, view), color)
			if view == BIG and at.x < view - 30:
				canvas.draw_string(ThemeDB.fallback_font, Vector2(at.x + 3, view - 4), str(roundi(world)), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1, 0.45))
		if at.y >= 0 and at.y <= view:
			canvas.draw_line(Vector2(0, at.y), Vector2(view, at.y), color)
			if view == BIG and at.y > 12 and at.y < view - 16:
				canvas.draw_string(ThemeDB.fallback_font, Vector2(3, at.y - 2), str(roundi(world)), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1, 0.45))

	# Simulang puwesto
	var home = to_map(Vector3.ZERO, view, level)
	canvas.draw_arc(home, 4.0, 0, TAU, 24, GOLD, 1.5, true)

	var at = to_map(player.position, view, level)
	if player.marker.visible:
		var goal = to_map(player.target, view, level)
		canvas.draw_dashed_line(at, goal, Color(GOLD, 0.8), 1.5, 5.0)
		canvas.draw_circle(goal, 4.0, Color("ff6b4a"))
		canvas.draw_arc(goal, 6.0 + sin(time * 5.0) * 1.5, 0, TAU, 24, Color("ff6b4a"), 1.5, true)

	# Palaso: nakaturo sa harap ng character
	var forward = Vector2(sin(look.rotation.y), cos(look.rotation.y))
	var side = forward.orthogonal() * 5.0
	var tip = PackedVector2Array([at + forward * 8.0, at - forward * 5.0 + side, at - forward * 2.0, at - forward * 5.0 - side])
	canvas.draw_circle(at, 11.0, Color(1, 1, 1, 0.14))
	canvas.draw_colored_polygon(tip, Color.WHITE)
	tip.append(tip[0])
	canvas.draw_polyline(tip, Color.BLACK, 1.0, true)

	# Hilaga at frame
	canvas.draw_string(ThemeDB.fallback_font, Vector2(view / 2 - 4, 13), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD)
	canvas.draw_rect(Rect2(0, 0, view, view), BORDER, false, 2.0)
