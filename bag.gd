extends CanvasLayer

@onready var stats = $"../Player/Stats"
@onready var hud = $"../HUB"

# Dami ng bawat item sa bag (pang-test ang laman)
var items = {
	"Red Potion": 5, "Knife": 1, "Sword": 2, "Iron Shield": 1, "Iron Helm": 1,
	"Cotton Shirt": 1, "Leather Vest": 1, "Traveler Cape": 1, "Boots": 1,
	"Life Necklace": 1, "Mana Earring": 6,
	"Fire Aura": 1, "Holy Aura": 1, "Music Aura": 1, "Marriage Vow": 1, "Angel Wings": 1, "Demon Wings": 1,
	"Fire Elemental": 0, "Water Elemental": 0, "Earth Elemental": 0, "Wind Elemental": 0,
	"Guardian Angel": 1, "Leather Gloves": 1, "Face Mask": 1, "Leather Belt": 1,
	"Dragon Slayer": 1, "Guardian Chosen": 1, "Arcane Sage": 1,
	"Dragon Tattoo": 1, "Wolf Tattoo": 1, "Phoenix Tattoo": 1, "Serpent Tattoo": 1,
	"Ring of Power": 4, "Ring of Life": 3, "Ring of Mana": 3,
}
# Right at Left ang kamay: dual weapon, o weapon + shield
var equipment = {
	"Head": "", "Armor": "", "Cape": "", "Shoes": "",
	"Right": "", "Left": "", "Necklace": "",
	"Wings": "", "Aura": "", "Elemental": "",
	"Mask": "", "Gloves": "", "Belt": "", "Guardian": "", "Vow": "", "Music": "", "Title": "",
	"Tattoo R1": "", "Tattoo R2": "", "Tattoo L1": "", "Tattoo L2": "",
	"Earring R1": "", "Earring R2": "", "Earring R3": "",
	"Earring L1": "", "Earring L2": "", "Earring L3": "",
	"Ring 1": "", "Ring 2": "", "Ring 3": "", "Ring 4": "", "Ring 5": "",
	"Ring 6": "", "Ring 7": "", "Ring 8": "", "Ring 9": "", "Ring 10": "",
}
const ITEMS = preload("res://items.gd")
var summoned = {}  # mga tattoo slot na naka-summon (wala muna sa braso)

var window = preload("res://ui_window.gd")
var panel = PanelContainer.new()
var list
var open_button = Button.new()

const COLUMNS = 10
const CAPACITY = 100  # pinakamaraming slot
const CELL = 40

var gear = preload("res://gear.gd")
var cells = []
var slot_cells = {}
var power_label = Label.new()
var model
var preview_camera
var view_yaw = 0.0
var view_pitch = 0.0

func _ready():
	list = window.build(panel, "Bag", 0, toggle_bag)
	make_body()
	panel.visible = false
	add_child(panel)

	# Button sa itaas ng character frame
	open_button.text = "I"
	open_button.tooltip_text = "Bag"
	open_button.custom_minimum_size = Vector2(60, 34)
	open_button.icon = make_icon()
	open_button.focus_mode = Control.FOCUS_NONE
	open_button.pressed.connect(toggle_bag)
	add_child(open_button)

	stats.changed.connect(refresh)
	refresh()

# Icon na bag
func make_icon():
	var image = Image.create_empty(24, 24, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(8, 2, 8, 3), Color("5a3418"))   # hawakan
	image.fill_rect(Rect2i(8, 5, 2, 3), Color("5a3418"))
	image.fill_rect(Rect2i(14, 5, 2, 3), Color("5a3418"))
	image.fill_rect(Rect2i(3, 8, 18, 14), Color("a86b32"))  # katawan
	image.fill_rect(Rect2i(3, 8, 18, 5), Color("7a4a22"))   # takip
	image.fill_rect(Rect2i(10, 11, 4, 4), Color("f2c94c"))  # lock
	return ImageTexture.create_from_image(image)

func toggle_bag():
	panel.visible = not panel.visible
	if panel.visible:
		hud.panel.visible = false  # isa lang ang bukas sa gitna

