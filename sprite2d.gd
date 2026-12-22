extends Node3D

# 2D na character: iginuhit na sprite (body2d.gd) ang katawan at mga suot.
# Ang wings, aura, anghel at elemental ay kinukunan pa rin mula sa 3D bilang pixel art.
const BODY = preload("res://body2d.gd")
const EFFECT = preload("res://gear_anim.gd")
const LAYER = 2  # visual layer na para lang sa character
const SIZE = 8.0  # lawak ng kuha sa mundo; kasya ang Guardian at wings
const PIXELS = 11  # pixel bawat 1 unit; bawasan para mas malaki ang pixel
const CENTER = Vector3(0, 2, 0)

@onready var look = $"../Player/Look"
@onready var player = $"../Player"
@onready var camera = $"../Camera3D"

var view = SubViewport.new()
var shot = Camera3D.new()
var sprite = MeshInstance3D.new()  # patag na parisukat na laging nakaharap sa camera
var body = Sprite3D.new()
var frames = {}  # nagawa nang drawing
var last_position = Vector3.ZERO
var time = 0.0

@onready var bag = $"../Bag"
@onready var rest = $"../Player/Rest"

func _ready():
	process_priority = 100  # pagkatapos gumalaw ng camera ng laro
	view.size = Vector2i.ONE * int(SIZE * PIXELS)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)  # parehong mundo, kaya pareho ang ilaw at galaw

	shot.projection = Camera3D.PROJECTION_ORTHOGONAL
	shot.size = SIZE
	shot.cull_mask = 1 << (LAYER - 1)
	view.add_child(shot)
	shot.make_current()
	$"../DirectionalLight3D".layers |= 1 << (LAYER - 1)  # para may ilaw din sa kuha
	camera.cull_mask &= ~(1 << (LAYER - 1))  # hindi na ipinapakita ang 3D

	var material = StandardMaterial3D.new()
	material.albedo_texture = view.get_texture()
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_PREMULT_ALPHA  # para hindi kumupas ang naaaninag
	material.render_priority = -3  # likod ng katawan
	var quad = QuadMesh.new()
	quad.size = Vector2.ONE * SIZE
	quad.material = material
	sprite.mesh = quad
	add_child(sprite)

	body.pixel_size = 1.0 / PIXELS
	body.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	body.render_priority = -2  # nasa ibabaw pa rin ang pangalan at title
	add_child(body)

	for part in look.find_children("*", "GeometryInstance3D", true, false):
		flatten(part)
	get_tree().node_added.connect(flatten)  # mga bagong suot na gamit

func flatten(node):
	if node is GeometryInstance3D and not node is Label3D and look.is_ancestor_of(node):
		node.layers = 1 << (LAYER - 1) if animated(node) else 0  # nakatago ang 3D na katawan

# Bahagi ba ng wings, aura, at iba pang gumagalaw na effect?
func animated(node):
	while node != look:
		if node.get_script() == EFFECT:
			return true
		node = node.get_parent()
	return false

func _process(delta):
	var basis_now = camera.global_basis
	var center = player.global_position + CENTER
	shot.global_transform = Transform3D(basis_now, center + basis_now.z * 20.0)
	sprite.global_transform = Transform3D(basis_now, center)

	# Harap, kanan, likod o kaliwa ayon sa tingin ng camera
	var facing = posmod(roundi((look.rotation.y - camera.yaw) / (PI / 2)), 4)
	var step = 0
	if rest.sitting:
		step = 3
	elif player.position.distance_to(last_position) > 0.001:
		time += delta
		step = [1, 0, 2, 0][int(time * 8.0) % 4]
	last_position = player.position

	var equipment = bag.shown_equipment()
	var key = [equipment.hash(), facing, step]
	if not frames.has(key):
		frames[key] = BODY.draw(equipment, facing, step)
	body.texture = frames[key]
	# Nakatapak sa lupa ang ibaba ng drawing
	body.global_transform = Transform3D(basis_now, player.global_position + basis_now.y * (9.0 / PIXELS))
