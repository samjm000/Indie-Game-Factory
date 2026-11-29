extends SceneTree

var failed := 0


func check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failed += 1
		printerr("FAIL: ", label)


func _initialize() -> void:
	call_deferred("run")


func tick(count: int = 1) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func clear_enemies(arena: Node2D) -> void:
	for enemy in get_nodes_in_group("enemies"):
		if is_instance_valid(enemy):
			enemy.remove_from_group("enemies")
			enemy.free()


func reset_player(player: CharacterBody2D, pos: Vector2, face_dir: float = 1.0) -> void:
	player.position = pos
	player.facing = face_dir
	player.health = player.max_health
	player.is_dead = false
	player.is_attacking = false
	player.attack_elapsed = 0.0
	player.attack_cooldown_timer = 0.0
	player.invulnerability_timer = 0.0
	player.hit_flash_timer = 0.0
	player.knockback_velocity = Vector2.ZERO
	player.velocity = Vector2.ZERO


func run() -> void:
	var arena := load("res://scenes/main.tscn").instantiate() as Node2D
	root.add_child(arena)
	await tick(2)

	var player: CharacterBody2D = arena.get_node("Actors/Player")
	var attack_keys: Array[int] = []
	for event in InputMap.action_get_events("attack"):
		attack_keys.append(event.physical_keycode)
	check(attack_keys == [KEY_J], "attack action mapped to KEY_J")

	var initial_goblin: CharacterBody2D = arena.spawn_enemy("goblin", Vector2(740, 520))
	var initial_brute: CharacterBody2D = arena.spawn_enemy("brute", Vector2(860, 560))
	check(initial_goblin != null and initial_brute != null, "arena spawns goblin and brute enemies")
	check(
		initial_brute.max_health > initial_goblin.max_health
		and initial_brute.attack_damage > initial_goblin.attack_damage
		and initial_brute.telegraph_duration > initial_goblin.telegraph_duration
		and initial_brute.knockback_resistance < initial_goblin.knockback_resistance,
		"brute variant is tougher with heavier stats and slower telegraph"
	)

	clear_enemies(arena)

	# 1. Out-of-range X attack misses
	reset_player(player, Vector2(600, 520), 1.0)
	var far_enemy: CharacterBody2D = arena.spawn_enemy("goblin", Vector2(780, 520))
	far_enemy.set_physics_process(false)
	var far_hp_before: int = far_enemy.health
	Input.action_press("attack")
	await tick(2)
	Input.action_release("attack")
	await tick(18)
	check(far_enemy.health == far_hp_before, "out-of-range X attack misses")
	clear_enemies(arena)

	# 2. Wrong-facing attack misses
	reset_player(player, Vector2(600, 520), 1.0)
	var behind_enemy: CharacterBody2D = arena.spawn_enemy("goblin", Vector2(545, 520))
	behind_enemy.set_physics_process(false)
	var behind_hp_before: int = behind_enemy.health
	Input.action_press("attack")
	await tick(2)
	Input.action_release("attack")
	await tick(18)
	check(behind_enemy.health == behind_hp_before, "wrong-facing attack misses")
	clear_enemies(arena)

	# 3. Out-of-depth Y attack misses
	reset_player(player, Vector2(600, 520), 1.0)
	var off_depth_enemy: CharacterBody2D = arena.spawn_enemy("goblin", Vector2(655, 580))
	off_depth_enemy.set_physics_process(false)
	var depth_hp_before: int = off_depth_enemy.health
	Input.action_press("attack")
	await tick(2)
	Input.action_release("attack")
	await tick(18)
	check(off_depth_enemy.health == depth_hp_before, "out-of-depth Y attack misses")
	clear_enemies(arena)

	# 4. Valid attack damages target once per swing, applies knockback, enforces cooldown and invulnerability
	reset_player(player, Vector2(600, 520), 1.0)
	var target_enemy: CharacterBody2D = arena.spawn_enemy("brute", Vector2(660, 525))
	target_enemy.attack_cooldown_timer = 10.0
	var start_x: float = target_enemy.position.x
	var start_hp: int = target_enemy.health
	var damage_events := [0]
	target_enemy.damaged.connect(func(_amount: int, _hp: int, _max_hp: int) -> void:
		damage_events[0] += 1
	)
	Input.action_press("attack")
	await tick(2)
	Input.action_release("attack")
	check(not player.try_attack(), "attack cooldown prevents immediate second swing")
	await tick(18)
	check(
		damage_events[0] == 1 and target_enemy.health == start_hp - player.ATTACK_DAMAGE,
		"valid swing damages target exactly once"
	)
	check(target_enemy.position.x > start_x + 4.0, "player swing knocks enemy back")

	# Invulnerability blocks immediate repeat damage
	target_enemy.invulnerability_timer = 0.25
	var blocked_repeat: bool = target_enemy.take_damage(10, 0.0)
	check(not blocked_repeat and target_enemy.health == start_hp - player.ATTACK_DAMAGE, "invulnerability window blocks repeat damage")
	await tick(25)
	check(player.can_attack(), "attack cooldown expires and allows attacking again")
	check(target_enemy.invulnerability_timer == 0.0, "enemy invulnerability window expires")
	clear_enemies(arena)

	# 5. Enemy approaches, telegraphs before striking, and damages player
	reset_player(player, Vector2(600, 520), 1.0)
	var attacker: CharacterBody2D = arena.spawn_enemy("goblin", Vector2(770, 545))
	var initial_dist: float = absf(attacker.position.x - player.position.x)
	var saw_approach := false
	var saw_telegraph := false
	var saw_attack_after_telegraph := false
	var damaged_during_telegraph := false
	var player_start_hp: int = player.health
	var player_start_x: float = player.position.x

	for _step in 240:
		await tick(1)
		if absf(attacker.position.x - player.position.x) < initial_dist - 20.0:
			saw_approach = true
		if attacker.state == attacker.State.TELEGRAPH:
			saw_telegraph = true
			if player.health < player_start_hp:
				damaged_during_telegraph = true
		if attacker.state == attacker.State.ATTACK and saw_telegraph:
			saw_attack_after_telegraph = true
		if player.health < player_start_hp:
			break

	check(saw_approach, "enemy approaches player")
	check(saw_telegraph and not damaged_during_telegraph, "enemy telegraphs before dealing damage")
	check(saw_attack_after_telegraph, "enemy transitions from telegraph to attack")
	await tick(3)
	check(
		player.health == player_start_hp - attacker.attack_damage
		and player.invulnerability_timer > 0.0
		and player.position.x < player_start_x,
		"enemy attack damages player with invulnerability and knockback"
	)

	# 6. Dead enemy cannot telegraph or damage player
	player.invulnerability_timer = 0.0
	var hp_after_hit: int = player.health
	attacker.position = Vector2(player.position.x + 50.0, player.position.y)
	attacker.take_damage(999, 0.0)
	check(attacker.is_dead and attacker.state == attacker.State.DEAD, "enemy transitions to dead at 0 health")
	check(not attacker.start_telegraph(), "dead enemy cannot start telegraph")
	await tick(75)
	check(player.health == hp_after_hit, "dead enemy deals no damage to player")
	clear_enemies(arena)

	# 7. Dead player cannot attack
	reset_player(player, Vector2(600, 520), 1.0)
	var dummy: CharacterBody2D = arena.spawn_enemy("goblin", Vector2(650, 520))
	dummy.set_physics_process(false)
	var dummy_hp: int = dummy.health
	player.take_damage(999, 0.0)
	check(player.is_dead and not player.can_attack() and not player.try_attack(), "dead player cannot attack")
	Input.action_press("attack")
	await tick(2)
	Input.action_release("attack")
	await tick(18)
	check(dummy.health == dummy_hp, "dead player attack input deals no damage")

	if failed == 0:
		print("TASK 3 CHECK PASSED")
	quit(0 if failed == 0 else 1)