# Kaliwa: character at suot. Kanan: mga slot na may scroll
func make_body():
	var body = HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	list.add_child(body)

	var left = VBoxContainer.new()
	body.add_child(left)

	# Mga suot sa magkabilang gilid ng character frame
	var top = HBoxContainer.new()
	left.add_child(top)
	add_slots(top, VBoxContainer.new(), ["Mask", "Gloves", "Belt", "Tattoo R1", "Tattoo R2"])
	add_slots(top, VBoxContainer.new(), ["Head", "Armor", "Cape", "Shoes", "Wings"])
	top.add_child(make_preview())
	add_slots(top, VBoxContainer.new(), ["Right", "Left", "Necklace", "Aura", "Elemental"])
	add_slots(top, VBoxContainer.new(), ["Guardian", "Tattoo L1", "Tattoo L2", "Vow", "Music", "Title"])

	add_title(left, "Earrings (kanan | kaliwa)")
	var ears = HBoxContainer.new()
	ears.alignment = BoxContainer.ALIGNMENT_CENTER
	ears.add_theme_constant_override("separation", 10)
	left.add_child(ears)
	for side in ["R", "L"]:
		var box = HBoxContainer.new()
		box.add_theme_constant_override("separation", 2)
		add_slots(ears, box, range(1, 4).map(func(i): return "Earring %s%d" % [side, i]))
	add_title(left, "Rings")
	var rings = GridContainer.new()
	rings.columns = 5
	add_slots(left, rings, range(1, 11).map(func(i): return "Ring %d" % i))

	power_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(power_label)

	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = CELL * 9 + 3 * 8  # 9 row o higit pa ang kita
	body.add_child(scroll)
	var grid = GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	scroll.add_child(grid)
	for i in CAPACITY:
		var cell = make_cell()
		cell.pressed.connect(use_cell.bind(i))
		grid.add_child(cell)
		cells.append(cell)

func add_title(parent, text):
	var label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 11)
	parent.add_child(label)

# Mga cell ng equipment; may pangalan ng slot habang bakante
func add_slots(parent, box, slots):
	if box is BoxContainer:
		box.alignment = BoxContainer.ALIGNMENT_CENTER
	else:
		box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(box)
	for slot in slots:
		var cell = make_cell()
		cell.pressed.connect(unequip.bind(slot))
		var hint = Label.new()
		hint.name = "Hint"
		hint.text = {"Necklace": "Neck", "Elemental": "Elem", "Guardian": "Guard"}.get(slot, slot.split(" ")[0])
		if slot.begins_with("Ring"):
			hint.text = slot.trim_prefix("Ring ")
		elif slot.begins_with("Tattoo"):
			hint.text = "Tat\n" + slot.trim_prefix("Tattoo ")
		elif slot.begins_with("Earring"):
			hint.text = slot.trim_prefix("Earring ")
		hint.set_anchors_preset(Control.PRESET_FULL_RECT)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hint.add_theme_font_size_override("font_size", 10)
		hint.modulate.a = 0.4
		cell.add_child(hint)
		box.add_child(cell)
		slot_cells[slot] = cell

# Frame ng character na may hawak ng item
func make_preview():
	var holder = SubViewportContainer.new()
	var view = SubViewport.new()
	view.size = Vector2i(150, 210)
	view.own_world_3d = true
	holder.add_child(view)

	preview_camera = Camera3D.new()
	preview_camera.fov = 45
	view.add_child(preview_camera)
	update_preview_camera()
	holder.gui_input.connect(turn_preview.bind(holder))
	holder.tooltip_text = "Left click + drag para iikot"
	preview_camera.add_child(DirectionalLight3D.new())  # sumusunod ang ilaw sa tingin

	model = $"../Player/Look".duplicate(0)  # kopya na walang script
	model.position = Vector3.ZERO
	model.rotation = Vector3(0, 0.15, 0)  # bahagyang nakatagilid para kita ang hawak
	view.add_child(model)
	return holder

# Left click + drag sa frame: iikot ang tingin sa character
func turn_preview(event, holder):
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		view_yaw -= event.relative.x * 0.01
		view_pitch = clamp(view_pitch + event.relative.y * 0.01, deg_to_rad(-20), deg_to_rad(60))
		update_preview_camera()
	if event is InputEventMouse:
		holder.accept_event()  # para hindi lumakad ang character sa likod ng window

