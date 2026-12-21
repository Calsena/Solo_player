extends CanvasLayer

@onready var hud = $"../HUB"

var book = PanelContainer.new()
var open_button = Button.new()

func _ready():
	# Window sa kanan
	book.anchor_left = 1.0
	book.anchor_right = 1.0
	book.offset_left = -10
	book.offset_right = -10
	book.offset_top = 10
	book.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	book.visible = false
	add_child(book)

	var list = VBoxContainer.new()
	list.custom_minimum_size = Vector2(240, 300)
	book.add_child(list)
	var title = Label.new()
	title.text = "Skill Book"
	list.add_child(title)
	var empty = Label.new()
	empty.text = "Wala pang skills."
	list.add_child(empty)

	# Button sa itaas ng character frame
	open_button.text = "K"
	open_button.tooltip_text = "Skill Book"
	open_button.custom_minimum_size = Vector2(60, 34)
	open_button.icon = make_icon()
	open_button.focus_mode = Control.FOCUS_NONE
	open_button.pressed.connect(toggle_book)
	add_child(open_button)

# Icon na libro
func make_icon():
	var image = Image.create_empty(24, 24, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(4, 2, 17, 20), Color("2e6fd1"))  # pabalat
	image.fill_rect(Rect2i(4, 2, 3, 20), Color("1d4a8f"))   # gilid
	image.fill_rect(Rect2i(7, 18, 13, 3), Color("f5f0dc"))  # pahina
	image.fill_rect(Rect2i(11, 7, 6, 6), Color("f2c94c"))   # marka
	return ImageTexture.create_from_image(image)

func toggle_book():
	book.visible = not book.visible

func _process(_delta):
	open_button.position = hud.status.position + Vector2(64, -38)

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_K:
			toggle_book()
