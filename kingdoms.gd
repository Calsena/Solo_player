extends Node

# Itinatayo lang ang ibang kingdom kapag malapit ka na, para hindi bumagal ang laro
const KINGDOM = preload("res://kingdom.gd")
const KINGDOMS = preload("res://world_map.gd").KINGDOMS
const NEAR = 12000.0

@onready var player = $"../Player"

var built = {}  # pangalan -> node

func _process(_delta):
	for title in KINGDOMS:
		if title == "Solaria":
			continue  # nasa main.tscn na (Kingdom1)
		var near = player.position.distance_to(KINGDOMS[title]) < NEAR
		if near and not built.has(title):
			var node = KINGDOM.new()
			node.name = title
			node.position = KINGDOMS[title]
			get_parent().add_child(node)
			built[title] = node
		elif not near and built.has(title):
			built[title].queue_free()
			built.erase(title)
