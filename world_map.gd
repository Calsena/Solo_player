extends CanvasLayer

# World map: maliit sa kanang itaas; left click para bumukas sa gitna
# Sa malaking mapa (gaya ng WoW): left click para pumasok, right click para lumabas,
# Shift + left click para pumunta doon. Antas: Cosmos > Earth > kingdom
const MAP_SIZE = preload("res://player.gd").MAP_SIZE
const WINDOW = preload("res://ui_window.gd")
const SMALL = 160.0  # laki ng mapa sa screen (pixel)
const BIG = 400.0
const LOCAL = 600.0  # lawak (metro) ng naka-zoom na mini map na sumusunod sa player
const NEAR_WALL = 3000.0  # hanggang ganito sa labas ng pader, kingdom pa rin ang mapa
const KINGDOM_SIZE = preload("res://kingdom.gd").HALF * 2  # lapad ng kingdom sa mundo
const MARGIN = 1.7  # sobrang tanaw sa paligid ng kingdom sa sarili nitong mapa
const SIDE_AWAY = 1000.0  # layo mula sa pader ng gitna ng view sa labas ng Solaria
const GATE_SPAN = 3000.0  # lawak (metro) ng view na iyon
const DRAG = 6.0  # pixel na galaw bago ituring na paghila at hindi click
const MIN_SPAN = 300.0  # pinakamalapit na zoom
const ZOOM_STEP = 1.4
const TERRITORY = 8000.0  # mula sa gitna ng Solaria hanggang hangganan (16 x 16 km)
const VILLAGE = preload("res://village.gd")
const FLIGHT = preload("res://flight.gd")
const HORSE = preload("res://horse.gd")
const AREA_AT = 7400.0  # layo ng pangalan ng lugar mula sa gitna
# [gilid, pangalan, ikot ng teksto]
const AREAS = [
	[Vector2(0, -1), "Kuta ng mga Orc", 0.0], [Vector2(0, 1), "Luntiang Parang", 0.0],
	[Vector2(-1, 0), "Masukal na Gubat", -PI / 2], [Vector2(1, 0), "Libingan ng mga Kaluluwa", PI / 2],
]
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
# pangalan at puwesto sa mundo
const KINGDOMS = {
	"Solaria": Vector3.ZERO, "Valdoria": Vector3(-194000, 0, 8000), "Eldermere": Vector3(-115000, 0, 30000),
	"Frostholm": Vector3(167000, 0, -17000), "Ashenvale": Vector3(45000, 0, 126000), "Drakmoor": Vector3(-22000, 0, 80000),
	"Sunreach": Vector3(-100000, 0, 102000), "Ironhold": Vector3(192000, 0, -155000), "Mistral": Vector3(40000, 0, -81000),
	"Thornwick": Vector3(-118000, 0, -76000), "Ravencrest": Vector3(141000, 0, -91000), "Goldspire": Vector3(-286000, 0, -7000),
	"Oakhaven": Vector3(227000, 0, -54000), "Stormwatch": Vector3(140000, 0, 53000), "Emberfall": Vector3(-49000, 0, -51000),
	"Silverkeep": Vector3(-178000, 0, 85000), "Duskwood": Vector3(81000, 0, -141000), "Highgarde": Vector3(84000, 0, 6000),
	"Seabright": Vector3(404000, 0, -124000), "Wyrmrest": Vector3(369000, 0, -45000), "Lunaris": Vector3(460000, 0, -161000),
	"Stonehelm": Vector3(451000, 0, -94000), "Verdania": Vector3(423000, 0, -24000), "Crimsonford": Vector3(347000, 0, -120000),
	"Galehaven": Vector3(-372000, 0, -151000), "Obsidia": Vector3(-319000, 0, -133000), "Briarholt": Vector3(-321000, 0, -68000),
	"Aurelia": Vector3(-373000, 0, -94000), "Northwind": Vector3(298000, 0, 162000), "Celestine": Vector3(330000, 0, 137000),
}

@onready var player = $"../Player"
@onready var look = $"../Player/Look"
@onready var bag = $"../Bag"
@onready var hud = $"../HUB"

var map = Control.new()
var big_map = Control.new()
var window = PanelContainer.new()
var position_label = Label.new()
var small_frame = PanelContainer.new()  # buong mini map sa kanang itaas
var big_label = Label.new()
var page = "Earth"  # "Cosmos", "Earth", o pangalan ng kingdom
var span = 0.0  # lawak (metro) ng naka-zoom na view sa malaking mapa; 0: buong page
var center = Vector2.ZERO  # gitna ng naka-zoom na view (X, Z sa mundo)
var pressed_at = Vector2.INF  # hawak ang left click mula rito; INF: hindi hawak
var dragging = false
var time = 0.0
var redraw = 0.0  # bago muling iguhit ang mini map
var zoom = 1.0  # liit ng dino-drawing: 1 sa malaking mapa
var coasts = {}  # nakatagong hugis ng lupa para hindi kinukuwenta kada frame
var dot = make_dot()  # tore sa mapa; texture para isang bagsak ang drawing ng lahat

