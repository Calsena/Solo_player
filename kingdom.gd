extends Node3D

# Solaria (unang kingdom): 10 km, mataas na pader na may gate sa apat na gilid, 196 tore, at kastilyo sa gitna
const HALF = 5000.0  # kalahati ng lapad ng kingdom (10 km)
const GATE = 40.0  # lapad ng daanan ng bawat gate
const WALL_HEIGHT = 40.0
const WALL_WIDTH = 10.0
const CASTLE_SCALE = 15.0  # laki ng kastilyo kumpara sa dati (630 x 315 x 360 m)
const CASTLE_FRONT = -48.0  # Z ng harapan ng kastilyo; paatras (hilaga) lang ito lumalaki
const BODY = 0.5  # kapal ng katawan ng player
const GAP_OUT = 0.1  # sapat kahit sa malayong kingdom (bumababa ang katumpakan ng posisyon)

var stone = make_color(Color("8d8a82"))
var roof = make_color(Color("8a3b32"))
var wood = make_color(Color("4a3020"))
var glass = make_color(Color(0.6, 0.6, 0.6, 0.2))  # aninag kapag nakaharang

@onready var player = $"../Player"

var boxes = []  # Rect2 (X, Z) ng pader at kastilyo, lokal sa kingdom
var towers = []  # [gitna (X, Z), radius]
var pools = []  # [gitna (X, Z), radius] ng fountain: bilog na harang, hindi tore
var batches = {}  # magkakaparehong parte ng tore -> [mesh, material, mga puwesto]

func _ready():
	add_to_group("kingdom")
	# Pader sa apat na gilid, may puwang sa gitna para sa gate
	var middle = WALL_HEIGHT / 2
	var width = HALF - GATE / 2
	for side in [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(1, 0, 0)]:
		var along = Vector3(absf(side.z), 0, absf(side.x))  # direksyon ng pader
		var size = along * width + Vector3(absf(side.x), 0, absf(side.z)) * WALL_WIDTH + Vector3(0, WALL_HEIGHT, 0)
		for half in [-1, 1]:
			add_box(size, side * HALF + along * half * (GATE / 2 + width / 2) + Vector3(0, middle, 0), stone)
			# Tig-24 tore bawat kalahati: ang una ay nasa tabi mismo ng gate
			var post = side * HALF + along * half * (GATE / 2 + 12)
			for i in 24:
				add_wall_tower(post.lerp(side * HALF + along * half * HALF, i / 24.0))

	# 4 na tore sa kanto (196 lahat)
	for x in [-HALF, HALF]:
		for z in [-HALF, HALF]:
			add_wall_tower(Vector3(x, 0, z))

	# Kastilyo
	var keep = Vector3(42, 21, 24) * CASTLE_SCALE
	add_box(keep, Vector3(0, keep.y / 2, CASTLE_FRONT - keep.z / 2), stone)
	add_box(Vector3(40, 90, 0.6), Vector3(0, 45, CASTLE_FRONT + 0.15), wood)  # pinto (hindi abot ang stable sa kanan)
	for side in [-1, 1]:
		add_tower(Vector3(side * 24 * CASTLE_SCALE, 0, CASTLE_FRONT - 3 * CASTLE_SCALE), 5.4 * CASTLE_SCALE, 30.0 * CASTLE_SCALE)
		# Tore sa likurang kanto
		add_tower(Vector3(side * 24 * CASTLE_SCALE, 0, CASTLE_FRONT - keep.z + 3 * CASTLE_SCALE), 5.4 * CASTLE_SCALE, 30.0 * CASTLE_SCALE)
		# Toreng bantay sa magkabilang gilid ng pinto
		add_tower(Vector3(side * 85, 0, CASTLE_FRONT), 24.0, 360.0)
	# Pinakamataas na tore sa ibabaw ng gitna
	add_tower(Vector3(0, keep.y, CASTLE_FRONT - keep.z / 2), 60.0, 200.0)
	build_batches()
	add_soldiers()

# Mga sundalong nakahanay sa magkabilang gilid ng daan papasok sa kastilyo
func add_soldiers():
	var multi = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = soldier_mesh()
	var spots = []
	for side in [-1, 1]:
		for x in [12.0, 18.0]:
			for i in 5:
				spots.append(Vector3(side * x, 0, CASTLE_FRONT + 4.0 + i * 4.5))
		boxes.append(Rect2(minf(side * 11.4, side * 18.6), CASTLE_FRONT + 3.4, 7.2, 19.2))
	multi.instance_count = spots.size()
	for i in spots.size():
		multi.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 1.8), spots[i]))  # malalaking bantay
	var node = MultiMeshInstance3D.new()
	node.multimesh = multi
	node.visibility_range_end = 500.0
	add_child(node)

