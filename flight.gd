extends Node3D

# Flight path at stable sa kanan ng bawat gate at ng pinto ng kastilyo (tanaw mula sa harap)
const NPC = preload("res://npc.gd")
const GATE_AT = 5000.0  # layo ng gate mula sa gitna
const ALONG = 35.0  # layo pakanan mula sa gitna ng gate
const OUT = 30.0  # layo palabas mula sa pader
const SPEED = 250.0
const HEIGHT = 100.0  # mas mataas sa mga tore
const REACH = 4.0
const CASTLE = Vector3(35, 0, -35)  # sa kanan ng pinto ng kastilyo
const GATES = {"South Gate": Vector2(0, 1), "West Gate": Vector2(-1, 0), "East Gate": Vector2(1, 0), "North Gate": Vector2(0, -1), "Castle": Vector2(0, 1)}

@onready var player = $"../Player"

var near = ""  # gate ng kalapit na Tagalipad
var flying = false
var start = Vector2.ZERO
var landing = Vector3.ZERO
var bird = Node3D.new()
var wings = []
var hint = Label.new()
var panel = PanelContainer.new()
var list = VBoxContainer.new()
var time = 0.0

static func spot(title):
	if title == "Castle":
		return CASTLE
	var side = GATES[title]
	var at = side * (GATE_AT + OUT) + Vector2(side.y, -side.x) * ALONG
	return Vector3(at.x, 0, at.y)

func _ready():
	for title in GATES:
		var npc = NPC.new()
		npc.title = "Tagalipad (%s)" % title
		npc.robe = Color("2b5c8a")
		add_child(npc)
		npc.place(spot(title))
		add_box(self, Vector3(0.4, 8, 0.4), spot(title) + Vector3(2.5, 4, 0), Color("4a3020"))
		add_box(self, Vector3(2.5, 1.4, 0.1), spot(title) + Vector3(3.8, 7.2, 0), Color("63e0ff"))

		add_stable(title)

	# Sasakyang ibon
	wings = make_bird(bird)
	bird.visible = false
	add_child(bird)

	var layer = CanvasLayer.new()
	add_child(layer)
	hint.position = Vector2(20, 20)
	hint.add_theme_constant_override("outline_size", 6)
	hint.add_theme_color_override("font_outline_color", Color.BLACK)
	layer.add_child(hint)
	panel.position = Vector2(20, 60)
	panel.visible = false
	panel.add_child(list)
	layer.add_child(panel)

# Bubong sa apat na poste, pader sa likod, dayami, at isang nakaparadang ibon
func add_stable(title):
	var side = GATES[title]
	var right = Vector3(side.y, 0, -side.x)
	var middle = spot(title) + right * 9.0
	for x in [-3.8, 3.8]:
		for z in [-3.8, 3.8]:
			add_box(self, Vector3(0.4, 4, 0.4), middle + Vector3(x, 2, z), Color("4a3020"))
	add_box(self, Vector3(9, 0.4, 9), middle + Vector3(0, 4.2, 0), Color("8a3b32"))
	add_box(self, right.abs() * 0.3 + Vector3(right.z, 0, right.x).abs() * 8 + Vector3(0, 3, 0), middle + right * 3.8 + Vector3(0, 1.5, 0), Color("6b4a2f"))
	add_box(self, Vector3(1.8, 0.8, 1.8), middle + right * 2.0 + Vector3(2.0 * right.z, 0.4, 2.0 * right.x), Color("d9b84a"))
	var parked = Node3D.new()
	parked.position = middle + Vector3(0, 0.9, 0)
	parked.rotation.y = atan2(-right.x, -right.z)  # nakaharap sa labas ng stable
	add_child(parked)
	make_bird(parked)

func make_bird(parent):
	add_box(parent, Vector3(1.4, 0.8, 3.0), Vector3(0, -0.5, 0), Color("8a5a2b"))
	add_box(parent, Vector3(0.7, 0.7, 0.8), Vector3(0, 0, 1.8), Color("f2f0e6"))
	var pair = []
	for x in [-2.2, 2.2]:
		pair.append(add_box(parent, Vector3(3.2, 0.15, 1.4), Vector3(x, -0.3, 0), Color("6b4220")))
	return pair

func add_box(parent, size, at, color):
	var mesh = BoxMesh.new()
	mesh.size = size
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color * 0.4
	mesh.material = material
	var part = MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	parent.add_child(part)
	return part

func _unhandled_input(event):
	if near != "" and not flying and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		panel.visible = not panel.visible
		if panel.visible:
			show_places()

func show_places():
	for child in list.get_children():
		child.queue_free()
	for title in GATES:
		if title != near:
			var button = Button.new()
			button.text = "Lumipad: " + title
			button.focus_mode = Control.FOCUS_NONE
			button.pressed.connect(fly.bind(title))
			list.add_child(button)

func fly(title):
	panel.visible = false
	flying = true
	start = Vector2(player.position.x, player.position.z)
	landing = spot(title) + Vector3(GATES[title].x, 0, GATES[title].y) * 3.0
	player.get_node("Rest").set_sitting(false)
	player.marker.visible = false
	player.set_process(false)  # walang lakad at harang habang nasa ere
	player.set_process_unhandled_input(false)
	bird.visible = true

func _process(delta):
	if flying:
		cruise(delta)
		return
	var found = ""
	for title in GATES:
		if spot(title).distance_to(player.position) <= REACH:
			found = title
	if found != near:
		near = found
		panel.visible = false
	hint.text = "" if near == "" else "E: flight path (%s)" % near

func cruise(delta):
	var goal = Vector2(landing.x, landing.z)
	var at = Vector2(player.position.x, player.position.z).move_toward(goal, SPEED * delta)
	var height = minf(HEIGHT, minf(at.distance_to(start), at.distance_to(goal)) * 0.5)  # akyat at baba
	player.position = Vector3(at.x, height, at.y)
	time += delta
	bird.position = player.position
	bird.rotation.y = atan2(goal.x - start.x, goal.y - start.y)
	for i in 2:
		wings[i].rotation.z = sin(time * 8.0) * 0.4 * (1 if i == 0 else -1)
	hint.text = "Lumilipad... %d m pa" % roundi(at.distance_to(goal))
	if at == goal:
		flying = false
		bird.visible = false
		player.position = landing
		player.target = landing
		player.set_process(true)
		player.set_process_unhandled_input(true)
