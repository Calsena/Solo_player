extends Node3D

# Malaking plaza sa harap ng kastilyo: isang higanteng fountain sa gitna na may 20 buga ng tubig, at palengke sa magkabilang gilid
const AREA = Rect2(-250, 30, 500, 520)  # sakop ng plaza (X, Z)
const CENTER = Vector2(0, 290)  # gitna ng AREA
const RADIUS = 60.0  # laki ng fountain
const JETS = 20
const JET_RING = 44.0  # layo ng mga buga mula sa gitna
const JET_HEIGHT = 45.0  # taas na inaabot ng tubig
# Parisukat na iniikutan ng kabayo (ginagamit ng horse.gd)
const BLOCK = Rect2(-62, 228, 124, 124)
const FAR = 1500.0  # layo na iginuguhit pa ang fountain
const SEEN = 600.0  # layo na gumagana pa ang tubig

@onready var player = $"../../Player"

var water = Node3D.new()  # tilamsik; nakatago (at hindi gumagana) kapag malayo
var materials = {}

func _ready():
	add_floor(AREA.size, AREA.get_center(), 0.2, "b5ab97")
	add_floor(Vector2(12, AREA.size.y), AREA.get_center(), 0.26, "9c7a4f")  # gitnang daan
	add_child(water)
	var middle = Vector3(CENTER.x, 0, CENTER.y)
	# Paligid, tubig, at tatlong palapag na mangkok sa gitna: [radius sa itaas, radius sa ibaba, taas, gitna (Y), kulay]
	for part in [
		[RADIUS, RADIUS + 1.5, 2.0, 1.0, "8d8a82"],
		[RADIUS - 2.5, RADIUS - 2.5, 0.3, 2.1, "3fa7d6"],
		[5.0, 7.0, 10.0, 7.0, "d8d4c8"],
		[16.0, 5.0, 3.0, 13.0, "d8d4c8"],
		[14.5, 14.5, 0.3, 14.6, "3fa7d6"],
		[2.5, 3.5, 8.0, 18.0, "d8d4c8"],
		[8.0, 2.5, 2.0, 23.0, "d8d4c8"],
		[7.0, 7.0, 0.3, 24.1, "3fa7d6"],
	]:
		add_cylinder(part[0], part[1], part[2], middle + Vector3(0, part[3], 0), part[4])

	# 20 buga ng tubig paitaas, nakapaikot sa fountain
	# Patag na patak na nakaharap sa camera: 2 tatsulok lang sa halip na 12 ng kahon
	var drop = QuadMesh.new()
	drop.size = Vector2.ONE * 1.4
	var wet = StandardMaterial3D.new()
	wet.albedo_color = Color("bfefff")
	wet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wet.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	wet.billboard_keep_scale = true
	drop.material = wet
	for i in JETS:
		var angle = i * TAU / JETS
		var at = middle + Vector3(cos(angle), 0, sin(angle)) * JET_RING
		add_cylinder(0.7, 1.1, 2.0, at + Vector3(0, 3.0, 0), "45454d")  # nguso
		add_spray(drop, at + Vector3(0, 4.0, 0), JET_HEIGHT)
	add_spray(drop, middle + Vector3(0, 24.5, 0), 20.0)  # tuktok

	# Harang sa paglalakad (bilog; asul sa mapa)
	$"../../Kingdom1".pools.append([CENTER, RADIUS + 2.0])

	for side in [-1, 1]:
		var sign = Label3D.new()
		sign.text = "PALENGKE"
		sign.position = Vector3(side * 275.0, 30, 40)
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.font_size = 256
		sign.pixel_size = 0.03
		sign.outline_size = 48
		sign.visibility_range_end = SEEN
		add_child(sign)

# Iisang material sa bawat kulay
func paint(color):
	if not materials.has(color):
		var material = StandardMaterial3D.new()
		material.albedo_color = Color(color)
		material.emission_enabled = true
		material.emission = Color(color) * 0.4
		materials[color] = material
	return materials[color]

func add_floor(size, middle, height, color):
	var mesh = BoxMesh.new()
	mesh.size = Vector3(size.x, height, size.y)
	mesh.material = paint(color)
	var part = MeshInstance3D.new()
	part.mesh = mesh
	part.position = Vector3(middle.x, height / 2, middle.y)
	add_child(part)

func add_cylinder(top, bottom, height, at, color):
	var mesh = CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 48 if bottom > 10.0 else 16
	mesh.rings = 0
	mesh.material = paint(color)
	var part = MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	part.visibility_range_end = FAR
	add_child(part)

# Buga na umaabot sa taas na "high" bago bumagsak
func add_spray(mesh, at, high):
	var gravity = 9.8
	var speed = sqrt(2.0 * gravity * high)
	var spray = CPUParticles3D.new()
	spray.mesh = mesh
	spray.position = at
	spray.amount = 50
	spray.fixed_fps = 30  # sapat para sa tubig, kalahati ang trabaho ng CPU
	spray.lifetime = 2.0 * speed / gravity  # pag-akyat at pagbaba
	spray.preprocess = spray.lifetime
	spray.direction = Vector3.UP
	spray.spread = 2.5
	spray.gravity = Vector3(0, -gravity, 0)
	spray.initial_velocity_min = speed * 0.95
	spray.initial_velocity_max = speed
	spray.visibility_aabb = AABB(Vector3(-8, -25, -8), Vector3(16, high + 30, 16))
	water.add_child(spray)

func _process(_delta):
	var at = Vector2(player.position.x, player.position.z)
	water.visible = at.distance_to(at.clamp(AREA.position, AREA.end)) < SEEN
