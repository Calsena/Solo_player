extends Node3D

# Flight path at stable sa kanan ng bawat gate at ng pinto ng kastilyo (tanaw mula sa harap)
const NPC = preload("res://npc.gd")
const TOWN = preload("res://town.gd")
const GATE_AT = 5000.0  # layo ng gate mula sa gitna
const ALONG = 35.0  # layo pakanan mula sa gitna ng gate
const OUT = 30.0  # layo palabas mula sa pader
const SPEED = 250.0
const HEIGHT = 100.0  # mas mataas sa mga tore
const REACH = 4.0
const KEEP = Rect2(-210, -288, 420, 240)  # sakop ng kastilyo (X, Z), tugma sa kingdom.gd
const OVER_KEEP = 260.0  # lipad sa ibabaw ng kastilyo (210 m ang taas nito)
const KEEP_TOWERS = [Vector2(-240, -78), Vector2(240, -78)]  # dalawang tore ng kastilyo
const TOWER_AREA = 75.0
const OVER_TOWERS = 400.0  # 381 m ang dulo ng bubong
const SEEN = 400.0  # layo na iginuguhit pa ang stable at Tagalipad
# [totoong segundo, oras ng eksena]: tig-45 segundo ang pagsakay at pagbaba
const BOARD = [[0, 0.0], [6, 1.5], [12, 3.0], [16, 3.8], [22, 4.8], [26, 5.6], [45, 7.0]]
const LAND = [[0, 0.0], [25, 2.0], [28, 2.5], [33, 3.6], [38, 4.3], [45, 5.0]]
const CASTLE = Vector3(35, 0, -35)  # sa kanan ng pinto ng kastilyo
const GATES = {"South Gate": Vector2(0, 1), "West Gate": Vector2(-1, 0), "East Gate": Vector2(1, 0), "North Gate": Vector2(0, -1), "Castle": Vector2(0, 1)}

@onready var player = $"../Player"

var near = ""  # gate ng kalapit na Tagalipad
var flying = false  # totoo mula pagsakay hanggang makababa
var phase = ""  # "board", "fly", "land"
var t = 0.0
var glance = Vector2.ZERO  # ikot ng ulo habang naka-POV
var clock = 0.0  # totoong segundo ng cinematic
var rate = 1.0
var from = ""
var to = ""
var landing = Vector3.ZERO
var start = Vector3.ZERO
var masters = {}
var parked = {}
var dragon = Node3D.new()
var wings = []
var camera = Camera3D.new()
var old_camera = null
var eye = Vector3.ZERO  # puwesto ng camera kumpara sa dragon
var focus = Vector3.ZERO  # tinitingnan ng camera kumpara sa dragon
var bars = []
var caption = Label.new()
var hint = Label.new()
var panel = PanelContainer.new()
var list = VBoxContainer.new()
var time = 0.0

# Lahat ng puwedeng liparan: mga gate, kastilyo, at malalaking building
static func places():
	return GATES.keys() + TOWN.BUILDINGS.keys() + TOWN.stall_names()

static func is_stall(title):
	return title.begins_with(TOWN.STALL)

# Saan puwedeng lumipad mula rito: ang palengke ay sa sarili nitong building lang
static func destinations(here):
	if is_stall(here):
		return [here.trim_prefix(TOWN.STALL)]
	var list_of = GATES.keys() + TOWN.BUILDINGS.keys()
	if TOWN.BUILDINGS.has(here):
		list_of.append(TOWN.STALL + here)  # pabalik sa palengke
	list_of.erase(here)
	return list_of

static func side_of(title):
	if is_stall(title):
		return TOWN.stall_facing(title)
	return GATES[title] if GATES.has(title) else TOWN.facing(title)

static func spot(title):
	if is_stall(title):  # sa harap ng stable, gilid ng daan
		var center = stable(title)
		return center + out_of(title) * 8.5 + right_of(title) * 5.0
	if TOWN.BUILDINGS.has(title):
		return TOWN.flight_spot(title)
	if title == "Castle":
		return CASTLE
	var side = GATES[title]
	var at = side * (GATE_AT + OUT) + Vector2(side.y, -side.x) * ALONG
	return Vector3(at.x, 0, at.y)

