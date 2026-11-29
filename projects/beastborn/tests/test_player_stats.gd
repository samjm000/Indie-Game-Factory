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
	var ps_script: GDScript = load("res://scripts/data/player_stats.gd")
	check(ps_script != null, "player_stats.gd loads cleanly")
	if ps_script == null:
		quit(1)
		return

	var ps = ps_script.new()
	check(ps.get_max_hp() == 100 and ps.get_defense() == 0 and ps.get_weapon_damage_bonus() == 0, "starts with base level-1 stats")

	var gained: int = ps.add_xp(100)
	check(gained == 1 and ps.level == 2 and ps.skill_points == 1, "add_xp levels up and awards skill point")
	check(ps.get_max_hp() == 112 and ps.get_weapon_damage_bonus() == 2, "level 2 increases max_hp and damage bonus")

	check(ps.unlock_skill("brutal_might") and ps.skill_points == 0, "unlock_skill spends skill point")
	check(ps.get_weapon_damage_bonus() == 10, "brutal_might adds +8 damage bonus")

	ps.add_gold(200)
	check(ps.buy_weapon("barbarian_broadsword") and ps.gold == 120 and ps.equipped_weapon == "barbarian_broadsword", "buy_weapon deducts gold and equips")
	check(not ps.buy_weapon("barbarian_broadsword"), "cannot buy already owned weapon")
	check(ps.buy_armor("barbarian_harness") and ps.gold == 45 and ps.get_defense() == 3, "buy_armor boosts defense")
	check(ps.mitigate_damage(10) == 7 and ps.mitigate_damage(2) == 1, "mitigate_damage reduces damage with min 1")

	check(ps.buy_consumable("roasted_apple") and ps.gold == 25, "buy_consumable adds apple")
	var used: Dictionary = ps.use_consumable("roasted_apple")
	check(int(used.get("heal_amount", 0)) == 35, "use_consumable returns heal_amount")

	ps.add_magic_orbs(3)
	check(ps.magic_orbs == 3 and ps.spend_magic_orbs(2) and ps.magic_orbs == 1, "magic orb add and spend work")

	var patch: Dictionary = ps.to_save_patch()
	var ps2 = ps_script.new()
	ps2.load_from_save(patch)
	check(ps2.level == 2 and ps2.gold == 25 and ps2.equipped_weapon == "barbarian_broadsword" and ps2.has_skill("brutal_might"), "save patch round-trips cleanly")

	if failed == 0:
		print("PLAYER STATS TEST PASSED")
	quit(1 if failed > 0 else 0)
