extends Node3D

@onready var player = get_parent()
@onready var rest = get_node_or_null("../Rest")

var arms = []
var legs = []
var last_position = Vector3.ZERO
var time = 0.0

func _ready():
	$"../Body".visible = false  # itago ang capsule

	var skin = Color("f1c27d")
	var shirt = Color("2e6fd1")
	var pants = Color("3b3b4f")

	add_box(self, Vector3(0.6, 0.7, 0.35), Vector3(0, 1.15, 0), shirt)
	add_box(self, Vector3(0.5, 0.45, 0.45), Vector3(0, 1.75, 0), skin)
	add_box(self, Vector3(0.56, 0.18, 0.52), Vector3(0, 2.02, -0.02), Color("5a3418"))  # buhok
	for x in [-0.12, 0.12]:
		add_box(self, Vector3(0.07, 0.09, 0.04), Vector3(x, 1.77, 0.23), Color.BLACK)  # mata

	for x in [-0.4, 0.4]:
		arms.append(add_limb(Vector3(x, 1.45, 0), Vector3(0.18, 0.65, 0.2), skin))
	arms[0].name = "ArmR"  # dito ikakabit ang hawak na weapon
	arms[1].name = "ArmL"
	for x in [-0.16, 0.16]:
		legs.append(add_limb(Vector3(x, 0.8, 0), Vector3(0.24, 0.8, 0.26), pants))
	legs[0].name = "LegR"
	legs[1].name = "LegL"

	last_position = player.position

func add_box(parent, size, at, color):
	var mesh = BoxMesh.new()
	mesh.size = size
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var part = MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	parent.add_child(part)

# Kamay o paa na umiikot mula sa balikat o balakang
func add_limb(joint, size, color):
	var pivot = Node3D.new()
	pivot.position = joint
	add_child(pivot)
	add_box(pivot, size, Vector3(0, -size.y / 2, 0), color)
	return pivot

func _process(delta):
	var move = player.position - last_position
	last_position = player.position
	var sitting = rest != null and rest.sitting
	var swing = 0.0

	if move.length() > 0.001 and not sitting:  # hindi naglalakad habang nakasakay
		rotation.y = lerp_angle(rotation.y, atan2(move.x, move.z), 12.0 * delta)
		time += delta
		swing = sin(time * 10.0) * 0.7

	position.y = -0.65 if sitting else (0.7 if player.get_node("Stats").riding else 0.0)  # nakataas sa kabayo
	for i in 2:
		var side = 1 if i == 0 else -1
		arms[i].rotation.x = swing * side
		legs[i].rotation.x = -PI / 2 if sitting else -swing * side
