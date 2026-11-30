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
	var TreeScript: GDScript = load("res://scripts/ui/skill_tree_ui.gd")
	var StatsScript: GDScript = load("res://scripts/data/player_stats.gd")
	check(TreeScript != null and StatsScript != null, "skill_tree_ui.gd and player_stats.gd load cleanly")
	if TreeScript == null or StatsScript == null:
		quit(1)
		return

	var stats: RefCounted = StatsScript.new()
	stats.skill_points = 2

	var ui: CanvasLayer = TreeScript.new()
	root.add_child(ui)

	var unlocked: Array[String] = []
	var closed: Array[bool] = []
	ui.skill_unlocked.connect(func(sid: String) -> void: unlocked.append(sid))
	ui.tree_closed.connect(func() -> void: closed.append(true))

	ui.open_tree(stats)
	check(ui.is_tree_open() and ui.visible, "skill tree opens visibly")
	check(not ui.try_unlock_skill("feral_fury"), "cannot unlock feral_fury before beast_awakening")
	check(ui.try_unlock_skill("beast_awakening"), "unlocks root skill beast_awakening")
	check(ui.try_unlock_skill("feral_fury"), "unlocks feral_fury after prerequisite met")
	check(unlocked == ["beast_awakening", "feral_fury"] and stats.skill_points == 0, "signals emitted and skill points spent")
	ui.close_tree()
	check(not ui.is_tree_open() and closed.size() == 1, "close_tree hides modal and emits signal")

	ui.queue_free()
	if failed == 0:
		print("SKILL TREE UI TEST PASSED")
	quit(1 if failed > 0 else 0)
