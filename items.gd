extends RefCounted

# Listahan ng equipment: uri, bonus, at kulay (icon at itsura sa character)
const DATA = {
	"Knife": {"type": "Weapon", "atk": 5, "color": "d8dde6"},
	"Sword": {"type": "Weapon", "atk": 12, "color": "d8dde6"},
	"Iron Shield": {"type": "Shield", "def": 6, "color": "8d99a6"},
	"Iron Helm": {"type": "Head", "def": 4, "color": "9aa5b1"},
	"Cotton Shirt": {"type": "Armor", "def": 3, "color": "e8e0c8"},
	"Leather Vest": {"type": "Armor", "def": 6, "color": "8b5a2b"},
	"Traveler Cape": {"type": "Cape", "def": 2, "color": "a83232"},
	"Boots": {"type": "Shoes", "def": 3, "color": "4a2c17"},
	"Life Necklace": {"type": "Necklace", "VIT": 5, "color": "4fd17a"},
	"Mana Earring": {"type": "Earring", "INT": 2, "color": "4fa3ff"},
	"Ring of Power": {"type": "Ring", "STR": 1, "color": "e0524a"},
	"Ring of Life": {"type": "Ring", "VIT": 1, "color": "4fd17a"},
	"Ring of Mana": {"type": "Ring", "INT": 1, "color": "4fa3ff"},
}
