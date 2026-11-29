extends SceneTree

var failed := 0

func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		failed += 1
		printerr("FAIL: ", label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var cat: GDScript = load("res://scripts/data/equipment_catalog.gd")
	check(cat != null, "equipment_catalog.gd loads cleanly")
	if cat == null:
		quit(1)
		return

	var weapons: Array[Dictionary] = cat.get_weapons_sorted()
	var armors: Array[Dictionary] = cat.get_armors_sorted()
	check(weapons.size() == 6, "6 weapon tiers defined")
	check(armors.size() == 5, "5 armor tiers defined")
	check(String(weapons[0]["id"]) == "iron_shortsword" and String(weapons[5]["id"]) == "beastborne_fangblade", "weapons sorted tier 1..6")
	check(String(armors[0]["id"]) == "prisoner_rags" and String(armors[4]["id"]) == "dragonbone_warplate", "armors sorted tier 1..5")

	var claymore: Dictionary = cat.get_weapon("runed_claymore")
	check(int(claymore["damage_bonus"]) == 16 and int(claymore["cost"]) == 190, "runed_claymore stats accurate")
	var fallback_w: Dictionary = cat.get_weapon("nonexistent")
	check(String(fallback_w["id"]) == "iron_shortsword", "unknown weapon falls back to iron_shortsword")

	var plate: Dictionary = cat.get_armor("vanguard_plate")
	check(int(plate["max_hp_bonus"]) == 95 and int(plate["defense"]) == 10, "vanguard_plate stats accurate")
	var fallback_a: Dictionary = cat.get_armor("nonexistent")
	check(String(fallback_a["id"]) == "prisoner_rags", "unknown armor falls back to prisoner_rags")

	var apple: Dictionary = cat.get_consumable("roasted_apple")
	var elixir: Dictionary = cat.get_consumable("arcane_elixir")
	check(int(apple["heal_amount"]) == 35 and int(elixir["magic_amount"]) == 3, "consumables configured accurately")

	if failed == 0:
		print("EQUIPMENT CATALOG TEST PASSED")
	quit(1 if failed > 0 else 0)
