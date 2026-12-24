extends Node

# Barricade sa paligid ng portal, at si Gabay: naghahatid papasok at palabas,
# at nag-iintertain ng bagong player kapag wala siyang inaasikaso
const NPC = preload("res://npc.gd")
const KINGDOMS = preload("res://world_map.gd").KINGDOMS
const RADIUS = 26.0  # layo ng barricade mula sa portal
const GAP = 4.5  # kalahati ng lapad ng entrance (nakaharap sa silangan)
const TALK = 6.0  # gaano kalapit para makausap
const POST = Vector3(RADIUS + 1.5, 0, 3.5)  # puwesto ni Gabay sa entrance

var portal  # portal.gd
var npcs = {}  # pangalan ng kingdom -> Gabay
var talk = Button.new()
var caption = Label.new()
var fun: Tween  # pag-intertain
var visitor
var host  # Gabay na nag-iintertain
var warning = 0.0
var meshes = {}

func setup(owner_portal):
	portal = owner_portal
	var i = 0
	for title in KINGDOMS:
		var ritual = portal.rituals[i]  # magkapareho ang pagkakasunod
		make_barricade(ritual)
		var npc = NPC.new()
		npc.position = POST
		npc.rotation.y = PI / 2
		ritual.add_child(npc)
		npcs[title] = npc
		i += 1

	talk.text = "Kausapin si Gabay (E)"
	talk.visible = false
	talk.focus_mode = Control.FOCUS_NONE
	talk.anchor_left = 0.5
	talk.anchor_right = 0.5
	talk.anchor_top = 0.72
	talk.anchor_bottom = 0.72
	talk.grow_horizontal = Control.GROW_DIRECTION_BOTH
	talk.custom_minimum_size = Vector2(220, 44)
	talk.pressed.connect(start_talk)
	portal.add_child(talk)

	caption.anchor_right = 1.0
	caption.anchor_top = 0.76
	caption.anchor_bottom = 0.84
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_font_size_override("font_size", 22)
	caption.add_theme_color_override("font_outline_color", Color.BLACK)
	caption.add_theme_constant_override("outline_size", 8)
	portal.screen.add_child(caption)

# --- Barricade ---

func box_mesh(size, color):
	var key = [size, color]
	if not meshes.has(key):
		var mesh = BoxMesh.new()
		mesh.size = size
		mesh.material = portal.glow(Color(color))
		meshes[key] = mesh
	return meshes[key]

func add_box(parent, size, at, color, turn = 0.0):
	var part = MeshInstance3D.new()
	part.mesh = box_mesh(size, color)
	part.position = at
	part.rotation.y = turn
	parent.add_child(part)

func make_barricade(parent):
	var edge = asin(GAP / RADIUS)  # puwang ng entrance
	var count = 48
	var step = (TAU - edge * 2) / count
	var length = 2.0 * RADIUS * sin(step / 2)
	for i in count + 1:
		var angle = edge + i * step
		add_box(parent, Vector3(0.45, 2.4, 0.45), Vector3(cos(angle), 0, sin(angle)) * RADIUS + Vector3(0, 1.2, 0), "4a3020", -angle)
		if i == count:
			break
		var middle = angle + step / 2
		var at = Vector3(cos(middle), 0, sin(middle)) * RADIUS * cos(step / 2)
		for height in [0.9, 1.8]:
			add_box(parent, Vector3(0.2, 0.35, length), at + Vector3(0, height, 0), "c1121f" if i % 2 == 0 else "f1f1f1", -middle)
	# Entrance: dalawang mataas na poste at karatula
	var x = RADIUS * cos(edge)
	for side in [-1, 1]:
		add_box(parent, Vector3(0.9, 6.0, 0.9), Vector3(x, 3.0, side * GAP), "2b2b30")
	add_box(parent, Vector3(0.7, 0.8, GAP * 2 + 0.9), Vector3(x, 6.0, 0), "5a189a")
	var board = Label3D.new()
	board.text = "ENTRANCE"
	board.position = Vector3(x + 0.4, 6.0, 0)
	board.rotation.y = PI / 2
	board.font_size = 96
	board.outline_size = 16
	parent.add_child(board)

