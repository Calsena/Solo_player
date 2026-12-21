extends RefCounted

# Ipinapakita sa character ang mga suot at hawak
const ITEMS = preload("res://items.gd")

static func apply(model, equipment):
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

	# Tatlong earrings: kanan, kaliwa, at pangalawa sa kanan
	var ears = [Vector3(-0.27, 1.64, 0), Vector3(0.27, 1.64, 0), Vector3(-0.27, 1.76, -0.08)]
	for i in 3:
		var earring = equipment["Earring %d" % (i + 1)]
		if earring != "":
			add_box(model, Vector3(0.05, 0.09, 0.07), ears[i], color_of(earring))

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

static func color_of(item):
	return Color(ITEMS.DATA[item]["color"])

static func add_box(parent, size, at, color):
	var mesh = BoxMesh.new()
	mesh.size = size
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var part = MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	part.add_to_group("gear")
	parent.add_child(part)
