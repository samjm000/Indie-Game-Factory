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
	var AllyScript: GDScript = load("res://scripts/allies/ally_companion.gd")
	check(AllyScript != null, "ally_companion.gd loads cleanly")
	if AllyScript == null:
		quit(1)
		return

	var host := Node2D.new()
	var fake_player := Node2D.new()
	fake_player.position = Vector2(400.0, 540.0)
	host.add_child(fake_player)

	var fake_enemy := Node2D.new()
	fake_enemy.position = Vector2(720.0, 540.0)
	fake_enemy.add_to_group("enemies")
	host.add_child(fake_enemy)
	root.add_child(host)

	var ally: Node2D = AllyScript.new()
	host.add_child(ally)
	var fired: Array[Dictionary] = []
	ally.setup(host, fake_player, Vector2(180.0, 540.0))
	ally.projectile_requested.connect(func(pos: Vector2, dir: Vector2, dmg: int) -> void: fired.append({"pos": pos, "dir": dir, "dmg": dmg}))

	# Step toward player
	var start_x: float = ally.position.x
	for _i in range(20):
		ally._physics_process(0.05)
	check(ally.position.x > start_x + 40.0, "ally follows player smoothly")
	check(fired.size() >= 1, "ally fires arcane bolt at live enemy in range")
	if fired.size() >= 1:
		check((fired[0]["dir"] as Vector2).x > 0.5 and int(fired[0]["dmg"]) >= 16, "ally fires eastward with valid damage")

	# Test snap_near_player on room change
	ally.snap_near_player(Vector2(200.0, 520.0))
	check(ally.position.distance_to(Vector2(200.0, 520.0)) <= 100.0, "snap_near_player teleports ally beside player")

	host.queue_free()
	if failed == 0:
		print("ALLY COMPANION TEST PASSED")
	quit(1 if failed > 0 else 0)
