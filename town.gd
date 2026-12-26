extends Node3D

# Bayan ng Solaria: mga establishment sa magkabilang gilid ng daan sa loob ng pader
const NPC = preload("res://npc.gd")
const REACH = 6.5
const SEEN = 400.0
const SHOPS = ["Herbs Shop", "Potion Shop", "Meat Shop", "Blacksmith", "Clothing Shop", "Enchantment Shop",
	"Trading Shop", "Gacha Shop", "Mount Shop", "Pasugalan", "Black Market"]
const GOODS = {
	"Potion Shop": {"Red Potion": 20},
	"Blacksmith": {"Knife": 200, "Sword": 600, "Iron Shield": 500, "Iron Helm": 450},
	"Clothing Shop": {"Cotton Shirt": 150, "Leather Vest": 400, "Traveler Cape": 350, "Boots": 250, "Leather Gloves": 200, "Leather Belt": 200},
	"Black Market": {"Fire Elemental": 3000, "Water Elemental": 3000, "Earth Elemental": 3000, "Wind Elemental": 3000, "Angel Wings": 5000, "Demon Wings": 5000},
}
# presyo kapag ibinenta sa Trading Shop
const SELL = {"Red Potion": 8, "Knife": 80, "Sword": 240, "Iron Shield": 200, "Iron Helm": 180, "Cotton Shirt": 60,
	"Leather Vest": 160, "Boots": 100, "Leather Gloves": 80, "Leather Belt": 80, "Ring of Power": 160, "Ring of Life": 160, "Ring of Mana": 160, "Mana Earring": 200}
# Malalaking sangay sa loob ng kingdom (X, Z), mga 1.5 hanggang 2.5 km mula sa gitna, malayo sa mga daan
const BUILDINGS = {
	"Herbs Shop": Vector2(-900, -1400), "Potion Shop": Vector2(900, -1400), "Meat Shop": Vector2(-1800, -800),
	"Blacksmith": Vector2(1800, -800), "Clothing Shop": Vector2(-2100, 800), "Enchantment Shop": Vector2(2100, 800),
	"Trading Shop": Vector2(-1500, 1600), "Gacha Shop": Vector2(1500, 1600), "Mount Shop": Vector2(-700, 2100),
	"Pasugalan": Vector2(700, 2100), "Black Market": Vector2(-600, -2300),
}
const BUILDING = Vector3(60, 30, 45)  # lapad, taas, lalim
const FAR = 1500.0  # layo na iginuguhit pa ang building
# [item, tsansa sa 100]
const PRIZES = [["Red Potion", 50], ["Cotton Shirt", 20], ["Boots", 12], ["Sword", 10], ["Ring of Power", 6], ["Guardian Angel", 2]]

@onready var player = $"../Player"
@onready var stats = $"../Player/Stats"
@onready var bag = $"../Bag"

var people = []  # [NPC, pangalan ng establishment]
var near = ""
var message = ""
var hint = Label.new()
var panel = PanelContainer.new()
var list = VBoxContainer.new()
var horse = Node3D.new()
var meshes = {}

# Ang harapan ng building ay nakaharap sa hilaga o timog, papunta sa gitnang daan
static func facing(title):
	return Vector2(0, -signf(BUILDINGS[title].y))

# Puwesto ng Tagalipad: sa harap ng building, pakanan ng pinto
static func flight_spot(title):
	var side = facing(title)
	var at = BUILDINGS[title] + side * (BUILDING.z / 2 + 20.0) + Vector2(side.y, -side.x) * 12.0
	return Vector3(at.x, 0, at.y)

func _ready():
	add_box(self, Vector3(6, 0.06, 80), Vector3(0, 0.03, 40), "9c7a4f")
	add_box(self, Vector3(24, 0.05, 150), Vector3(0, 0.01, 90), "8d8a82")  # plaza
	for i in SHOPS.size():
		var side = -1 if i % 2 == 0 else 1
		add_shop(SHOPS[i], Vector3(side * 18, 0, 30 + (i / 2) * 22), side)

	for title in BUILDINGS:
		add_building(title)

	# Training Grounds: bakod sa paligid ng dating training dummy
	for i in 11:
		for at in [Vector3(16 + i * 2, 0, -2), Vector3(16 + i * 2, 0, 18), Vector3(36, 0, -2 + i * 2)]:
			add_box(self, Vector3(0.3, 1.2, 0.3), at + Vector3(0, 0.6, 0), "4a3020")
	add_person("Training Grounds", "Tagasanay", Vector3(21, 0, 14))

	# Kabayo (lumalabas lang kapag nakasakay)
	add_box(horse, Vector3(0.8, 0.7, 2.0), Vector3(0, 1.0, 0), "7a4a24")
	add_box(horse, Vector3(0.45, 0.9, 0.5), Vector3(0, 1.6, 1.0), "7a4a24")
	for x in [-0.3, 0.3]:
		for z in [-0.8, 0.8]:
			add_box(horse, Vector3(0.2, 0.8, 0.2), Vector3(x, 0.4, z), "3a2412")
	horse.visible = false
	add_child(horse)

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

