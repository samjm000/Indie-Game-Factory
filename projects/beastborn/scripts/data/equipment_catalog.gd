class_name EquipmentCatalog
extends RefCounted

const WEAPONS: Dictionary = {
	"iron_shortsword": {
		"id": "iron_shortsword",
		"name": "Iron Shortsword",
		"tier": 1,
		"cost": 0,
		"damage_bonus": 0,
		"range_bonus": 0.0,
		"blade_color": Color.WHITE,
		"trail_color": Color.GRAY,
		"description": "A basic iron blade for beginners."
	},
	"barbarian_broadsword": {
		"id": "barbarian_broadsword",
		"name": "Barbarian Broadsword",
		"tier": 2,
		"cost": 80,
		"damage_bonus": 8,
		"range_bonus": 8.0,
		"blade_color": Color.ORANGE,
		"trail_color": Color.RED,
		"description": "A heavy blade favored by northern warriors."
	},
	"runed_claymore": {
		"id": "runed_claymore",
		"name": "Runed Claymore",
		"tier": 3,
		"cost": 190,
		"damage_bonus": 16,
		"range_bonus": 16.0,
		"blade_color": Color.BLUE,
		"trail_color": Color.CYAN,
		"description": "Etched with ancient runes of power."
	},
	"silver_vampire_bane": {
		"id": "silver_vampire_bane",
		"name": "Silver Vampire Bane",
		"tier": 4,
		"cost": 340,
		"damage_bonus": 24,
		"range_bonus": 20.0,
		"blade_color": Color.SILVER,
		"trail_color": Color.WHITE,
		"description": "Forged from pure silver to hunt the undead."
	},
	"sunfire_greatsword": {
		"id": "sunfire_greatsword",
		"name": "Sunfire Greatsword",
		"tier": 5,
		"cost": 540,
		"damage_bonus": 34,
		"range_bonus": 26.0,
		"blade_color": Color.YELLOW,
		"trail_color": Color.GOLD,
		"description": "A massive blade that radiates intense heat."
	},
	"beastborne_fangblade": {
		"id": "beastborne_fangblade",
		"name": "Beastborne Fangblade",
		"tier": 6,
		"cost": 820,
		"damage_bonus": 46,
		"range_bonus": 32.0,
		"blade_color": Color.PURPLE,
		"trail_color": Color.MAGENTA,
		"description": "The ultimate weapon of the Beastborne."
	}
}

const ARMORS: Dictionary = {
	"prisoner_rags": {
		"id": "prisoner_rags",
		"name": "Prisoner Rags",
		"tier": 1,
		"cost": 0,
		"max_hp_bonus": 0,
		"defense": 0,
		"tunic_color": Color.GRAY,
		"pauldron_color": Color.GRAY,
		"description": "Tattered clothes with no protection."
	},
	"barbarian_harness": {
		"id": "barbarian_harness",
		"name": "Barbarian Harness",
		"tier": 2,
		"cost": 75,
		"max_hp_bonus": 25,
		"defense": 3,
		"tunic_color": Color.BROWN,
		"pauldron_color": Color.DARK_GRAY,
		"description": "Leather straps and fur for basic protection."
	},
	"iron_pauldrons": {
		"id": "iron_pauldrons",
		"name": "Iron Pauldrons",
		"tier": 3,
		"cost": 180,
		"max_hp_bonus": 55,
		"defense": 6,
		"tunic_color": Color.SLATE_GRAY,
		"pauldron_color": Color.DARK_GRAY,
		"description": "Heavy iron plates protecting the shoulders."
	},
	"vanguard_plate": {
		"id": "vanguard_plate",
		"name": "Vanguard Plate",
		"tier": 4,
		"cost": 360,
		"max_hp_bonus": 95,
		"defense": 10,
		"tunic_color": Color("5b6e84"),
		"pauldron_color": Color("b8c2d0"),
		"description": "Full plate armor for the front lines."
	},
	"dragonbone_warplate": {
		"id": "dragonbone_warplate",
		"name": "Dragonbone Warplate",
		"tier": 5,
		"cost": 620,
		"max_hp_bonus": 150,
		"defense": 15,
		"tunic_color": Color.WHITE,
		"pauldron_color": Color.IVORY,
		"description": "Legendary armor crafted from dragon remains."
	}
}

const CONSUMABLES: Dictionary = {
	"roasted_apple": {
		"id": "roasted_apple",
		"name": "Roasted Apple",
		"cost": 20,
		"heal_amount": 35,
		"magic_amount": 0,
		"description": "A warm, crunchy snack."
	},
	"healing_draught": {
		"id": "healing_draught",
		"name": "Healing Draught",
		"cost": 45,
		"heal_amount": 85,
		"magic_amount": 0,
		"description": "A bitter liquid that mends flesh."
	},
	"arcane_elixir": {
		"id": "arcane_elixir",
		"name": "Arcane Elixir",
		"cost": 55,
		"heal_amount": 25,
		"magic_amount": 3,
		"description": "A shimmering potion of mana and vitality."
	}
}

static func get_weapon(weapon_id: String) -> Dictionary:
	if WEAPONS.has(weapon_id):
		return WEAPONS[weapon_id]
	return WEAPONS["iron_shortsword"]

static func get_armor(armor_id: String) -> Dictionary:
	if ARMORS.has(armor_id):
		return ARMORS[armor_id]
	return ARMORS["prisoner_rags"]

static func get_consumable(item_id: String) -> Dictionary:
	if CONSUMABLES.has(item_id):
		return CONSUMABLES[item_id]
	return {}

static func get_weapons_sorted() -> Array[Dictionary]:
	var sorted_list: Array[Dictionary] = []
	for key in WEAPONS.keys():
		sorted_list.append(WEAPONS[key])
	
	sorted_list.sort_custom(func(a, b): return a["tier"] < b["tier"])
	return sorted_list

static func get_armors_sorted() -> Array[Dictionary]:
	var sorted_list: Array[Dictionary] = []
	for key in ARMORS.keys():
		sorted_list.append(ARMORS[key])
	
	sorted_list.sort_custom(func(a, b): return a["tier"] < b["tier"])
	return sorted_list
