extends Node3D

# Kabayo mula sa palengke papunta sa sariling building at pabalik: tumatakbo sa lupa, Go o Cancel lang
const NPC = preload("res://npc.gd")
const TOWN = preload("res://town.gd")
const PLAZA = preload("res://plaza.gd")
const FLIGHT = preload("res://flight.gd")
const REACH = 4.0
const SEEN = 400.0
const NPC_SEEN = 150.0
const SPEED = 80.0
const MOUNT_TIME = 4.0
const ARRIVE_TIME = 3.0

@onready var player = $"../Player"
@onready var stats = $"../Player/Stats"
@onready var look = $"../Player/Look"
@onready var rest = $"../Player/Rest"

var stops = {}  # pangalan -> {spot, stable, pad, out, to}
var obstacles = []  # Rect2 na iniikutan ng kabayo
var masters = {}
var parked = {}
var near = ""
var flying = false  # totoo habang nakasakay (para sa save)
var landing = Vector3.ZERO
var from = ""
var path = PackedVector2Array()
var phase = ""  # "mount", "ride", "arrive"
var t = 0.0
var speed = 0.0
var orbit = 0.0  # ikot ng camera sa paligid ng kabayo
var mount = Node3D.new()
var legs = []
var camera = Camera3D.new()
var old_camera = null
var caption = Label.new()
var hint = Label.new()
var panel = PanelContainer.new()
var list = VBoxContainer.new()
var meshes = {}

# Dalawang dulo ng bawat tindahan: ang dating puwesto sa palengke at ang building nito
static func all_stops():
	var result = {}
	for shop in TOWN.SHOPS:
		var market = TOWN.STALL + shop
		var at = TOWN.stall_position(market)
		var out = TOWN.stall_facing(market)
		var side = Vector2(out.y, -out.x)
		var big = TOWN.STALL_SCALE
		result[market] = {"stable": at, "out": out, "spot": at + out * 8.5 * big + side * 5.0 * big, "pad": at + out * 14.0 * big, "to": shop, "scale": big}
		# Sa building: kabilang gilid ng pinto, hiwalay sa dragon
		out = TOWN.facing(shop)
		side = Vector2(out.y, -out.x)
		at = TOWN.BUILDINGS[shop] - side * 25.0 + out * (TOWN.BUILDING.z / 2 + 16.0)
		result[shop] = {"stable": at, "out": out, "spot": at + out * 10.0 + side * 5.0, "pad": at + out * 14.0, "to": market, "scale": 1.0}
	return result

static func flat(point):
	return Vector3(point.x, 0, point.y)

func _ready():
	stops = all_stops()
	build_obstacles()
	build_graph()
	for title in stops:
		var stop = stops[title]
		var npc = NPC.new()
		npc.title = "Kutsero (%s)" % title
		npc.robe = Color("7a4a24")
		add_child(npc)
		npc.place(flat(stop.spot))
		for mesh in npc.find_children("*", "GeometryInstance3D", true, false):
			mesh.visibility_range_end = NPC_SEEN
		for label in [npc.tag, npc.bubble]:
			label.visibility_range_end = 60.0  # malapit lang ang pangalan
		masters[title] = npc
		add_stable(title)

	make_mount()
	mount.visible = false
	add_child(mount)
	add_child(camera)

	var layer = CanvasLayer.new()
	add_child(layer)
	caption.anchor_right = 1.0
	caption.anchor_top = 0.82
	caption.anchor_bottom = 0.89
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 22)
	for label in [caption, hint]:
		label.add_theme_constant_override("outline_size", 8)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		layer.add_child(label)
	hint.position = Vector2(20, 20)
	panel.position = Vector2(20, 60)
	panel.visible = false
	panel.add_child(list)
	layer.add_child(panel)

