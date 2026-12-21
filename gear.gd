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
	if equipment["Mask"] != "":
		var mask = color_of(equipment["Mask"])
		add_box(model, Vector3(0.4, 0.22, 0.04), Vector3(0, 1.63, 0.24), mask)
		for x in [-0.255, 0.255]:
			add_box(model, Vector3(0.02, 0.05, 0.45), Vector3(x, 1.68, 0.01), mask)  # tali
	if equipment["Belt"] != "":
		add_box(model, Vector3(0.66, 0.11, 0.42), Vector3(0, 0.85, 0), color_of(equipment["Belt"]))
		add_box(model, Vector3(0.14, 0.13, 0.03), Vector3(0, 0.85, 0.22), Color("f2c94c"))  # buckle
	# Dalawang tattoo bawat braso: taas at baba
	for side in [["R", "ArmR", -1], ["L", "ArmL", 1]]:
		for i in 2:
			var tattoo = equipment["Tattoo %s%d" % [side[0], i + 1]]
			if tattoo != "":
				add_tattoo(model.get_node(side[1]), tattoo, -0.15 - i * 0.22, side[2])
	if equipment["Gloves"] != "":
		for arm in ["ArmR", "ArmL"]:
			add_box(model.get_node(arm), Vector3(0.22, 0.2, 0.24), Vector3(0, -0.57, 0), color_of(equipment["Gloves"]))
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
	if equipment["Elemental"] != "":
		add_elemental(model, equipment["Elemental"])
		add_element_effect(model, equipment["Elemental"])
	if equipment["Guardian"] != "":
		add_guardian(model, color_of(equipment["Guardian"]))
	if equipment["Title"] != "":
		add_title(model, equipment["Title"])
	if equipment["Music"] != "":
		add_music_aura(model, color_of(equipment["Music"]))
	if equipment["Aura"] != "":
		add_aura(model, color_of(equipment["Aura"]))
	if equipment["Vow"] != "":
		add_vow(model, color_of(equipment["Vow"]))

	if equipment["Shoes"] != "":
		for leg in ["LegR", "LegL"]:
			add_box(model.get_node(leg), Vector3(0.28, 0.2, 0.34), Vector3(0, -0.71, 0.04), color_of(equipment["Shoes"]))

	hold(model.get_node("ArmR"), equipment["Right"], -0.02)
	hold(model.get_node("ArmL"), equipment["Left"], 0.02)

# Disenyo sa harap at sa labas ng braso; iba ang hugis bawat tattoo
static func add_tattoo(arm, item, y, side):
	var shapes = {
		"Dragon Tattoo": ["##.", ".##", "##.", ".##"],
		"Wolf Tattoo": ["#.#", "###", "###", ".#."],
		"Phoenix Tattoo": ["#.#", "###", ".#.", "#.#"],
		"Serpent Tattoo": [".##", "#..", "..#", "##."],
	}
	var color = color_of(item)
	for row in 4:
		for col in 3:
			if shapes[item][row][col] != "#":
				continue
			var down = y + (1.5 - row) * 0.04
			add_box(arm, Vector3(0.042, 0.04, 0.008), Vector3((col - 1) * 0.042, down, 0.103), color)
			add_box(arm, Vector3(0.008, 0.04, 0.042), Vector3(side * 0.093, down, (1 - col) * side * 0.042), color)

# Title sa ibabaw ng pangalan
static func add_title(model, item):
	var holder = add_animated(model, "title")
	var label = Label3D.new()
	label.text = "< %s >" % item
	label.modulate = color_of(item)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var in_game = not (model.get_parent() is SubViewport)  # maliit sa mga window para hindi maputol
	label.font_size = 88 if in_game else 48
	label.outline_size = 22 if in_game else 14
	holder.set_meta("height", 2.86 if in_game else 2.68)
	holder.add_child(label)

# Upo o tayo ng kopya ng character sa mga window (kapareho ng look.gd)
static func pose(model, sitting):
	model.position.y = -0.65 if sitting else 0.0
	for leg in ["LegR", "LegL"]:
		model.get_node(leg).rotation.x = -PI / 2 if sitting else 0.0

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

