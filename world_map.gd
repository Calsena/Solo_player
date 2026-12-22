extends CanvasLayer

# World map: maliit sa kanang itaas; left click para bumukas sa gitna
# Sa malaking mapa (gaya ng WoW): left click para pumasok, right click para lumabas,
# Shift + left click para pumunta doon. Antas: Cosmos > Earth > kingdom
const MAP_SIZE = preload("res://player.gd").MAP_SIZE
const WINDOW = preload("res://ui_window.gd")
const SMALL = 160.0  # laki ng mapa sa screen (pixel)
const BIG = 400.0
const GRID = MAP_SIZE / 5  # pagitan ng mga guhit sa mundo
const KINGDOM_SIZE = preload("res://kingdom.gd").HALF * 2  # lapad ng kingdom sa mundo
const MARGIN = 1.2  # sobrang tanaw sa paligid ng kingdom sa sarili nitong mapa
const BORDER = Color("8a6a3a")
const GOLD = Color("f2c94c")
const WORLDS = {
	"Earth": {"color": Color("5f9e62"), "label": Vector2(200, 128), "lands": [
		[Vector2(195, 122), Vector2(105, 68), 7], [Vector2(342, 88), Vector2(30, 40), 3], [Vector2(70, 80), Vector2(30, 24), 11], [Vector2(310, 178), Vector2(16, 11), 5]]},
	"Underworld": {"color": Color("8c4049"), "label": Vector2(105, 300), "lands": [
		[Vector2(105, 295), Vector2(78, 58), 21], [Vector2(48, 362), Vector2(22, 14), 8], [Vector2(178, 356), Vector2(14, 12), 2]]},
	"Elementals": {"color": Color("4f86b8"), "label": Vector2(295, 300), "lands": [
		[Vector2(297, 295), Vector2(72, 62), 40], [Vector2(362, 362), Vector2(18, 15), 13], [Vector2(226, 368), Vector2(15, 10), 17]]},
}
const KINGDOMS = {"Solaria": Vector3.ZERO}  # pangalan at puwesto sa mundo

@onready var player = $"../Player"
@onready var look = $"../Player/Look"
@onready var bag = $"../Bag"
@onready var hud = $"../HUB"

var map = Control.new()
var big_map = Control.new()
var window = PanelContainer.new()
var position_label = Label.new()
var big_label = Label.new()
var page = "Earth"  # "Cosmos", "Earth", o pangalan ng kingdom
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
	map.draw.connect(draw_map.bind(map, SMALL))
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
	big_map.draw.connect(draw_big)
	big_map.gui_input.connect(click_big)
	list.add_child(big_map)

	big_label.add_theme_font_size_override("font_size", 11)
	list.add_child(big_label)
	list.add_child(make_label("Left click: pasok  |  Right click: labas  |  Shift + click: pumunta", 11))

func make_label(text, size):
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	return label

# Bumubukas sa mapa ng kinaroroonan mo
func open():
	page = "Earth"
	for title in KINGDOMS:
		if inside(title):
			page = title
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
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.shift_pressed:
				travel(event.position)
			else:
				enter(event.position)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			back()
	big_map.accept_event()

func enter(point):
	if page == "Cosmos" and world_at(point) == "Earth":
		page = "Earth"
	elif page == "Earth" and kingdom_at(point) != "":
		page = kingdom_at(point)

func back():
	if page == "Earth":
		page = "Cosmos"
	elif page != "Cosmos":
		page = "Earth"

func travel(point):
	if page == "Cosmos":
		return
	var offset = point - Vector2(BIG, BIG) / 2
	if page != "Earth":
		var at = offset * KINGDOM_SIZE * MARGIN / BIG
		player.move_to(KINGDOMS[page] + Vector3(at.x, 0, at.y))
	elif kingdom_at(point) != "":
		player.move_to(KINGDOMS[kingdom_at(point)])
	else:
		var at = offset * MAP_SIZE / BIG
		player.move_to(Vector3(at.x, 0, at.y))