func add_box(parent, size, at, color, seen = SEEN):
	var key = [size, color]
	if not meshes.has(key):
		var mesh = BoxMesh.new()
		mesh.size = size
		var material = StandardMaterial3D.new()
		material.albedo_color = Color(color)
		material.emission_enabled = true
		material.emission = Color(color) * 0.4
		mesh.material = material
		meshes[key] = mesh
	var part = MeshInstance3D.new()
	part.mesh = meshes[key]
	part.position = at
	part.visibility_range_end = seen
	parent.add_child(part)

# Bukas sa harap (gilid ng daan): pader sa likod, apat na poste, bubong, at mesa
func add_shop(title, at, side):
	var roof = "2b2b30" if title == "Black Market" else ("5a189a" if title == "Pasugalan" else "8a3b32")
	add_box(self, Vector3(0.3, 4, 10), at + Vector3(side * 4, 2, 0), "c9b08a")
	for x in [-4, 4]:
		for z in [-5, 5]:
			add_box(self, Vector3(0.4, 4, 0.4), at + Vector3(x, 2, z), "4a3020")
	add_box(self, Vector3(9, 0.4, 11), at + Vector3(0, 4.2, 0), roof)
	add_box(self, Vector3(0.8, 1, 5), at + Vector3(-side * 2, 0.5, 0), "6b4a2f")
	var sign = Label3D.new()
	sign.text = title
	sign.position = at + Vector3(0, 5.4, 0)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size = 96
	sign.outline_size = 24
	sign.visibility_range_end = 120.0
	add_child(sign)
	add_person(title, "Tindero" if title != "Pasugalan" else "Bangkero", at)

# Malaking building: katawan, bubong, pinto, mga bintana, karatula, at tindero sa harap
func add_building(title):
	var roof = "2b2b30" if title == "Black Market" else ("5a189a" if title == "Pasugalan" else "8a3b32")
	var middle = Vector3(BUILDINGS[title].x, 0, BUILDINGS[title].y)
	var out = Vector3(0, 0, facing(title).y)
	var front = middle + out * (BUILDING.z / 2)
	add_box(self, BUILDING, middle + Vector3(0, BUILDING.y / 2, 0), "c9b08a", FAR)
	add_box(self, Vector3(BUILDING.x + 4, 6, BUILDING.z + 4), middle + Vector3(0, BUILDING.y + 3, 0), roof, FAR)
	add_box(self, Vector3(8, 10, 0.4), front + out * 0.2 + Vector3(0, 5, 0), "4a3020", FAR)
	for x in [-22, -11, 11, 22]:
		for y in [9, 21]:
			add_box(self, Vector3(5, 6, 0.4), front + out * 0.2 + Vector3(x, y, 0), "5b7c99", FAR)
	var sign = Label3D.new()
	sign.text = title
	sign.position = middle + Vector3(0, BUILDING.y + 14, 0)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size = 256
	sign.pixel_size = 0.03
	sign.outline_size = 48
	sign.visibility_range_end = FAR
	add_child(sign)
	add_person(title, "Tindero" if title != "Pasugalan" else "Bangkero", front + out * 3.0)
	# Harang sa paglalakad (at lalabas din sa mapa)
	var size = Vector2(BUILDING.x, BUILDING.z)
	$"../Kingdom1".boxes.append(Rect2(BUILDINGS[title] - size / 2, size).grow(0.5))

func add_person(shop, title, at):
	var npc = NPC.new()
	npc.title = title
	npc.robe = Color("6b2f5f")
	add_child(npc)
	npc.place(at)
	for mesh in npc.find_children("*", "GeometryInstance3D", true, false):
		mesh.visibility_range_end = SEEN
	people.append([npc, shop])