# Maliit na nilalang na umiikot; iba ang hugis ng bawat element
static func add_elemental(model, item):
	var color = color_of(item)
	var light = color.lightened(0.4)
	var body = add_animated(model, "elemental")
	add_box(body, Vector3(0.2, 0.22, 0.16), Vector3.ZERO, color, true)  # katawan
	add_box(body, Vector3(0.16, 0.14, 0.15), Vector3(0, 0.19, 0), light, true)  # ulo
	for x in [-0.035, 0.035]:
		add_box(body, Vector3(0.03, 0.04, 0.02), Vector3(x, 0.2, 0.085), Color.BLACK, true)  # mata
	for x in [-0.16, 0.16]:
		add_box(body, Vector3(0.08, 0.16, 0.08), Vector3(x, -0.01, 0), color, true)  # kamay

	match item:
		"Fire Elemental":  # apoy sa ulo at buntot
			add_box(body, Vector3(0.08, 0.14, 0.08), Vector3(0, 0.33, 0), Color("ffc23d"), true)
			for x in [-0.07, 0.07]:
				add_box(body, Vector3(0.05, 0.09, 0.05), Vector3(x, 0.29, 0), color, true)
			add_box(body, Vector3(0.1, 0.12, 0.08), Vector3(0, -0.17, 0), Color("ffc23d"), true)
		"Water Elemental":  # patak sa ulo at alon sa ibaba
			add_box(body, Vector3(0.07, 0.07, 0.07), Vector3(0, 0.3, 0), color, true)
			add_box(body, Vector3(0.03, 0.05, 0.03), Vector3(0, 0.36, 0), light, true)
			add_box(body, Vector3(0.3, 0.05, 0.22), Vector3(0, -0.14, 0), light, true)
			add_box(body, Vector3(0.18, 0.05, 0.14), Vector3(0, -0.21, 0), color, true)
		"Earth Elemental":  # malalaking bato sa balikat at paa
			for x in [-0.15, 0.15]:
				add_box(body, Vector3(0.12, 0.1, 0.14), Vector3(x, 0.1, 0), color.darkened(0.3), true)
			for x in [-0.07, 0.07]:
				add_box(body, Vector3(0.09, 0.11, 0.11), Vector3(x, -0.17, 0), color.darkened(0.2), true)
			add_box(body, Vector3(0.18, 0.04, 0.17), Vector3(0, 0.28, 0), Color("5f9e4a"), true)  # lumot
		"Wind Elemental":  # ipo-ipo sa ibaba
			for i in 3:
				var width = 0.3 - i * 0.09
				add_box(body, Vector3(width, 0.03, width), Vector3(0, -0.14 - i * 0.07, 0), light, true)

# Effect ng elemental sa mismong character
static func add_element_effect(model, item):
	var color = color_of(item)
	match item:
		"Fire Elemental":  # nag-aapoy ang dalawang kamay
			for arm in ["ArmR", "ArmL"]:
				var flame = add_particles(model.get_node(arm), color, 0.11, 28, 0.55)
				flame.position.y = -0.62
				flame.emission_sphere_radius = 0.13
				flame.initial_velocity_min = 0.3
				flame.initial_velocity_max = 0.8
		"Water Elemental":  # mga bula na umaakyat sa paligid
			var bubbles = add_particles(model, color.lightened(0.2), 0.08, 24, 1.8)
			bubbles.position.y = 0.8
			bubbles.emission_sphere_radius = 0.7
			bubbles.initial_velocity_min = 0.2
			bubbles.initial_velocity_max = 0.5
		"Earth Elemental":  # mga batong umiikot sa may paa
			var rocks = add_animated(model, "rocks")
			for i in 7:
				var angle = TAU * i / 7
				var at = Vector3(cos(angle) * 0.75, 0.2 + (i % 3) * 0.14, sin(angle) * 0.75)
				add_box(rocks, Vector3.ONE * (0.11 + (i % 2) * 0.06), at, color.darkened((i % 3) * 0.15))
		"Wind Elemental":  # mga hanging paikot sa katawan
			var wind = add_animated(model, "wind")
			for i in 3:
				var torus = TorusMesh.new()
				torus.inner_radius = 0.6 - i * 0.04
				torus.outer_radius = 0.63 - i * 0.04
				torus.material = glow(Color(color, 0.6))
				var ring = MeshInstance3D.new()
				ring.mesh = torus
				ring.position.y = 0.45 + i * 0.55
				ring.rotation = Vector3(0.25 if i % 2 == 0 else -0.25, 0, 0.12)
				wind.add_child(ring)

