class_name SaveManager
extends RefCounted

const DEFAULT_SAVE_PATH: String = "user://beastborne_save.json"

static func create_default_state() -> Dictionary:
	return {
		"version": 1,
		"act_id": "act1_castle",
		"room_id": "corridor",
		"player_pos": [160.0, 545.0],
		"hp": 100,
		"max_hp": 100,
		"gold": 0,
		"xp": 0,
		"level": 1,
		"skill_points": 0,
		"magic_orbs": 1,
		"equipped_weapon": "iron_shortsword",
		"equipped_armor": "prisoner_rags",
		"owned_weapons": ["iron_shortsword"],
		"owned_armors": ["prisoner_rags"],
		"consumables": {"roasted_apple": 1},
		"keys": [],
		"opened_chests": [],
		"slain_bosses": [],
		"unlocked_skills": [],
		"visited_rooms": ["corridor"],
		"ally_recruited": false,
		"total_kills": 0,
	}

static func sanitize_state(raw: Dictionary) -> Dictionary:
	var clean: Dictionary = create_default_state()
	var int_keys: Array[String] = ["version", "hp", "max_hp", "gold", "xp", "level", "skill_points", "magic_orbs", "total_kills"]

	for key in clean.keys():
		if raw.has(key):
			var val: Variant = raw[key]
			if key in int_keys:
				clean[key] = int(val)
			else:
				clean[key] = val

	clean["max_hp"] = max(int(clean["max_hp"]), 1)
	clean["hp"] = clamp(int(clean["hp"]), 0, int(clean["max_hp"]))
	clean["gold"] = max(int(clean["gold"]), 0)
	clean["xp"] = max(int(clean["xp"]), 0)
	clean["level"] = max(int(clean["level"]), 1)
	clean["skill_points"] = max(int(clean["skill_points"]), 0)
	clean["magic_orbs"] = clamp(int(clean["magic_orbs"]), 0, 4)
	return clean

static func save_game(state: Dictionary, save_path: String = DEFAULT_SAVE_PATH) -> bool:
	var clean: Dictionary = sanitize_state(state)
	var json_string: String = JSON.stringify(clean, "\t")
	var file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(json_string)
	return true

static func has_save(save_path: String = DEFAULT_SAVE_PATH) -> bool:
	return FileAccess.file_exists(save_path)

static func load_game(save_path: String = DEFAULT_SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(save_path):
		return create_default_state()
	var file: FileAccess = FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return create_default_state()
	var content: String = file.get_as_text()
	var json: JSON = JSON.new()
	var error: Error = json.parse(content)
	if error != OK or json.data is not Dictionary:
		return create_default_state()
	return sanitize_state(json.data as Dictionary)

static func delete_save(save_path: String = DEFAULT_SAVE_PATH) -> bool:
	if not FileAccess.file_exists(save_path):
		return true
	var err: Error = DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	return err == OK