func _ready():
	build_borders.call_deferred()
	make_small()
	make_big()

func make_small():
	var frame = small_frame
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
	map.tooltip_text = "Left click para palakihin\nRight click para pumunta"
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
	list.add_child(make_label("Click: pasok | Hila: galaw | Right: labas | Shift+click: punta | Scroll: zoom", 11))

func make_label(text, size):
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	return label

# Bumubukas sa mapa ng kinaroroonan mo
func open():
	page = home()
	span = 0.0
	pressed_at = Vector2.INF
	dragging = false
	# Nasa labas ng Solaria, kahit aling gilid: naka-zoom agad sa mga mob doon
	var here = Vector2(player.position.x, player.position.z)
	if page == "Solaria" and maxf(absf(here.x), absf(here.y)) > KINGDOM_SIZE / 2:
		var side = Vector2(signf(here.x), 0) if absf(here.x) > absf(here.y) else Vector2(0, signf(here.y))
		# Sa gitna ng mga hanay ang view, katapat ng kinatatayuan mo sa pader
		var out = side.abs()
		center = side * (KINGDOM_SIZE / 2 + SIDE_AWAY) + here * (Vector2.ONE - out)
		span = GATE_SPAN
	window.visible = true
	hud.panel.visible = false  # isa lang ang bukas sa gitna
	bag.panel.visible = false

# Kingdom kung nasa loob o malapit ka, kung hindi Earth
func home():
	for title in KINGDOMS:
		if near(title):
			return title
	return "Earth"

func close():
	window.visible = false

func click_small(event):
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			open()
		elif event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			if home() == "Earth":
				travel(event.position * BIG / SMALL, "Earth")  # posisyon sa sukat ng malaking mapa
			else:  # naka-zoom: sukat mula sa player sa gitna
				var at = (event.position - Vector2(SMALL, SMALL) / 2) * LOCAL / SMALL
				player.move_to(player.position + Vector3(at.x, 0, at.y))
		map.accept_event()