# Bawal tumawid papasok nang walang kasamang Gabay
func blocked(from, to):
	if from.distance_to(to) > 5.0:
		return false  # teleport o load, hindi lakad
	for title in KINGDOMS:
		var spot = portal.gate(title)
		var center = Vector2(spot.x, spot.z)
		var start = Vector2(from.x, from.z)
		if start.distance_to(center) <= RADIUS or start.distance_to(center) > RADIUS + 10.0:
			continue
		if Geometry2D.segment_intersects_circle(start, Vector2(to.x, to.z), center, RADIUS) >= 0.0:
			npcs[title].bubble.text = "Kausapin mo muna ako sa entrance!"
			warning = 2.5
			return true
	return false

# --- Pakikipag-usap ---

func near_title():
	for title in KINGDOMS:
		if portal.player.position.distance_to(portal.gate(title) + npcs[title].position) <= TALK:
			return title
	return ""

func _process(delta):
	talk.visible = not portal.busy and near_title() != "" and not portal.get_node("../Focus").is_open()
	if warning > 0.0:
		warning -= delta
		if warning <= 0.0:
			for npc in npcs.values():
				if npc.bubble.text.begins_with("Kausapin"):
					npc.bubble.text = ""

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		start_talk()

func start_talk():
	var title = near_title()
	if not portal.busy and title != "":
		stop_fun()
		portal.enter(title)

# --- Mga cinematic ---

func say(text):
	caption.text = text

func speak(tween, text, seconds):
	tween.tween_callback(say.bind(text))
	tween.tween_interval(seconds)

# Sabay na lakad ni Gabay (lokal sa portal) at ng player (lokal din)
func walk(tween, npc, spot, npc_to, player_to, seconds):
	var player = portal.player
	var start = [Vector3.ZERO, Vector3.ZERO]
	tween.tween_callback(func():
		start[0] = npc.position
		start[1] = player.position)
	tween.tween_method(func(t):
		npc.position = start[0].lerp(npc_to, t)
		player.position = start[1].lerp(spot + player_to, t)
		player.target = player.position, 0.0, 1.0, seconds)

func guide_in(title, done):
	var npc = npcs[title]
	var spot = portal.gate(title)
	npc.bubble.text = ""
	npc.face(portal.player.position - spot)
	portal.view(13.0, 20.0)
	var tween = create_tween()
	speak(tween, "Gabay: Maligayang pagdating, manlalakbay.", 2.2)
	speak(tween, "Gabay: Sumunod ka sa akin. Ihahatid kita papasok.", 2.0)
	walk(tween, npc, spot, Vector3(RADIUS, 0, 0), Vector3(RADIUS + 3.5, 0, 0), 1.2)
	walk(tween, npc, spot, Vector3(7, 0, -2.5), Vector3(11, 0, 1.5), 3.0)
	tween.tween_callback(func():
		npc.face(portal.player.position - spot)
		portal.look.rotation.y = -PI / 2
		npc.casting = true
		scatter(spot + npc.position + Vector3(0, 1.8, 0), portal.player.position))
	speak(tween, "Gabay: Para sa ligtas mong pagtawid...", 2.0)
	tween.tween_callback(scatter.bind(spot + Vector3(7, 1.8, -2.5), spot + Vector3(11, 0, 1.5)))
	speak(tween, "Gabay: Vel'shara nok tu'um... Ixa morreth, Aun'dal", 3.2)
	tween.tween_callback(func(): npc.casting = false)
	walk(tween, npc, spot, Vector3(7, 0, -5), Vector3(11, 0, 1.5), 0.8)
	tween.tween_callback(func():
		npc.face(Vector3.ZERO)
		say(""))
	tween.tween_callback(done)

# Nasa kabilang portal na si Gabay bago ka pa lumabas: inuuna niya ang lumalabas
func wait_at_portal(title):
	stop_fun()
	for npc in npcs.values():
		npc.casting = false
		npc.bubble.text = ""
		npc.place(POST)
		npc.rotation.y = PI / 2
	npcs[title].place(Vector3(1, 0, -10))  # naghihintay sa gilid ng portal
	npcs[title].face(Vector3.ZERO)

