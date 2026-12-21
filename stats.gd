extends Node

signal changed

var player_name = "Novice"
var level = 1
var experience = 0
var points = 5
var attributes = {"STR": 1, "AGI": 1, "VIT": 1, "INT": 1, "DEX": 1, "LUK": 1}
var hp = 0
var sp = 0

func _ready():
	hp = max_hp()
	sp = max_sp()

func max_hp():
	return 40 + level * 10 + attributes["VIT"] * 5

func max_sp():
	return 10 + level * 2 + attributes["INT"] * 3

func exp_needed():
	return level * 100

func add_exp(amount):
	experience += amount
	while experience >= exp_needed():
		experience -= exp_needed()
		level += 1
		points += 3
		hp = max_hp()
		sp = max_sp()
	changed.emit()

func add_point(key):
	if points > 0:
		points -= 1
		attributes[key] += 1
		changed.emit()