func click_big(event):
	if event is InputEventMouseMotion:
		drag(event)
		return
	if not event is InputEventMouseButton:
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if event.shift_pressed:
				travel(event.position)
			else:
				pressed_at = event.position  # click o hila: malalaman pag-angat
		else:
			if pressed_at != Vector2.INF and not dragging:
				enter(event.position)
			pressed_at = Vector2.INF
			dragging = false
	elif event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			back()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_in(event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_out(event.position)
	big_map.accept_event()

# Hawak ang left click: hinihila ang mapa (sa kingdom na nandoon o malapit ka)
func drag(event):
	if pressed_at == Vector2.INF or page == "Cosmos" or page == "Earth" or not near(page):
		return
	if not dragging:
		if event.position.distance_to(pressed_at) < DRAG:
			return
		dragging = true
	var origin = Vector2(KINGDOMS[page].x, KINGDOMS[page].z)
	if span == 0.0:  # mula sa buong kingdom
		center = origin
		span = KINGDOM_SIZE * MARGIN
	center -= event.relative * span / BIG
	clamp_view()

# Metro bawat pixel ng malaking mapa ayon sa kasalukuyang view
func world_at_point(point):
	var from = center
	var width = span
	if span == 0.0:
		from = Vector2(KINGDOMS[page].x, KINGDOMS[page].z)
		width = KINGDOM_SIZE * MARGIN
	return from + (point - Vector2(BIG, BIG) / 2) * width / BIG

# Zoom na nananatili sa ilalim ng cursor ang itinuturong lugar
func zoom_to(point, width):
	var target = world_at_point(point)
	span = width
	center = target - (point - Vector2(BIG, BIG) / 2) * width / BIG
	clamp_view()

# Hindi lalampas ang gilid ng view sa teritoryo
func clamp_view():
	if not KINGDOMS.has(page) or span == 0.0:
		return
	var origin = Vector2(KINGDOMS[page].x, KINGDOMS[page].z)
	var limit = TERRITORY + 500.0 if page == "Solaria" else KINGDOM_SIZE * MARGIN / 2
	var reach = Vector2.ONE * maxf(limit - span / 2, 0.0)
	center = center.clamp(origin - reach, origin + reach)

func zoom_in(point):
	if page == "Cosmos" or page == "Earth":
		enter(point)
	elif near(page):  # ang malapit na kingdom lang ang may detalye
		var width = span if span > 0.0 else KINGDOM_SIZE * MARGIN
		zoom_to(point, maxf(width / ZOOM_STEP, MIN_SPAN))

func zoom_out(point):
	if span == 0.0:
		back()
	elif span * ZOOM_STEP >= KINGDOM_SIZE * MARGIN:
		span = 0.0
	else:
		zoom_to(point, span * ZOOM_STEP)

func enter(point):
	if page == "Cosmos" and world_at(point) == "Earth":
		page = "Earth"
	elif page == "Earth" and kingdom_at(point) != "":
		page = kingdom_at(point)

func back():
	if span > 0.0:  # mula sa naka-zoom: buong kingdom muna
		span = 0.0
	elif page == "Earth":
		page = "Cosmos"
	elif page != "Cosmos":
		page = "Earth"

func travel(point, shown = page):
	if shown == "Cosmos":
		return
	if shown == page and span > 0.0:
		var spot = world_at_point(point)
		player.move_to(Vector3(spot.x, 0, spot.y))
		return
	var offset = point - Vector2(BIG, BIG) / 2
	if shown != "Earth":
		var at = offset * KINGDOM_SIZE * MARGIN / BIG
		player.move_to(KINGDOMS[shown] + Vector3(at.x, 0, at.y))
	elif kingdom_at(point) != "" and point.distance_to(to_map(KINGDOMS[kingdom_at(point)], BIG)) < 10.0:
		player.move_to(KINGDOMS[kingdom_at(point)])
	else:
		var at = offset * MAP_SIZE / BIG
		player.move_to(Vector3(at.x, 0, at.y))

func inside(title):
	var offset = player.position - KINGDOMS[title]
	return max(abs(offset.x), abs(offset.z)) <= KINGDOM_SIZE / 2

func near(title):
	var offset = player.position - KINGDOMS[title]
	return max(abs(offset.x), abs(offset.z)) <= KINGDOM_SIZE / 2 + NEAR_WALL

# Pataas sa mapa ang -Z (unang tingin ng camera)
func to_map(at, view):
	return Vector2(at.x, at.z) * view / MAP_SIZE + Vector2(view, view) / 2

# Teritoryo sa mapa ng Earth: hati-hati ang bawat lupain, sa pinakamalapit na kingdom napupunta ang lugar
var regions = {}

func territory(title):
	if regions.is_empty():
		build_regions()
	return regions.get(title, PackedVector2Array()).duplicate()

func build_regions():
	var lands = earth_lands()
	var home_land = {}  # kingdom -> lupaing kinalalagyan
	for title in KINGDOMS:
		var spot = to_map(KINGDOMS[title], BIG)
		var best = INF
		for i in lands.size():
			var away = 0.0
			if not Geometry2D.is_point_in_polygon(spot, lands[i]):
				away = INF
				for point in lands[i]:
					away = minf(away, spot.distance_to(point))
			if away < best:
				best = away
				home_land[title] = i
	for title in KINGDOMS:
		var spot = to_map(KINGDOMS[title], BIG)
		var cell = lands[home_land[title]]
		for other in KINGDOMS:
			if other == title or home_land[other] != home_land[title]:
				continue
			# Itabi lang ang bahaging mas malapit kay title kaysa kay other
			var toward = (to_map(KINGDOMS[other], BIG) - spot).normalized()
			var middle = (spot + to_map(KINGDOMS[other], BIG)) / 2
			var along = toward.orthogonal() * BIG * 2
			var half = PackedVector2Array([middle + along, middle - along, middle - along - toward * BIG * 2, middle + along - toward * BIG * 2])
			var pieces = Geometry2D.intersect_polygons(cell, half)
			if pieces.is_empty():
				continue
			cell = pieces[0]
			for piece in pieces:
				if Geometry2D.is_point_in_polygon(spot, piece):
					cell = piece
		regions[title] = cell

func kingdom_at(point):
	for title in KINGDOMS:
		if Geometry2D.is_point_in_polygon(point, territory(title)):
			return title
	return ""

# Hangganan sa mismong mundo: kaparehong hugis ng rehiyon sa Earth map, sa totoong sukat
func build_borders():
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(GOLD, 0.45)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mesh = BoxMesh.new()  # iisang 1 m na kahon, ini-scale sa haba ng bawat gilid
	mesh.material = material
	var borders = Node3D.new()
	borders.name = "Borders"
	get_parent().add_child(borders)
	for title in KINGDOMS:
		var area = territory(title)
		for i in area.size():
			var from = (area[i] - Vector2(BIG, BIG) / 2) * MAP_SIZE / BIG
			var to = (area[(i + 1) % area.size()] - Vector2(BIG, BIG) / 2) * MAP_SIZE / BIG
			var line = to - from
			if line.length() < 1.0:
				continue
			var part = MeshInstance3D.new()
			part.mesh = mesh
			var turned = Basis(Vector3.UP, -line.angle()) * Basis.from_scale(Vector3(line.length(), 8.0, 4.0))
			part.transform = Transform3D(turned, Vector3((from.x + to.x) / 2, 4.0, (from.y + to.y) / 2))
			borders.add_child(part)

func _process(delta):
	time += delta
	if hud.panel.visible or bag.panel.visible:
		close()
	var text = "X %d   Z %d" % [roundi(player.position.x), roundi(player.position.z)]
	position_label.text = text
	small_frame.visible = not window.visible  # mini map lang kapag sarado ang world map
	redraw -= delta
	if redraw <= 0:  # 10 beses bawat segundo lang, sapat na sa mini map
		redraw = 0.1
		map.queue_redraw()
	if window.visible:
		var path = {"Cosmos": "Cosmos", "Earth": "Cosmos > Earth"}
		big_label.text = "%s     %s" % [path.get(page, "Cosmos > Earth > " + page), text]
		window.reset_size()
		window.position = ((get_viewport().get_visible_rect().size - window.size) / 2).floor()
		big_map.queue_redraw()

# Ang maliit na mapa sa kanang itaas: pinaliit na view na bubukas pag-click
func draw_map(canvas, view):
	zoom = view / BIG
	canvas.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * zoom)
	if home() == "Earth":
		draw_page(canvas, "Earth")
	else:
		draw_area(canvas, home(), Vector2(player.position.x, player.position.z), LOCAL)
	canvas.draw_set_transform(Vector2.ZERO)
	zoom = 1.0

	# Hilaga
	canvas.draw_string(ThemeDB.fallback_font, Vector2(view / 2 - 4, 13), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD)