func guide_out(title, done):
	var npc = npcs[title]
	var spot = portal.gate(title)
	npc.face(Vector3.ZERO)
	portal.view(13.0, 20.0)
	var tween = create_tween()
	tween.tween_interval(1.0)
	walk(tween, npc, spot, Vector3(1.5, 0, -2.2), Vector3.ZERO, 2.8)  # lalapit siya sa player
	tween.tween_callback(func():
		npc.face(portal.player.position - spot)
		var toward = spot + npc.position - portal.player.position
		portal.look.rotation.y = atan2(toward.x, toward.z))
	speak(tween, "Gabay: Kanina pa kita hinihintay.", 2.2)
	speak(tween, "Gabay: Inuuna ko ang mga lumalabas sa portal. Halika, ihahatid kita.", 2.8)
	tween.tween_callback(say.bind(""))
	walk(tween, npc, spot, Vector3(14, 0, 0), Vector3(8, 0, 0), 1.6)
	walk(tween, npc, spot, Vector3(RADIUS + 1.0, 0, 0), Vector3(RADIUS - 4.0, 0, 0), 2.2)
	walk(tween, npc, spot, Vector3(RADIUS + 3.0, 0, 3.5), Vector3(RADIUS + 6.0, 0, -2.5), 1.6)
	tween.tween_callback(func():
		npc.face(portal.player.position - spot)
		var away = spot + npc.position - portal.player.position
		portal.look.rotation.y = atan2(away.x, away.z))
	speak(tween, "Gabay: Ito na ang labasan. Mag-ingat sa paglalakbay!", 2.6)
	tween.tween_callback(say.bind(""))
	tween.tween_callback(done)

# Pagkahatid, babalik siya sa puwesto at aasikasuhin ang bagong player
func entertain(title):
	stop_fun()
	host = npcs[title]
	var npc = host
	var spot = portal.gate(title)
	visitor = NPC.new()
	visitor.title = "Bagong Player"
	visitor.robe = Color("2a9d5c")
	visitor.position = Vector3(RADIUS + 16.0, 0, 10)
	portal.rituals[KINGDOMS.keys().find(title)].add_child(visitor)
	var guest = visitor
	var meet = Vector3(RADIUS + 4.5, 0, 4.5)
	fun = npc.create_tween()
	fun.tween_property(npc, "position", POST, 1.0)
	fun.tween_property(guest, "position", meet, 3.0)
	fun.tween_callback(func():
		npc.face(guest.position)
		guest.face(npc.position))
	chat(npc, guest, "Maligayang pagdating, bagong manlalakbay!")
	chat(guest, npc, "Wow! Ang laki pala ng portal!")
	chat(npc, guest, "Panoorin mo 'to...")
	fun.tween_callback(func():
		npc.casting = true
		scatter(spot + npc.position + Vector3(0, 1.8, 0), spot + guest.position))
	fun.tween_interval(2.0)
	fun.tween_callback(func(): npc.casting = false)
	chat(guest, npc, "Ang ganda! Babalik ako!")
	fun.tween_property(guest, "position", Vector3(RADIUS + 18.0, 0, -8), 3.5)
	fun.tween_callback(func():
		stop_fun()
		npc.rotation.y = PI / 2)

func chat(speaker, listener, text):
	fun.tween_callback(func():
		listener.bubble.text = ""
		speaker.bubble.text = text)
	fun.tween_interval(2.4)
	fun.tween_callback(func(): speaker.bubble.text = "")

func stop_fun():
	if fun:
		fun.kill()
		fun = null
	if is_instance_valid(visitor):
		visitor.queue_free()
	visitor = null
	if host:
		host.casting = false
		host.bubble.text = ""
		host.place(POST)
		host = null

# Mga petals at itim na pulbos na isinasaboy
func scatter(from, over):
	var petals = ["ff8fab", "ffc2d1", "e63973"]
	for i in 90:
		var petal = i % 2 == 0
		var mesh = BoxMesh.new()
		mesh.size = Vector3(0.22, 0.04, 0.16) if petal else Vector3.ONE * randf_range(0.05, 0.11)
		var bit = portal.add_mesh(portal.get_parent(), mesh, Color(petals[i % 3]) if petal else Color.BLACK, from)
		bit.visible = false
		var high = over + Vector3(randf_range(-1.5, 1.5), randf_range(2.0, 3.8), randf_range(-1.8, 1.8))
		var low = Vector3(high.x + randf_range(-0.6, 0.6), 0.05, high.z + randf_range(-0.6, 0.6))
		var tween = bit.create_tween()
		tween.tween_interval(randf() * 0.5)
		tween.tween_callback(bit.show)
		tween.tween_property(bit, "position", high, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(bit, "position", low, randf_range(1.0, 2.0))
		tween.parallel().tween_property(bit, "rotation", Vector3(randf() * TAU, randf() * TAU, randf() * TAU), 1.0)
		tween.tween_callback(bit.queue_free)
