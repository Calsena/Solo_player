extends RefCounted

# Iginuhit na 2D na katawan (16 x 20 pixel). view: 0 harap, 1 kanan, 2 likod, 3 kaliwa
# step: 0 tayo, 1 at 2 hakbang, 3 upo
const ITEMS = preload("res://items.gd")
const SKIN = Color("f1c27d")
const HAIR = Color("5a3418")
const SHIRT = Color("2e6fd1")
const PANTS = Color("3b3b4f")
const LINE = Color("1b1420")

static func color_of(equipment, slot, plain):
	var item = equipment[slot]
	return plain if item == "" else Color(ITEMS.DATA[item]["color"])

static func box(image, x, y, width, height, color):
	image.fill_rect(Rect2i(x, y, width, height), color)

static func draw(equipment, view, step):
	var side = view % 2 == 1
	var image = Image.create_empty(16, 20, false, Image.FORMAT_RGBA8)
	var shirt = color_of(equipment, "Armor", SHIRT)
	var shoes = color_of(equipment, "Shoes", PANTS.darkened(0.3))
	var hand = color_of(equipment, "Gloves", SKIN)
	var drop = 3 if step == 3 else 0  # bumababa kapag nakaupo

	# Paa
	for i in 2:
		var x = [5, 8][i]
		if side:
			x = 7 + ([0, -2, 2, 0][step] if i == 0 else [0, 2, -2, 0][step])
		var length = 4 - (1 if step == i + 1 and not side else 0)
		if step == 3:
			box(image, x + (2 if side else 0), 17, 3, 2, PANTS)
		else:
			box(image, x, 14, 3 if not side else 2, length, PANTS)
			box(image, x, 13 + length, 3 if not side else 2, 1, shoes)

	# Katawan at braso
	var left = 6 if side else 5
	var wide = 4 if side else 6
	box(image, left, 9 + drop, wide, 5, shirt)
	if equipment["Belt"] != "":
		box(image, left, 13 + drop, wide, 1, color_of(equipment, "Belt", LINE))
	var arms = [7] if side else [3, 11]
	for x in arms:
		box(image, x, 9 + drop, 2, 3, shirt.darkened(0.15))
		box(image, x, 12 + drop, 2, 2, hand)

	# Ulo, buhok at mukha
	box(image, 5, 2 + drop, 6, 7, SKIN)
	var hair = color_of(equipment, "Head", HAIR)
	box(image, 4, 1 + drop, 8, 3, hair)
	if view == 2:
		box(image, 4, 3 + drop, 8, 5, hair)
	elif view == 0:
		box(image, 6, 5 + drop, 1, 2, LINE)
		box(image, 9, 5 + drop, 1, 2, LINE)
	else:
		box(image, 4, 3 + drop, 3, 5, hair)
		box(image, 9, 5 + drop, 1, 2, LINE)
	if equipment["Mask"] != "" and view != 2:
		box(image, 5 if view == 0 else 8, 7 + drop, 6 if view == 0 else 3, 2, color_of(equipment, "Mask", LINE))

	# Kapa: buo sa likod, gilid lang sa harap
	if equipment["Cape"] != "":
		var cape = color_of(equipment, "Cape", LINE)
		if view == 2:
			box(image, 4, 9 + drop, 8, 7, cape)
		elif side:
			box(image, 4, 9 + drop, 2, 7, cape)
		else:
			box(image, 3, 14 + drop, 2, 3 - drop, cape)
			box(image, 11, 14 + drop, 2, 3 - drop, cape)

	# Hawak: ang kanang kamay ay nasa kaliwa ng screen kapag nakaharap
	for held in [["Right", 2], ["Left", 13]]:
		var item = equipment[held[0]]
		if item == "":
			continue
		var x = held[1]
		if view == 2:
			x = 15 - x
		elif side:
			x = 10 if held[0] == "Right" else 5
		var color = Color(ITEMS.DATA[item]["color"])
		if ITEMS.DATA[item]["type"] == "Shield":
			box(image, clampi(x - 1, 1, 12), 10 + drop, 3, 4, color)
		else:
			var length = 7 if item == "Sword" else 3
			box(image, x, 12 + drop - length, 1, length, color)
			box(image, x - 1, 12 + drop, 3, 1, Color("f2c94c"))

	return outline(image if view != 3 else flipped(image))

static func flipped(image):
	image.flip_x()
	return image

# Itim na gilid para mukhang drawing
static func outline(image):
	var result = image.duplicate()
	for x in image.get_width():
		for y in image.get_height():
			if image.get_pixel(x, y).a > 0:
				continue
			for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var near = Vector2i(x, y) + step
				if Rect2i(Vector2i.ZERO, image.get_size()).has_point(near) and image.get_pixelv(near).a > 0:
					result.set_pixel(x, y, LINE)
					break
	return ImageTexture.create_from_image(result)
