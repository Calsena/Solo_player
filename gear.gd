extends RefCounted

# Ipinapakita sa character ang mga suot at hawak
const ITEMS = preload("res://items.gd")
const ANIM = preload("res://gear_anim.gd")

static func apply(model, equipment):
	# Huwag buuin ulit kung walang nagbago, para tuloy-tuloy ang aura
	var worn = str(equipment)
	if model.get_meta("worn", "") == worn:
		return
	model.set_meta("worn", worn)

	for part in model.find_children("*", "Node3D", true, false):
		if part.is_in_group("gear") and not part.is_queued_for_deletion():
			part.get_parent().remove_child(part)
			part.queue_free()

	if equipment["Head"] != "":
		add_box(model, Vector3(0.62, 0.26, 0.58), Vector3(0, 2.04, -0.02), color_of(equipment["Head"]))
	if equipment["Armor"] != "":
		add_box(model, Vector3(0.64, 0.72, 0.39), Vector3(0, 1.15, 0), color_of(equipment["Armor"]))
	if equipment["Cape"] != "":
		add_box(model, Vector3(0.66, 1.0, 0.06), Vector3(0, 0.98, -0.25), color_of(equipment["Cape"]))
	if equipment["Necklace"] != "":
		add_box(model, Vector3(0.24, 0.05, 0.03), Vector3(0, 1.44, 0.21), Color("f2c94c"))
		add_box(model, Vector3(0.08, 0.08, 0.03), Vector3(0, 1.37, 0.21), color_of(equipment["Necklace"]))

	# Tatlong earrings sa bawat tenga
	for side in [["R", -0.27], ["L", 0.27]]:
		for i in 3:
			var earring = equipment["Earring %s%d" % [side[0], i + 1]]
			if earring != "":
				add_box(model, Vector3(0.05, 0.08, 0.07), Vector3(side[1], 1.63 + i * 0.11, -0.02), color_of(earring))

	if equipment["Wings"] != "":
		add_wings(model, color_of(equipment["Wings"]))
	if equipment["Spirit"] != "":
		add_spirit(model, color_of(equipment["Spirit"]))
	if equipment["Aura"] != "":
		add_aura(model, color_of(equipment["Aura"]))

	if equipment["Shoes"] != "":
		for leg in ["LegR", "LegL"]:
			add_box(model.get_node(leg), Vector3(0.28, 0.2, 0.34), Vector3(0, -0.71, 0.04), color_of(equipment["Shoes"]))

	hold(model.get_node("ArmR"), equipment["Right"], -0.02)
	hold(model.get_node("ArmL"), equipment["Left"], 0.02)

static func hold(arm, item, x):
	if item == "":
		return
	if ITEMS.DATA[item]["type"] == "Shield":
		add_box(arm, Vector3(0.44, 0.54, 0.07), Vector3(x * 5, -0.45, 0.16), color_of(item))
		add_box(arm, Vector3(0.14, 0.14, 0.04), Vector3(x * 5, -0.45, 0.21), Color("f2c94c"))
		return

	# Pivot sa kamay, nakatagilid pataas at paharap ang talim
	var grip = Node3D.new()
	grip.position = Vector3(x, -0.6, 0.08)
	grip.rotation.x = deg_to_rad(45)
	grip.add_to_group("gear")
	arm.add_child(grip)
	var length = 0.8 if item == "Sword" else 0.35
	add_box(grip, Vector3(0.07, 0.2, 0.07), Vector3.ZERO, Color("5a3418"))  # hawakan
	add_box(grip, Vector3(0.24, 0.05, 0.1), Vector3(0, 0.12, 0), Color("f2c94c"))  # guard
	add_box(grip, Vector3(0.09, length, 0.04), Vector3(0, 0.14 + length / 2, 0), color_of(item))  # talim

static func add_animated(parent, kind):
	var node = Node3D.new()
	node.set_script(ANIM)
	node.kind = kind
	node.add_to_group("gear")
	parent.add_child(node)
	return node

static func add_wings(model, color):
	for side in [-1, 1]:
		var wing = add_animated(model, "wing")
		wing.set_meta("side", side)
		wing.position = Vector3(side * 0.15, 1.35, -0.32)
		# Tatlong balahibo: pahaba pataas at palabas
		add_box(wing, Vector3(0.6, 0.2, 0.05), Vector3(side * 0.34, 0.28, 0), color)
		add_box(wing, Vector3(0.85, 0.18, 0.05), Vector3(side * 0.55, 0.08, 0), color.darkened(0.1))
		add_box(wing, Vector3(0.55, 0.18, 0.05), Vector3(side * 0.38, -0.12, 0), color.darkened(0.2))

static func add_spirit(model, color):
	var spirit = add_animated(model, "spirit")
	add_box(spirit, Vector3(0.18, 0.18, 0.18), Vector3.ZERO, color, true)
	add_box(spirit, Vector3(0.09, 0.09, 0.09), Vector3(0, 0.17, 0), color.lightened(0.4), true)
	add_box(spirit, Vector3(0.04, 0.05, 0.02), Vector3(-0.045, 0.02, 0.1), Color.BLACK, true)  # mata
	add_box(spirit, Vector3(0.04, 0.05, 0.02), Vector3(0.045, 0.02, 0.1), Color.BLACK, true)

static func add_aura(model, color):
	var aura = add_animated(model, "aura")

	var torus = TorusMesh.new()
	torus.inner_radius = 0.55
	torus.outer_radius = 0.66
	torus.material = glow(color)
	var ring = MeshInstance3D.new()
	ring.mesh = torus
	aura.add_child(ring)

	# Mga butil ng liwanag na umaakyat
	var bit = BoxMesh.new()
	bit.size = Vector3(0.06, 0.14, 0.06)
	bit.material = glow(color)
	var sparks = CPUParticles3D.new()
	sparks.mesh = bit
	sparks.amount = 36
	sparks.lifetime = 1.2
	sparks.preprocess = 1.2  # buo agad ang aura
	sparks.local_coords = true
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	sparks.emission_ring_axis = Vector3.UP
	sparks.emission_ring_radius = 0.62
	sparks.emission_ring_inner_radius = 0.5
	sparks.emission_ring_height = 0.1
	sparks.direction = Vector3.UP
	sparks.spread = 0.0
	sparks.gravity = Vector3.ZERO
	sparks.initial_velocity_min = 0.8
	sparks.initial_velocity_max = 1.6
	aura.add_child(sparks)

# Kulay na hindi naaapektuhan ng anino
static func glow(color):
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material

static func color_of(item):
	return Color(ITEMS.DATA[item]["color"])

static func add_box(parent, size, at, color, bright = false):
	var mesh = BoxMesh.new()
	mesh.size = size
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	if bright:
		material = glow(color)
	mesh.material = material
	var part = MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	part.add_to_group("gear")
	parent.add_child(part)