func update_preview_camera():
	var big = equipment["Guardian"] != ""
	var center = Vector3(0, 2.2 if big else 1.15, 0)
	var away = Vector3(0, sin(view_pitch), cos(view_pitch)) * (7.2 if big else 4.2)
	preview_camera.position = center + away.rotated(Vector3.UP, view_yaw)
	preview_camera.basis = Basis.from_euler(Vector3(-view_pitch, view_yaw, 0))

func make_cell():
	var cell = Button.new()
	cell.custom_minimum_size = Vector2(CELL, CELL)
	cell.focus_mode = Control.FOCUS_NONE
	cell.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var count = Label.new()
	count.name = "Count"
	count.set_anchors_preset(Control.PRESET_FULL_RECT)
	count.offset_right = -3
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	count.add_theme_font_size_override("font_size", 11)
	cell.add_child(count)
	return cell

func set_cell(cell, item, amount, hint):
	cell.icon = null if item == "" else make_item_icon(item)
	cell.tooltip_text = hint
	cell.get_node("Count").text = str(amount) if amount > 1 else ""

# Icon ng bawat item ayon sa uri at kulay
func make_item_icon(item):
	var image = Image.create_empty(24, 24, false, Image.FORMAT_RGBA8)
	if item == "Red Potion":
		image.fill_rect(Rect2i(9, 2, 6, 3), Color("5a3418"))    # takip
		image.fill_rect(Rect2i(10, 5, 4, 4), Color("d8dde6"))   # leeg
		image.fill_rect(Rect2i(6, 9, 12, 13), Color("d63a3a"))  # laman
		image.fill_rect(Rect2i(8, 11, 2, 5), Color("ff9a9a"))
		return ImageTexture.create_from_image(image)

	var color = Color(ITEMS.DATA[item]["color"])
	var gold = Color("f2c94c")
	match ITEMS.DATA[item]["type"]:
		"Weapon":
			var top = 2 if item == "Sword" else 8
			image.fill_rect(Rect2i(10, top, 4, 16 - top), color)  # talim
			image.fill_rect(Rect2i(6, 16, 12, 2), gold)
			image.fill_rect(Rect2i(10, 18, 4, 5), Color("a86b32"))
		"Shield":
			image.fill_rect(Rect2i(4, 3, 16, 13), color)
			image.fill_rect(Rect2i(7, 16, 10, 5), color)
			image.fill_rect(Rect2i(10, 8, 4, 6), gold)
		"Head":
			image.fill_rect(Rect2i(5, 6, 14, 8), color)
			image.fill_rect(Rect2i(3, 14, 18, 4), color.darkened(0.3))
		"Armor":
			image.fill_rect(Rect2i(3, 4, 18, 6), color)   # manggas
			image.fill_rect(Rect2i(7, 4, 10, 18), color)  # katawan
			image.fill_rect(Rect2i(10, 4, 4, 3), color.darkened(0.4))
		"Cape":
			image.fill_rect(Rect2i(7, 3, 10, 6), color)
			image.fill_rect(Rect2i(5, 9, 14, 13), color)
			image.fill_rect(Rect2i(7, 3, 10, 2), gold)
		"Shoes":
			for x in [4, 14]:
				image.fill_rect(Rect2i(x, 8, 6, 12), color)
				image.fill_rect(Rect2i(x, 17, 8, 4), color.darkened(0.3))
		"Necklace":
			image.fill_rect(Rect2i(5, 3, 2, 10), gold)
			image.fill_rect(Rect2i(17, 3, 2, 10), gold)
			image.fill_rect(Rect2i(7, 12, 10, 2), gold)
			image.fill_rect(Rect2i(9, 14, 6, 7), color)
		"Earring":
			image.fill_rect(Rect2i(10, 3, 4, 8), gold)
			image.fill_rect(Rect2i(8, 11, 8, 9), color)
		"Aura":
			image.fill_rect(Rect2i(3, 18, 18, 3), color)
			for x in [5, 11, 17]:
				image.fill_rect(Rect2i(x, 4 if x == 11 else 9, 2, 12 if x == 11 else 7), color)
		"Wings":
			for i in 3:
				var width = 10 - i * 2
				image.fill_rect(Rect2i(11 - width, 6 + i * 4, width, 3), color)
				image.fill_rect(Rect2i(13, 6 + i * 4, width, 3), color)
		"Mask":
			image.fill_rect(Rect2i(2, 9, 20, 2), color.lightened(0.3))  # tali
			image.fill_rect(Rect2i(6, 8, 12, 10), color)
			image.fill_rect(Rect2i(8, 12, 8, 1), color.lightened(0.3))
		"Gloves":
			for x in [3, 13]:
				image.fill_rect(Rect2i(x, 4, 8, 11), color)
				image.fill_rect(Rect2i(x + 1, 15, 6, 5), color.darkened(0.3))
		"Belt":
			image.fill_rect(Rect2i(2, 9, 20, 6), color)
			image.fill_rect(Rect2i(9, 8, 6, 8), gold)
			image.fill_rect(Rect2i(11, 10, 2, 4), color)
		"Guardian":
			image.fill_rect(Rect2i(8, 2, 8, 2), gold)  # halo
			image.fill_rect(Rect2i(10, 5, 4, 4), color)
			image.fill_rect(Rect2i(9, 10, 6, 12), color)
			for x in [2, 17]:
				image.fill_rect(Rect2i(x, 7, 5, 11), color.darkened(0.15))
		"Title":
			image.fill_rect(Rect2i(2, 7, 20, 10), color)  # laso na may pangalan
			image.fill_rect(Rect2i(5, 10, 14, 2), color.darkened(0.5))
			image.fill_rect(Rect2i(5, 13, 9, 2), color.darkened(0.5))
			for x in [2, 18]:
				image.fill_rect(Rect2i(x, 17, 4, 4), color.darkened(0.3))
		"Music":
			image.fill_rect(Rect2i(9, 4, 2, 14), color)
			image.fill_rect(Rect2i(18, 3, 2, 13), color)
			image.fill_rect(Rect2i(9, 3, 11, 3), color)
			image.fill_rect(Rect2i(5, 16, 6, 5), color)
			image.fill_rect(Rect2i(14, 14, 6, 5), color)
		"Vow":
			image.fill_rect(Rect2i(5, 9, 14, 13), color)
			image.fill_rect(Rect2i(8, 12, 8, 7), Color(0, 0, 0, 0))
			image.fill_rect(Rect2i(9, 4, 6, 5), Color("ffffff"))  # diyamante
		"Tattoo":
			image.fill_rect(Rect2i(7, 2, 10, 20), Color("f1c27d"))  # braso
			for i in 4:
				image.fill_rect(Rect2i(8 + (i % 2) * 4, 5 + i * 3, 5, 3), color)
		"Elemental":
			image.fill_rect(Rect2i(7, 8, 10, 11), color)
			image.fill_rect(Rect2i(10, 3, 4, 4), color.lightened(0.4))
			image.fill_rect(Rect2i(9, 12, 2, 3), Color.BLACK)
			image.fill_rect(Rect2i(13, 12, 2, 3), Color.BLACK)
		"Ring":
			image.fill_rect(Rect2i(6, 9, 12, 12), gold)
			image.fill_rect(Rect2i(9, 12, 6, 6), Color(0, 0, 0, 0))
			image.fill_rect(Rect2i(9, 4, 6, 6), color)
	return ImageTexture.create_from_image(image)

