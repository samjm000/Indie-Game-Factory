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
	var ShopScript: GDScript = load("res://scripts/ui/shop_ui.gd")
	var StatsScript: GDScript = load("res://scripts/data/player_stats.gd")
	check(ShopScript != null and StatsScript != null, "shop_ui.gd and player_stats.gd load cleanly")
	if ShopScript == null or StatsScript == null:
		quit(1)
		return

	var stats: RefCounted = StatsScript.new()
	stats.gold = 250

	var shop: CanvasLayer = ShopScript.new()
	root.add_child(shop)

	var purchased: Array[String] = []
	var closed: Array[bool] = []
	shop.item_purchased.connect(func(_cat: String, item_id: String) -> void: purchased.append(item_id))
	shop.shop_closed.connect(func() -> void: closed.append(true))

	check(not shop.is_shop_open(), "shop starts closed")
	shop.open_shop(stats, "BORIN'S FORGE")
	check(shop.is_shop_open() and shop.visible, "open_shop opens modal visibly")

	var ok_buy: bool = shop.buy_or_equip("weapon", "barbarian_broadsword")
	check(ok_buy and stats.equipped_weapon == "barbarian_broadsword" and stats.gold == 170, "buying barbarian_broadsword deducts 80g and equips")
	check(purchased == ["barbarian_broadsword"], "item_purchased signal emitted")

	var ok_apple: bool = shop.buy_or_equip("consumable", "roasted_apple")
	check(ok_apple and stats.get_consumable_count("roasted_apple") == 2, "buying roasted_apple increments apple inventory")

	var too_expensive: bool = shop.buy_or_equip("weapon", "beastborne_fangblade")
	check(not too_expensive, "cannot buy unaffordable endgame blade")

	shop.close_shop()
	check(not shop.is_shop_open() and closed.size() == 1, "close_shop hides modal and emits shop_closed")

	shop.queue_free()
	if failed == 0:
		print("SHOP UI TEST PASSED")
	quit(1 if failed > 0 else 0)
