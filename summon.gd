extends Node

# Tattoo summoning: ritual circle sa paa, black hole sa taas, at doon lalabas ang summon
# Sariling mga button (hindi skill slot), Alt+1-4 o F1-F4: tawagin o pabalikin ang spirit
const GEAR = preload("res://gear.gd")
const PANEL = preload("res://summon_panel.gd")
const SLOTS = ["Tattoo R1", "Tattoo R2", "Tattoo L1", "Tattoo L2"]  # Alt+1 hanggang Alt+4 (o F1-F4)
const COST = 5  # SP
const DURATION = 3.0  # segundo ng ritual
const PORTAL_HEIGHT = 4.4
const COOLDOWN = 10.0  # segundo bago matawag ulit
const FADE = 1.5  # segundo ng paglalaho

@onready var player = $"../Player"
@onready var look = $"../Player/Look"
@onready var rest = $"../Player/Rest"
@onready var stats = $"../Player/Stats"
@onready var bag = $"../Bag"
@onready var hud = $"../HUB"
@onready var camera = $"../Camera3D"

var summons = {}  # slot -> {node, item, age}
var ritual = {}  # walang laman kapag walang ritual
var time = 0.0
var cooldowns = {}  # slot -> natitirang segundo
var buttons = []
var bar = VBoxContainer.new()
var frames = PANEL.new()

func _ready():
	# Hiwalay sa action bar, nasa kaliwa ng character frame
	var layer = CanvasLayer.new()
	layer.layer = 0  # nasa ilalim ng mga window (Bag, Stats, World Map)
	add_child(layer)
	layer.add_child(bar)
	layer.add_child(frames)
	for i in SLOTS.size():
		var button = Button.new()
		button.custom_minimum_size = Vector2(44, 34)
		button.focus_mode = Control.FOCUS_NONE
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.pressed.connect(toggle.bind(SLOTS[i]))
		var key = Label.new()  # hot key sa sulok
		key.text = "A%d" % (i + 1)
		key.position = Vector2(2, 0)
		key.add_theme_font_size_override("font_size", 9)
		button.add_child(key)
		bar.add_child(button)
		buttons.append(button)

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		var index = [KEY_F1, KEY_F2, KEY_F3, KEY_F4].find(event.keycode)
		if event.alt_pressed:
			index = [KEY_1, KEY_2, KEY_3, KEY_4].find(event.keycode)
		if index >= 0:
			toggle(SLOTS[index])

func toggle(slot):
	if summons.has(slot):
		dismiss(slot)
		return
	var item = bag.equipment[slot]
	if item == "" or not ritual.is_empty() or stats.sp < COST or cooldowns.has(slot):
		return
	rest.set_sitting(false)
	player.target = player.position  # nakatigil habang nagri-ritual
	player.marker.visible = false
	var color = GEAR.color_of(item).lightened(0.2)
	ritual = {"slot": slot, "item": item, "age": 0.0,
		"circle": make_circle(color), "portal": make_portal(), "glow": make_glow(slot, color)}

# Malaking bilog na may dalawang singsing, bituin, mga simbolo at kandila
func make_circle(color):
	var circle = Node3D.new()
	add_child(circle)
	circle.position = player.position + Vector3(0, 0.04, 0)
	var outer = Node3D.new()
	var inner = Node3D.new()
	circle.add_child(outer)
	circle.add_child(inner)
	add_torus(outer, 2.3, 0.11, color)
	add_torus(outer, 2.0, 0.07, color)
	add_torus(inner, 1.25, 0.08, color)
	for i in 16:  # mga simbolo sa pagitan ng dalawang singsing
		var angle = TAU * i / 16
		var mark = Node3D.new()
		mark.position = Vector3(cos(angle), 0, sin(angle)) * 2.15
		mark.rotation.y = -angle
		outer.add_child(mark)
		GEAR.add_box(mark, Vector3(0.2, 0.02, 0.05), Vector3.ZERO, color, true)
		GEAR.add_box(mark, Vector3(0.05, 0.02, 0.16), Vector3((i % 3 - 1) * 0.08, 0, 0), color, true)
	for i in 6:  # anim na sulok na bituin
		var angle = TAU * i / 6
		var from = Vector3(cos(angle), 0, sin(angle)) * 2.0
		var to = Vector3(cos(angle + TAU / 3), 0, sin(angle + TAU / 3)) * 2.0
		var line = Node3D.new()
		line.position = (from + to) / 2
		line.rotation.y = atan2(to.x - from.x, to.z - from.z)
		inner.add_child(line)
		GEAR.add_box(line, Vector3(0.06, 0.015, from.distance_to(to)), Vector3.ZERO, color, true)
		var candle = from * 1.15
		GEAR.add_box(circle, Vector3(0.1, 0.3, 0.1), candle + Vector3(0, 0.15, 0), Color("e8e0c8"), true)
		var flame = GEAR.add_particles(circle, Color("ffb13d"), 0.08, 10, 0.5)
		flame.position = candle + Vector3(0, 0.35, 0)
		flame.emission_sphere_radius = 0.05
		flame.initial_velocity_min = 0.3
		flame.initial_velocity_max = 0.6
	return circle