func inside(title):
	var offset = player.position - KINGDOMS[title]
	return max(abs(offset.x), abs(offset.z)) <= KINGDOM_SIZE / 2

# Pataas sa mapa ang -Z (unang tingin ng camera)
func to_map(at, view):
	return Vector2(at.x, at.z) * view / MAP_SIZE + Vector2(view, view) / 2

# Teritoryo ng kingdom sa mapa ng Earth (pinalaki para makita at ma-click)
func territory(title):
	return coast([to_map(KINGDOMS[title], BIG), Vector2(38, 34), 9])

func kingdom_at(point):
	for title in KINGDOMS:
		if Geometry2D.is_point_in_polygon(point, territory(title)):
			return title
	return ""

func _process(delta):
	time += delta
	if hud.panel.visible or bag.panel.visible:
		close()
	var text = "X %d   Z %d" % [roundi(player.position.x), roundi(player.position.z)]
	position_label.text = text
	map.queue_redraw()
	if window.visible:
		var path = {"Cosmos": "Cosmos", "Earth": "Cosmos > Earth"}
		big_label.text = "%s     %s" % [path.get(page, "Cosmos > Earth > " + page), text]
		window.reset_size()
		window.position = ((get_viewport().get_visible_rect().size - window.size) / 2).floor()
		big_map.queue_redraw()

# Ang maliit na mapa sa kanang itaas: buong Earth
func draw_map(canvas, view):
	canvas.draw_rect(Rect2(0, 0, view, view), Color("1f3b34"))

	var half = MAP_SIZE / 2
	for i in range(int(MAP_SIZE / GRID) + 1):
		var at = to_map(Vector3(-half + i * GRID, 0, -half + i * GRID), view)
		canvas.draw_line(Vector2(at.x, 0), Vector2(at.x, view), Color(1, 1, 1, 0.09))
		canvas.draw_line(Vector2(0, at.y), Vector2(view, at.y), Color(1, 1, 1, 0.09))

	# Simulang puwesto
	canvas.draw_arc(to_map(Vector3.ZERO, view), 4.0, 0, TAU, 24, GOLD, 1.5, true)

	for title in KINGDOMS:
		var spot = to_map(KINGDOMS[title], view)
		draw_castle(canvas, spot)
		draw_name(canvas, spot + Vector2(0, 24), title, GOLD)

	var at = to_map(player.position, view)
	if player.marker.visible:
		draw_goal(canvas, at, to_map(player.target, view))
	draw_player(canvas, at)

	# Hilaga at frame
	canvas.draw_string(ThemeDB.fallback_font, Vector2(view / 2 - 4, 13), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD)
	canvas.draw_rect(Rect2(0, 0, view, view), BORDER, false, 2.0)

func draw_big():
	big_map.mouse_default_cursor_shape = Control.CURSOR_ARROW
	if page == "Cosmos":
		draw_worlds(big_map)
	elif page == "Earth":
		draw_earth(big_map)
	else:
		draw_kingdom(big_map, page)

func draw_earth(canvas):
	draw_sea(canvas)
	var land = coast([Vector2(BIG, BIG) / 2, Vector2(205, 195), 7])
	for i in land.size():
		land[i] = land[i].clamp(Vector2(8, 8), Vector2(BIG - 8, BIG - 8))
	canvas.draw_colored_polygon(land, WORLDS["Earth"].color)
	land.append(land[0])
	canvas.draw_polyline(land, Color("b5dcae"), 1.5, true)

	var hovered = kingdom_at(canvas.get_local_mouse_position())
	if hovered != "":
		canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for title in KINGDOMS:
		var area = territory(title)
		canvas.draw_colored_polygon(area, Color(GOLD, 0.45 if title == hovered else 0.2))
		area.append(area[0])
		canvas.draw_polyline(area, Color.WHITE if title == hovered else GOLD, 2.0, true)
		var spot = to_map(KINGDOMS[title], BIG)
		draw_castle(canvas, spot + Vector2(0, -12))
		draw_name(canvas, spot + Vector2(0, 22), title, Color.WHITE)

	var at = to_map(player.position, BIG)
	if player.marker.visible:
		draw_goal(canvas, at, to_map(player.target, BIG))
	draw_player(canvas, at)
	draw_name(canvas, Vector2(BIG / 2, 28), "EARTH", GOLD)
	canvas.draw_rect(Rect2(0, 0, BIG, BIG), BORDER, false, 2.0)

