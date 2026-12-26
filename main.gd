extends Node3D

# Para sa mga bagay na pang-buong laro (monsters, Host/Join)

const MONSTER = preload("res://monster.gd")
const TARGET = preload("res://target.gd")
const GATE = Vector3(0, 0, 5000)  # south gate ng Solaria

# Mga uri sa labas ng Solaria: gilid (side), area (saklaw sa kahabaan ng pader), dami bawat camp, at level
# Bawat uri: 10 camp sa random na puwesto, maliban sa boss
const CAMPS = 10
const TOWN = preload("res://town.gd")
const FLIGHT = preload("res://flight.gd")
const BOSS = preload("res://boss.gd")
const HORSE = preload("res://horse.gd")
const VILLAGE = preload("res://village.gd")
const DEPTH = [150.0, 2000.0]  # pinakamalapit at pinakamalayong camp mula sa pader
const SEED = 2026  # palitan para sa ibang ayos; iisa ang puwesto tuwing bubuksan ang laro
const SOUTH = Vector2(0, 1)
const WEST = Vector2(-1, 0)
const EAST = Vector2(1, 0)
const NORTH = Vector2(0, -1)
const GROUPS = [
	{"name": "Slime", "side": SOUTH, "type": "Ooze", "passive": true, "count": 5, "levels": [1, 3], "area": [0, 1500], "mirror": true, "label": 0, "hp": 50, "atk": 5, "exp": 20, "def": 4.0, "flee": 2, "speed": 2.0, "color": "5fbf5a", "dot": "7dff6a"},
	{"name": "Lobo", "side": SOUTH, "type": "Beast", "passive": false, "count": 5, "levels": [4, 6], "area": [1200, 3200], "mirror": true, "label": -3500, "hp": 100, "atk": 11, "exp": 40, "def": 10.0, "flee": 12, "speed": 4.5, "color": "8a8f99", "dot": "c4c9d4"},
	{"name": "Goblin", "side": SOUTH, "type": "Humanoid", "passive": false, "count": 10, "levels": [7, 10], "area": [2800, 4800], "mirror": true, "label": 3500, "hp": 170, "atk": 16, "exp": 70, "def": 20.0, "flee": 8, "speed": 3.0, "color": "4f6b2f", "dot": "ff3b30"},
	{"name": "Baboy-ramo", "side": WEST, "charge": true, "type": "Beast", "passive": false, "count": 5, "levels": [11, 13], "area": [-4800, 4800], "label": -2850, "hp": 260, "atk": 24, "exp": 110, "def": 24.0, "flee": 10, "speed": 3.0, "color": "7a4a2a", "dot": "d99a5b"},
	{"name": "Gagamba", "side": WEST, "poison": true, "type": "Insect", "passive": false, "count": 5, "levels": [13, 15], "area": [-4800, 4800], "label": 2850, "hp": 300, "atk": 26, "exp": 130, "def": 26.0, "flee": 18, "speed": 3.5, "color": "3a2a4a", "dot": "b56cff"},
	{"name": "Kalansay", "side": EAST, "type": "Undead", "passive": false, "count": 5, "levels": [16, 19], "area": [-4800, 4800], "label": -2850, "hp": 420, "atk": 34, "exp": 180, "def": 34.0, "flee": 14, "speed": 3.0, "color": "e8e2cc", "dot": "fff3c4"},
	{"name": "Multo", "side": EAST, "type": "Undead", "passive": false, "count": 5, "levels": [19, 22], "area": [-4800, 4800], "label": 2850, "hp": 460, "atk": 40, "exp": 220, "def": 120.0, "mdef": 8.0, "flee": 22, "speed": 3.5, "color": "a8e8ff", "dot": "63e0ff"},
	{"name": "Orc", "side": NORTH, "type": "Humanoid", "passive": false, "count": 5, "levels": [23, 29], "area": [-4800, 4800], "label": -2850, "hp": 650, "atk": 55, "exp": 320, "def": 50.0, "flee": 18, "speed": 3.5, "color": "6b7f3a", "dot": "ff8c1a"},
	{"name": "Ogre", "side": NORTH, "boss": true, "type": "Boss", "passive": false, "count": 1, "levels": [30, 30], "area": [-4800, 4800], "label": 2800, "hp": 4000, "atk": 90, "exp": 2500, "def": 60.0, "flee": 15, "speed": 3.0, "color": "8a2f2f", "dot": "ff2fd0"},
]

var camps = []  # [uri, gitna (X, Z)] ng bawat camp
var random = RandomNumberGenerator.new()