# Naka-zoom na tanaw: mini map (nasa gitna ang player) at world map na na-zoom
func draw_area(canvas, title, from, width):
	var ratio = BIG / width
	var middle = Vector2(BIG, BIG) / 2
	var view = Rect2(from - Vector2(width, width) / 2, Vector2(width, width)).grow(width / 30)
	canvas.draw_rect(Rect2(0, 0, BIG, BIG), Color("4d7f50"))

	var origin = Vector2(KINGDOMS[title].x, KINGDOMS[title].z)
	var ground = Rect2(origin - Vector2(KINGDOM_SIZE, KINGDOM_SIZE) / 2, Vector2(KINGDOM_SIZE, KINGDOM_SIZE))
	canvas.draw_rect(Rect2(middle + (ground.position - from) * ratio, ground.size * ratio), Color("7d9a63"))

	# Pader, kastilyo, at tore, at tore mula sa mismong harang, kaya tugma sa mundo
	for kingdom in get_tree().get_nodes_in_group("kingdom"):
		var base = Vector2(kingdom.position.x, kingdom.position.z)
		for box in kingdom.boxes:
			var wall = Rect2(box.position + base, box.size)
			if view.intersects(wall):
				var size = (wall.size * ratio).max(Vector2(3, 3))  # kita pa rin kahit naka-zoom out
				canvas.draw_rect(Rect2(middle + (wall.position - from) * ratio, size), Color("d8d4c8"))
		for pool in kingdom.pools:
			if view.grow(pool[1]).has_point(pool[0] + base):
				draw_spot(canvas, middle + (pool[0] + base - from) * ratio, maxf(pool[1] * ratio, 2.5), Color("3fa7d6"))
		for tower in kingdom.towers:
			if view.grow(tower[1]).has_point(tower[0] + base):
				draw_spot(canvas, middle + (tower[0] + base - from) * ratio, maxf(tower[1] * ratio, 2.5), Color("8a3b32"))

	if title == "Solaria":
		draw_villages(canvas, from, middle, ratio)
	var offset = $"../Portal".OFFSET
	var gateway = origin + Vector2(offset.x, offset.z)
	if view.has_point(gateway):
		draw_portal(canvas, middle + (gateway - from) * ratio)
	draw_monsters(canvas, from, middle, ratio)
	var at = middle + (Vector2(player.position.x, player.position.z) - from) * ratio
	if player.marker.visible:
		draw_goal(canvas, at, middle + (Vector2(player.target.x, player.target.z) - from) * ratio)
	canvas.draw_arc(at, 14.0, 0, TAU, 24, GOLD, 3.0, true)  # para madaling makita ang sarili
	draw_player(canvas, at)
	if zoom != 1.0:
		draw_name(canvas, Vector2(middle.x, BIG - 16), title, GOLD)
	else:
		if title == "Solaria":
			draw_zones(canvas, from, middle, ratio)
			for area in AREAS:
				var spot = middle + (origin + area[0] * AREA_AT - from) * ratio
				if Rect2(0, 0, BIG, BIG).has_point(spot):
					draw_name(canvas, spot, area[1], Color.WHITE)
		draw_name(canvas, Vector2(middle.x, 22), title.to_upper(), GOLD)
		draw_tip(canvas, from, middle, ratio)
	canvas.draw_rect(Rect2(0, 0, BIG, BIG), BORDER, false, 2.0)