# Paliwanag kapag naka-hover sa item
func describe(item):
	if item == "Red Potion":
		return item + "\n+30 HP"
	var text = item
	var data = ITEMS.DATA[item]
	for key in ["atk", "def", "STR", "VIT", "INT", "matk", "mdef", "ppen", "mpen", "aspd", "move", "steal", "fire_dmg", "fire_res", "water_dmg", "water_res", "earth_dmg", "earth_res", "wind_dmg", "wind_res"]:
		if data.has(key):
			text += "\n+%d %s" % [data[key], key.to_upper()]
	return text

# Mga item na may laman pa, isang slot bawat uri
func owned_items():
	return items.keys().filter(func(item): return items[item] > 0)

func use_cell(index):
	var owned = owned_items()
	if index < owned.size():
		use_item(owned[index])

func refresh():
	var owned = owned_items()
	for i in cells.size():
		if i < owned.size():
			var item = owned[i]
			set_cell(cells[i], item, items[item], describe(item))
		else:
			set_cell(cells[i], "", 0, "")

	for slot in equipment:
		var item = equipment[slot]
		var cell = slot_cells[slot]
		set_cell(cell, item, 1, slot + ": wala" if item == "" else describe(item) + "\n(click para alisin)")
		cell.get_node("Hint").visible = item == ""

	var total = power(stats)
	power_label.text = "ATK: %d   DEF: %d" % [total.x, total.y]

	update_preview_camera()
	gear.apply(model, shown_equipment())        # sa frame ng bag
	gear.apply($"../Player/Look", shown_equipment())  # sa character sa laro

