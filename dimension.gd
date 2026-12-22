extends SubViewportContainer

# Sariling mundo para sa cutscene: lagusan, umiikot na player, at ang Gatekeeper
var view = SubViewport.new()
var camera = Camera3D.new()
var rings = []
var hero = Node3D.new()
var keeper = Node3D.new()
var orbit = Node3D.new()  # maliliit na portal na pinagdurugtong niya
var caption = Label.new()
var spinning = true
var clock = 0.0

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.own_world_3d = true
	add_child(view)
	var sky = Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("07010f")
	var world = WorldEnvironment.new()
	world.environment = sky
	view.add_child(world)
	camera.position = Vector3(0, 0, 6)
	view.add_child(camera)
	view.add_child(DirectionalLight3D.new())
	for i in 24:
		var ring = part(view, torus(5.5, 5.62), ["7b2ff7", "3c096c", "4361ee"][i % 3])
		ring.rotation.x = PI / 2
		ring.position.z = -i * 2.5
		rings.append(ring)
		for j in 6:  # mga bituin sa lagusan
			var star = part(ring, SphereMesh.new(), "e0aaff")
			var angle = randf() * TAU
			star.position = Vector3(cos(angle), 0, sin(angle)) * randf_range(6.0, 12.0)
			star.scale = Vector3.ONE * 0.08
	view.add_child(hero)
	make_keeper()
	caption.anchor_top = 0.82
	caption.anchor_right = 1.0
	caption.anchor_bottom = 0.9
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 22)
	caption.add_theme_color_override("font_outline_color", Color.BLACK)
	caption.add_theme_constant_override("outline_size", 8)
	var holder = Control.new()  # para hindi galawin ng container ang puwesto
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	holder.add_child(caption)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func torus(inner, outer):
	var mesh = TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	return mesh

func part(parent, mesh, color, at = Vector3.ZERO):
	var material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(color)
	mesh.material = material
	var node = MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node

func cone(top, bottom, height):
	var mesh = CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	return mesh

func ball(radius):
	var mesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2
	return mesh

# Naka-hoodie at walang mukha
func make_keeper():
	view.add_child(keeper)
	part(keeper, cone(0.55, 1.1, 2.0), "2d2a3e", Vector3(0, -0.6, 0))  # katawan
	part(keeper, ball(0.68), "3a3650", Vector3(0, 0.85, -0.1))  # hood
	part(keeper, cone(0.0, 0.45, 0.6), "3a3650", Vector3(0, 1.55, -0.25))  # tulis ng hood
	part(keeper, ball(0.45), "000000", Vector3(0, 0.78, 0.3))  # butas na mukha
	var rim = part(keeper, torus(0.45, 0.55), "4b4568", Vector3(0, 0.78, 0.58))
	rim.rotation.x = PI / 2
	for side in [-1, 1]:
		var arm = part(keeper, cone(0.18, 0.3, 1.2), "34304a", Vector3(side * 0.85, -0.1, 0.25))
		arm.rotation = Vector3(-0.5, 0, side * 0.8)
		part(keeper, ball(0.16), "c77dff", Vector3(side * 1.3, -0.45, 0.55))
	keeper.add_child(orbit)
	for i in 6:
		var angle = i * TAU / 6
		var portal = part(orbit, torus(0.3, 0.4), "9d4edd", Vector3(cos(angle), sin(angle), -0.15) * 2.4)
		portal.rotation.x = PI / 2
		var thread = part(orbit, cone(0.015, 0.015, 2.4), "7b2ff7", Vector3(cos(angle), sin(angle), -0.6) * 1.2)
		thread.rotation.z = angle - PI / 2

func start(look):
	for child in hero.get_children():
		child.queue_free()
	var model = look.duplicate(0)  # kopya ng character na walang script
	model.position = Vector3(0, -1, 0)
	model.rotation = Vector3.ZERO
	model.scale = Vector3.ONE
	model.visible = true
	hero.add_child(model)
	hero.position = Vector3(0, 0, 1.5)
	spinning = true
	keeper.visible = false
	say("")
	visible = true

# Titigil ang pag-ikot at lilitaw ang Gatekeeper
func meet():
	spinning = false
	keeper.visible = true
	keeper.position = Vector3(0.8, -6, -2)
	var tween = create_tween().set_parallel()
	tween.tween_property(keeper, "position:y", 0.2, 1.2).set_trans(Tween.TRANS_SINE)
	tween.tween_property(hero, "position", Vector3(-2.2, -0.6, 1.5), 1.2)
	tween.tween_property(hero, "rotation", Vector3(0, PI * 0.75, 0), 1.0)

func say(text):
	caption.text = text

func stop():
	visible = false

func _process(delta):
	if not visible:
		return
	clock += delta
	for ring in rings:
		ring.position.z += delta * (14.0 if spinning else 3.0)
		if ring.position.z > 6.0:
			ring.position.z -= 60.0
	if spinning:
		hero.rotate_y(delta * 5.0)
		hero.rotate_z(delta * 2.2)
	else:
		keeper.position.y += sin(clock * 2.0) * delta * 0.15
	orbit.rotate_z(delta * 0.5)