# Naka-zoom: pangalan sa bawat camp. Buong kingdom: isang pangalan bawat uri sa loob ng gilid nito
func draw_zones(canvas, from, middle, ratio):
	var main = get_parent()
	var places = []  # [uri, puwesto sa mundo]
	if BIG / ratio <= 4000.0:
		places = main.camps
	else:
		for group in main.GROUPS:
			var spot = main.at_side(group.side, -1400, group.label)
			places.append([group, Vector2(spot.x, spot.z)])
	var used = []  # puwesto ng mga naisulat na, para hindi magpatong
	for place in places:
		var group = place[0]
		var at = middle + (place[1] - from) * ratio
		if not Rect2(0, 0, BIG, BIG).has_point(at):
			continue
		var text = "%s Lv %d-%d" % [group.name, group.levels[0], group.levels[1]]
		if group.get("boss", false):
			text = "BOSS: %s Lv %d" % [group.name, group.levels[0]]
		at.x = clampf(at.x, 62.0, BIG - 62.0)  # hindi maputol sa gilid ng mapa
		while used.any(func(other): return absf(other.x - at.x) < 110 and absf(other.y - at.y) < 14):
			at.y += 14
		used.append(at)
		draw_name(canvas, at + Vector2(0, -8), text, Color(group.dot))

# Tooltip ng monster na nakatapat ang cursor sa malaking mapa
func draw_tip(canvas, from, middle, ratio):
	var mouse = pointer(canvas)
	var found = null
	var closest = 8.0
	for monster in get_tree().get_nodes_in_group("monster"):
		var at = middle + (Vector2(monster.position.x, monster.position.z) - from) * ratio
		if monster.alive() and at.distance_to(mouse) < closest:
			found = monster
			closest = at.distance_to(mouse)
	if found == null:
		return
	var text = "%s  Lv. %d" % [found.mob_name, found.level]
	var font = ThemeDB.fallback_font
	var size = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12) + Vector2(12, 8)
	var corner = (mouse + Vector2(12, 12)).clamp(Vector2.ZERO, Vector2(BIG, BIG) - size)
	canvas.draw_rect(Rect2(corner, size), Color(0.1, 0.1, 0.12, 0.95))
	canvas.draw_rect(Rect2(corner, size), BORDER, false, 1.0)
	canvas.draw_string(font, corner + Vector2(6, 16), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, found.name_color())

# Tuldok ng buhay na monster: ang world point na "center" ay nasa "middle" ng mapa
func draw_monsters(canvas, center, middle, ratio):
	var size = 4.5 if zoom == 1.0 else 9.0
	for monster in get_tree().get_nodes_in_group("monster"):
		if not monster.alive():
			continue
		var at = middle + (Vector2(monster.position.x, monster.position.z) - center) * ratio
		if Rect2(0, 0, BIG, BIG).has_point(at):
			var boss = monster.is_in_group("boss")
			var grow = 1.8 if boss else 1.0
			draw_spot(canvas, at, size * grow, Color.BLACK)
			draw_spot(canvas, at, size * grow * 0.75, monster.map_color)
			if boss and zoom == 1.0:
				draw_name(canvas, at + Vector2(0, -10), monster.mob_name, monster.map_color)

func draw_spot(canvas, at, radius, color):
	canvas.draw_texture_rect(dot, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2), false, color)

func draw_big():
	big_map.mouse_default_cursor_shape = Control.CURSOR_DRAG if dragging else Control.CURSOR_ARROW
	if span > 0.0:
		draw_area(big_map, page, center, span)
	else:
		draw_page(big_map, page)

func draw_page(canvas, shown):
	if shown == "Cosmos":
		draw_worlds(canvas)
	elif shown == "Earth":
		draw_earth(canvas)
	else:
		draw_kingdom(canvas, shown)

# Para mabasa pa rin ang pangalan at palaso kahit pinaliit ang mapa
func pin(canvas, at):
	canvas.draw_set_transform(at * zoom, 0, Vector2.ONE * (1.0 if zoom == 1.0 else 0.8))

func unpin(canvas):
	canvas.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * zoom)

# Walang hover sa maliit na mapa
func pointer(canvas):
	return canvas.get_local_mouse_position() if canvas == big_map else -Vector2.ONE