# Isang mesh bawat sundalo (nakaharap sa timog), isang surface bawat kulay
func soldier_mesh():
	var tools = {}
	# [laki, puwesto, kulay]
	var parts = [
		[Vector3(0.8, 1.0, 0.5), Vector3(0, 1.45, 0), "8a1c1c"],  # katawan
		[Vector3(0.6, 0.5, 0.52), Vector3(0, 1.65, 0.02), "a9b0b8"],  # baluti
		[Vector3(0.55, 0.5, 0.5), Vector3(0, 2.2, 0), "e0ac69"],  # ulo
		[Vector3(0.65, 0.3, 0.6), Vector3(0, 2.55, 0), "a9b0b8"],  # helmet
		[Vector3(0.12, 0.35, 0.4), Vector3(0, 2.87, 0), "c1121f"],  # plumahe
		[Vector3(0.1, 3.6, 0.1), Vector3(0.62, 1.8, 0.2), "4a3020"],  # sibat
		[Vector3(0.2, 0.45, 0.08), Vector3(0.62, 3.8, 0.2), "d8dde3"],  # talim
		[Vector3(0.15, 1.1, 0.8), Vector3(-0.52, 1.4, 0.15), "f2c94c"],  # kalasag
	]
	for x in [-0.2, 0.2]:
		parts.append([Vector3(0.3, 0.95, 0.32), Vector3(x, 0.48, 0), "2b2b30"])  # binti
	for x in [-0.51, 0.51]:
		parts.append([Vector3(0.22, 0.85, 0.24), Vector3(x, 1.5, 0), "8a1c1c"])  # braso
	for part in parts:
		var box = BoxMesh.new()
		box.size = part[0]
		if not tools.has(part[2]):
			tools[part[2]] = SurfaceTool.new()
		tools[part[2]].append_from(box, 0, Transform3D(Basis(), part[1]))
	var mesh = ArrayMesh.new()
	for color in tools:
		tools[color].set_material(make_color(Color(color)))
		tools[color].commit(mesh)
	return mesh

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
	towers.append([Vector2(at.x, at.z), radius + BODY])
	var corner = Vector2(signf(at.x), signf(at.z))  # hati sa 4 para hindi iguhit ang wala sa tanaw
	batch([corner, radius, height, "katawan"], radius, radius, height, stone, at + Vector3(0, height / 2, 0))
	batch([corner, radius, height, "bubong"], 0.0, radius * 1.3, radius * 1.5, roof, at + Vector3(0, height + radius * 0.75, 0))

func batch(key, top, bottom, height, material, at):
	if not batches.has(key):
		var mesh = CylinderMesh.new()
		mesh.top_radius = top
		mesh.bottom_radius = bottom
		mesh.height = height
		mesh.radial_segments = 24  # sapat na bilog; 64 ang default at nagpapabagal
		mesh.rings = 0
		batches[key] = [mesh, material, []]
	batches[key][2].append(at)

# Isang MultiMesh sa bawat grupo: iilang draw call na lang imbes na daan-daan
func build_batches():
	for data in batches.values():
		data[0].material = data[1]
		var multi = MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = data[0]
		multi.instance_count = data[2].size()
		for i in data[2].size():
			multi.set_instance_transform(i, Transform3D(Basis(), data[2][i]))
		var node = MultiMeshInstance3D.new()
		node.multimesh = multi
		add_child(node)
	batches.clear()

func add_box(size, at, material):
	var box = BoxMesh.new()
	box.size = size
	add_part(box, at, material)
	if material == stone:
		var flat = Vector2(size.x, size.z)
		boxes.append(Rect2(Vector2(at.x, at.z) - flat / 2, flat).grow(BODY))

func add_part(mesh, at, material):
	mesh.material = material
	var part = MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	add_child(part)

# Itinutulak palabas ang puntong tumama sa pader, tore, o kastilyo (kaya dumudulas sa gilid)
func push_out(point):
	for box in boxes:
		if box.has_point(point):
			var left = point.x - box.position.x
			var right = box.end.x - point.x
			var top = point.y - box.position.y
			var bottom = box.end.y - point.y
			var nearest = min(left, right, top, bottom)
			if nearest == left:
				point.x = box.position.x - GAP_OUT
			elif nearest == right:
				point.x = box.end.x + GAP_OUT
			elif nearest == top:
				point.y = box.position.y - GAP_OUT
			else:
				point.y = box.end.y + GAP_OUT
	for tower in towers + pools:
		if point.distance_to(tower[0]) < tower[1]:
			point = tower[0] + (point - tower[0]).normalized() * (tower[1] + GAP_OUT)
	return point

func solid(point):
	for box in boxes:
		if box.has_point(point):
			return true
	for tower in towers + pools:
		if point.distance_to(tower[0]) < tower[1]:
			return true
	return false