# Itim na butas na may umiikot na lilang gilid at hinihigop na butil
func make_portal():
	var portal = Node3D.new()
	add_child(portal)
	portal.position = player.position + Vector3(0, PORTAL_HEIGHT, 0)
	var face = Node3D.new()  # itinatayo ang butas
	face.name = "Face"
	face.rotation.x = PI / 2
	portal.add_child(face)
	var disc = CylinderMesh.new()
	disc.top_radius = 0.9
	disc.bottom_radius = 0.9
	disc.height = 0.04
	disc.material = GEAR.glow(Color.BLACK)
	var hole = MeshInstance3D.new()
	hole.mesh = disc
	face.add_child(hole)
	var swirl = Node3D.new()
	swirl.name = "Swirl"
	face.add_child(swirl)
	add_torus(swirl, 0.95, 0.09, Color("7b2ff7"))
	add_torus(swirl, 1.2, 0.03, Color("c77dff"))
	for arm in 4:
		for i in 7:
			var angle = TAU * arm / 4 + i * 0.35
			var at = Vector3(cos(angle), 0, sin(angle)) * (1.35 - i * 0.14) + Vector3(0, 0.04, 0)
			GEAR.add_box(swirl, Vector3.ONE * (0.13 - i * 0.012), at, Color("9d4edd"), true)
	var dust = GEAR.add_particles(portal, Color("c77dff"), 0.06, 40, 0.9)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	dust.emission_sphere_radius = 1.6
	dust.radial_accel_min = -4.0
	dust.radial_accel_max = -3.0
	return portal

func add_torus(parent, radius, width, color):
	var torus = TorusMesh.new()
	torus.inner_radius = radius - width
	torus.outer_radius = radius
	torus.rings = 96
	torus.material = GEAR.glow(color)
	var ring = MeshInstance3D.new()
	ring.mesh = torus
	ring.scale.y = 0.3
	parent.add_child(ring)

# Umiilaw na tattoo sa braso bago lumipat
func make_glow(slot, color):
	var right = slot.begins_with("Tattoo R")
	var glow = Node3D.new()
	glow.position = Vector3(0, -0.15 - (int(slot.right(1)) - 1) * 0.22, 0)
	look.get_node("ArmR" if right else "ArmL").add_child(glow)
	GEAR.add_box(glow, Vector3(0.2, 0.16, 0.22), Vector3.ZERO, Color(color, 0.6), true)
	return glow

func end_ritual():
	for key in ["circle", "portal", "glow"]:
		ritual[key].queue_free()
	if summons.has(ritual.slot):
		summons[ritual.slot].age = max(summons[ritual.slot].age, 1.0)
	ritual = {}

