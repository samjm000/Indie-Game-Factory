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
	var save_script: GDScript = load("res://scripts/data/save_manager.gd")
	check(save_script != null, "save_manager.gd loads cleanly")
	if save_script == null:
		quit(1)
		return

	var test_path := "user://test_beastborne_save_unit.json"
	save_script.delete_save(test_path)

	var def_state: Dictionary = save_script.create_default_state()
	check(def_state.get("act_id") == "act1_castle" and int(def_state.get("hp", -1)) == 100, "default state has expected act_id and hp")
	check(def_state.get("equipped_weapon") == "iron_shortsword" and int(def_state.get("gold", -1)) == 0, "default state has starting gear and 0 gold")
	check(not save_script.has_save(test_path), "has_save is false before saving")

	# Missing file falls back safely to defaults
	var missing_loaded: Dictionary = save_script.load_game(test_path)
	check(missing_loaded.get("room_id") == "corridor" and int(missing_loaded.get("level", 0)) == 1, "load_game returns defaults when save missing")

	# Save modified campaign progress & reload
	var custom: Dictionary = save_script.create_default_state()
	custom["act_id"] = "act2_village"
	custom["room_id"] = "village_square"
	custom["gold"] = 345
	custom["hp"] = 82
	custom["max_hp"] = 140
	custom["level"] = 4
	custom["equipped_weapon"] = "barbarian_broadsword"
	custom["slain_bosses"] = ["ironjaw_warden"]
	custom["ally_recruited"] = true

	check(save_script.save_game(custom, test_path), "save_game returns true")
	check(save_script.has_save(test_path), "has_save is true after saving")

	var loaded: Dictionary = save_script.load_game(test_path)
	check(loaded.get("act_id") == "act2_village" and loaded.get("room_id") == "village_square", "round-trips act_id and room_id")
	check(int(loaded.get("gold", 0)) == 345 and int(loaded.get("hp", 0)) == 82 and int(loaded.get("max_hp", 0)) == 140, "round-trips gold, hp, and max_hp")
	check(loaded.get("equipped_weapon") == "barbarian_broadsword" and bool(loaded.get("ally_recruited", false)), "round-trips equipped_weapon and ally_recruited")

	# Sanitize clamps negative/overflow values cleanly
	var bad := {"hp": 999, "max_hp": 100, "gold": -50, "level": 0}
	var clean: Dictionary = save_script.sanitize_state(bad)
	check(int(clean.get("hp", 0)) == 100 and int(clean.get("gold", -1)) == 0 and int(clean.get("level", 0)) == 1, "sanitize_state clamps hp, gold, and level")

	# Corrupted JSON falls back cleanly
	var f := FileAccess.open(test_path, FileAccess.WRITE)
	if f != null:
		f.store_string("{not valid json!!!")
		f.close()
	var fallback: Dictionary = save_script.load_game(test_path)
	check(int(fallback.get("hp", 0)) == 100 and fallback.get("act_id") == "act1_castle", "malformed JSON falls back to default state")

	check(save_script.delete_save(test_path) and not save_script.has_save(test_path), "delete_save removes file cleanly")

	if failed == 0:
		print("SAVE MANAGER TEST PASSED")
	quit(1 if failed > 0 else 0)