func draw_earth(canvas):
	draw_sea(canvas)
	for land in earth_lands():
		draw_coast(canvas, land, WORLDS["Earth"].color, false)

	var hovered = kingdom_at(pointer(canvas))
	if hovered != "":
		canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var index = 0
	for title in KINGDOMS:
		index += 1
		if zoom != 1.0:  # tuldok lang sa mini map
			canvas.draw_circle(to_map(KINGDOMS[title], BIG), 3.0, GOLD)
			continue
		var area = territory(title)
		if area.size() < 3:
			continue
		var lit = title == hovered or inside(title)
		var tint = Color.from_hsv(fmod(index * 0.618, 1.0), 0.45, 0.85, 0.75 if lit else 0.45)
		canvas.draw_colored_polygon(area, tint)
		area.append(area[0])
		canvas.draw_polyline(area, Color.WHITE if title == hovered else BORDER, 2.0 if title == hovered else 1.0, true)
	if zoom == 1.0:
		for title in KINGDOMS:
			canvas.draw_set_transform(to_map(KINGDOMS[title], BIG).round(), 0, Vector2.ONE * 0.75)
			canvas.draw_rect(Rect2(-7, -3, 14, 9), GOLD)
			for x in [-7, -2, 3]:
				canvas.draw_rect(Rect2(x, -8, 4, 5), GOLD)
		canvas.draw_set_transform(Vector2.ZERO)
	# Pangalan ng naka-hover o kinaroroonan lang, para hindi magpatong-patong
	for title in KINGDOMS:
		if title == hovered or inside(title):
			draw_name(canvas, to_map(KINGDOMS[title], BIG) + Vector2(0, 22), title, Color.WHITE)

	var at = to_map(player.position, BIG)
	if player.marker.visible:
		draw_goal(canvas, at, to_map(player.target, BIG))
	draw_player(canvas, at)
	if zoom == 1.0:
		draw_name(canvas, Vector2(BIG / 2, 28), "EARTH", GOLD)
	canvas.draw_rect(Rect2(0, 0, BIG, BIG), BORDER, false, 2.0)

func draw_kingdom(canvas, title):
	var ratio = BIG / (KINGDOM_SIZE * MARGIN)
	var middle = Vector2(BIG, BIG) / 2
	var half = KINGDOM_SIZE / 2 * ratio
	canvas.draw_rect(Rect2(0, 0, BIG, BIG), Color("4d7f50"))
	canvas.draw_rect(Rect2(middle - Vector2(half, half), Vector2(half, half) * 2), Color("7d9a63"))
	if title == "Solaria":
		if zoom == 1.0:
			for area in AREAS:
				canvas.draw_set_transform(middle + area[0] * AREA_AT * ratio, area[2])
				canvas.draw_string_outline(ThemeDB.fallback_font, Vector2(-100, 4), area[1], HORIZONTAL_ALIGNMENT_CENTER, 200, 12, 4, Color(0, 0, 0, 0.7))
				canvas.draw_string(ThemeDB.fallback_font, Vector2(-100, 4), area[1], HORIZONTAL_ALIGNMENT_CENTER, 200, 12, Color.WHITE)
			canvas.draw_set_transform(Vector2.ZERO)

	# Pader na may gate sa apat na gilid, at mga tore
	var corners = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	var gate = 14.0
	var wall = Color("d8d4c8")
	for side in 4:
		var from = middle + corners[side] * half
		var to = middle + corners[(side + 1) % 4] * half
		var center_of_side = (from + to) / 2
		var step = (to - from).normalized() * gate
		canvas.draw_line(from, center_of_side - step, wall, 4.0)
		canvas.draw_line(center_of_side + step, to, wall, 4.0)
		for i in 50:
			var tower = from.lerp(to, i / 50.0)
			if tower.distance_to(center_of_side) > gate:
				canvas.draw_texture_rect(dot, Rect2(tower - Vector2(2.5, 2.5), Vector2(5, 5)), false, Color("8a3b32"))
	# Timog: nasa labas ang pangalan; iba: nasa loob para hindi matakpan ang pamagat at gilid
	draw_name(canvas, middle + Vector2(0, half + 18), "GATE", Color.WHITE)
	draw_name(canvas, middle + Vector2(0, -half + 18), "GATE", Color.WHITE)
	for side in [-1, 1]:
		draw_name(canvas, middle + Vector2(side * (half - 22), 4), "GATE", Color.WHITE)
	draw_castle(canvas, middle + Vector2(0, -26))
	draw_name(canvas, middle + Vector2(0, -40), title, Color.WHITE)

	if title == "Solaria":
		draw_villages(canvas, Vector2.ZERO, middle, ratio)
	var offset = $"../Portal".OFFSET
	var gateway = middle + Vector2(offset.x, offset.z) * ratio + Vector2(-16, -8)  # hiwalay sa puwang ng gate
	draw_portal(canvas, gateway)
	draw_name(canvas, gateway + Vector2(0, -20), "Portal", Color("c77dff"))

	var origin = KINGDOMS[title]
	# Marker ng pupuntahan, kahit nasa labas ka pa ng kingdom na ito
	var goal = Vector2(player.target.x - origin.x, player.target.z - origin.z)
	if player.marker.visible and not near(title) and max(abs(goal.x), abs(goal.y)) <= KINGDOM_SIZE / 2:
		draw_pin(canvas, middle + goal * ratio)
	draw_monsters(canvas, Vector2(origin.x, origin.z), middle, ratio)
	if near(title):
		var at = middle + Vector2(player.position.x - origin.x, player.position.z - origin.z) * ratio
		if player.marker.visible:
			draw_goal(canvas, at, middle + Vector2(player.target.x - origin.x, player.target.z - origin.z) * ratio)
		draw_player(canvas, at)
	if zoom == 1.0:
		draw_name(canvas, Vector2(BIG / 2, 22), "%s (%d x %d km)" % [title.to_upper(), KINGDOM_SIZE / 1000, KINGDOM_SIZE / 1000], GOLD)
		if title == "Solaria":
			draw_zones(canvas, Vector2(origin.x, origin.z), middle, ratio)
		draw_tip(canvas, Vector2(origin.x, origin.z), middle, ratio)
	canvas.draw_rect(Rect2(0, 0, BIG, BIG), BORDER, false, 2.0)

