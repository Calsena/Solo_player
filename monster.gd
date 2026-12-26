extends "res://dummy.gd"

# Fire Slime: humahabol, umaatake, nagbibigay ng EXP, at muling lumilitaw
const CRIT = 15.0
const VILLAGE = preload("res://village.gd")
const SIGHT = 8.0  # layo bago humabol

# Default ay Fire Slime; pinapalitan ng main.gd para sa ibang monster
var HOME = Vector3(-32, 0, -8)
var MAX_HP = 80
var ATK = 10
var EXP = 60
var kind = "Fire Slime"
var mob_name = "Fire Slime"
var level = 1
var type = "Elemental"
var passive = false  # dilaw: hindi lalaban hangga't hindi inaatake
var angry = false
var material = StandardMaterial3D.new()
var color = Color("e8542f")
var map_color = Color("ff9a3d")  # tuldok sa mapa
var mesh = null  # null: bilog na slime
var speed = 2.5
var roam = 0.0  # layo ng paggala mula sa HOME
var leash = INF  # hanggang dito lang hahabol
var revive = Vector3.ZERO  # dito babalik ang player kapag namatay
var goal = Vector3.ZERO
var pause = 0.0
var charge = false  # sumusugod nang mabilis
var poison = false
var poisoned = 0  # natitirang kagat ng lason
var poison_wait = 0.0
var respawn_time = 8.0

var hp = 0
var wait = 0.0  # bago muling umatake
var respawn = 0.0
var title

func _ready():
	add_to_group("target")
	add_to_group("monster")
	if kind == "Fire Slime":
		element = "fire"
		p_def = 10.0
		m_def = 10.0
		flee = 5
	hp = MAX_HP
	position = HOME
	goal = HOME
	var body = MeshInstance3D.new()
	if mesh == null:
		mesh = SphereMesh.new()
		mesh.radius = 0.7
		mesh.height = 1.1
	material.albedo_color = color
	material.emission = color
	mesh.material = material
	body.mesh = mesh
	body.position.y = mesh.get_aabb().size.y / 2
	body.visibility_range_end = 70.0  # marami sila: malapit lang iguhit
	add_child(body)
	title = make_label("", Vector3(0, maxf(2.2, mesh.get_aabb().size.y + 0.8), 0), name_color())
	title.visibility_range_end = 35.0  # malapit lang iguhit ang pangalan
	add_child(title)
	show_hp()

func name_color():
	return Color("ffe14d") if passive else Color("ff5b4d")

# Ilaw kapag nakatapat ang cursor
func glow(on):
	material.emission_enabled = on
	material.emission_energy_multiplier = 0.6

func show_hp():
	title.text = "%s\nHP %d / %d" % [kind, hp, MAX_HP]

func take(damage):
	if not visible:
		return
	hp = maxi(hp - damage, 0)
	angry = true
	show_hp()
	if hp == 0:
		visible = false
		angry = false
		respawn = respawn_time
		poisoned = 0
		stats.gold += maxi(int(EXP / 5), 1)
		stats.add_exp(EXP)

func _process(delta):
	if not visible:
		respawn -= delta
		if respawn <= 0:
			hp = MAX_HP
			position = HOME
			visible = true
			show_hp()
		return
	super(delta)  # atake ng character
	if not visible:
		return
	wait -= delta
	tick_poison(delta)
	var distance = position.distance_to(player.position)
	if distance > 80.0:
		return  # malayo ang player: huwag nang gumalaw para hindi mag-lag
	var tired = position.distance_to(HOME) > leash
	if tired:
		goal = HOME
		angry = false
	var hostile = angry or not passive
	if VILLAGE.safe(player.position):  # ligtas sa nayon, gamot din sa lason
		hostile = false
		poisoned = 0
	if distance <= 2.0 and hostile:
		if wait <= 0:
			wait = 1.5
			attack()
	elif hostile and distance <= SIGHT and not tired and player.position.distance_to(HOME) <= leash:
		var rush = 2.5 if charge and distance > 4.0 else 1.0
		go(player.position, speed * rush * delta)
	elif roam == 0.0 or position.distance_to(HOME) > roam:
		go(HOME, 3.0 * delta)
	else:
		wander(delta)

# Hindi tumatagos sa pader, gaya ng player
func go(to, step):
	position = player.collide(position, position.move_toward(to, step))

func wander(delta):
	pause -= delta
	if pause > 0:
		return
	go(goal, delta)
	if position.distance_to(goal) < 0.5:
		pause = randf_range(1.0, 4.0)
		goal = HOME + Vector3(randf_range(-roam, roam), 0, randf_range(-roam, roam))

# Salitan ang physical na kagat at apoy (magic)
var magic = false

func attack():
	magic = element != "" and not magic  # apoy lang ang may magic
	rest.set_sitting(false)
	var now = stats.derived()
	if not magic and randf() * 100.0 < clampf(now["FLEE"] - 1.0, 0.0, 75.0):
		hurt("MISS", Color.GRAY)
		return
	var damage = reduce(ATK, now["M.DEF" if magic else "P.DEF"], 0)
	if magic:
		damage = maxi(roundi(damage * (1.0 - now.get(element.to_upper() + " RES", 0) / 100.0)), 1)
	var crit = randf() * 100.0 < CRIT - now["CRIT RES"]
	if crit:
		damage = roundi(damage * 1.5)
	stats.hp = maxi(stats.hp - damage, 0)
	hurt("-%d%s" % [damage, "!" if crit else ""], Color("ff4d4d"))
	if poison:
		poisoned = 4
	check_death()
	stats.changed.emit()

# Lason: 25% ng ATK bawat segundo, 4 na beses
func tick_poison(delta):
	poison_wait -= delta
	if poisoned == 0 or poison_wait > 0:
		return
	poison_wait = 1.0
	poisoned -= 1
	var damage = maxi(roundi(ATK * 0.25), 1)
	stats.hp = maxi(stats.hp - damage, 0)
	hurt("-%d lason" % damage, Color("b56cff"))
	check_death()
	stats.changed.emit()

func check_death():
	if stats.hp == 0:  # balik sa simula
		poisoned = 0
		stats.hp = stats.max_hp()
		player.position = revive
		player.target = revive
		position = HOME
		hp = MAX_HP
		angry = false
		show_hp()

# Numero sa ibabaw ng character
func hurt(text, color):
	var label = make_label(text, Vector3.ZERO, color)
	label.top_level = true
	add_child(label)
	label.global_position = player.global_position + Vector3(0, 2.6, 0)
	var tween = label.create_tween()
	tween.tween_property(label, "global_position:y", 3.6, 0.6)
	tween.tween_callback(label.queue_free)
