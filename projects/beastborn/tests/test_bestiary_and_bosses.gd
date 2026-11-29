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
	var EnemyScene: PackedScene = load("res://scenes/enemy.tscn")
	var Cat: GDScript = load("res://scripts/data/enemy_catalog.gd")
	check(EnemyScene != null and Cat != null, "enemy.tscn and EnemyCatalog load cleanly")
	if EnemyScene == null or Cat == null:
		quit(1)
		return

	var host := Node2D.new()
	root.add_child(host)

	var fake_player := Node2D.new()
	fake_player.position = Vector2(200.0, 520.0)
	fake_player.add_to_group("player")
	host.add_child(fake_player)

	# 1. Spawn all 15 archetypes cleanly
	var ok_count := 0
	for eid: String in Cat.get_all_ids():
		var e: CharacterBody2D = EnemyScene.instantiate()
		e.variant = eid
		host.add_child(e)
		if e.variant == eid and e.max_health > 0:
			ok_count += 1
		e.queue_free()
	check(ok_count == 15, "all 15 archetypes instantiate and configure visuals cleanly")

	# 2. Orc Shieldbearer frontal block vs Power Move shield break
	var shield_orc: CharacterBody2D = EnemyScene.instantiate()
	shield_orc.variant = "orc_shield"
	shield_orc.position = Vector2(360.0, 520.0)
	host.add_child(shield_orc)
	shield_orc.facing = -1.0 # facing left toward player
	var blocked_hits: Array[Node2D] = []
	shield_orc.shield_blocked.connect(func(e: Node2D, _p: Vector2) -> void: blocked_hits.append(e))
	var hp_start: int = shield_orc.health
	# Frontal light hit comes from left -> knockback_x > 0 -> sign == +1 == -facing
	shield_orc.take_damage(24, 180.0, false)
	check(blocked_hits.size() == 1 and shield_orc.health == hp_start - 1 and not shield_orc.shield_broken, "orc_shield blocks frontal light attack (1 chip dmg)")
	shield_orc.invulnerability_timer = 0.0
	shield_orc.take_damage(48, 220.0, true)
	check(shield_orc.shield_broken and shield_orc.health == hp_start - 49, "Power Move (is_heavy=true) shatters shield and deals full dmg")

	# 3. Dark Mage ranged projectile emission
	var mage: CharacterBody2D = EnemyScene.instantiate()
	mage.variant = "dark_mage"
	mage.position = Vector2(520.0, 520.0)
	host.add_child(mage)
	mage.facing = -1.0
	var projs: Array[Dictionary] = []
	mage.projectile_requested.connect(func(o: Vector2, d: Vector2, k: String, dmg: int, spd: float) -> void:
		projs.append({"o": o, "d": d, "k": k, "dmg": dmg, "spd": spd})
	)
	mage._enter_attack(fake_player)
	mage._try_execute_attack(fake_player)
	check(projs.size() == 1 and String(projs[0]["k"]) == "shadow_bolt", "dark_mage emits shadow_bolt projectile")

	# 4. The Shakan Boss Phase 2 Enrage + 3-dagger fan volley
	var shakan: CharacterBody2D = EnemyScene.instantiate()
	shakan.variant = "boss_shakan"
	shakan.position = Vector2(540.0, 520.0)
	host.add_child(shakan)
	shakan.facing = -1.0
	var phases: Array[int] = []
	shakan.boss_phase_changed.connect(func(_e: Node2D, p: int) -> void: phases.append(p))
	var shakan_projs: Array[String] = []
	shakan.projectile_requested.connect(func(_o: Vector2, _d: Vector2, k: String, _dmg: int, _spd: float) -> void: shakan_projs.append(k))
	shakan.take_damage(350, 0.0, true)
	check(shakan.boss_phase == 2 and phases == [2], "The Shakan triggers Phase 2 Enrage at <= 50% HP")
	shakan._enter_attack(fake_player)
	shakan._try_execute_attack(fake_player)
	check(shakan_projs.size() == 3 and shakan_projs[0] == "shakan_dagger", "Enraged Shakan fires 3-dagger crimson fan volley")

	host.queue_free()
	if failed == 0:
		print("BESTIARY AND BOSSES TEST PASSED")
	quit(1 if failed > 0 else 0)