# Mga daan at nayon ng Solaria
func draw_villages(canvas, from, middle, ratio):
	var road = Color("c9a26b")
	for side in [Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1)]:
		canvas.draw_line(middle + (side * KINGDOM_SIZE / 2 - from) * ratio, middle + (side * VILLAGE.ROAD_END - from) * ratio, road, 2.0)
	var ring = PackedVector2Array()
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
		ring.append(middle + (corner * VILLAGE.AT - from) * ratio)
	canvas.draw_polyline(ring, road, 2.0)
	var spots = FLIGHT.places().map(FLIGHT.spot)
	spots.append_array(HORSE.all_stops().values().map(func(stop): return HORSE.flat(stop.spot)))
	for spot in spots:
		var point = middle + (Vector2(spot.x, spot.z) - from) * ratio
		if Rect2(0, 0, BIG, BIG).has_point(point):
			draw_spot(canvas, point, 6.0, Color.BLACK)
			draw_spot(canvas, point, 4.5, Color("63e0ff"))
	for village in VILLAGE.VILLAGES:
		var at = middle + (village.at - from) * ratio
		if not Rect2(0, 0, BIG, BIG).has_point(at):
			continue
		canvas.draw_circle(at, maxf(VILLAGE.SAFE * ratio, 4.0), Color(0.95, 0.8, 0.4, 0.8))
		if zoom == 1.0:
			draw_name(canvas, at + (Vector2(58, 4) if village.at.x == 0 else Vector2(0, 18)), village.name, GOLD)

func draw_name(canvas, at, text, color):
	pin(canvas, at)
	var start = Vector2(-100, 0)
	canvas.draw_string_outline(ThemeDB.fallback_font, start, text, HORIZONTAL_ALIGNMENT_CENTER, 200, 12, 4, Color(0, 0, 0, 0.7))
	canvas.draw_string(ThemeDB.fallback_font, start, text, HORIZONTAL_ALIGNMENT_CENTER, 200, 12, color)
	unpin(canvas)

func draw_castle(canvas, spot):
	pin(canvas, spot)
	canvas.draw_rect(Rect2(Vector2(-7, -3), Vector2(14, 9)), GOLD)
	for x in [-7, -2, 3]:
		canvas.draw_rect(Rect2(Vector2(x, -8), Vector2(4, 5)), GOLD)
	unpin(canvas)

func draw_goal(canvas, at, goal):
	canvas.draw_dashed_line(at, goal, Color(GOLD, 0.8), 1.5, 5.0)
	draw_pin(canvas, goal)

# Pulang pin na tumataas-baba, may singsing sa puwesto
func draw_pin(canvas, goal):
	var red = Color("ff4d3d")
	pin(canvas, goal)
	canvas.draw_arc(Vector2.ZERO, 7.0 + sin(time * 5.0) * 2.0, 0, TAU, 24, red, 2.0, true)
	var head = Vector2(0, -18 + sin(time * 5.0) * 2.0)
	canvas.draw_colored_polygon(PackedVector2Array([head + Vector2(-6, 2), head + Vector2(6, 2), head + Vector2(0, 14)]), red)
	canvas.draw_circle(head, 7.0, red)
	canvas.draw_circle(head, 2.5, Color.WHITE)
	unpin(canvas)

