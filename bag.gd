extends CanvasLayer

@onready var stats = $"../Player/Stats"
@onready var hud = $"../HUB"

var items = {"Red Potion": 5, "Knife": 1, "Sword": 1, "Cotton Shirt": 1}
var equipment = {"Weapon": "", "Armor": ""}
var bonus = {"Knife": 5, "Sword": 12, "Cotton Shirt": 3}

var panel = PanelContainer.new()
var list = VBoxContainer.new()
var open_button = Button.new()

func _ready():
	panel.position = Vector2(470, 10)
	list.custom_minimum_size.x = 220
	panel.add_child(list)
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

func refresh():
	for child in list.get_children():
		child.queue_free()

	var atk = stats.attributes["STR"] + bonus.get(equipment["Weapon"], 0)
	var defense = stats.attributes["VIT"] + bonus.get(equipment["Armor"], 0)
	add_text("ATK: %d   DEF: %d" % [atk, defense])

	add_text("-- Equipment --")
	for slot in equipment:
		if equipment[slot] == "":
			add_text(slot + ": wala")
		else:
			add_button(slot + ": " + equipment[slot] + " (alisin)", unequip.bind(slot))

	add_text("-- Items --")
	for item in items:
		if items[item] > 0:
			add_button("%s x%d" % [item, items[item]], use_item.bind(item))

func add_text(text):
	var label = Label.new()
	label.text = text
	list.add_child(label)

func add_button(text, action):
	var button = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	list.add_child(button)

func use_item(item):
	if item == "Red Potion":
		if stats.hp >= stats.max_hp():
			return  # puno na ang HP
		stats.hp = min(stats.hp + 30, stats.max_hp())
		items[item] -= 1
	else:
		var slot = "Armor" if item == "Cotton Shirt" else "Weapon"
		unequip(slot)
		equipment[slot] = item
		items[item] -= 1
	stats.changed.emit()

func unequip(slot):
	if equipment[slot] != "":
		items[equipment[slot]] += 1
		equipment[slot] = ""
		stats.changed.emit()

func _process(_delta):
	open_button.position = hud.status.position - Vector2(0, 38)

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_I:
			toggle_bag()