func update_ritual(delta):
	ritual.age += delta
	var age = ritual.age
	var moved = player.target.distance_to(player.position) > 0.01 or rest.sitting
	var removed = bag.equipment[ritual.slot] != ritual.item
	if (moved or removed) and not summons.has(ritual.slot):
		end_ritual()  # kanselado: walang bawas na SP
		return
	var fade = clamp((DURATION - age) / 0.4, 0.0, 1.0)
	ritual.circle.scale = Vector3.ONE * max(min(age / 0.8, 1.0) * fade, 0.01)
	ritual.circle.get_child(0).rotation.y = time * 0.8
	ritual.circle.get_child(1).rotation.y = -time * 1.3
	ritual.portal.scale = Vector3.ONE * max(clamp((age - 0.7) / 0.8, 0.0, 1.0) * fade, 0.01)
	ritual.portal.rotation.y = camera.yaw  # laging nakaharap sa tumitingin
	ritual.portal.get_node("Face/Swirl").rotation.y = -time * 4.0
	ritual.glow.scale = Vector3.ONE * (1.0 + sin(time * 14.0) * 0.15)

	# Lalabas ang summon sa portal pagdating ng ika-1.6 na segundo
	if age >= 1.6 and not summons.has(ritual.slot):
		var node = make_creature(ritual.item)
		node.position = ritual.portal.position
		node.scale = Vector3.ONE * 0.05
		for emitter in node.find_children("*", "CPUParticles3D", true, false):
			emitter.restart()  # para hindi maiwan ang butil sa (0, 0, 0)
		var full = PANEL.stats_of(ritual.item, stats.level).hp
		summons[ritual.slot] = {"node": node, "item": ritual.item, "age": 0.0, "hp": full}
		ritual.glow.visible = false
		bag.summoned[ritual.slot] = true  # nawawala sa braso ang tattoo
		stats.sp -= COST
		stats.changed.emit()
	if age >= DURATION:
		end_ritual()

# Spirit: unti-unting naglalaho habang umaakyat ang mga butil
func dismiss(slot):
	var summon = summons[slot]
	if summon.has("leaving"):
		return
	summon.leaving = 0.0
	stats.sp = min(stats.sp + COST, stats.max_sp())  # balik ang mana
	stats.changed.emit()
	for emitter in summon.node.find_children("*", "CPUParticles3D", true, false):
		emitter.emitting = false
	var color = GEAR.color_of(summon.item).lightened(0.45)
	var dust = GEAR.add_particles(self, color, 0.09, 80, 1.2)
	dust.position = summon.node.position + Vector3(0, 0.4, 0)
	dust.preprocess = 0.0
	dust.local_coords = false
	dust.emission_sphere_radius = 0.8
	dust.spread = 35.0
	dust.initial_velocity_min = 0.4
	dust.initial_velocity_max = 1.3
	dust.scale_amount_min = 0.4
	dust.restart()  # burahin ang butil na nabuo sa (0, 0, 0) bago naipuwesto
	summon.dust = dust

func fade_away(slot, delta):
	var summon = summons[slot]
	summon.leaving += delta
	var alpha = max(1.0 - summon.leaving / FADE, 0.0)
	for mesh in summon.node.find_children("*", "MeshInstance3D", true, false):
		var material = mesh.mesh.material
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color.a = alpha
	summon.node.position.y += delta * 0.5
	if summon.leaving < FADE:
		return
	summon.dust.emitting = false
	get_tree().create_timer(summon.dust.lifetime).timeout.connect(summon.dust.queue_free)
	summon.node.queue_free()
	summons.erase(slot)
	cooldowns[slot] = COOLDOWN * (1.0 - stats.derived()["CDR"] / 100.0)
	bag.summoned.erase(slot)  # balik sa braso ang tattoo
	stats.changed.emit()

func part(parent, at):
	var node = Node3D.new()
	node.position = at
	parent.add_child(node)
	return node