func draw_portal(canvas, at):
	pin(canvas, at)
	canvas.draw_circle(Vector2.ZERO, 11.0, Color("7b2ff7"))
	canvas.draw_circle(Vector2.ZERO, 8.0, Color.BLACK)
	canvas.draw_arc(Vector2.ZERO, 4.5, time * 3.0, time * 3.0 + 4.0, 16, Color("c77dff"), 1.5, true)
	canvas.draw_arc(Vector2.ZERO, 13.0, 0, TAU, 24, Color("c77dff"), 1.0, true)
	unpin(canvas)

# Palaso: nakaturo sa harap ng character
func draw_player(canvas, at):
	var forward = Vector2(sin(look.rotation.y), cos(look.rotation.y))
	var side = forward.orthogonal() * 2.0
	pin(canvas, at)
	at = Vector2.ZERO
	var tip = PackedVector2Array([at + forward * 3.0, at - forward * 2.0 + side, at - forward * 0.8, at - forward * 2.0 - side])
	canvas.draw_circle(at, 4.0, Color(1, 1, 1, 0.14))
	canvas.draw_colored_polygon(tip, Color.WHITE)
	tip.append(tip[0])
	canvas.draw_polyline(tip, Color.BLACK, 0.5, true)
	unpin(canvas)

func draw_sea(canvas):
	canvas.draw_rect(Rect2(0, 0, BIG, BIG), Color("12304a"))
	for i in range(1, 8):  # latitude at longitude
		var line = i * BIG / 8
		canvas.draw_line(Vector2(line, 0), Vector2(line, BIG), Color(1, 1, 1, 0.06))
		canvas.draw_line(Vector2(0, line), Vector2(BIG, line), Color(1, 1, 1, 0.06))

# Paikot na baybayin na may liko-liko; iisang hugis sa iisang seed
func coast(land):
	if not coasts.has(land):
		coasts[land] = shape_coast(land)
	return coasts[land].duplicate()

func shape_coast(land):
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

# Mga lupain ng Earth: parehong hugis sa Cosmos, pinalaki; nasa gitna ang pangunahing lupa
func earth_lands():
	var lands = WORLDS["Earth"].lands
	var center = lands[0][0]
	var shapes = lands.map(coast)
	var reach = 0.0
	for shape in shapes:
		for point in shape:
			var away = (point - center).abs()
			reach = max(reach, away.x, away.y)
	var grow = (BIG / 2 - 8) / reach
	var fit = Transform2D(0.0, Vector2.ONE * grow, 0.0, Vector2(BIG, BIG) / 2 - center * grow)
	return shapes.map(func(shape): return fit * shape)

# Puting bilog; kinukulayan kapag dino-drawing
func make_dot():
	var image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for x in 32:
		for y in 32:
			var away = Vector2(x + 0.5, y + 0.5).distance_to(Vector2(16, 16))
			image.set_pixel(x, y, Color(1, 1, 1, clamp(16.0 - away, 0.0, 1.0)))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func draw_coast(canvas, points, color, lit):
	var edge = points.duplicate()
	edge.append(edge[0])
	canvas.draw_polyline(edge, Color(GOLD, 0.45) if lit else Color(0.45, 0.75, 0.95, 0.18), 10.0, true)  # mababaw na tubig; ginto kapag naka-hover
	canvas.draw_colored_polygon(points, color)
	canvas.draw_polyline(edge, Color.WHITE if lit else color.lightened(0.5), 2.5 if lit else 1.5, true)

# Pangalan ng lupain sa puntong ito; "" kapag dagat
func world_at(point):
	for title in WORLDS:
		for land in WORLDS[title].lands:
			if Geometry2D.is_point_in_polygon(point, coast(land)):
				return title
	return ""

func draw_worlds(canvas):
	draw_sea(canvas)

	var hovered = world_at(pointer(canvas))
	canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hovered == "Earth" else Control.CURSOR_ARROW
	for title in WORLDS:
		var world = WORLDS[title]
		var lit = title == hovered
		var color = world.color.lightened(0.25) if lit else world.color
		for land in world.lands:
			draw_coast(canvas, coast(land), color, lit)
		var note = title.to_upper()
		if title != "Earth" and zoom == 1.0:
			note += " (wala pa)"
		draw_name(canvas, world.label, note, Color.WHITE)

	# Kung nasaan ka (nasa Earth)
	var here = WORLDS["Earth"].label + Vector2(0, -26)
	canvas.draw_circle(here, 4.0, GOLD)
	canvas.draw_arc(here, 7.0 + sin(time * 4.0) * 2.0, 0, TAU, 24, GOLD, 1.5, true)
	canvas.draw_rect(Rect2(0, 0, BIG, BIG), BORDER, false, 2.0)
