extends CanvasLayer

# Gaya ng WoW: itapat ang cursor sa mob para sa espada, tooltip at ilaw;
# left click para i-target, right click para lumapit at umatake
const REACH = 3.0  # malapit na: kulay ang espada; abo kapag mas malayo
const STOP = 2.0  # hanggang dito lalapit (abot ng auto attack: 2.5)
const SEE = 60.0

@onready var player = $"../Player"
@onready var stats = $"../Player/Stats"
@onready var focus = $"../Focus"

var selected = null
var hovered = null
var chasing = false
var goal = Vector3.ZERO
var pressed_at = Vector2.ZERO
var tooltip = make_panel()
var frame = make_panel()
var ring = MeshInstance3D.new()
var swords = [make_sword(Color("e8e8f0")), make_sword(Color("77777f"))]  # malapit, malayo
var cursor = null

func _ready():
	add_child(tooltip.panel)
	add_child(frame.panel)
	var torus = TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	var material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = material
	ring.mesh = torus
	ring.visible = false
	get_parent().add_child.call_deferred(ring)
	visibility_changed.connect(func():
		if not visible:  # cutscene ng portal
			set_cursor(null)
			chasing = false)

func make_panel():
	var panel = PanelContainer.new()
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	var title = Label.new()
	var info = Label.new()
	info.add_theme_font_size_override("font_size", 12)
	var bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(180, 14)
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill = StyleBoxFlat.new()
	fill.bg_color = Color("2fae4a")
	bar.add_theme_stylebox_override("fill", fill)
	for node in [title, info, bar]:
		box.add_child(node)
	return {"panel": panel, "title": title, "info": info, "bar": bar}

func fill_panel(ui, mob):
	# I-update lang kapag may nagbago; mabigat kung kada frame
	var key = [mob, mob.hp, stats.level]
	ui.panel.visible = true
	if ui.get("key") == key:
		return
	ui.key = key
	ui.title.text = mob.mob_name
	ui.title.add_theme_color_override("font_color", mob.name_color())
	ui.info.text = "Lv. %s  %s\nHP %d / %d" % ["??" if mob.level - stats.level >= 10 else str(mob.level), mob.type, mob.hp, mob.MAX_HP]
	ui.info.add_theme_color_override("font_color", difficulty(mob.level))
	ui.bar.max_value = mob.MAX_HP
	ui.bar.value = mob.hp
	ui.panel.reset_size()

# Kulay ng level ayon sa hirap kumpara sa iyo
func difficulty(level):
	var gap = level - stats.level
	if gap >= 5:
		return Color("ff3b30")  # napakahirap
	if gap >= 3:
		return Color("ff8c1a")  # mahirap
	if gap >= -2:
		return Color("ffe14d")  # kapantay
	if gap >= -6:
		return Color("4cd964")  # madali
	return Color("9a9a9a")  # napakadali

func valid(mob):
	return mob != null and is_instance_valid(mob) and mob.alive()

# Walang physics ang mob, kaya sa screen sinusukat kung natapat ang cursor
func mob_at(mouse):
	var camera = get_viewport().get_camera_3d()
	var best = null
	var closest = INF
	for mob in get_tree().get_nodes_in_group("monster"):
		var center = mob.position + Vector3(0, 0.7, 0)
		if not mob.alive() or mob.position.distance_to(player.position) > SEE or camera.is_position_behind(center):
			continue
		var spot = camera.unproject_position(center)
		var size = spot.distance_to(camera.unproject_position(center + camera.global_basis.x * 0.9))
		var away = spot.distance_to(mouse)
		if away <= maxf(size, 14.0) and away < closest:
			best = mob
			closest = away
	return best

func blocked():
	return not visible or focus.is_open() or get_viewport().gui_get_hovered_control() != null

func set_cursor(texture):
	if texture != cursor:
		cursor = texture
		Input.set_custom_mouse_cursor(texture, Input.CURSOR_ARROW, Vector2(3, 3))

func _unhandled_input(event):
	if not event is InputEventMouseButton or blocked():
		return
	var mob = mob_at(event.position)
	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			pressed_at = event.position
		elif event.position.distance_to(pressed_at) < 6.0:  # hindi pag-ikot ng camera
			selected = mob
			chasing = false
	elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		if mob == null:
			chasing = false  # lakad sa lupa
			return
		selected = mob
		chasing = true
		goal = player.target
		get_viewport().set_input_as_handled()

func chase():
	if player.target != goal:  # may bagong utos na lakad
		chasing = false
		return
	if player.position.distance_to(selected.position) > STOP:
		var away = (player.position - selected.position).normalized()
		player.move_to(selected.position + away * (STOP - 0.2))
	else:
		player.target = player.position
	goal = player.target
	player.marker.visible = false

func _process(_delta):
	if not visible:
		return
	if not valid(selected):
		selected = null
		chasing = false
	if chasing:
		chase()

	var mob = null if blocked() else mob_at(get_viewport().get_mouse_position())
	if hovered != mob:
		if hovered != null and is_instance_valid(hovered):
			hovered.glow(false)
		hovered = mob
		if mob != null:
			mob.glow(true)

	var screen = get_viewport().get_visible_rect().size
	if mob != null:
		set_cursor(swords[0 if player.position.distance_to(mob.position) <= REACH else 1])
		fill_panel(tooltip, mob)
		tooltip.panel.position = screen - tooltip.panel.size - Vector2(12, 90)
	else:
		set_cursor(null)
		tooltip.panel.visible = false

	if selected == null:
		frame.panel.visible = false
	ring.visible = selected != null
	if selected != null:
		fill_panel(frame, selected)
		frame.panel.position = Vector2((screen.x - frame.panel.size.x) / 2, 10)
		ring.position = selected.position + Vector3(0, 0.1, 0)
		ring.mesh.material.albedo_color = selected.name_color()

func make_sword(blade):
	var image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for i in range(2, 22):  # talim: pahilis mula sa dulo
		for w in range(-2, 3):
			paint(image, i + w, i - w, Color.BLACK if abs(w) == 2 else blade)
	for w in range(-6, 7):  # guard
		for t in 3:
			paint(image, 21 + w + t, 21 - w + t, Color("c9a23a"))
	for i in range(23, 30):  # hawakan
		for t in 3:
			paint(image, i + t - 1, i, Color("6b4327"))
	return ImageTexture.create_from_image(image)

func paint(image, x, y, color):
	if x >= 0 and y >= 0 and x < 32 and y < 32:
		image.set_pixel(x, y, color)