func draw_kingdom(canvas, title):
	var ratio = BIG / (KINGDOM_SIZE * MARGIN)
	var middle = Vector2(BIG, BIG) / 2
	var half = KINGDOM_SIZE / 2 * ratio
	canvas.draw_rect(Rect2(0, 0, BIG, BIG), Color("4d7f50"))
	canvas.draw_rect(Rect2(middle - Vector2(half, half), Vector2(half, half) * 2), Color("7d9a63"))

	# Pader na may gate sa timog, at mga tore
	var corners = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	var gate = 14.0
	var wall = Color("d8d4c8")
	for side in 4:
		var from = middle + corners[side] * half
		var to = middle + corners[(side + 1) % 4] * half
		if side == 2:  # timog
			canvas.draw_line(from, Vector2(middle.x + gate, from.y), wall, 4.0)
			canvas.draw_line(Vector2(middle.x - gate, to.y), to, wall, 4.0)
		else:
			canvas.draw_line(from, to, wall, 4.0)
		for i in 50:
			var tower = from.lerp(to, i / 50.0)
			if side != 2 or abs(tower.x - middle.x) > gate:
				canvas.draw_circle(tower, 2.5, Color("8a3b32"))
	draw_name(canvas, middle + Vector2(0, half + 18), "GATE", Color.WHITE)
	draw_castle(canvas, middle + Vector2(0, -26))
	draw_name(canvas, middle + Vector2(0, -40), "Kastilyo", Color.WHITE)

	var origin = KINGDOMS[title]
	if inside(title):
		var at = middle + Vector2(player.position.x - origin.x, player.position.z - origin.z) * ratio
		if player.marker.visible:
			draw_goal(canvas, at, middle + Vector2(player.target.x - origin.x, player.target.z - origin.z) * ratio)
		draw_player(canvas, at)
	draw_name(canvas, Vector2(BIG / 2, 22), "%s (%d x %d km)" % [title.to_upper(), KINGDOM_SIZE / 1000, KINGDOM_SIZE / 1000], GOLD)
	canvas.draw_rect(Rect2(0, 0, BIG, BIG), BORDER, false, 2.0)

func draw_name(canvas, at, text, color):
	var start = at - Vector2(100, 0)
	canvas.draw_string_outline(ThemeDB.fallback_font, start, text, HORIZONTAL_ALIGNMENT_CENTER, 200, 12, 4, Color(0, 0, 0, 0.7))
	canvas.draw_string(ThemeDB.fallback_font, start, text, HORIZONTAL_ALIGNMENT_CENTER, 200, 12, color)

func draw_castle(canvas, spot):
	canvas.draw_rect(Rect2(spot + Vector2(-7, -3), Vector2(14, 9)), GOLD)
	for x in [-7, -2, 3]:
		canvas.draw_rect(Rect2(spot + Vector2(x, -8), Vector2(4, 5)), GOLD)

func draw_goal(canvas, at, goal):
	canvas.draw_dashed_line(at, goal, Color(GOLD, 0.8), 1.5, 5.0)
	canvas.draw_circle(goal, 4.0, Color("ff6b4a"))
	canvas.draw_arc(goal, 6.0 + sin(time * 5.0) * 1.5, 0, TAU, 24, Color("ff6b4a"), 1.5, true)