func build_obstacles():
	obstacles.append(Rect2(-445, -448, 890, 424))  # kastilyo at mga tore nito
	obstacles.append(PLAZA.BLOCK)  # higanteng fountain
	obstacles.append(Rect2(16, -3, 21, 22))  # bakod ng Training Grounds
	for title in TOWN.BUILDINGS:
		var half = Vector2(TOWN.BUILDING.x, TOWN.BUILDING.z) / 2 + Vector2(4, 4)
		obstacles.append(Rect2(TOWN.BUILDINGS[title] - half, half * 2))
		var dragon = FLIGHT.stable(title)
		obstacles.append(Rect2(Vector2(dragon.x, dragon.z) - Vector2(8, 8), Vector2(16, 16)))
	for stop in stops.values():
		var half = Vector2(8, 8) * stop.scale
		obstacles.append(Rect2(stop.stable - half, half * 2))

# Kuwadra: apat na poste, bubong, dayami, at nakaparadang kabayo
func add_stable(title):
	var stop = stops[title]
	var middle = flat(stop.stable)
	var parts = []
	var big = stop.scale
	for x in [-6.8, 6.8]:
		for z in [-6.8, 6.8]:
			parts.append([Vector3(0.5, 5, 0.5) * big, Vector3(x, 2.5, z) * big, "4a3020"])
	parts.append([Vector3(15, 0.4, 15) * big, Vector3(0, 5.2, 0) * big, "8a3b32"])
	var back = -flat(stop.out)
	parts.append([Vector3(2.5, 1, 2.5) * big, back * 4.5 * big + Vector3(0, 0.5 * big, 0), "d9b84a"])
	var range_end = SEEN
	if big > 1.0:
		# Establishment sa palengke: pader sa likod at pangalan ng tindahan sa bubong
		var wide = Vector3(absf(back.z), 0, absf(back.x))  # direksyon ng pader
		var wall = wide * 13.6 + Vector3(absf(back.x), 0, absf(back.z)) * 0.4 + Vector3(0, 5, 0)
		parts.append([wall * big, (back * 6.8 + Vector3(0, 2.5, 0)) * big, "c9b08a"])
		range_end = PLAZA.SEEN
		var sign = Label3D.new()
		sign.text = stop.to
		sign.position = middle + Vector3(0, 7.5 * big, 0)
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.font_size = 128
		sign.pixel_size = 0.03
		sign.outline_size = 32
		sign.visibility_range_end = range_end
		add_child(sign)
	add_merged(parts, middle).visibility_range_end = range_end
	var horse = add_merged(horse_parts(), middle)
	horse.rotation.y = atan2(stop.out.x, stop.out.y)
	parked[title] = horse

# Pinagsasama ang mga kahon sa iisang mesh (isang surface bawat kulay) para kaunti ang draw call
func add_merged(parts, at):
	var key = parts.hash()
	if not meshes.has(key):
		var tools = {}
		for part in parts:
			var box = BoxMesh.new()
			box.size = part[0]
			if not tools.has(part[2]):
				tools[part[2]] = SurfaceTool.new()
			tools[part[2]].append_from(box, 0, Transform3D(Basis(), part[1]))
		var mesh = ArrayMesh.new()
		for color in tools:
			tools[color].set_material(paint(color))
			tools[color].commit(mesh)
		meshes[key] = mesh
	var node = MeshInstance3D.new()
	node.mesh = meshes[key]
	node.position = at
	node.visibility_range_end = SEEN
	add_child(node)
	return node

func paint(color):
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(color)
	material.emission_enabled = true
	material.emission = Color(color) * 0.4
	return material

func horse_parts():
	var parts = [
		[Vector3(0.8, 0.7, 2.0), Vector3(0, 1.0, 0), "7a4a24"],
		[Vector3(0.45, 0.9, 0.5), Vector3(0, 1.6, 1.0), "7a4a24"],  # leeg
		[Vector3(0.4, 0.4, 0.8), Vector3(0, 2.05, 1.3), "7a4a24"],  # ulo
		[Vector3(0.2, 0.8, 0.2), Vector3(0, 0.9, -1.15), "3a2412"],  # buntot
	]
	for x in [-0.3, 0.3]:
		for z in [-0.8, 0.8]:
			parts.append([Vector3(0.2, 0.8, 0.2), Vector3(x, 0.4, z), "3a2412"])
	return parts