static func add_particles(parent, color, size, amount, lifetime):
	var mesh = BoxMesh.new()
	mesh.size = Vector3.ONE * size
	mesh.material = glow(color)
	var particles = CPUParticles3D.new()
	particles.mesh = mesh
	particles.amount = amount
	particles.lifetime = lifetime
	particles.preprocess = lifetime
	particles.local_coords = true
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.direction = Vector3.UP
	particles.spread = 10.0
	particles.gravity = Vector3.ZERO
	particles.add_to_group("gear")
	parent.add_child(particles)
	return particles

# Malaking anghel na laging nasa likod; kasamang umiikot ng character
static func add_guardian(model, color):
	var angel = add_animated(model, "guardian")
	angel.scale = Vector3.ONE * 1.45
	var body = Color(color, 0.45)  # medyo naaaninag para hindi matakpan ang laro
	var wing = Color(1, 1, 1, 0.45)
	var gold = Color("f2c94c")

	add_box(angel, Vector3(0.62, 0.8, 0.3), Vector3(0, 1.85, 0), body, true)  # dibdib
	add_box(angel, Vector3(0.66, 0.1, 0.32), Vector3(0, 1.5, 0), gold, true)  # sinturon
	add_box(angel, Vector3(0.72, 0.6, 0.34), Vector3(0, 1.15, 0), body, true)  # damit
	add_box(angel, Vector3(0.9, 0.45, 0.36), Vector3(0, 0.65, 0), body, true)
	add_box(angel, Vector3(0.38, 0.38, 0.34), Vector3(0, 2.48, 0), body, true)  # ulo
	add_box(angel, Vector3(0.44, 0.14, 0.4), Vector3(0, 2.68, -0.02), gold, true)  # buhok
	for x in [-0.09, 0.09]:
		add_box(angel, Vector3(0.06, 0.05, 0.02), Vector3(x, 2.5, 0.18), Color("3a5a8a"), true)  # mata
	for x in [-0.42, 0.42]:
		add_box(angel, Vector3(0.17, 0.85, 0.2), Vector3(x, 1.75, 0.05), body, true)  # braso

	var torus = TorusMesh.new()
	torus.inner_radius = 0.2
	torus.outer_radius = 0.27
	torus.material = glow(gold)
	var halo = MeshInstance3D.new()
	halo.mesh = torus
	halo.position.y = 2.82
	angel.add_child(halo)

	# Mga pakpak: apat na hanay ng balahibo bawat gilid
	for side in [-1, 1]:
		var pivot = add_animated(angel, "wing")
		pivot.set_meta("side", side)
		pivot.position = Vector3(side * 0.25, 2.0, -0.12)
		for i in 4:
			var length = 1.35 - i * 0.2
			add_box(pivot, Vector3(length, 0.22, 0.05), Vector3(side * length / 2, 0.5 - i * 0.24, 0), wing, true)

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

# Mga nota na umaakyat paikot (hiwalay sa aura)
static func add_music_aura(model, color):
	var notes = add_animated(model, "notes")
	for i in 6:
		var note = Node3D.new()
		notes.add_child(note)
		var tint = color if i % 2 == 0 else color.lightened(0.45)
		add_box(note, Vector3(0.11, 0.08, 0.05), Vector3.ZERO, tint, true)  # ulo
		add_box(note, Vector3(0.025, 0.24, 0.05), Vector3(0.043, 0.13, 0), tint, true)  # tangkay
		add_box(note, Vector3(0.1, 0.05, 0.05), Vector3(0.09, 0.23, 0), tint, true)  # buntot

# Marriage Vow: isang singsing na umiikot sa buong character, taas-baba
static func add_vow(model, color):
	var vow = add_animated(model, "vow")
	var torus = TorusMesh.new()
	torus.inner_radius = 0.92
	torus.outer_radius = 1.0
	torus.material = glow(color)
	var ring = MeshInstance3D.new()
	ring.mesh = torus
	vow.add_child(ring)
	add_box(vow, Vector3(0.16, 0.16, 0.16), Vector3(0, 0.09, 0.96), Color("ffffff"), true)  # diyamante
	add_box(vow, Vector3(0.1, 0.1, 0.1), Vector3(0, 0.21, 0.96), Color("bfefff"), true)

# Kulay na hindi naaapektuhan ng anino
static func glow(color):
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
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
