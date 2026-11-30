class_name PlayerStats
extends RefCounted

const Equipment := preload("res://scripts/data/equipment_catalog.gd")

var level: int = 1
var xp: int = 0
var skill_points: int = 0
var gold: int = 0
var magic_orbs: int = 0
var max_magic_orbs: int = 4
var equipped_weapon: String = "iron_shortsword"
var equipped_armor: String = "prisoner_rags"
var owned_weapons: Array[String] = ["iron_shortsword"]
var owned_armors: Array[String] = ["prisoner_rags"]
var consumables: Dictionary = {"roasted_apple": 1}
var unlocked_skills: Array[String] = []


func xp_to_next_level() -> int:
	return 80 + (level - 1) * 55


func add_xp(amount: int) -> int:
	var gained_levels: int = 0
	var to_add: int = maxi(amount, 0)
	xp += to_add
	while xp >= xp_to_next_level():
		xp -= xp_to_next_level()
		level += 1
		skill_points += 1
		gained_levels += 1
	return gained_levels


func add_gold(amount: int) -> void:
	gold += maxi(amount, 0)


func spend_gold(amount: int) -> bool:
	if amount < 0 or gold < amount:
		return false
	gold -= amount
	return true


func add_magic_orbs(count: int) -> void:
	magic_orbs = clampi(magic_orbs + count, 0, max_magic_orbs)


func spend_magic_orbs(count: int) -> bool:
	if count <= 0 or magic_orbs < count:
		return false
	magic_orbs -= count
	return true


func get_max_hp() -> int:
	var armor_data: Dictionary = Equipment.get_armor(equipped_armor)
	var bonus: int = int(armor_data.get("max_hp_bonus", 0))
	var skill_bonus: int = 35 if has_skill("iron_vitality") else 0
	return 100 + (level - 1) * 12 + bonus + skill_bonus


func get_defense() -> int:
	var armor_data: Dictionary = Equipment.get_armor(equipped_armor)
	var base_def: int = int(armor_data.get("defense", 0))
	var skill_bonus: int = 4 if has_skill("stone_skin") else 0
	return base_def + skill_bonus


func get_weapon_damage_bonus() -> int:
	var weapon_data: Dictionary = Equipment.get_weapon(equipped_weapon)
	var base_bonus: int = int(weapon_data.get("damage_bonus", 0))
	var level_bonus: int = (level - 1) * 2
	var skill_bonus: int = 8 if has_skill("brutal_might") else 0
	return base_bonus + level_bonus + skill_bonus


func get_weapon_range_bonus() -> float:
	var weapon_data: Dictionary = Equipment.get_weapon(equipped_weapon)
	return float(weapon_data.get("range_bonus", 0.0))


func mitigate_damage(raw_damage: int) -> int:
	if raw_damage <= 0:
		return 0
	return maxi(raw_damage - get_defense(), 1)


func has_skill(skill_id: String) -> bool:
	return skill_id in unlocked_skills


func unlock_skill(skill_id: String) -> bool:
	if has_skill(skill_id) or skill_points <= 0:
		return false
	skill_points -= 1
	unlocked_skills.append(skill_id)
	return true


func equip_weapon(weapon_id: String) -> bool:
	if weapon_id in owned_weapons:
		equipped_weapon = weapon_id
		return true
	return false


func equip_armor(armor_id: String) -> bool:
	if armor_id in owned_armors:
		equipped_armor = armor_id
		return true
	return false


func buy_weapon(weapon_id: String) -> bool:
	if not Equipment.WEAPONS.has(weapon_id) or weapon_id in owned_weapons:
		return false
	var w: Dictionary = Equipment.WEAPONS[weapon_id]
	if not spend_gold(int(w["cost"])):
		return false
	owned_weapons.append(weapon_id)
	equipped_weapon = weapon_id
	return true


func buy_armor(armor_id: String) -> bool:
	if not Equipment.ARMORS.has(armor_id) or armor_id in owned_armors:
		return false
	var a: Dictionary = Equipment.ARMORS[armor_id]
	if not spend_gold(int(a["cost"])):
		return false
	owned_armors.append(armor_id)
	equipped_armor = armor_id
	return true


func buy_consumable(item_id: String) -> bool:
	var item: Dictionary = Equipment.get_consumable(item_id)
	if item.is_empty():
		return false
	if not spend_gold(int(item["cost"])):
		return false
	consumables[item_id] = int(consumables.get(item_id, 0)) + 1
	return true


func add_consumable(item_id: String, count: int = 1) -> void:
	consumables[item_id] = int(consumables.get(item_id, 0)) + maxi(count, 0)


func get_consumable_count(item_id: String) -> int:
	return int(consumables.get(item_id, 0))


func use_consumable(item_id: String) -> Dictionary:
	var count: int = int(consumables.get(item_id, 0))
	if count <= 0:
		return {}
	consumables[item_id] = count - 1
	return Equipment.get_consumable(item_id)


func to_save_patch() -> Dictionary:
	return {
		"level": level,
		"xp": xp,
		"skill_points": skill_points,
		"gold": gold,
		"magic_orbs": magic_orbs,
		"equipped_weapon": equipped_weapon,
		"equipped_armor": equipped_armor,
		"owned_weapons": owned_weapons.duplicate(),
		"owned_armors": owned_armors.duplicate(),
		"consumables": consumables.duplicate(true),
		"unlocked_skills": unlocked_skills.duplicate(),
	}


func load_from_save(data: Dictionary) -> void:
	level = maxi(int(data.get("level", 1)), 1)
	xp = maxi(int(data.get("xp", 0)), 0)
	skill_points = maxi(int(data.get("skill_points", 0)), 0)
	gold = maxi(int(data.get("gold", 0)), 0)
	magic_orbs = clampi(int(data.get("magic_orbs", 1)), 0, max_magic_orbs)
	equipped_weapon = String(data.get("equipped_weapon", "iron_shortsword"))
	equipped_armor = String(data.get("equipped_armor", "prisoner_rags"))

	owned_weapons.clear()
	for w: Variant in data.get("owned_weapons", ["iron_shortsword"]):
		owned_weapons.append(String(w))
	if not (equipped_weapon in owned_weapons):
		owned_weapons.append(equipped_weapon)

	owned_armors.clear()
	for a: Variant in data.get("owned_armors", ["prisoner_rags"]):
		owned_armors.append(String(a))
	if not (equipped_armor in owned_armors):
		owned_armors.append(equipped_armor)

	unlocked_skills.clear()
	for s: Variant in data.get("unlocked_skills", []):
		unlocked_skills.append(String(s))

	var saved_cons: Variant = data.get("consumables", null)
	if saved_cons is Dictionary:
		consumables = (saved_cons as Dictionary).duplicate(true)
	else:
		consumables = {"roasted_apple": 1}