func _ready():
	for title in places():
		var npc = NPC.new()
		npc.title = "Tagalipad (%s)" % title
		npc.robe = Color("2b5c8a")
		add_child(npc)
		npc.place(spot(title))
		masters[title] = npc
		for mesh in npc.find_children("*", "GeometryInstance3D", true, false):
			mesh.visibility_range_end = SEEN
		add_box(self, Vector3(0.4, 8, 0.4), spot(title) + Vector3(2.5, 4, 0), Color("4a3020"))
		add_box(self, Vector3(2.5, 1.4, 0.1), spot(title) + Vector3(3.8, 7.2, 0), Color("63e0ff"))

		add_stable(title)

	wings = make_dragon(dragon)
	dragon.visible = false
	add_child(dragon)
	add_child(camera)

	var layer = CanvasLayer.new()
	add_child(layer)
	for edge in [0.0, 0.9]:
		var bar = ColorRect.new()
		bar.color = Color.BLACK
		bar.anchor_right = 1.0
		bar.anchor_top = edge
		bar.anchor_bottom = edge + 0.1
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.visible = false
		layer.add_child(bar)
		bars.append(bar)
	caption.anchor_right = 1.0
	caption.anchor_top = 0.82
	caption.anchor_bottom = 0.89
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 22)
	caption.add_theme_constant_override("outline_size", 8)
	caption.add_theme_color_override("font_outline_color", Color.BLACK)
	layer.add_child(caption)
	hint.position = Vector2(20, 20)
	hint.add_theme_constant_override("outline_size", 6)
	hint.add_theme_color_override("font_outline_color", Color.BLACK)
	layer.add_child(hint)
	panel.position = Vector2(20, 60)
	panel.visible = false
	panel.add_child(list)
	layer.add_child(panel)

static func right_of(title):
	var side = side_of(title)
	return Vector3(side.y, 0, -side.x)

static func out_of(title):
	return Vector3(side_of(title).x, 0, side_of(title).y)

static func stable(title):
	if is_stall(title):
		var at = TOWN.stall_position(title)
		return Vector3(at.x, 0, at.y)
	return spot(title) + right_of(title) * 11.0

# Kung saan sumasakay at bumababa
static func pad(title):
	if is_stall(title):
		return stable(title) + out_of(title) * 14.0
	return spot(title) + right_of(title) * 2.0 + out_of(title) * 14.0  # labas ng bubong ng stable

# Bubong sa apat na poste, pader sa likod, dayami, at nakaparadang dragon
func add_stable(title):
	var right = right_of(title)
	var middle = stable(title)
	for x in [-6.8, 6.8]:
		for z in [-6.8, 6.8]:
			add_box(self, Vector3(0.5, 6, 0.5), middle + Vector3(x, 3, z), Color("4a3020"))
	add_box(self, Vector3(15, 0.4, 15), middle + Vector3(0, 6.2, 0), Color("8a3b32"))
	add_box(self, right.abs() * 0.3 + Vector3(right.z, 0, right.x).abs() * 14 + Vector3(0, 4, 0), middle + right * 6.8 + Vector3(0, 2, 0), Color("6b4a2f"))
	add_box(self, Vector3(2.5, 1, 2.5), middle + right * 5.0 + Vector3(4.5 * right.z, 0.5, 4.5 * right.x), Color("d9b84a"))
	var rest = Node3D.new()
	rest.position = middle + Vector3(0, 1.5, 0)
	rest.rotation.y = atan2(-right.x, -right.z)  # nakaharap sa labas ng stable
	add_child(rest)
	make_dragon(rest)
	parked[title] = rest

