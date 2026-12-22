extends Node3D

# Training dummy: kusang inaatake kapag lumapit ang character
const P_DEF = 100.0
const M_DEF = 50.0
const FLEE = 10
const RANGE = 2.5

@onready var player = $"../Player"
@onready var stats = $"../Player/Stats"
@onready var rest = $"../Player/Rest"

var cooldown = 0.0
var element = ""
var p_def = P_DEF
var m_def = M_DEF
var flee = FLEE
const STRONG = {"water": "fire", "fire": "wind", "wind": "earth", "earth": "water"}

@onready var bag = $"../Bag"

func _ready():
	add_to_group("target")
	position = Vector3(26, 0, 8)
	var body = MeshInstance3D.new()
	var mesh = CylinderMesh.new()
	mesh.top_radius = 0.4
	mesh.bottom_radius = 0.4
	mesh.height = 2.0
	var material = StandardMaterial3D.new()
	material.albedo_color = Color("b08a50")
	mesh.material = material
	body.mesh = mesh
	body.position.y = 1.0
	add_child(body)
	add_child(make_label("Training Dummy\nP.DEF %d  M.DEF %d" % [P_DEF, M_DEF], Vector3(0, 3, 0), Color.WHITE))

func make_label(text, at, color):
	var label = Label3D.new()
	label.text = text
	label.position = at
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 48
	return label

# Damage matapos ang DEF at penetration
func reduce(attack, defense, pen):
	return maxi(roundi(attack * 100.0 / (100.0 + defense * (1.0 - pen / 100.0))), 1)

func _process(delta):
	cooldown -= delta
	if cooldown > 0 or rest.sitting or player.position.distance_to(position) > RANGE:
		return
	var now = stats.derived()
	cooldown = 1.0 / now["ATK SPD"]

	if randf() * 100.0 >= clampf(80.0 + now["HIT"] - flee, 5.0, 100.0):
		popup("MISS", -0.6, Color.GRAY)
	else:
		strike(now["P.ATK"], false, -0.6)
	# Magic: laging tumatama
	strike(now["M.ATK"], true, 0.6)

func alive():
	return visible

# Bonus ng elemental, at lakas o hina laban sa element ng kalaban
func element_bonus(now):
	var item = bag.equipment["Elemental"]
	if item == "":
		return 1.0
	var mine = item.get_slice(" ", 0).to_lower()
	var bonus = 1.0 + now[mine.to_upper() + " DMG"] / 100.0
	if STRONG[mine] == element:
		bonus *= 1.5
	elif mine == element:
		bonus *= 0.5
	return bonus

func strike(attack, magic, side):
	var now = stats.derived()
	var damage = reduce(attack * element_bonus(now), m_def if magic else p_def, now["M.PEN" if magic else "P.PEN"])
	var crit = not magic and randf() * 100.0 < now["CRIT"]
	if crit:
		damage = roundi(damage * now["CRIT DMG"] / 100.0)
	popup(str(damage) + ("!" if crit else ""), side, Color("7fc8ff") if magic else (Color("ffb347") if crit else Color.WHITE))
	var healed = 0 if magic else roundi(damage * now["STEAL"] / 100.0)
	if healed > 0 and stats.hp < stats.max_hp():
		stats.hp = mini(stats.hp + healed, stats.max_hp())
		stats.changed.emit()
	take(damage)

func take(_damage):
	pass  # hindi namamatay ang dummy

# Numerong umaakyat at nawawala
func popup(text, side, color):
	var label = make_label(text, Vector3(side, 2.0, 0), color)
	add_child(label)
	var tween = label.create_tween()
	tween.tween_property(label, "position:y", 3.0, 0.6)
	tween.tween_callback(label.queue_free)
