extends "res://monster.gd"

# Mga boss ng Solaria: 6 na nakapirmi at 1 Dragon na lumilibot sa labas ng pader
const LOOP = 7500.0  # layo ng daanan ng Dragon mula sa gitna
const PATROL = 10.0  # bilis habang naglalakbay
const PITY = 10  # siguradong elemental sa ika-10 patay
const ELEMENTS = {"fire": "ff5a36", "water": "4fa3ff", "earth": "b58a4a", "wind": "a8f0d0"}
# item na puwedeng i-drop at tsansa
const DROPS = {
	"Haring Slime": [["Red Potion"], 1.0],
	"Reyna Gagamba": [["Boots", "Leather Gloves", "Leather Belt"], 0.5],
	"Lich": [["Ring of Power", "Ring of Life", "Ring of Mana", "Mana Earring"], 0.5],
	"Ogre": [["Iron Helm", "Sword", "Iron Shield"], 0.5],
	"Batong Golem": [["Leather Vest", "Cotton Shirt"], 0.5],
	"Dragon": [["Angel Wings", "Demon Wings", "Fire Aura", "Holy Aura"], 0.25],
}
# [pangalan, puwesto, gilid ng balikan, level, hp, atk, exp, def, kulay]
const BOSSES = [
	["Haring Slime", Vector2(1200, 7100), Vector2(0, 1), 10, 900, 22, 500, 15.0, "7dff6a"],
	["Reyna Gagamba", Vector2(-7200, 1500), Vector2(-1, 0), 18, 1800, 45, 1100, 30.0, "b56cff"],
	["Elemental Lord", Vector2(-7000, -7000), Vector2(-1, 0), 22, 2600, 60, 1600, 40.0, "ff5a36"],
	["Lich", Vector2(7000, -7000), Vector2(1, 0), 26, 3200, 75, 2000, 50.0, "a8e8ff"],
	["Batong Golem", Vector2(7000, 7000), Vector2(1, 0), 33, 5500, 100, 3200, 90.0, "8d8a82"],
	["Dragon", Vector2(0, LOOP), Vector2(0, 1), 40, 9000, 140, 6000, 90.0, "e0302a"],
]

func _ready():
	if mesh == null:
		mesh = SphereMesh.new()
		mesh.radius = 2.0
		mesh.height = 3.2
	super()
	add_to_group("boss")
	respawn_time = 600.0
	leash = 60.0
	if mob_name == "Dragon":
		respawn_time = 3600.0
		leash = 200.0
	if mob_name == "Elemental Lord":
		change_element()

func change_element():
	element = ELEMENTS.keys().pick_random()
	color = Color(ELEMENTS[element])
	map_color = color
	material.albedo_color = color
	material.emission = color
	kind = "Elemental Lord (%s) Lv.%d" % [element.capitalize(), level]
	show_hp()

func take(damage):
	var was_alive = visible
	super(damage)
	if was_alive and not visible:
		drop()

func drop():
	var item = ""
	if mob_name == "Elemental Lord":
		stats.pity += 1
		if stats.pity >= PITY or randf() < 0.1:
			stats.pity = 0
			item = element.capitalize() + " Elemental"
	elif DROPS.has(mob_name) and randf() < DROPS[mob_name][1]:
		item = DROPS[mob_name][0].pick_random()
	if item == "":
		return
	bag.items[item] += 1
	bag.refresh()
	stats.changed.emit()
	hurt("+ " + item, Color("f2c94c"))

func _process(delta):
	var was_dead = not visible
	# Naglalakbay ang Dragon hangga't hindi inaatake; sumusunod ang HOME sa kanya
	if mob_name == "Dragon" and position.distance_to(player.position) > 80.0:
		angry = false  # tinakasan: tuloy ang paglalakbay
	if mob_name == "Dragon" and visible and not angry:
		position = along_loop(position, PATROL * delta)
		HOME = position
	super(delta)
	if was_dead and visible and mob_name == "Elemental Lord":
		change_element()

# Susunod na puwesto sa parisukat na daanan, pakanan
func along_loop(at, step):
	var flat = Vector2(at.x, at.z).clamp(Vector2(-LOOP, -LOOP), Vector2(LOOP, LOOP))
	var corners = [Vector2(-LOOP, LOOP), Vector2(-LOOP, -LOOP), Vector2(LOOP, -LOOP), Vector2(LOOP, LOOP)]
	var next = corners[0]  # timog na gilid: papuntang kanluran
	if flat.x <= -LOOP + 1 and flat.y > -LOOP + 1:
		next = corners[1]
	elif flat.y <= -LOOP + 1 and flat.x < LOOP - 1:
		next = corners[2]
	elif flat.x >= LOOP - 1 and flat.y < LOOP - 1:
		next = corners[3]
	elif flat.y < LOOP - 1:  # napalayo sa daanan dahil sa habulan
		next = Vector2(flat.x, LOOP)
	flat = flat.move_toward(next, step)
	return Vector3(flat.x, 0, flat.y)
