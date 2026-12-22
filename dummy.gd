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

func _ready():
	position = Vector3(4, 0, -4)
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

	if randf() * 100.0 >= clampf(80.0 + now["HIT"] - FLEE, 5.0, 100.0):
		popup("MISS", -0.6, Color.GRAY)
	else:
		var damage = reduce(now["P.ATK"], P_DEF, now["P.PEN"])
		var crit = randf() * 100.0 < now["CRIT"]
		if crit:
			damage = roundi(damage * now["CRIT DMG"] / 100.0)
		popup(str(damage) + ("!" if crit else ""), -0.6, Color("ffb347") if crit else Color.WHITE)
		var healed = roundi(damage * now["STEAL"] / 100.0)
		if healed > 0 and stats.hp < stats.max_hp():
			stats.hp = mini(stats.hp + healed, stats.max_hp())
			stats.changed.emit()
	# Magic: laging tumatama
	popup(str(reduce(now["M.ATK"], M_DEF, now["M.PEN"])), 0.6, Color("7fc8ff"))

# Numerong umaakyat at nawawala
func popup(text, side, color):
	var label = make_label(text, Vector3(side, 2.0, 0), color)
	add_child(label)
	var tween = label.create_tween()
	tween.tween_property(label, "position:y", 3.0, 0.6)
	tween.tween_callback(label.queue_free)
