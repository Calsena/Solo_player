extends HBoxContainer

# Frame ng bawat naka-summon, sa kanan ng character frame
# Pang-simula pang halaga; wala pang labanan sa laro kaya puno lagi ang HP
const BASE = {
	"Dragon Tattoo": {"hp": 120, "atk": 18, "def": 12, "type": "Lipad"},
	"Phoenix Tattoo": {"hp": 80, "atk": 15, "def": 8, "type": "Lipad"},
	"Wolf Tattoo": {"hp": 90, "atk": 14, "def": 9, "type": "Lupa"},
	"Serpent Tattoo": {"hp": 70, "atk": 12, "def": 6, "type": "Lupa"},
}

var frames = {}  # slot -> mga node ng frame

# Kasunod ng level ng character ang level at lakas ng summon
static func stats_of(item, level):
	var data = BASE[item]
	var extra = level - 1
	return {"hp": data.hp + extra * 10, "atk": data.atk + extra * 2, "def": data.def + extra, "type": data.type}

func add_frame(slot, item, icon):
	var panel = PanelContainer.new()
	panel.custom_minimum_size.x = 140
	add_child(panel)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)

	var header = HBoxContainer.new()
	box.add_child(header)
	var picture = TextureRect.new()
	picture.texture = icon
	header.add_child(picture)
	var title = make_label(header, 12)

	var hp_label = make_label(box, 10)
	var bar = ProgressBar.new()
	var fill = StyleBoxFlat.new()
	fill.bg_color = Color("2faa4a")
	bar.add_theme_stylebox_override("fill", fill)
	bar.show_percentage = false
	bar.custom_minimum_size.y = 6
	box.add_child(bar)
	frames[slot] = {"panel": panel, "item": item, "title": title, "hp_label": hp_label,
		"bar": bar, "power": make_label(box, 11), "type": make_label(box, 10)}

func make_label(parent, font_size):
	var label = Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label

func remove_frame(slot):
	frames[slot].panel.queue_free()
	frames.erase(slot)

# summons: slot -> {item, hp, ...}; tago ang naglalaho na
func refresh(summons, level, make_icon):
	for slot in frames.keys():
		if not summons.has(slot) or summons[slot].has("leaving") or summons[slot].item != frames[slot].item:
			remove_frame(slot)
	for slot in summons:
		var summon = summons[slot]
		if summon.has("leaving"):
			continue
		if not frames.has(slot):
			add_frame(slot, summon.item, make_icon.call(summon.item))
		var data = stats_of(summon.item, level)
		var frame = frames[slot]
		frame.title.text = "%s  Lv. %d" % [summon.item.replace(" Tattoo", ""), level]
		frame.hp_label.text = "HP %d / %d" % [summon.hp, data.hp]
		frame.bar.max_value = data.hp
		frame.bar.value = summon.hp
		frame.power.text = "ATK: %d   DEF: %d" % [data.atk, data.def]
		frame.type.text = "Uri: %s" % data.type
