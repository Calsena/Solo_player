extends Node3D

const MAP_SIZE = 1000000.0  # kapareho ng laki ng Earth sa main.tscn
const BODY_STEP = 0.5  # pinakamahabang hakbang bago i-check ang harang

var target = Vector3.ZERO
var marker = Node3D.new()
var arrow = Node3D.new()
var circle = MeshInstance3D.new()
var time = 0.0

func _ready():
	var color = StandardMaterial3D.new()
	color.albedo_color = Color.YELLOW
	color.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var tip = CylinderMesh.new()
	tip.top_radius = 0.4
	tip.bottom_radius = 0.0
	tip.height = 0.6
	add_part(tip, color, 0.3)

	var stem = CylinderMesh.new()
	stem.top_radius = 0.15
	stem.bottom_radius = 0.15
	stem.height = 0.6
	add_part(stem, color, 0.9)

	var ring = TorusMesh.new()
	ring.inner_radius = 0.55
	ring.outer_radius = 0.65
	ring.material = color
	circle.mesh = ring

	marker.add_child(arrow)
	marker.add_child(circle)
	marker.top_level = true  # hindi sasama sa paglakad ng player
	marker.visible = false
	add_child(marker)

	# Pangalan sa ulo
	var tag = Label3D.new()
	tag.text = "Novice"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y = 2.4
	tag.font_size = 64
	tag.outline_size = 16
	add_child(tag)

func add_part(mesh, color, height):
	var part = MeshInstance3D.new()
	mesh.material = color
	part.mesh = mesh
	part.position.y = height
	arrow.add_child(part)

func _unhandled_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		var camera = get_viewport().get_camera_3d()
		var from = camera.project_ray_origin(event.position)
		var dir = camera.project_ray_normal(event.position)
		var hit = Plane(Vector3.UP, 0).intersects_ray(from, dir)
		if hit != null:
			move_to(hit)

# Ginagamit ng right click sa lupa at sa world map
func move_to(point):
	$Rest.set_sitting(false)
	var edge = Vector3(MAP_SIZE / 2, 0, MAP_SIZE / 2)
	target = point.clamp(-edge, edge)  # hindi lalampas sa mapa
	marker.position = target
	marker.visible = true
	time = 0.0

func _process(delta):
	walk($Stats.derived()["MOVE SPD"] * delta)

	time += delta
	arrow.position.y = 0.3 + sin(time * 5.0) * 0.25
	var size = 1.0 + sin(time * 5.0) * 0.25
	circle.scale = Vector3(size, 1, size)

	if position.is_equal_approx(target):
		marker.visible = false

# Paunti-unting hakbang para hindi tumagos sa pader kahit mabilis
func walk(step):
	unstuck()
	var start = position
	var left = step
	while left > 0.0 and position != target:
		position = collide(position, position.move_toward(target, min(left, BODY_STEP)))
		left -= BODY_STEP
	# Nakaharang nang tuluyan: tumigil na
	if position.distance_to(start) < step * 0.05:
		target = position
		marker.visible = false

func collide(from, to):
	for kingdom in get_tree().get_nodes_in_group("kingdom"):
		var origin = Vector2(kingdom.position.x, kingdom.position.z)
		var here = Vector2(from.x, from.z) - origin
		var next = Vector2(to.x, to.z) - origin
		if maxf(absf(next.x), absf(next.y)) > kingdom.HALF + 20.0:
			continue  # lampas sa pader: walang haharang dito
		if not kingdom.solid(next):
			continue
		var free = kingdom.push_out(next)
		var moved = Vector3(free.x + origin.x, to.y, free.y + origin.y)
		if kingdom.solid(Vector2(moved.x, moved.z) - origin):  # i-check ulit matapos ma-round
			return from  # sulok: manatili
		return moved
	return to

# Kapag naipit sa loob ng tore o pader (hal. lumang save), ilabas agad
func unstuck():
	for kingdom in get_tree().get_nodes_in_group("kingdom"):
		var origin = Vector2(kingdom.position.x, kingdom.position.z)
		var here = Vector2(position.x, position.z) - origin
		if not kingdom.solid(here):
			continue
		for i in 4:  # baka mapunta sa katabing harang
			here = kingdom.push_out(here)
		position = Vector3(here.x + origin.x, position.y, here.y + origin.y)
		target = position
		marker.visible = false