# Katamtamang laki na berdeng dragon: mga 6 m ang haba, 8 m ang pakpak
func make_dragon(parent):
	var green = Color("2f8f5b")
	add_box(parent, Vector3(1.4, 1.1, 3.0), Vector3.ZERO, green)
	add_box(parent, Vector3(0.6, 0.6, 1.2), Vector3(0, 0.6, 1.9), green)  # leeg
	add_box(parent, Vector3(0.8, 0.7, 1.1), Vector3(0, 1.1, 2.7), green)  # ulo
	add_box(parent, Vector3(0.4, 0.4, 2.2), Vector3(0, 0, -2.4), green)  # buntot
	for x in [-0.6, 0.6]:
		for z in [-1.0, 1.0]:
			add_box(parent, Vector3(0.35, 1.0, 0.35), Vector3(x, -0.9, z), green.darkened(0.3))
	var pair = []
	for x in [-1.0, 1.0]:
		var shoulder = Node3D.new()
		shoulder.position = Vector3(x * 0.7, 0.4, 0.2)
		parent.add_child(shoulder)
		add_box(shoulder, Vector3(3.3, 0.12, 1.8), Vector3(x * 1.65, 0, 0), Color("8fd6a8"))
		pair.append(shoulder)
	return pair

# Iisang mesh at material sa magkakaparehong kahon, at hindi iginuguhit kapag malayo
var meshes = {}

func add_box(parent, size, at, color):
	var key = [size, color]
	if not meshes.has(key):
		var mesh = BoxMesh.new()
		mesh.size = size
		var material = StandardMaterial3D.new()
		material.albedo_color = color
		material.emission_enabled = true
		material.emission = color * 0.4
		mesh.material = material
		meshes[key] = mesh
	var part = MeshInstance3D.new()
	part.mesh = meshes[key]
	part.position = at
	part.visibility_range_end = SEEN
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
	for title in destinations(near):
		var button = Button.new()
		button.text = "Lumipad: " + title
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(fly.bind(title))
		list.add_child(button)

func fly(title):
	panel.visible = false
	flying = true
	from = near
	to = title
	landing = spot(to) + out_of(to) * 3.0
	hint.text = ""
	player.get_node("Rest").set_process_unhandled_input(false)
	player.marker.visible = false
	player.set_process(false)  # walang lakad at harang habang nasa biyahe
	player.set_process_unhandled_input(false)
	old_camera = get_viewport().get_camera_3d()
	camera.make_current()
	start = player.position
	parked[from].visible = false
	dragon.visible = true
	dragon.position = stable(from) + Vector3(0, 1.5, 0)
	dragon.rotation.y = parked[from].rotation.y
	eye = old_camera.global_position - dragon.position
	focus = player.position - dragon.position
	enter("board")

func enter(next):
	phase = next
	t = 0.0
	clock = 0.0
	for bar in bars:
		bar.visible = phase != "fly"

func _input(event):
	# Naka-POV (nakatago ang player): left click + drag para tumingin sa paligid
	if phase != "" and not player.visible and event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		glance.x -= event.relative.x * 0.005
		glance.y = clampf(glance.y - event.relative.y * 0.005, -1.2, 1.2)
		get_viewport().set_input_as_handled()  # hindi gagalaw ang dating camera
		return
	# Walang ibang pindot habang may cinematic; Space para laktawan
	if phase in ["board", "land"] and (event is InputEventKey or event is InputEventMouseButton):
		if event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
			clock = 100.0
		get_viewport().set_input_as_handled()

func _process(delta):
	time += delta
	if phase != "":
		var flap = 0.5 if phase == "fly" or (phase == "board" and t > 5.0) or (phase == "land" and t < 2.0) else 0.05
		for i in 2:
			wings[i].rotation.z = sin(time * 8.0) * flap * (1 if i == 1 else -1)
		if phase == "board":
			board(delta)
		elif phase == "fly":
			cruise(delta)
		else:
			land(delta)
		return
	var found = ""
	for title in places():
		if spot(title).distance_to(player.position) <= REACH:
			found = title
	if found != near:
		near = found
		panel.visible = false
	hint.text = "" if near == "" else "E: flight path (%s)" % near

func warp(keys):
	for i in range(1, keys.size()):
		if clock <= keys[i][0]:
			return remap(clock, keys[i - 1][0], keys[i][0], keys[i - 1][1], keys[i][1])
	return keys[-1][1]

