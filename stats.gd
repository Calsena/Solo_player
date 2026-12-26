extends Node

signal changed

var player_name = "Novice"
var level = 1
var gold = 0
var enchant = 0  # antas mula sa Enchantment Shop (+3 ATK bawat isa)
var mount = 0  # 1 kapag may kabayo na
var riding = false
var pity = 0  # patay sa Elemental Lord na walang drop
var experience = 0
var points = 5
var attributes = {"STR": 1, "AGI": 1, "VIT": 1, "INT": 1, "DEX": 1, "LUK": 1}
var gear = {}  # dagdag na STR, VIT, INT mula sa suot
var hp = 0
var sp = 0

func _ready():
	hp = max_hp()
	sp = max_sp()

func total(key):
	return attributes[key] + gear.get(key, 0)

func max_hp():
	return 40 + level * 10 + total("VIT") * 5

func max_sp():
	return 10 + level * 2 + total("INT") * 3

func exp_needed():
	return int(100 * pow(level, 1.5))

# Lahat ng stat na galing sa attributes at suot
func derived():
	var STR = total("STR")
	var AGI = total("AGI")
	var VIT = total("VIT")
	var INT = total("INT")
	var DEX = total("DEX")
	var LUK = total("LUK")
	return {
		"P.ATK": STR + DEX / 2 + gear.get("atk", 0) + enchant * 3,
		"M.ATK": INT * 2 + gear.get("matk", 0) + enchant * 3,
		"P.DEF": VIT + gear.get("def", 0),
		"M.DEF": INT + VIT / 2 + gear.get("mdef", 0),
		"P.PEN": minf(STR * 0.5 + gear.get("ppen", 0), 50.0),
		"M.PEN": minf(INT * 0.5 + gear.get("mpen", 0), 50.0),
		"ATK SPD": minf(1.0 + AGI * 0.02 + gear.get("aspd", 0) / 100.0, 2.5),
		"MOVE SPD": minf(5.0 + AGI * 0.05 + gear.get("move", 0), 8.0) * (1.8 if riding else 1.0),
		"CRIT": minf(LUK * 0.3, 60.0),
		"CRIT DMG": 150.0 + LUK * 0.5,
		"HIT": level + DEX,
		"FLEE": level + AGI,
		"HP REGEN": 1 + VIT / 2,
		"SP REGEN": 1 + INT / 3,
		"CDR": minf(INT * 0.5, 40.0),
		"STEAL": gear.get("steal", 0),
		"CRIT RES": minf(LUK * 0.2 + VIT * 0.1 + gear.get("crit_res", 0), 50.0),
		"FIRE DMG": gear.get("fire_dmg", 0),
		"FIRE RES": minf(gear.get("fire_res", 0), 75.0),
		"WATER DMG": gear.get("water_dmg", 0),
		"WATER RES": minf(gear.get("water_res", 0), 75.0),
		"EARTH DMG": gear.get("earth_dmg", 0),
		"EARTH RES": minf(gear.get("earth_res", 0), 75.0),
		"WIND DMG": gear.get("wind_dmg", 0),
		"WIND RES": minf(gear.get("wind_res", 0), 75.0),
	}

# Ibabalik lahat ng nagamit na points
func reset_points():
	for key in attributes:
		points += attributes[key] - 1
		attributes[key] = 1
	hp = mini(hp, max_hp())
	sp = mini(sp, max_sp())
	changed.emit()

# Kusang regen kada 5 segundo, kahit nakatayo
var regen_timer = 0.0

func _process(delta):
	regen_timer += delta
	if regen_timer < 5.0:
		return
	regen_timer = 0.0
	if hp < max_hp() or sp < max_sp():
		var now = derived()
		hp = mini(hp + now["HP REGEN"], max_hp())
		sp = mini(sp + now["SP REGEN"], max_sp())
		changed.emit()

func add_exp(amount):
	experience += amount
	while experience >= exp_needed():
		experience -= exp_needed()
		level += 1
		points += 3
		hp = max_hp()
		sp = max_sp()
	changed.emit()

func add_point(key):
	if points > 0:
		points -= 1
		attributes[key] += 1
		changed.emit()
