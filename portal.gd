extends CanvasLayer

# Black hole portal sa gitna ng bawat kingdom: pasok, pumili ng card, labas sa napili
const KINGDOMS = preload("res://world_map.gd").KINGDOMS
const OFFSET = Vector3(-90, 0, 4940)  # sa kaliwa ng gate sa timog, sa loob ng pader
const HEIGHT = 15.0  # taas ng gitna ng portal
const BITS = 90  # bilang ng particles
const SEEN = 16000.0  # abot ng buong kingdom (10 km); lampas dito ay nakatago ang portal

@onready var player = $"../Player"
@onready var look = $"../Player/Look"
@onready var camera = $"../Camera3D"
@onready var rest = $"../Player/Rest"

var busy = false
var here = ""  # kingdom ng portal na pinasukan
var last_position = null
var swirls = []
var portals = []
var rituals = []
var waves = []  # mga singsing na hinihigop ng void
var clock = 0.0
var dimension = preload("res://dimension.gd").new()
var story: Tween
var screen = Control.new()  # sumasalo ng mouse habang may cinematic
var bars = []
var fade = ColorRect.new()
var menu = CenterContainer.new()
var cards = {}
var hidden = []
var old_distance = 14.0
var old_pitch = 0.8
var old_yaw = 0.0
var guide = preload("res://guide.gd").new()  # barricade at si Gabay

func _ready():
	layer = 20
	camera.far = 20000.0  # abot hanggang kabilang dulo ng kingdom
	for title in KINGDOMS:
		make_portal(gate(title))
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
	screen.add_child(dimension)
	for bar in bars:
		bar.move_to_front()
	make_menu()
	add_child(guide)
	guide.setup(self)

func gate(title):
	return KINGDOMS[title] + OFFSET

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
	disc.top_radius = 12.0
	disc.bottom_radius = 12.0
	disc.height = 0.1
	add_mesh(face, disc, Color.BLACK)
	var swirl = Node3D.new()
	face.add_child(swirl)
	for ring in [[12.0, 13.2, "7b2ff7"], [14.0, 14.4, "c77dff"]]:
		add_mesh(swirl, torus(ring[0], ring[1]), Color(ring[2]))
	for arm in 6:
		for i in 14:
			var dot = SphereMesh.new()
			dot.radius = 0.1 + i * 0.035
			dot.height = dot.radius * 2
			var angle = arm * TAU / 6 + i * 0.28
			var away = 0.8 + i * 0.78
			for side in [0.2, -0.2]:  # kita sa harap at likod
				add_mesh(swirl, dot.duplicate(), Color("5a189a").lerp(Color("e0aaff"), i / 14.0), Vector3(cos(angle) * away, side, sin(angle) * away))
	swirls.append(swirl)
	for i in 5:
		for side in [0.3, -0.3]:
			waves.append([add_mesh(face, torus(11.6, 11.9), Color("3c096c"), Vector3(0, side, 0)), i / 5.0])
	make_ritual(spot)

func torus(inner, outer):
	var mesh = TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	return mesh

# Ritual circle na may bituin (6 na tulis) at 6 na lalagyan ng apoy
func make_ritual(spot):
	var ritual = Node3D.new()
	ritual.position = spot
	get_parent().add_child.call_deferred(ritual)
	rituals.append(ritual)
	for radius in [18.0, 16.8, 6.0]:
		add_mesh(ritual, torus(radius - 0.25, radius), Color("c1121f"), Vector3(0, 0.05, 0)).scale.y = 0.2
	var points = []
	for i in 6:
		points.append(Vector3(sin(i * TAU / 6), 0, cos(i * TAU / 6)) * 16.8 + Vector3(0, 0.08, 0))
	for i in 6:  # dalawang tatsulok = bituin
		var from = points[i]
		var to = points[(i + 2) % 6]
		var line = BoxMesh.new()
		line.size = Vector3(0.35, 0.05, from.distance_to(to))
		var part = add_mesh(ritual, line, Color("ff4d6d"), (from + to) / 2)
		part.rotation.y = atan2(to.x - from.x, to.z - from.z)
	for point in points:
		make_fire(ritual, point * 1.07 * Vector3(1, 0, 1))

func make_fire(parent, at):
	var post = CylinderMesh.new()
	post.top_radius = 0.2
	post.bottom_radius = 0.45
	post.height = 2.6
	add_mesh(parent, post, Color("2b2b30"), at + Vector3(0, 1.3, 0))
	var bowl = CylinderMesh.new()
	bowl.top_radius = 0.9
	bowl.bottom_radius = 0.35
	bowl.height = 0.6
	add_mesh(parent, bowl, Color("45454d"), at + Vector3(0, 2.8, 0))
	var flame = CPUParticles3D.new()
	var cube = BoxMesh.new()
	cube.size = Vector3.ONE * 0.45
	var material = glow(Color.WHITE)
	material.vertex_color_use_as_albedo = true
	cube.material = material
	flame.mesh = cube
	flame.position = at + Vector3(0, 3.2, 0)
	flame.amount = 30
	flame.lifetime = 0.8
	flame.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flame.emission_sphere_radius = 0.5
	flame.direction = Vector3.UP
	flame.spread = 12.0
	flame.gravity = Vector3(0, 3, 0)
	flame.initial_velocity_min = 0.8
	flame.initial_velocity_max = 2.0
	var shrink = Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	flame.scale_amount_curve = shrink
	var ramp = Gradient.new()
	ramp.set_color(0, Color("fff3b0"))
	ramp.set_color(1, Color("d00000"))
	ramp.add_point(0.4, Color("ff7b00"))
	flame.color_ramp = ramp
	parent.add_child(flame)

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
	# Laging nakaharap sa camera, at lumalaki kapag malayo para tanaw pa rin
	clock += delta
	var each = waves.size() / portals.size()  # bilang ng singsing bawat portal
	for i in portals.size():
		var stand = portals[i]
		var away = camera.global_position - stand.position
		var distance = Vector2(away.x, away.z).length()
		stand.visible = distance < SEEN
		if not stand.visible:
			continue  # portal ng malayong kingdom: huwag i-animate para hindi mag-lag
		stand.rotation.y = atan2(away.x, away.z)
		stand.scale = Vector3.ONE * clampf(sqrt(distance / 200.0), 1.0, 6.0)
		swirls[i].rotate_y(delta * 1.5)
		for wave in waves.slice(i * each, (i + 1) * each):
			var size = 1.0 - fposmod(clock * 0.3 + wave[1], 1.0)
			wave[0].scale = Vector3(size, 1, size)
	for ritual in rituals:
		ritual.visible = camera.global_position.distance_to(ritual.position) < 800.0
	if busy:
		return
	var at = player.position
	# Hindi makakalusot sa barricade; si Gabay ang magpapasok sa iyo
	if last_position != null and guide.blocked(last_position, at):
		player.position = last_position
		stop_walking()
		return
	last_position = at

