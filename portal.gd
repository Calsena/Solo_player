extends CanvasLayer

# Black hole portal sa gitna ng bawat kingdom: pasok, pumili ng card, labas sa napili
const KINGDOMS = preload("res://world_map.gd").KINGDOMS
const REACH = 1.5  # gaano kalapit para mahigop
const HEIGHT = 3.0  # taas ng gitna ng portal
const BITS = 90  # bilang ng particles

@onready var player = $"../Player"
@onready var look = $"../Player/Look"
@onready var camera = $"../Camera3D"
@onready var rest = $"../Player/Rest"

var busy = false
var here = ""  # kingdom ng portal na pinasukan
var last_position = null
var swirls = []
var portals = []
var screen = Control.new()  # sumasalo ng mouse habang may cinematic
var bars = []
var fade = ColorRect.new()
var menu = CenterContainer.new()
var cards = {}
var hidden = []
var old_distance = 14.0

func _ready():
	layer = 20
	camera.far = 20000.0  # abot hanggang kabilang dulo ng kingdom
	for title in KINGDOMS:
		make_portal(KINGDOMS[title])
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.visible = false
	add_child(screen)
	for top in [true, false]:  # itim na bar sa taas at baba, parang pelikula
		var bar = ColorRect.new()
		bar.color = Color.BLACK
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0
		bar.anchor_bottom = bar.anchor_top
		bar.grow_vertical = Control.GROW_DIRECTION_END if top else Control.GROW_DIRECTION_BEGIN
		screen.add_child(bar)
		bars.append(bar)
	fade.color = Color(0.02, 0.0, 0.06, 0.0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(fade)
	make_menu()

func glow(color):
	var material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material

func add_mesh(parent, mesh, color, at = Vector3.ZERO):
	mesh.material = glow(color)
	var part = MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	parent.add_child(part)
	return part

func make_portal(spot):
	var stand = Node3D.new()  # paa ng portal; dito pinalalaki at iniikot
	stand.position = spot
	get_parent().add_child.call_deferred(stand)
	portals.append(stand)
	var face = Node3D.new()  # nakatayo
	face.position.y = HEIGHT
	face.rotation.x = PI / 2
	stand.add_child(face)
	var disc = CylinderMesh.new()
	disc.top_radius = 2.4
	disc.bottom_radius = 2.4
	disc.height = 0.05
	add_mesh(face, disc, Color.BLACK)
	var swirl = Node3D.new()
	face.add_child(swirl)
	for ring in [[2.4, 2.75, "7b2ff7"], [2.95, 3.05, "c77dff"]]:
		var torus = TorusMesh.new()
		torus.inner_radius = ring[0]
		torus.outer_radius = ring[1]
		add_mesh(swirl, torus, Color(ring[2]))
	for arm in 4:
		for i in 9:
			var dot = SphereMesh.new()
			dot.radius = 0.04 + i * 0.012
			dot.height = dot.radius * 2
			var angle = arm * TAU / 4 + i * 0.35
			var away = 0.3 + i * 0.23
			for side in [0.07, -0.07]:  # kita sa harap at likod
				add_mesh(swirl, dot.duplicate(), Color("9d4edd"), Vector3(cos(angle) * away, side, sin(angle) * away))
	swirls.append(swirl)

func make_menu():
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.visible = false
	screen.add_child(menu)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	menu.add_child(box)
	var title = Label.new()
	title.text = "Saan mo gustong lumabas?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	box.add_child(title)
	var grid = GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	var icon = castle_icon()
	for name_of in KINGDOMS:
		var card = Button.new()
		card.text = name_of
		card.icon = icon
		card.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		card.custom_minimum_size = Vector2(130, 84)
		card.focus_mode = Control.FOCUS_NONE
		for state in [["normal", "1d1533"], ["hover", "3b2170"], ["pressed", "5a2ea6"], ["disabled", "15151c"]]:
			var style = StyleBoxFlat.new()
			style.bg_color = Color(state[1])
			style.border_color = Color("c77dff") if state[0] != "disabled" else Color("444444")
			style.set_border_width_all(2)
			style.set_corner_radius_all(10)
			card.add_theme_stylebox_override(state[0], style)
		card.pressed.connect(leave.bind(name_of))
		grid.add_child(card)
		cards[name_of] = card
	var cancel = Button.new()
	cancel.text = "Bumalik (Esc)"
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.pressed.connect(func(): leave(here))
	box.add_child(cancel)

func castle_icon():
	var image = Image.create_empty(32, 28, false, Image.FORMAT_RGBA8)
	var gold = Color("f2c94c")
	image.fill_rect(Rect2i(4, 12, 24, 14), gold)
	for x in [2, 13, 24]:
		image.fill_rect(Rect2i(x, 4, 6, 10), gold)
	image.fill_rect(Rect2i(13, 17, 6, 9), Color("4a3020"))
	return ImageTexture.create_from_image(image)

func _process(delta):
	for swirl in swirls:
		swirl.rotate_y(delta * 1.5)
	# Laging nakaharap sa camera, at lumalaki kapag malayo para tanaw pa rin
	for stand in portals:
		var away = camera.global_position - stand.position
		var distance = Vector2(away.x, away.z).length()
		if distance < camera.far:
			stand.rotation.y = atan2(away.x, away.z)
			stand.scale = Vector3.ONE * clampf(distance / 50.0, 1.0, 90.0)
	if busy:
		return
	var at = player.position
	# Kailangang galing sa labas at naglalakad (hindi teleport, load o respawn)
	if last_position != null and at.distance_to(last_position) < 2.0:
		for title in KINGDOMS:
			var spot = KINGDOMS[title]
			if at.distance_to(spot) <= REACH and last_position.distance_to(spot) > REACH:
				enter(title)
				break
	last_position = at

func _input(event):
	if not busy:
		return
	if event is InputEventKey:
		if event.pressed and event.keycode == KEY_ESCAPE and menu.visible:
			leave(here)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and $"../HUB".status.get_global_rect().has_point(event.position):
		get_viewport().set_input_as_handled()

func stop_walking():
	player.target = player.position
	player.marker.visible = false

func show_hud(value):
	if not value:
		hidden = []
		for node in get_parent().find_children("*", "CanvasLayer", true, false):
			if node != self and node.visible:
				hidden.append(node)
	for node in hidden:
		node.visible = value

# Letterbox at zoom ng camera
func cinema(on):
	var tween = create_tween().set_parallel()
	tween.tween_property(bars[0], "offset_bottom", 60.0 if on else 0.0, 0.4)
	tween.tween_property(bars[1], "offset_top", -60.0 if on else 0.0, 0.4)
	tween.tween_property(camera, "distance", 10.0 if on else old_distance, 0.6)

# Mga particle: hinihigop papunta sa portal, o nagbubuo pabalik sa katawan
func particles(spot, forming):
	var hole = spot + Vector3(0, HEIGHT, 0)
	var colors = [Color("c77dff"), Color("7b2ff7"), Color.WHITE]
	for i in BITS:
		var body = spot + Vector3(randf_range(-0.5, 0.5), randf_range(0.1, 2.0), randf_range(-0.3, 0.3))
		var cube = BoxMesh.new()
		cube.size = Vector3.ONE * randf_range(0.06, 0.16)
		var from = hole if forming else body
		var to = body if forming else hole
		var bit = add_mesh(get_parent(), cube, colors[i % 3], from)
		var side = Vector3(randf_range(-2, 2), randf_range(-1, 2), randf_range(-1, 1.5))
		var tween = bit.create_tween()
		tween.tween_interval(randf() * 0.6)
		tween.tween_method(func(t): bit.position = from.lerp(to, t) + side * sin(t * PI), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE)
		tween.tween_callback(bit.queue_free)

func enter(title):
	busy = true
	here = title
	rest.set_sitting(false)
	stop_walking()
	player.position = KINGDOMS[title]
	player.target = player.position
	old_distance = camera.distance
	show_hud(false)
	screen.visible = true
	cinema(true)
	particles(KINGDOMS[title], false)
	var tween = create_tween()
	tween.tween_property(look, "scale", Vector3.ONE * 0.01, 1.0).set_delay(0.2)
	tween.parallel().tween_property(look, "rotation:y", look.rotation.y + TAU * 2, 1.0).set_delay(0.2)
	tween.tween_callback(func(): player.visible = false)
	tween.tween_property(fade, "color:a", 0.92, 0.5).set_delay(0.4)
	tween.tween_callback(open_menu)

func open_menu():
	menu.visible = true
	var i = 0
	for title in cards:
		var card = cards[title]
		card.disabled = title == here
		card.modulate.a = 0.0
		create_tween().tween_property(card, "modulate:a", 1.0, 0.25).set_delay(i * 0.02)
		i += 1

func leave(title):
	if not menu.visible:
		return  # isang pili lang
	menu.visible = false
	var spot = KINGDOMS[title]
	player.position = spot
	player.target = spot
	var tween = create_tween()
	tween.tween_property(fade, "color:a", 0.0, 0.6)
	tween.tween_callback(particles.bind(spot, true))
	tween.tween_interval(0.7)
	tween.tween_callback(func():
		look.rotation.y = 0.0
		player.visible = true)
	tween.tween_property(look, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(cinema.bind(false))
	tween.tween_interval(0.6)
	tween.tween_callback(finish)

func finish():
	screen.visible = false
	show_hud(true)
	last_position = player.position
	busy = false
	player.move_to(player.position + Vector3(0, 0, 4))  # lalabas nang kusa sa portal