func _ready():
	random.seed = SEED
	var village = VILLAGE.new()
	village.name = "Villages"
	add_child.call_deferred(village)
	var town = TOWN.new()
	town.name = "Town"
	add_child.call_deferred(town)
	var flight = FLIGHT.new()
	flight.name = "Flight"
	add_child.call_deferred(flight)
	var ride = HORSE.new()
	ride.name = "Ride"
	add_child.call_deferred(ride)
	for group in GROUPS:
		var boss = group.get("boss", false)
		for i in 1 if boss else CAMPS:
			var center = place_camp(group)
			if camps.is_empty():  # unang camp ng Slime: malapit sa south gate para sa baguhan
				center = at_side(SOUTH, 200.0, random.randf_range(-150.0, 150.0))
			camps.append([group, Vector2(center.x, center.z)])
			for n in group.count:
				spawn(group, center, 0.0 if boss else 60.0)
	for data in BOSS.BOSSES:
		var group = {"name": data[0], "side": data[2], "levels": [data[3], data[3]], "boss": true, "type": "Boss",
			"passive": data[0] == "Dragon", "hp": data[4], "atk": data[5], "exp": data[6], "def": data[7],
			"flee": 15, "speed": 5.0 if data[0] == "Dragon" else 3.0, "color": data[8], "dot": data[8]}
		spawn(group, Vector3(data[1].x, 0, data[1].y), 0.0)
	var targeting = TARGET.new()
	targeting.name = "Target"
	add_child(targeting)

# Puwesto sa labas ng isang gilid: layo mula sa pader, at gilid-gilid
func at_side(side, away, along):
	var spot = side * (GATE.z + away) + side.orthogonal() * along
	return Vector3(spot.x, 0, spot.y)

# Sa 40 random na puwesto, piliin ang pinakamalayo sa ibang camp: random pero hindi siksikan
func place_camp(group):
	var best = Vector3.ZERO
	var best_gap = -1.0
	for i in 40:
		var along = random.randf_range(group.area[0], group.area[1])
		if group.get("mirror", false) and random.randf() < 0.5:
			along = -along
		var spot = at_side(group.side, random.randf_range(DEPTH[0], DEPTH[1]), along)
		if VILLAGE.safe(spot) or VILLAGE.VILLAGES.any(func(v): return v.at.distance_to(Vector2(spot.x, spot.z)) < VILLAGE.SAFE + 100):
			continue  # walang camp sa nayon
		var gap = INF
		for camp in camps:
			gap = minf(gap, camp[1].distance_to(Vector2(spot.x, spot.z)))
		if gap > best_gap:
			best = spot
			best_gap = gap
	return best

func spawn(group, center, spread):
	var monster = BOSS.new() if group.get("boss", false) else MONSTER.new()
	var level = randi_range(group.levels[0], group.levels[1])
	var extra = 1.0 + (level - group.levels[0]) * 0.1  # +10% bawat level sa loob ng grupo
	monster.kind = "%s Lv.%d" % [group.name, level]
	monster.mob_name = group.name
	monster.level = level
	monster.type = group.type
	monster.passive = group.passive
	monster.MAX_HP = roundi(group.hp * extra)
	monster.ATK = roundi(group.atk * extra)
	monster.EXP = roundi(group.exp * extra)
	monster.p_def = group.def
	monster.m_def = group.get("mdef", group.def)
	monster.flee = group.flee
	monster.speed = group.speed
	monster.color = Color(group.color)
	monster.map_color = Color(group.dot)
	monster.mesh = shape(group.name)
	monster.roam = 8.0
	monster.leash = 30.0
	monster.revive = at_side(group.side, -20, 0)  # sa loob lang ng gate ng gilid na iyon
	monster.charge = group.get("charge", false)
	monster.poison = group.get("poison", false)
	if group.get("boss", false):
		monster.respawn_time = 180.0
		monster.leash = 50.0
	# Nakakalat para hindi sabay-sabay ang atake
	monster.HOME = center + Vector3(randf_range(-spread, spread), 0, randf_range(-spread, spread))
	add_child(monster)

func shape(kind):
	if kind == "Baboy-ramo":
		return box_mesh(Vector3(1.0, 0.9, 1.5))
	if kind == "Gagamba":
		var body = SphereMesh.new()
		body.radius = 0.8
		body.height = 0.6
		return body
	if kind == "Kalansay":
		return capsule_mesh(0.25, 1.8)
	if kind == "Multo":
		return capsule_mesh(0.5, 1.6)
	if kind == "Orc":
		return capsule_mesh(0.55, 2.0)
	if kind == "Ogre":
		return capsule_mesh(1.4, 4.5)
	if kind == "Lobo":
		return box_mesh(Vector3(0.7, 0.9, 1.6))
	if kind == "Goblin":
		return capsule_mesh(0.4, 1.5)
	return null  # slime

func box_mesh(size):
	var box = BoxMesh.new()
	box.size = size
	return box

func capsule_mesh(radius, height):
	var capsule = CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	return capsule
