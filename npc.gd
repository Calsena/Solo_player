extends Node3D

# Simpleng NPC: kusang humaharap at naglalakad kapag ginalaw ang position
var robe = Color("5b2a86")
var title = "Gabay"
var tag = Label3D.new()
var bubble = Label3D.new()  # sinasabi niya sa itaas ng ulo
var arms = []
var legs = []
var last_position = Vector3.ZERO
var time = 0.0
var casting = false  # nakataas ang kamay habang nagsasaboy

func _ready():
	var skin = Color("e0ac69")
	add_box(self, Vector3(0.66, 0.8, 0.4), Vector3(0, 1.15, 0), robe)
	add_box(self, Vector3(0.68, 0.1, 0.42), Vector3(0, 0.85, 0), Color("f2c94c"))  # sinturon
	add_box(self, Vector3(0.5, 0.45, 0.45), Vector3(0, 1.78, 0), skin)
	add_box(self, Vector3(0.6, 0.22, 0.56), Vector3(0, 2.08, -0.03), robe.darkened(0.3))  # hood
	for x in [-0.12, 0.12]:
		add_box(self, Vector3(0.07, 0.09, 0.04), Vector3(x, 1.8, 0.23), Color.BLACK)
	for x in [-0.43, 0.43]:
		arms.append(add_limb(Vector3(x, 1.5, 0), Vector3(0.18, 0.68, 0.2), robe.darkened(0.15)))
	for x in [-0.17, 0.17]:
		legs.append(add_limb(Vector3(x, 0.8, 0), Vector3(0.25, 0.8, 0.27), Color("2b2b30")))
	make_label(tag, title, 2.6, Color("f2c94c"))
	make_label(bubble, "", 3.2, Color.WHITE)
	last_position = position

func make_label(label, text, height, color):
	label.text = text
	label.position.y = height
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 48
	label.outline_size = 14
	add_child(label)

func add_box(parent, size, at, color):
	var mesh = BoxMesh.new()
	mesh.size = size
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true  # para hindi itim ang gilid na walang ilaw
	material.emission = color * 0.35
	mesh.material = material
	var part = MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	parent.add_child(part)

func add_limb(joint, size, color):
	var pivot = Node3D.new()
	pivot.position = joint
	add_child(pivot)
	add_box(pivot, size, Vector3(0, -size.y / 2, 0), color)
	return pivot

# Ilipat agad nang walang lakad
func place(at):
	position = at
	last_position = at

func face(at):
	rotation.y = atan2(at.x - position.x, at.z - position.z)

func _process(delta):
	var move = position - last_position
	last_position = position
	var swing = 0.0
	if move.length() > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(move.x, move.z), 12.0 * delta)
		time += delta
		swing = sin(time * 10.0) * 0.7
	for i in 2:
		var side = 1 if i == 0 else -1
		arms[i].rotation.x = -2.4 if casting and i == 0 else swing * side
		legs[i].rotation.x = -swing * side
