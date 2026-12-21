extends CanvasLayer

@onready var stats = $"../Player/Stats"

var items = {"Red Potion": 5, "Knife": 1, "Sword": 1, "Cotton Shirt": 1}
var equipment = {"Weapon": "", "Armor": ""}
var bonus = {"Knife": 5, "Sword": 12, "Cotton Shirt": 3}

var panel = PanelContainer.new()
var list = VBoxContainer.new()

func _ready():
	panel.position = Vector2(470, 10)
	list.custom_minimum_size.x = 220
	panel.add_child(list)
	panel.visible = false
	add_child(panel)
	stats.changed.connect(refresh)
	refresh()

func refresh():
	for child in list.get_children():
		child.queue_free()

	var atk = stats.attributes["STR"]
	var defense = stats.attributes["VIT"]
	if equipment["Weapon"] != "":
		atk += bonus[equipment["Weapon"]]
	if equipment["Armor"] != "":
		defense += bonus[equipment["Armor"]]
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

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_I:
			panel.visible = not panel.visible