# Mga summon na gawa sa kahon; nakaharap sa +Z
func make_creature(item):
	var creature = Node3D.new()
	add_child(creature)
	var color = GEAR.color_of(item)
	var box = func(parent, size, at, tint): GEAR.add_box(parent, size, at, tint, true)
	var wings = []
	var moving = []
	match item:
		"Dragon Tattoo":
			box.call(creature, Vector3(0.5, 0.45, 0.9), Vector3.ZERO, color)
			box.call(creature, Vector3(0.34, 0.14, 0.8), Vector3(0, -0.24, 0), Color("f2c94c"))
			box.call(creature, Vector3(0.26, 0.45, 0.26), Vector3(0, 0.3, 0.5), color)
			box.call(creature, Vector3(0.4, 0.32, 0.5), Vector3(0, 0.58, 0.68), color.lightened(0.1))
			for x in [-0.14, 0.14]:
				box.call(creature, Vector3(0.07, 0.28, 0.07), Vector3(x, 0.84, 0.54), Color("f2c94c"))  # sungay
				box.call(creature, Vector3(0.07, 0.07, 0.04), Vector3(x * 0.8, 0.65, 0.94), Color("fff200"))
			for i in 4:
				box.call(creature, Vector3.ONE * (0.3 - i * 0.05), Vector3(0, -i * 0.06, -0.55 - i * 0.24), color.darkened(i * 0.08))
			for side in [-1, 1]:
				var wing = part(creature, Vector3(side * 0.22, 0.15, 0))
				box.call(wing, Vector3(1.0, 0.05, 0.6), Vector3(side * 0.5, 0, 0), color.darkened(0.25))
				box.call(wing, Vector3(0.6, 0.05, 0.3), Vector3(side * 1.25, 0, 0.1), color.darkened(0.4))
				wings.append([wing, side])
		"Phoenix Tattoo":
			box.call(creature, Vector3(0.3, 0.3, 0.55), Vector3.ZERO, color)
			box.call(creature, Vector3(0.24, 0.24, 0.24), Vector3(0, 0.22, 0.34), color.lightened(0.3))
			box.call(creature, Vector3(0.08, 0.08, 0.16), Vector3(0, 0.2, 0.52), Color("f2c94c"))
			for x in [-0.08, 0.08]:
				box.call(creature, Vector3(0.04, 0.05, 0.02), Vector3(x, 0.26, 0.47), Color.BLACK)
				box.call(creature, Vector3(0.07, 0.05, 0.8), Vector3(x, -0.08, -0.6), Color("ffc23d"))
			for side in [-1, 1]:
				var wing = part(creature, Vector3(side * 0.12, 0.05, 0))
				for i in 3:
					box.call(wing, Vector3(0.8 - i * 0.15, 0.05, 0.16), Vector3(side * (0.4 - i * 0.07), 0, 0.12 - i * 0.17), Color("ffc23d").lerp(Color("ff3b1f"), i / 2.0))
				wings.append([wing, side])
			var fire = GEAR.add_particles(creature, Color("ff7a2a"), 0.1, 24, 0.7)
			fire.local_coords = false
			fire.emission_sphere_radius = 0.2
		"Wolf Tattoo":
			var fur = color.lightened(0.25)
			box.call(creature, Vector3(0.44, 0.42, 0.85), Vector3(0, 0.6, 0), fur)
			box.call(creature, Vector3(0.4, 0.38, 0.36), Vector3(0, 0.88, 0.52), fur.lightened(0.1))
			box.call(creature, Vector3(0.2, 0.16, 0.24), Vector3(0, 0.8, 0.8), fur.lightened(0.35))
			box.call(creature, Vector3(0.1, 0.07, 0.05), Vector3(0, 0.85, 0.93), Color.BLACK)
			box.call(creature, Vector3(0.16, 0.16, 0.55), Vector3(0, 0.78, -0.65), fur.darkened(0.2))
			for x in [-0.14, 0.14]:
				box.call(creature, Vector3(0.11, 0.2, 0.08), Vector3(x, 1.15, 0.45), fur.darkened(0.3))  # tenga
				box.call(creature, Vector3(0.07, 0.06, 0.03), Vector3(x * 0.8, 0.94, 0.71), Color("ffd000"))
				for z in [-0.3, 0.3]:
					var leg = part(creature, Vector3(x, 0.44, z))
					box.call(leg, Vector3(0.14, 0.44, 0.16), Vector3(0, -0.22, 0), fur.darkened(0.15))
					moving.append(leg)
		"Serpent Tattoo":
			for i in 11:
				var segment = part(creature, Vector3(0, 0.18, -i * 0.21))
				box.call(segment, Vector3.ONE * (0.3 - i * 0.018), Vector3.ZERO, color if i % 2 == 0 else color.lightened(0.3))
				moving.append(segment)
			box.call(moving[0], Vector3(0.36, 0.26, 0.42), Vector3(0, 0.22, 0.14), color)
			box.call(moving[0], Vector3(0.05, 0.02, 0.22), Vector3(0, 0.18, 0.45), Color("ff3b3b"))  # dila
			for x in [-0.1, 0.1]:
				box.call(moving[0], Vector3(0.07, 0.07, 0.03), Vector3(x, 0.3, 0.36), Color("fff200"))
	creature.set_meta("wings", wings)
	creature.set_meta("moving", moving)
	return creature

