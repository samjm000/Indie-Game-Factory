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
	var StatsScript: GDScript = load("res://scripts/data/player_stats.gd")
	var ShopScript: GDScript = load("res://scripts/ui/shop_ui.gd")
	var TreeScript: GDScript = load("res://scripts/ui/skill_tree_ui.gd")
	check(StatsScript != null and ShopScript != null and TreeScript != null, "ShopUI and SkillTreeUI load cleanly")
	if StatsScript == null or ShopScript == null or TreeScript == null:
		quit(1)
		return

	var stats: RefCounted = StatsScript.new()
	stats.add_gold(500)
	stats.add_xp(250) # levels up + awards skill points

	# 1. ShopUI buy & equip weapon, armor, consumable
	var shop: CanvasLayer = ShopScript.new()
	root.add_child(shop)
	shop.open_shop(stats, "BORIN'S FORGE")
	check(shop.is_open and shop.visible, "ShopUI opens visibly")
	check(shop.buy_or_equip("weapon", "steel_broadsword"), "ShopUI buys steel_broadsword")
	check(stats.equipped_weapon == "steel_broadsword", "steel_broadsword auto-equipped")
	check(shop.buy_or_equip("armor", "studded_leather"), "ShopUI buys studded_leather")
	check(stats.equipped_armor == "studded_leather", "studded_leather auto-equipped")
	check(shop.buy_or_equip("consumable", "roasted_apple"), "ShopUI buys roasted_apple")
	check(stats.get_consumable_count("roasted_apple") == 2, "consumable count incremented")
	shop.close_shop()
	check(not shop.is_open and not shop.visible, "ShopUI closes cleanly")

	# 2. SkillTreeUI unlock skills & enforce prerequisite
	var tree: CanvasLayer = TreeScript.new()
	root.add_child(tree)
	tree.open_tree(stats)
	check(tree.is_open and tree.visible, "SkillTreeUI opens visibly")
	check(not tree.try_unlock_skill("feral_fury"), "SkillTreeUI blocks feral_fury before beast_awakening")
	check(tree.try_unlock_skill("beast_awakening"), "SkillTreeUI unlocks beast_awakening")
	check(tree.try_unlock_skill("feral_fury"), "SkillTreeUI unlocks feral_fury once prerequisite met")
	tree.close_tree()
	check(not tree.is_open and not tree.visible, "SkillTreeUI closes cleanly")

	shop.queue_free()
	tree.queue_free()
	if failed == 0:
		print("RPG UI TEST PASSED")
	quit(1 if failed > 0 else 0)
