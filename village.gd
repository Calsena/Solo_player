extends Node3D

# Apat na nayon sa labas ng gate ng Solaria: ligtas na lugar, daan, bahay, pahingahan, at tindahan
const NPC = preload("res://npc.gd")
const AT = 6000.0  # layo ng nayon mula sa gitna (1 km mula sa pader)
const SAFE = 200.0  # radius na ligtas
const ROAD_END = 8000.0  # hanggang hangganan ng teritoryo
const SEEN = 400.0  # layo na iginuguhit pa ang bahay at NPC
const REACH = 4.0  # layo para makausap ang NPC
# goods: item -> presyo sa gold
const VILLAGES = [
	{"name": "Baryo Parang", "at": Vector2(0, AT), "npc": "Matandang Tala", "goods": {"Red Potion": 20}},
	{"name": "Baryo Gubat", "at": Vector2(-AT, 0), "npc": "Manggagamot", "goods": {"Red Potion": 18}},
	{"name": "Baryo Kandila", "at": Vector2(AT, 0), "npc": "Alahero", "goods": {"Ring of Life": 400, "Ring of Mana": 400, "Mana Earring": 500}},
	{"name": "Baryo Kuta", "at": Vector2(0, -AT), "npc": "Panday", "goods": {"Sword": 600, "Iron Shield": 500, "Iron Helm": 450}},
]

@onready var player = $"../Player"
@onready var stats = $"../Player/Stats"
@onready var bag = $"../Bag"

var people = []  # [NPC, nayon]
var near = null  # nayon ng kalapit na NPC
var hint = Label.new()
var panel = PanelContainer.new()
var list = VBoxContainer.new()
var regen = 0.0

static func safe(at):
	return VILLAGES.any(func(village): return village.at.distance_to(Vector2(at.x, at.z)) <= SAFE)

func _ready():
	# Daan: mula loob ng kingdom palabas sa bawat gate, at paikot na nagdurugtong sa mga nayon
	for side in [Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1)]:
		add_road(side * 80, side * ROAD_END)
	var corners = [Vector2(-AT, -AT), Vector2(AT, -AT), Vector2(AT, AT), Vector2(-AT, AT)]
	for i in 4:
		add_road(corners[i], corners[(i + 1) % 4])

	for village in VILLAGES:
		var middle = Vector3(village.at.x, 0, village.at.y)
		for x in [-22, 22]:
			for z in [-28, 14, 34]:
				add_house(middle + Vector3(x, 0, z))
		# Sigâ sa pahingahan
		add_box(Vector3(2, 0.3, 2), middle + Vector3(8, 0.2, 8), Color("4a3020"))
		add_box(Vector3(0.8, 1.2, 0.8), middle + Vector3(8, 0.9, 8), Color("ff8c1a"))
		var npc = NPC.new()
		npc.title = village.npc
		npc.robe = Color("2f6b4f")
		add_child(npc)
		npc.place(middle + Vector3(6, 0, -4))
		people.append([npc, village])
		for mesh in npc.find_children("*", "GeometryInstance3D", true, false):
			mesh.visibility_range_end = SEEN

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

func add_box(size, at, color, mesh = null):
	if mesh == null:
		mesh = BoxMesh.new()
	mesh.size = size
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color * 0.4
	mesh.material = material
	var part = MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	if size.y > 0.1:  # ang daan ay laging iginuguhit
		part.visibility_range_end = SEEN
	add_child(part)

func add_road(from, to):
	var size = (to - from).abs() + Vector2(6, 6)
	var middle = (from + to) / 2
	add_box(Vector3(size.x, 0.06, size.y), Vector3(middle.x, 0.03, middle.y), Color("9c7a4f"))

func add_house(at):
	add_box(Vector3(8, 4, 7), at + Vector3(0, 2, 0), Color("c9b08a"))
	add_box(Vector3(9, 2.5, 8), at + Vector3(0, 5.25, 0), Color("8a3b32"), PrismMesh.new())

func _process(delta):
	var found = null
	for person in people:
		person[0].face(player.position)
		if person[0].position.distance_to(player.position) <= REACH:
			found = person[1]
	if found != near:
		near = found
		panel.visible = false
	hint.text = "" if near == null else "E: kausapin si %s (%s)" % [near.npc, near.name]

	# Pahingahan: mabilis na balik ng HP at SP sa loob ng nayon
	regen += delta
	if regen >= 1.0:
		regen = 0.0
		if safe(player.position) and (stats.hp < stats.max_hp() or stats.sp < stats.max_sp()):
			stats.hp = mini(stats.hp + ceili(stats.max_hp() * 0.05), stats.max_hp())
			stats.sp = mini(stats.sp + ceili(stats.max_sp() * 0.05), stats.max_sp())
			stats.changed.emit()

func _unhandled_input(event):
	if near != null and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		panel.visible = not panel.visible
		if panel.visible:
			show_shop()

func show_shop():
	for child in list.get_children():
		child.queue_free()
	var title = Label.new()
	title.text = "%s   Gold: %d" % [near.npc, stats.gold]
	list.add_child(title)
	for item in near.goods:
		var button = Button.new()
		button.text = "Bumili: %s (%d gold)" % [item, near.goods[item]]
		button.disabled = stats.gold < near.goods[item]
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(buy.bind(item, near.goods[item]))
		list.add_child(button)

func buy(item, price):
	if stats.gold < price:
		return
	stats.gold -= price
	bag.items[item] += 1
	bag.refresh()
	stats.changed.emit()
	show_shop()
