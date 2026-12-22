extends Node3D

# Solaria (unang kingdom): 10 km, mataas na pader na may gate, 200 tore, at kastilyo sa hilaga
const HALF = 5000.0  # kalahati ng lapad ng kingdom (10 km)
const GATE = 40.0  # lapad ng daanan sa timog
const WALL_HEIGHT = 40.0
const WALL_WIDTH = 10.0

var stone = make_color(Color("8d8a82"))
var roof = make_color(Color("8a3b32"))
var wood = make_color(Color("4a3020"))
var glass = make_color(Color(0.6, 0.6, 0.6, 0.2))  # aninag kapag nakaharang

@onready var player = $"../Player"

func _ready():
	# Pader: hilaga, kanluran, silangan
	var middle = WALL_HEIGHT / 2
	add_box(Vector3(HALF * 2, WALL_HEIGHT, WALL_WIDTH), Vector3(0, middle, -HALF), stone)
	for side in [-1, 1]:
		add_box(Vector3(WALL_WIDTH, WALL_HEIGHT, HALF * 2), Vector3(side * HALF, middle, 0), stone)
		# Timog: may puwang sa gitna para sa gate
		var width = HALF - GATE / 2
		add_box(Vector3(width, WALL_HEIGHT, WALL_WIDTH), Vector3(side * (GATE / 2 + width / 2), middle, HALF), stone)

	# 200 tore: 4 sa kanto, 50 sa hilaga, tig-49 sa kanluran at silangan, tig-24 sa timog
	for x in [-HALF, HALF]:
		for z in [-HALF, HALF]:
			add_wall_tower(Vector3(x, 0, z))
	add_tower_row(Vector3(-HALF, 0, -HALF), Vector3(HALF, 0, -HALF), 50)
	for side in [-1, 1]:
		add_tower_row(Vector3(side * HALF, 0, -HALF), Vector3(side * HALF, 0, HALF), 49)
		# Timog: ang una ay nasa tabi mismo ng gate
		var gate = Vector3(side * (GATE / 2 + 12), 0, HALF)
		for i in 24:
			add_wall_tower(gate.lerp(Vector3(side * HALF, 0, HALF), i / 24.0))

	# Kastilyo
	add_box(Vector3(42, 21, 24), Vector3(0, 10.5, -60), stone)
	add_box(Vector3(9, 12, 0.6), Vector3(0, 6, -47.85), wood)  # pinto
	for side in [-1, 1]:
		add_tower(Vector3(side * 24, 0, -51), 5.4, 30.0)

# Pantay ang pagitan, hindi kasama ang dalawang dulo
func add_tower_row(from, to, count):
	for i in range(1, count + 1):
		add_wall_tower(from.lerp(to, i / (count + 1.0)))

func add_wall_tower(at):
	add_tower(at, 12.0, 60.0)

func make_color(color):
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.emission_enabled = true  # para hindi itim ang gilid na walang ilaw
	material.emission = color * 0.6
	return material

func add_tower(at, radius, height):
	var body = CylinderMesh.new()
	body.top_radius = radius
	body.bottom_radius = radius
	body.height = height
	add_part(body, at + Vector3(0, height / 2, 0), stone)

	var top = CylinderMesh.new()
	top.top_radius = 0.0
	top.bottom_radius = radius * 1.3
	top.height = radius * 1.5
	add_part(top, at + Vector3(0, height + top.height / 2, 0), roof)

func add_box(size, at, material):
	var box = BoxMesh.new()
	box.size = size
	add_part(box, at, material)

func add_part(mesh, at, material):
	mesh.material = material
	var part = MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	add_child(part)
