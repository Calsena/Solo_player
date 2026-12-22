extends Node3D

const MAP_SIZE = 1000000.0  # kapareho ng laki ng Earth sa main.tscn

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
	position = position.move_toward(target, $Stats.derived()["MOVE SPD"] * delta)

	time += delta
	arrow.position.y = 0.3 + sin(time * 5.0) * 0.25
	var size = 1.0 + sin(time * 5.0) * 0.25
	circle.scale = Vector3(size, 1, size)

	if position.is_equal_approx(target):
		marker.visible = false