# Bahagi (0 hanggang 1) ng eksena mula a hanggang b
func part(a, b):
	return clampf((t - a) / (b - a), 0.0, 1.0)

# Dumudulas ang camera papunta sa bagong anggulo, walang biglang talon
func view(at, target):
	var k = 1.0 - exp(-4.0 * get_process_delta_time() * rate)
	eye = eye.lerp(at - dragon.position, k)
	focus = focus.lerp(target - dragon.position, k)
	camera.position = dragon.position + eye
	var ahead = dragon.position + focus - camera.position
	if player.visible:
		glance = Vector2.ZERO
	var yaw = atan2(ahead.x, ahead.z) + glance.x
	var pitch = clampf(atan2(ahead.y, Vector2(ahead.x, ahead.z).length()) + glance.y, -1.4, 1.4)
	camera.look_at(camera.position + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)))

func seat():
	return dragon.position + Vector3(0, 0.2, 0)

# Unti-unting ikot ng dragon papunta sa direksiyon
func turn(direction, delta):
	dragon.rotation.y = lerp_angle(dragon.rotation.y, atan2(direction.x, direction.z), 1.0 - exp(-5.0 * delta * rate))

func board(delta):
	clock += delta
	t = warp(BOARD)
	var master = masters[from]
	var out = out_of(from)
	var stop = pad(from)
	var up = Vector3(0, 1.5, 0)
	var rest = stable(from) + up
	dragon.position = rest.lerp(stop + up, part(1.5, 3.0))
	dragon.position.y -= 0.6 * part(2.6, 3.0) * (1.0 - part(5.0, 5.6))  # yumuko
	var rise = smoothstep(5.6, 7.0, t)
	dragon.position += (Vector3(0, 30, 0) + out * 40.0) * rise
	turn(stop + up - rest if t < 3.0 else out, delta)
	var beside = stop - right_of(from) * 2.0
	master.position = spot(from).lerp(beside - out * 1.0, part(1.8, 3.2))
	master.face(dragon.position if t > 3.0 else player.position)
	if t < 3.0:
		player.position = start
	elif t < 3.8:
		player.position = start.lerp(beside, part(3.0, 3.8))
	else:
		var p = part(3.8, 4.8)
		player.position = beside.lerp(seat(), p) + Vector3(0, sin(p * PI) * 1.2, 0)
	if t >= 4.8:
		player.position = seat()
		player.rotation.y = dragon.rotation.y
		player.get_node("Look").rotation.y = 0.0
		player.get_node("Rest").set_sitting(true)
	if t < 1.5:
		caption.text = "Flight Master: \"Sakay na! Papunta tayong %s.\"" % to
		view(spot(from) + out * 9.0 + up * 2.0, spot(from) + up)
	elif t < 3.0:
		caption.text = "Sumipol ang Flight Master..."
		view(stop + out * 9.0 - right_of(from) * 4.0 + Vector3(0, 0.8, 0), dragon.position)
	elif t < 5.0:
		caption.text = "\"Dahan-dahan, humawak ka sa leeg niya.\""
	else:
		caption.text = "\"Ingat sa biyahe!\""
	# POV mula sa pag-alalay ng Flight Master
	player.visible = t < 3.0
	if t >= 3.0:
		var gaze = master.position + Vector3(0, 1.2, 0)
		if t >= 5.0:
			gaze = dragon.position + dragon.basis.z * 14.0
		elif t >= 3.8:
			gaze = dragon.position + dragon.basis.z * 1.5
		view(player.position + Vector3(0, 1.7 if t >= 4.8 else 1.6, 0), gaze)
	if t >= 7.0:
		master.position = spot(from)
		parked[from].visible = true
		caption.text = ""
		start = pad(from) + out * 40.0
		player.rotation.y = dragon.rotation.y
		player.get_node("Look").rotation.y = 0.0
		player.get_node("Rest").set_sitting(true)
		enter("fly")

# Simula ng pagbaba: sa labas ng pader o sa harap ng kastilyo
static func approach(title):
	return pad(title) + out_of(title) * 150.0 + Vector3(0, 60, 0)

