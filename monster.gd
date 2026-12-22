extends "res://dummy.gd"

# Fire Slime: humahabol, umaatake, nagbibigay ng EXP, at muling lumilitaw
const HOME = Vector3(-12, 0, -12)
const MAX_HP = 80
const ATK = 10
const CRIT = 15.0
const EXP = 60

var hp = MAX_HP
var wait = 0.0  # bago muling umatake
var respawn = 0.0
var title

func _ready():
	add_to_group("target")
	element = "fire"
	p_def = 10.0
	m_def = 10.0
	flee = 5
	position = HOME
	var body = MeshInstance3D.new()
	var mesh = SphereMesh.new()
	mesh.radius = 0.7
	mesh.height = 1.1
	var material = StandardMaterial3D.new()
	material.albedo_color = Color("e8542f")
	mesh.material = material
	body.mesh = mesh
	body.position.y = 0.55
	add_child(body)
	title = make_label("", Vector3(0, 2.2, 0), Color("ff8a65"))
	add_child(title)
	show_hp()

func show_hp():
	title.text = "Fire Slime\nHP %d / %d" % [hp, MAX_HP]

func take(damage):
	if not visible:
		return
	hp = maxi(hp - damage, 0)
	show_hp()
	if hp == 0:
		visible = false
		respawn = 8.0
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
	var distance = position.distance_to(player.position)
	if distance > 8.0:
		position = position.move_toward(HOME, 3.0 * delta)
	elif distance > 2.0:
		position = position.move_toward(player.position, 2.5 * delta)
	elif wait <= 0:
		wait = 1.5
		attack()

# Salitan ang physical na kagat at apoy (magic)
var magic = false

func attack():
	magic = not magic
	rest.set_sitting(false)
	var now = stats.derived()
	if not magic and randf() * 100.0 < clampf(now["FLEE"] - 1.0, 0.0, 75.0):
		hurt("MISS", Color.GRAY)
		return
	var damage = reduce(ATK, now["M.DEF" if magic else "P.DEF"], 0)
	if magic:
		damage = maxi(roundi(damage * (1.0 - now["FIRE RES"] / 100.0)), 1)
	var crit = randf() * 100.0 < CRIT - now["CRIT RES"]
	if crit:
		damage = roundi(damage * 1.5)
	stats.hp = maxi(stats.hp - damage, 0)
	hurt("-%d%s" % [damage, "!" if crit else ""], Color("ff4d4d"))
	if stats.hp == 0:  # balik sa simula
		stats.hp = stats.max_hp()
		player.position = Vector3.ZERO
		player.target = Vector3.ZERO
		position = HOME
		hp = MAX_HP
		show_hp()
	stats.changed.emit()

# Numero sa ibabaw ng character
func hurt(text, color):
	var label = make_label(text, Vector3.ZERO, color)
	label.top_level = true
	add_child(label)
	label.global_position = player.global_position + Vector3(0, 2.6, 0)
	var tween = label.create_tween()
	tween.tween_property(label, "global_position:y", 3.6, 0.6)
	tween.tween_callback(label.queue_free)