# Mga mapipili: [teksto, bayad (negatibo kung kikita), gagawin]
func offers(shop):
	var rows = []
	if GOODS.has(shop):
		for item in GOODS[shop]:
			rows.append(["Bumili: " + item, GOODS[shop][item], give.bind(item)])
	match shop:
		"Herbs Shop":
			rows.append(["Halamang gamot (+50% HP)", 15, heal.bind(0.5, 0.0)])
			rows.append(["Tsaang halaman (+50% SP)", 15, heal.bind(0.0, 0.5)])
		"Meat Shop":
			rows.append(["Inihaw na karne (puno ang HP at SP)", 50, heal.bind(1.0, 1.0)])
		"Training Grounds":
			rows.append(["Magpahinga (libre, puno ang HP at SP)", 0, heal.bind(1.0, 1.0)])
		"Enchantment Shop":
			if stats.enchant < 10:
				rows.append(["Enchant +%d ATK (%d%% tagumpay)" % [(stats.enchant + 1) * 3, 100 - stats.enchant * 7], 200 * (stats.enchant + 1), enchant])
		"Trading Shop":
			for item in SELL:
				if bag.items[item] > 0:
					rows.append(["Ibenta: %s (x%d)" % [item, bag.items[item]], -SELL[item], take.bind(item)])
		"Gacha Shop":
			var odds = PackedStringArray()
			for prize in PRIZES:
				odds.append("%s %d%%" % prize)
			rows.append(["Bunot! " + ", ".join(odds), 100, roll])
		"Mount Shop":
			if stats.mount == 0:
				rows.append(["Bumili ng Kabayo (M para sumakay)", 1500, buy_mount])
		"Pasugalan":
			for bet in [10, 100, 500]:
				rows.append(["Kara o krus: taya %d (45%% manalo ng doble)" % bet, bet, gamble.bind(bet)])
	return rows

func give(item):
	bag.items[item] += 1
	message = "Nakuha: " + item

func take(item):
	bag.items[item] -= 1
	message = "Naibenta: " + item

func heal(hp, sp):
	stats.hp = mini(stats.hp + ceili(stats.max_hp() * hp), stats.max_hp())
	stats.sp = mini(stats.sp + ceili(stats.max_sp() * sp), stats.max_sp())
	message = "Gumaan ang pakiramdam mo."

func enchant():
	if randf() * 100 < 100 - stats.enchant * 7:
		stats.enchant += 1
		message = "Tagumpay! Enchant level %d" % stats.enchant
	else:
		message = "Pumalya ang enchant."

func roll():
	var pick = randf() * 100
	for prize in PRIZES:
		pick -= prize[1]
		if pick < 0:
			give(prize[0])
			return
	give(PRIZES[0][0])

func buy_mount():
	stats.mount = 1
	message = "Sa iyo na ang kabayo. Pindutin ang M."

func gamble(bet):
	if randf() < 0.45:
		stats.gold += bet * 2
		message = "Panalo! +%d gold" % bet
	else:
		message = "Talo. -%d gold" % bet

func choose(cost, action):
	if cost > stats.gold:
		return
	stats.gold -= cost
	action.call()
	bag.refresh()
	stats.changed.emit()
	show_shop()

func show_shop():
	for child in list.get_children():
		child.queue_free()
	var title = Label.new()
	title.text = "%s   Gold: %d\n%s" % [near, stats.gold, message]
	list.add_child(title)
	for row in offers(near):
		var button = Button.new()
		button.text = "%s  [%s%d gold]" % [row[0], "+" if row[1] < 0 else "", absi(row[1])]
		button.disabled = row[1] > stats.gold
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(choose.bind(row[1], row[2]))
		list.add_child(button)

func _unhandled_input(event):
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_E and near != "":
		panel.visible = not panel.visible
		message = ""
		if panel.visible:
			show_shop()
	elif event.keycode == KEY_M and stats.mount > 0:
		stats.riding = not stats.riding

func _process(_delta):
	var found = ""
	for person in people:
		if person[0].position.distance_to(player.position) <= REACH:
			person[0].face(player.position)
			found = person[1]
	if found != near:
		near = found
		panel.visible = false
	hint.text = "" if near == "" else "E: " + near

	# Bumababa sa kabayo kapag umupo o lumipad
	var flight = get_node_or_null("../Flight")
	if player.get_node("Rest").sitting or (flight != null and flight.flying):
		stats.riding = false
	horse.visible = stats.riding
	horse.position = player.position
	horse.rotation.y = player.get_node("Look").rotation.y