func cruise(delta):
	var goal = Vector2(approach(to).x, approach(to).z)
	var begin = Vector2(start.x, start.z)
	var at = Vector2(dragon.position.x, dragon.position.z) if t > 0.0 else begin
	t += delta
	at = at.move_toward(goal, clampf(at.distance_to(goal) * 2.0, 30.0, SPEED) * delta)
	# Matarik ang akyat at baba para hindi tumama sa mga tore
	var height = minf(HEIGHT, minf(31.5 + at.distance_to(begin) * 2.0, 60.0 + at.distance_to(goal) * 2.0))
	# Umaakyat lalo kapag papalapit o nasa ibabaw ng kastilyo
	var gap = at.distance_to(at.clamp(KEEP.position, KEEP.end))
	height = maxf(height, OVER_KEEP - gap * 4.0)
	for tower in KEEP_TOWERS:
		if Geometry2D.segment_intersects_circle(begin, goal, tower, TOWER_AREA) != -1:
			height = maxf(height, OVER_TOWERS - maxf(at.distance_to(tower) - TOWER_AREA, 0.0) * 4.0)
	dragon.position = Vector3(at.x, height, at.y)
	if at != goal:
		turn(Vector3(goal.x - at.x, 0, goal.y - at.y), delta)
	player.position = seat()
	player.rotation.y = dragon.rotation.y
	view(seat() + Vector3(0, 1.7, 0), dragon.position + dragon.basis.z * 14.0)
	hint.text = "Lumilipad... %d m pa  |  Hila (left click): tumingin" % roundi(at.distance_to(goal))
	if at == goal:
		hint.text = ""
		parked[to].visible = false
		enter("land")

func land(delta):
	clock += delta
	t = warp(LAND)
	var master = masters[to]
	var out = out_of(to)
	var stop = pad(to)
	var up = Vector3(0, 1.5, 0)
	var glide = smoothstep(0.0, 2.0, t)
	dragon.position = approach(to).lerp(stop + up, glide)
	dragon.position.y -= 0.6 * part(2.0, 2.4) * (1.0 - part(3.8, 4.1))
	dragon.position = dragon.position.lerp(stable(to) + up, part(4.0, 5.0))
	turn(stable(to) - stop if t > 3.8 else -out, delta)
	var beside = stop - right_of(to) * 2.0
	master.position = spot(to).lerp(beside - out * 1.0, part(1.0, 2.2) * (1.0 - part(4.0, 5.0)))
	master.face(dragon.position if t < 4.0 else player.position)
	if t < 2.5:
		player.position = seat()
		player.rotation.y = dragon.rotation.y
		caption.text = ""
	else:
		player.get_node("Rest").set_sitting(false)
		var p = part(2.5, 3.6)
		player.position = (stop + up + Vector3(0, -0.4, 0)).lerp(beside, p).lerp(landing, part(3.6, 4.3))
		caption.text = "\"Dahan-dahan sa pagbaba.\"" if t < 4.0 else "\"Maligayang pagdating sa %s!\"" % to
	player.visible = t >= 4.3
	if t < 2.5:
		view(seat() + Vector3(0, 1.7, 0), dragon.position + dragon.basis.z * 14.0 - Vector3(0, 3, 0))
	elif t < 4.3:
		view(player.position + Vector3(0, 1.6, 0), master.position + Vector3(0, 1.2, 0))
	else:
		view(stop + out * 9.0 - right_of(to) * 4.0 + up * 2.0, player.position + up)
	if t >= 5.0:
		finish()

func finish():
	phase = ""
	player.visible = true
	flying = false
	dragon.visible = false
	parked[to].visible = true
	masters[to].position = spot(to)
	for bar in bars:
		bar.visible = false
	caption.text = ""
	player.get_node("Rest").set_sitting(false)
	player.get_node("Rest").set_process_unhandled_input(true)
	player.position = landing
	player.target = landing
	player.rotation.y = 0.0
	player.set_process(true)
	player.set_process_unhandled_input(true)
	if old_camera != null:
		old_camera.make_current()