# Puwesto ng bawat summon ayon sa harap ng character
func home(item):
	match item:
		"Dragon Tattoo":
			return Vector3(-3.0, 2.3 + sin(time * 2.0) * 0.2, -0.8)
		"Phoenix Tattoo":
			return Vector3(cos(time * 1.4) * 1.8, 3.4 + sin(time * 3.0) * 0.15, sin(time * 1.4) * 1.8)
		"Wolf Tattoo":
			return Vector3(1.9, 0, 0.3)
	return Vector3(-1.8, 0, 0.7)  # ahas

func _process(delta):
	time += delta
	if not ritual.is_empty():
		update_ritual(delta)

	var walking = player.target.distance_to(player.position) > 0.01
	for slot in summons.keys():
		var summon = summons[slot]
		if bag.equipment[slot] != summon.item:  # inalis o pinalitan ang tattoo
			dismiss(slot)
		if summon.has("leaving"):
			fade_away(slot, delta)
			continue
		summon.age += delta
		var node = summon.node
		var goal = player.position + home(summon.item).rotated(Vector3.UP, look.rotation.y)
		var out = smoothstep(0.0, 1.0, min(summon.age / 1.2, 1.0))  # pagbaba mula sa portal
		if out < 1.0:
			node.position = (player.position + Vector3(0, PORTAL_HEIGHT, 0)).lerp(goal, out)
		else:
			node.position = node.position.lerp(goal, min(6.0 * delta, 1.0))
		node.scale = Vector3.ONE * max(out, 0.05)
		# Ang Phoenix ay nakaharap sa direksyon ng ikot niya
		node.rotation.y = look.rotation.y + (-time * 1.4 if summon.item == "Phoenix Tattoo" else 0.0)
		for wing in node.get_meta("wings"):
			wing[0].rotation.z = wing[1] * sin(time * 6.0) * 0.45
		var pieces = node.get_meta("moving")
		for i in pieces.size():
			if summon.item == "Wolf Tattoo":
				pieces[i].rotation.x = sin(time * 10.0 + (PI if i in [1, 2] else 0.0)) * 0.6 if walking else 0.0
			else:
				pieces[i].position.x = sin(time * 4.0 - i * 0.7) * 0.16

	for slot in cooldowns.keys():
		cooldowns[slot] -= delta
		if cooldowns[slot] <= 0:
			cooldowns.erase(slot)
	refresh_buttons()

# Nakapirmi ang apat na cell; naka-disable kapag walang tattoo sa slot
func refresh_buttons():
	hud.status.offset_left = 58  # puwang para sa mga cell
	bar.position = Vector2(10, hud.status.position.y - 38)
	for i in SLOTS.size():
		var slot = SLOTS[i]
		var item = bag.equipment[slot]
		var button = buttons[i]
		if item != button.get_meta("item", "-"):
			button.set_meta("item", item)
			button.icon = null if item == "" else bag.make_item_icon(item)
			button.tooltip_text = "%s: wala" % slot if item == "" else "Summon %s spirit (%d SP)\nAlt+%d" % [item.replace(" Tattoo", ""), COST, i + 1]
		var wait = cooldowns.get(slot, 0.0)
		button.text = str(ceili(wait)) if wait > 0 else ""
		button.disabled = item == "" or wait > 0
		button.modulate = Color(1.4, 1.2, 0.6) if summons.has(slot) else Color.WHITE

	# Mga frame ng summon sa kanan ng character frame
	frames.position = hud.status.position + Vector2(hud.status.size.x + 6, 0)
	for frame in frames.get_children():
		frame.custom_minimum_size.y = hud.status.size.y
	frames.refresh(summons, stats.level, bag.make_item_icon)
