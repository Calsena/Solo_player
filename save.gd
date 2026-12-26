extends Node

# Auto save kada 1 segundo at pagsara ng laro; nilo-load pagbukas
const PATH = "user://save.cfg"
const TEMP = "user://save.tmp"
const BAD = "user://save.bad.cfg"  # kopya ng sirang save, para hindi mawala
const INTERVAL = 1.0  # segundo
const ITEMS = preload("res://items.gd")
const SUMMON = preload("res://summon.gd")
const STATS = ["level", "experience", "points", "hp", "sp", "gold", "pity", "enchant", "mount"]

@onready var player = $"../Player"
@onready var stats = $"../Player/Stats"
@onready var bag = $"../Bag"
@onready var summon = $"../Summon"

var last_saved = ""  # huwag magsulat kung walang nagbago

func _ready():
	load_game()
	var timer = Timer.new()
	timer.wait_time = INTERVAL
	timer.autostart = true
	timer.timeout.connect(save_game)
	add_child(timer)

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()

func save_game():
	var file = ConfigFile.new()
	for key in STATS:
		file.set_value("stats", key, stats.get(key))
	# Hindi sine-save ang summon, kaya kasama sa SP ang mana nila
	var active = summon.summons.values().filter(func(data): return not data.has("leaving")).size()
	file.set_value("stats", "sp", mini(stats.sp + active * SUMMON.COST, stats.max_sp()))
	file.set_value("stats", "attributes", stats.attributes)
	file.set_value("bag", "items", bag.items)
	file.set_value("bag", "equipment", bag.equipment)
	# Kapag lumilipad, ang bababaan ang ise-save para hindi maiwan sa ere
	var flight = get_node_or_null("../Flight")
	var ride = get_node_or_null("../Ride")
	var at = flight.landing if flight != null and flight.flying else player.position
	file.set_value("player", "position", ride.landing if ride != null and ride.flying else at)

	var text = file.encode_to_text()
	if text == last_saved:
		return
	# Sa temp muna, para hindi masira ang save kapag naputol ang pagsulat
	var error = file.save(TEMP)
	if error == OK:
		error = DirAccess.rename_absolute(TEMP, PATH)
	if error != OK:
		push_warning("Auto save: hindi naisulat (%s)" % error_string(error))
		return
	last_saved = text

func load_game():
	if not FileAccess.file_exists(PATH):
		return
	var file = ConfigFile.new()
	if file.load(PATH) != OK:
		push_warning("Auto save: sira ang save, itinabi sa %s" % BAD)
		DirAccess.rename_absolute(PATH, BAD)
		return

	# Kilalang item at slot lang ang tinatanggap
	var items = file.get_value("bag", "items", {})
	for item in items:
		if bag.items.has(item):
			bag.items[item] = maxi(int(items[item]), 0)
	var equipment = file.get_value("bag", "equipment", {})
	for slot in equipment:
		if bag.equipment.has(slot) and (equipment[slot] == "" or ITEMS.DATA.has(equipment[slot])):
			bag.equipment[slot] = equipment[slot]

	var attributes = file.get_value("stats", "attributes", {})
	for key in attributes:
		if stats.attributes.has(key):
			stats.attributes[key] = int(attributes[key])
	for key in ["level", "experience", "points", "gold", "pity", "enchant", "mount"]:
		stats.set(key, int(file.get_value("stats", key, stats.get(key))))
	bag.update_bonus()  # bago ang HP at SP, para tama ang maximum
	stats.hp = clampi(int(file.get_value("stats", "hp", stats.hp)), 1, stats.max_hp())
	stats.sp = clampi(int(file.get_value("stats", "sp", stats.sp)), 0, stats.max_sp())

	player.position = file.get_value("player", "position", player.position)
	player.target = player.position
	stats.changed.emit()
