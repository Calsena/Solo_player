extends Node

# Mga skill: key 1-3, action bar, o Skill Book
const SKILLS = [
	{"name": "Power Strike", "short": "Strike", "sp": 8, "cd": 4.0, "range": 3.0, "info": "P.ATK x2"},
	{"name": "Elemental Bolt", "short": "Bolt", "sp": 12, "cd": 5.0, "range": 8.0, "info": "M.ATK x3 + 10"},
	{"name": "Heal", "short": "Heal", "sp": 10, "cd": 8.0, "range": 0.0, "info": "+30 HP + M.ATK x2"},
]

@onready var player = $"../Player"
@onready var stats = $"../Player/Stats"
@onready var rest = $"../Player/Rest"

var cooldowns = [0.0, 0.0, 0.0]
var cells = []

func _ready():
	var bar = $"../Skills".get_child(0).get_child(0)
	var book = $"../SkillBook".book.find_children("*", "Label", true, false)
	var list
	for label in book:
		if label.text == "Wala pang skills.":
			list = label.get_parent()
			label.queue_free()
	for i in SKILLS.size():
		var skill = SKILLS[i]
		var tip = "%s\n%s\n%d SP, %d s cooldown" % [skill.name, skill.info, skill.sp, skill.cd]
		var cell = bar.get_child(i)
		cell.tooltip_text = tip
		cell.pressed.connect(use.bind(i))
		cells.append(cell)
		var button = Button.new()
		button.text = "%d. %s (%d SP)" % [i + 1, skill.name, skill.sp]
		button.tooltip_text = tip
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(use.bind(i))
		list.add_child(button)

func _process(delta):
	for i in cells.size():
		cooldowns[i] = maxf(cooldowns[i] - delta, 0.0)
		cells[i].text = SKILLS[i].short if cooldowns[i] == 0 else str(ceili(cooldowns[i]))

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo and not event.alt_pressed:
		var index = [KEY_1, KEY_2, KEY_3].find(event.keycode)
		if index >= 0:
			use(index)

# Pinakamalapit na kalaban na abot ng skill
func nearest(reach):
	# Unahin ang naka-target (left o right click) kung abot
	var picked = $"../Target".selected
	if picked != null and is_instance_valid(picked) and picked.alive() and player.position.distance_to(picked.position) <= reach:
		return picked
	var best = null
	for enemy in get_tree().get_nodes_in_group("target"):
		var distance = player.position.distance_to(enemy.position)
		if enemy.alive() and distance <= reach:
			best = enemy
			reach = distance
	return best

func use(index):
	var skill = SKILLS[index]
	if cooldowns[index] > 0 or stats.sp < skill.sp:
		return
	var enemy = nearest(skill.range)
	var now = stats.derived()
	if index == 2:
		if stats.hp >= stats.max_hp():
			return
		stats.hp = mini(stats.hp + 30 + now["M.ATK"] * 2, stats.max_hp())
	elif enemy == null:
		return
	rest.set_sitting(false)
	stats.sp -= skill.sp
	cooldowns[index] = skill.cd * (1.0 - now["CDR"] / 100.0)
	if index == 0:
		enemy.strike(now["P.ATK"] * 2, false, 0.0)
	elif index == 1:
		enemy.strike(now["M.ATK"] * 3 + 10, true, 0.0)
	stats.changed.emit()
