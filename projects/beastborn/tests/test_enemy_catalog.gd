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
	var cat: GDScript = load("res://scripts/data/enemy_catalog.gd")
	check(cat != null, "enemy_catalog.gd loads cleanly")
	if cat == null:
		quit(1)
		return

	var ids: PackedStringArray = cat.get_all_ids()
	var bosses: PackedStringArray = cat.get_boss_ids()
	check(ids.size() == 15, "all 15 enemy & boss archetypes registered")
	check(bosses.size() == 5, "all 5 campaign bosses registered")

	var shield: Dictionary = cat.get_archetype("orc_shield")
	check(bool(shield["has_shield"]) and String(shield["ai_type"]) == "shield", "orc_shield has shield flag and shield AI")

	var mage: Dictionary = cat.get_archetype("dark_mage")
	check(String(mage["projectile_type"]) == "shadow_bolt" and float(mage["attack_range"]) >= 350.0, "dark_mage is ranged caster with shadow_bolt")

	var shakan: Dictionary = cat.get_archetype("boss_shakan")
	check(bool(shakan["is_boss"]) and int(shakan["max_health"]) == 680 and String(shakan["projectile_type"]) == "shakan_dagger", "The Shakan final boss configured")

	var fallback: Dictionary = cat.get_archetype("unknown_monster")
	check(String(fallback["id"]) == "undead_guard", "unknown archetype falls back to undead_guard")

	if failed == 0:
		print("ENEMY CATALOG TEST PASSED")
	quit(1 if failed > 0 else 0)