# Ang sinasakyang kabayo: hiwalay ang apat na paa para maigalaw habang tumatakbo
func make_mount():
	var parts = horse_parts()
	for part in parts.slice(0, 4):
		add_box(mount, part[0], part[1], part[2])
	for part in parts.slice(4):
		var hip = Node3D.new()
		hip.position = part[1] + Vector3(0, 0.4, 0)
		mount.add_child(hip)
		add_box(hip, part[0], Vector3(0, -0.4, 0), part[2])
		legs.append(hip)

func add_box(parent, size, at, color):
	var mesh = BoxMesh.new()
	mesh.size = size
	mesh.material = paint(color)
	var part = MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	parent.add_child(part)

# Ang graph ng mga kanto ay isang beses lang binubuo, para walang hinto pagpindot ng Go
var star = AStar2D.new()

func build_graph():
	for rect in obstacles:
		var box = rect.grow(4.0)
		for corner in [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]:
			if not obstacles.any(func(other): return other.grow(1.5).has_point(corner)):
				var id = star.get_point_count()
				star.add_point(id, corner)
				for other in id:
					if not blocked(corner, star.get_point_position(other)):
						star.connect_points(id, other)

func blocked(a, b):
	for rect in obstacles:
		var box = rect.grow(1.5)
		if not Rect2(a, Vector2.ZERO).expand(b).grow(0.1).intersects(box):
			continue  # malayo sa linya
		if box.has_point(a) or box.has_point(b):
			return true
		var corners = [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
		for i in 4:
			if Geometry2D.segment_intersects_segment(a, b, corners[i], corners[(i + 1) % 4]) != null:
				return true
	return false

# Pinakamaikling daan na umiikot sa mga kanto ng harang
func route(a, b):
	var first = star.get_point_count()
	var ends = [a, b]
	for i in 2:
		var id = first + i
		star.add_point(id, ends[i])
		for other in id:
			if not blocked(ends[i], star.get_point_position(other)):
				star.connect_points(id, other)
	var found = star.get_point_path(first, first + 1)
	star.remove_point(first)
	star.remove_point(first + 1)
	return found

func _unhandled_input(event):
	if near != "" and not flying and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		panel.visible = not panel.visible
		if panel.visible:
			show_choice()

func show_choice():
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var title = Label.new()
	title.text = "Papunta sa: " + stops[near].to
	list.add_child(title)
	for row in [["Go", go], ["Cancel", panel.hide]]:
		var button = Button.new()
		button.text = row[0]
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(row[1])
		list.add_child(button)

func go():
	panel.visible = false
	from = near
	var to = stops[from].to
	path = route(stops[from].pad, stops[to].pad)
	if path.is_empty():
		return
	flying = true
	landing = flat(stops[to].pad)
	hint.text = ""
	stats.riding = false
	rest.set_process_unhandled_input(false)
	player.marker.visible = false
	player.set_process(false)
	player.set_process_unhandled_input(false)
	quiet(true)
	old_camera = get_viewport().get_camera_3d()
	camera.position = old_camera.global_position
	camera.make_current()
	parked[from].visible = false
	mount.visible = true
	mount.position = flat(stops[from].stable)
	mount.rotation.y = parked[from].rotation.y
	orbit = 0.0
	speed = 0.0
	enter("mount")

# Walang ibang prompt habang nasa biyahe
func quiet(on):
	var flight = get_node_or_null("../Flight")
	if flight != null:
		flight.set_process(not on)
		flight.hint.visible = not on
		flight.panel.visible = false
	var town = get_node_or_null("../Town")
	if town != null:
		town.hint.visible = not on
		town.panel.visible = false

func enter(next):
	phase = next
	t = 0.0

func _input(event):
	if phase == "":
		return
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			orbit -= event.relative.x * 0.005
			get_viewport().set_input_as_handled()
	elif event is InputEventKey or event is InputEventMouseButton:
		if event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
			skip()
		get_viewport().set_input_as_handled()

func skip():
	finish()

func seat():
	return mount.position + Vector3(0, 1.3, 0)

func sit():
	rest.set_sitting(true)
	player.position = seat()
	player.target = player.position
	player.rotation.y = mount.rotation.y
	look.rotation.y = 0.0

func view(at, target, delta):
	camera.position = camera.position.lerp(at, 1.0 - exp(-6.0 * delta))
	camera.look_at(target)

func _process(delta):
	if phase == "":
		var found = ""
		for title in stops:
			if flat(stops[title].spot).distance_to(player.position) <= REACH:
				found = title
		if found != near:
			near = found
			panel.visible = false
		if near != "":
			masters[near].face(player.position)
		hint.text = "" if near == "" else "E: kabayo papuntang %s" % stops[near].to
		return
	t += delta
	var forward = Vector3(sin(mount.rotation.y), 0, cos(mount.rotation.y))
	var side = Vector3(forward.z, 0, -forward.x)
	if phase == "mount":
		# Inilalabas ang kabayo mula sa kuwadra, tapos sasakay
		mount.position = flat(stops[from].stable).lerp(flat(stops[from].pad), smoothstep(0.0, 2.0, t))
		if t >= 2.0:
			sit()
		caption.text = "\"Sakay na!\""
		view(mount.position + side * 7.0 + forward * 3.0 + Vector3(0, 2.5, 0), mount.position + Vector3(0, 1.5, 0), delta)
		if t >= MOUNT_TIME:
			enter("ride")
	elif phase == "ride":
		ride(delta)
		var back = -forward.rotated(Vector3.UP, orbit)
		view(mount.position + back * 9.0 + Vector3(0, 4.5, 0), mount.position + Vector3(0, 2.0, 0), delta * 1.5)
		caption.text = "Space: laktawan"
		if path.is_empty():
			enter("arrive")
	else:
		var out = flat(stops[stops[from].to].out)
		caption.text = "\"Narito na tayo sa %s.\"" % stops[from].to
		view(landing + out * 16.0 + Vector3(9, 8, 0), landing - out * 10.0 + Vector3(0, 6, 0), delta)
		sit()
		if t >= ARRIVE_TIME:
			finish()

func ride(delta):
	speed = move_toward(speed, SPEED, 40.0 * delta)
	var at = Vector2(mount.position.x, mount.position.z)
	var step = speed * delta
	while step > 0.0 and not path.is_empty():
		var gap = at.distance_to(path[0])
		if gap > 0.01:
			var direction = path[0] - at
			mount.rotation.y = lerp_angle(mount.rotation.y, atan2(direction.x, direction.y), 1.0 - exp(-8.0 * delta))
		at = at.move_toward(path[0], step)
		step -= gap
		if at == path[0]:
			path.remove_at(0)
	mount.position = flat(at)
	for i in legs.size():
		legs[i].rotation.x = sin(t * 14.0 + (0.0 if i in [0, 3] else PI)) * 0.6
	sit()

func finish():
	var to = stops[from].to
	phase = ""
	flying = false
	caption.text = ""
	path = PackedVector2Array()
	mount.visible = false
	parked[from].visible = true
	quiet(false)
	rest.set_sitting(false)
	rest.set_process_unhandled_input(true)
	player.position = landing
	player.target = landing
	var out = stops[to].out
	player.rotation.y = 0.0
	look.rotation.y = atan2(-out.x, -out.y)  # nakaharap sa pupuntahan
	player.set_process(true)
	player.set_process_unhandled_input(true)
	if old_camera != null:
		old_camera.make_current()