func _input(event):
	if not busy:
		return
	if event is InputEventKey:
		if event.pressed and event.keycode == KEY_ESCAPE and menu.visible:
			leave(here)
		elif event.pressed and event.keycode == KEY_SPACE and dimension.visible and not menu.visible:
			story.kill()  # laktawan ang cutscene
			open_menu()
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
	tween.tween_property(camera, "distance", 46.0 if on else old_distance, 0.8)
	tween.tween_property(camera, "pitch", deg_to_rad(10) if on else old_pitch, 0.8)

# Anggulo ng camera habang may cinematic: galing sa silangan, tanaw ang portal
func view(distance, pitch, seconds = 1.2):
	var tween = create_tween().set_parallel()
	tween.tween_property(camera, "distance", distance, seconds)
	tween.tween_property(camera, "pitch", deg_to_rad(pitch), seconds)
	tween.tween_property(camera, "yaw", camera.yaw + angle_difference(camera.yaw, PI / 2), seconds)

# Mga particle: hinihigop papunta sa portal, o nagbubuo pabalik sa katawan
func particles(spot, forming):
	var hole = spot + Vector3(0, HEIGHT, 0)
	var colors = [Color("c77dff"), Color("7b2ff7"), Color.WHITE]
	for i in BITS:
		var body = spot + Vector3(randf_range(-0.5, 0.5), randf_range(0.1, 2.0), randf_range(-0.3, 0.3))
		var cube = BoxMesh.new()
		cube.size = Vector3.ONE * randf_range(0.12, 0.35)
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
	old_distance = camera.distance
	old_pitch = camera.pitch
	old_yaw = camera.yaw
	show_hud(false)
	screen.visible = true
	cinema(true)
	guide.guide_in(title, walk_in.bind(gate(title)))  # ihahatid muna ni Gabay

func walk_in(spot):
	view(46.0, 10.0)
	var away = spot - player.position
	look.rotation.y = atan2(away.x, away.z)
	var tween = create_tween()
	tween.tween_method(func(at): player.position = at; player.target = at, player.position, spot, 1.8)
	tween.tween_interval(0.3)
	tween.tween_property(look, "scale", Vector3.ONE * 0.01, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():
		player.visible = false
		particles(spot, false))
	tween.tween_interval(1.5)
	tween.tween_property(fade, "color:a", 1.0, 0.6)
	tween.tween_callback(travel_dimension)

# Cutscene sa ibang dimensyon bago ang mga card
func travel_dimension():
	dimension.start(look)
	story = create_tween()
	story.tween_interval(3.5)
	story.tween_callback(dimension.meet)
	story.tween_interval(1.5)
	for line in ["???: ...may naligaw na naman.", "Gatekeeper: Ako ang nagdurugtong ng mga portal.", "Gatekeeper: Saan mo gustong magpunta?"]:
		story.tween_callback(dimension.say.bind(line))
		story.tween_interval(2.2)
	story.tween_callback(open_menu)

func open_menu():
	menu.visible = true
	dimension.say("")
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
	dimension.stop()
	here = title  # dito ka lalabas
	var spot = gate(title)
	player.position = spot
	player.target = spot
	guide.wait_at_portal(title)
	camera.yaw = PI / 2
	camera.distance = 46.0  # dating layo: tanaw ang buong portal
	camera.pitch = deg_to_rad(10)
	var tween = create_tween()
	tween.tween_property(fade, "color:a", 0.0, 1.5)
	tween.tween_interval(1.0)
	tween.tween_callback(particles.bind(spot, true))
	tween.tween_interval(2.0)
	tween.tween_callback(func():
		look.rotation.y = PI / 2
		look.scale = Vector3.ONE * 0.01
		player.visible = true)
	tween.tween_property(look, "scale", Vector3.ONE, 1.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(1.5)
	tween.tween_callback(guide.guide_out.bind(title, say_goodbye))

func say_goodbye():
	cinema(false)
	create_tween().tween_property(camera, "yaw", camera.yaw + angle_difference(camera.yaw, old_yaw), 0.8)
	create_tween().tween_callback(finish).set_delay(0.9)

func finish():
	screen.visible = false
	show_hud(true)
	last_position = player.position
	busy = false
	guide.entertain(here)