# Itsura ng suot: tago ang tattoo na naka-summon
func shown_equipment():
	var shown = equipment.duplicate()
	for slot in summoned:
		shown[slot] = ""
	return shown

# ATK at DEF; kalahati lang ang ATK ng weapon sa kaliwang kamay
func power(from):
	var atk = from.total("STR")
	var defense = from.total("VIT")
	for slot in equipment:
		if equipment[slot] == "":
			continue
		var data = ITEMS.DATA[equipment[slot]]
		atk += data.get("atk", 0) / 2 if slot == "Left" else data.get("atk", 0)
		defense += data.get("def", 0)
	return Vector2i(atk, defense)

func use_item(item):
	if items[item] <= 0:
		return
	if item == "Red Potion":
		if stats.hp >= stats.max_hp():
			return  # puno na ang HP
		stats.hp = min(stats.hp + 30, stats.max_hp())
		items[item] -= 1
	else:
		var slot = slot_for(ITEMS.DATA[item]["type"])
		if equipment[slot] != "":
			items[equipment[slot]] += 1  # balik sa bag ang pinalitan
		equipment[slot] = item
		items[item] -= 1
		update_bonus()
	stats.changed.emit()

# Sa unang bakanteng slot; kapag puno na, papalitan ang una
func slot_for(type):
	var choices = [type]
	if type == "Weapon":
		choices = ["Right", "Left"]
	elif type == "Shield":
		choices = ["Left"]
	elif type == "Earring":
		choices = ["Earring R1", "Earring L1", "Earring R2", "Earring L2", "Earring R3", "Earring L3"]
	elif type == "Tattoo":
		choices = ["Tattoo R1", "Tattoo L1", "Tattoo R2", "Tattoo L2"]
	elif type == "Ring":
		choices = range(1, 11).map(func(i): return "Ring %d" % i)
	for slot in choices:
		if equipment[slot] == "":
			return slot
	return choices[0]

func unequip(slot):
	if equipment[slot] != "":
		items[equipment[slot]] += 1
		equipment[slot] = ""
		update_bonus()
		stats.changed.emit()

# Ipasa sa stats ang STR, VIT, INT ng mga suot
func update_bonus():
	var total = {}
	for item in equipment.values():
		if item == "":
			continue
		var data = ITEMS.DATA[item]
		for key in data:
			# ang atk ng weapon sa kaliwang kamay ay kalahati (tingnan ang power)
			if key not in ["type", "color", "atk"]:
				total[key] = total.get(key, 0) + data[key]
	total["atk"] = power(stats).x - stats.total("STR")
	stats.gear = total
	stats.hp = min(stats.hp, stats.max_hp())
	stats.sp = min(stats.sp, stats.max_sp())

func _process(_delta):
	gear.pose(model, $"../Player/Rest".sitting)  # sumusunod sa upo ng character
	open_button.position = hud.status.position - Vector2(0, 38)

	# Bag sa gitna; kung tatama sa Skill Book, uusog pakaliwa
	if panel.visible:
		panel.reset_size()
		var at = ((get_viewport().get_visible_rect().size - panel.size) / 2).floor()
		var book = $"../SkillBook".book
		if book.visible:
			at.x = min(at.x, book.position.x - 8 - panel.size.x)
		panel.position = at

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_I:
			toggle_bag()
