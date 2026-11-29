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
	var ProjScript: GDScript = load("res://scripts/combat/projectile.gd")
	check(ProjScript != null, "projectile.gd loads cleanly")
	if ProjScript == null:
		quit(1)
		return

	var host := Node2D.new()
	root.add_child(host)

	var hits: Array[Dictionary] = []
	var p: Node2D = ProjScript.new()
	host.add_child(p)
	p.setup(Vector2(100.0, 520.0), Vector2(1.0, 0.0), "arcane_wave", 40, "player", 420.0, 2.0)
	p.hit_target.connect(func(target: Node2D, dmg: int, kind: String) -> void: hits.append({"target": target, "dmg": dmg, "kind": kind}))
	check(p.owner_team == "player" and p.damage == 40 and p.kind == "arcane_wave", "player arcane_wave initialized cleanly")

	# Move for 0.1s and verify travel
	var start_x: float = p.position.x
	p._physics_process(0.1)
	check(p.position.x > start_x + 30.0, "projectile travels along velocity vector")

	# Test collision against a dummy enemy node in group "enemies"
	var dummy_enemy := Node2D.new()
	dummy_enemy.position = Vector2(p.position.x + 12.0, 520.0)
	dummy_enemy.add_to_group("enemies")
	host.add_child(dummy_enemy)
	p._physics_process(0.016)
	check(hits.size() == 1 and int(hits[0]["dmg"]) == 40, "player projectile detects enemy hit and emits hit_target")

	# Test lifetime expiration
	var p2: Node2D = ProjScript.new()
	host.add_child(p2)
	p2.setup(Vector2(100.0, 520.0), Vector2(-1.0, 0.0), "shadow_bolt", 22, "enemy", 300.0, 0.05)
	p2._physics_process(0.1)
	check(p2.is_expired, "projectile expires cleanly after lifetime")

	host.queue_free()
	if failed == 0:
		print("PROJECTILE TEST PASSED")
	quit(1 if failed > 0 else 0)