# Palaso: nakaturo sa harap ng character
func draw_player(canvas, at):
	var forward = Vector2(sin(look.rotation.y), cos(look.rotation.y))
	var side = forward.orthogonal() * 5.0
	var tip = PackedVector2Array([at + forward * 8.0, at - forward * 5.0 + side, at - forward * 2.0, at - forward * 5.0 - side])
	canvas.draw_circle(at, 11.0, Color(1, 1, 1, 0.14))
	canvas.draw_colored_polygon(tip, Color.WHITE)
	tip.append(tip[0])
	canvas.draw_polyline(tip, Color.BLACK, 1.0, true)

func draw_sea(canvas):
	canvas.draw_rect(Rect2(0, 0, BIG, BIG), Color("12304a"))
	for i in range(1, 8):  # latitude at longitude
		var line = i * BIG / 8
		canvas.draw_line(Vector2(line, 0), Vector2(line, BIG), Color(1, 1, 1, 0.06))
		canvas.draw_line(Vector2(0, line), Vector2(BIG, line), Color(1, 1, 1, 0.06))

# Paikot na baybayin na may liko-liko; iisang hugis sa iisang seed
func coast(land):
	var random = RandomNumberGenerator.new()
	random.seed = land[2]
	var waves = []
	for n in [2, 3, 5, 9, 17]:
		waves.append([n, random.randf() * TAU, 0.6 / (n + 1)])
	var points = PackedVector2Array()
	for i in 72:
		var angle = TAU * i / 72
		var reach = 1.0
		for wave in waves:
			reach += sin(angle * wave[0] + wave[1]) * wave[2]
		points.append(land[0] + Vector2(cos(angle), sin(angle)) * land[1] * reach * 0.85)
	return points

# Pangalan ng lupain sa puntong ito; "" kapag dagat
func world_at(point):
	for title in WORLDS:
		for land in WORLDS[title].lands:
			if Geometry2D.is_point_in_polygon(point, coast(land)):
				return title
	return ""

func draw_worlds(canvas):
	draw_sea(canvas)

	var hovered = world_at(canvas.get_local_mouse_position())
	canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hovered == "Earth" else Control.CURSOR_ARROW
	for title in WORLDS:
		var world = WORLDS[title]
		var lit = title == hovered
		var color = world.color.lightened(0.25) if lit else world.color
		for land in world.lands:
			var points = coast(land)
			var edge = points.duplicate()
			edge.append(edge[0])
			canvas.draw_polyline(edge, Color(GOLD, 0.45) if lit else Color(0.45, 0.75, 0.95, 0.18), 10.0, true)  # mababaw na tubig; ginto kapag naka-hover
			canvas.draw_colored_polygon(points, color)
			canvas.draw_polyline(edge, Color.WHITE if lit else world.color.lightened(0.5), 2.5 if lit else 1.5, true)
		var at = world.label + Vector2(-85, 0)
		var note = title.to_upper() if title == "Earth" else title.to_upper() + " (wala pa)"
		canvas.draw_string_outline(ThemeDB.fallback_font, at, note, HORIZONTAL_ALIGNMENT_CENTER, 170, 12, 4, Color(0, 0, 0, 0.7))
		canvas.draw_string(ThemeDB.fallback_font, at, note, HORIZONTAL_ALIGNMENT_CENTER, 170, 12, Color.WHITE)

	# Kung nasaan ka (nasa Earth)
	var here = WORLDS["Earth"].label + Vector2(0, -26)
	canvas.draw_circle(here, 4.0, GOLD)
	canvas.draw_arc(here, 7.0 + sin(time * 4.0) * 2.0, 0, TAU, 24, GOLD, 1.5, true)
	canvas.draw_rect(Rect2(0, 0, BIG, BIG), BORDER, false, 2.0)
