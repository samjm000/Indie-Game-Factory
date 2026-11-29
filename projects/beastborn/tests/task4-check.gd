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


func run() -> void:
	var arena := load("res://scenes/main.tscn").instantiate() as Node2D
	root.add_child(arena)
	await tick(2)

	var player: CharacterBody2D = arena.get_node("Actors/Player")
	var beast_overlay: Node2D = player.get_node("Silhouette/BeastOverlay")

	# Input bindings for L and R
	var transform_keys: Array[int] = []
	for event in InputMap.action_get_events("transform"):
		transform_keys.append(event.physical_keycode)
	var restart_keys: Array[int] = []
	for event in InputMap.action_get_events("restart"):
		restart_keys.append(event.physical_keycode)
	check(transform_keys == [KEY_L] and restart_keys == [KEY_R], "transform (L) and restart (R) inputs mapped")

	# Cannot transform at start with 0 orbs
	check(player.orbs == 0 and not player.try_transform() and not player.is_beast_mode, "cannot transform without 3 orbs")

	# Trigger Zone 1
	player.position = Vector2(700, 520)
	await tick(2)
	check(arena.zone_active and arena.is_gate_locked() and arena.current_zone_index == 0, "Zone 1 triggers and locks forward gate")
	check(arena.get_active_enemies_remaining() == 3, "Zone 1 spawns 3 enemies")

	# Verify player cannot escape past locked Zone 1 gate
	player.position = Vector2(1135, 520)
	Input.action_press("move_right")
	await tick(6)
	Input.action_release("move_right")
	check(is_equal_approx(player.position.x, 1140.0), "locked gate blocks forward movement during Zone 1")

	# Defeat all Zone 1 enemies and verify orb gain + gate unlock
	for enemy in arena.zone_enemies:
		enemy.take_damage(999, 0.0)
	await tick(2)
	check(not arena.zone_active and not arena.is_gate_locked() and arena.current_zone_index == 1, "Zone 1 unlocks gate after all enemies die")
	check(player.orbs == 3, "3 kills award 3 orbs")

	# Player can now walk past old Zone 1 gate
	player.position = Vector2(1135, 520)
	Input.action_press("move_right")
	await tick(6)
	Input.action_release("move_right")
	check(player.position.x > 1150.0, "player advances past unlocked Zone 1 gate")

	# Activate Beast Form with L
	var normal_damage: int = player.get_attack_damage()
	Input.action_press("transform")
	await tick(2)
	Input.action_release("transform")
	check(
		player.is_beast_mode
		and player.orbs == 0
		and player.beast_timer > 11.5
		and player.get_attack_damage() > normal_damage
		and beast_overlay.visible,
		"L activates 12s beast mode with boosted damage, distinct visual, and consumes orbs"
	)

	# Expire Beast Form and verify reactivation is blocked without fresh orbs
	player._update_timers(12.1)
	player._update_visuals()
	check(
		not player.is_beast_mode
		and player.beast_timer == 0.0
		and player.get_attack_damage() == normal_damage
		and not beast_overlay.visible,
		"beast mode expires after 12 seconds and restores normal damage and visual"
	)
	Input.action_press("transform")
	await tick(2)
	Input.action_release("transform")
	check(not player.is_beast_mode, "beast mode cannot reactivate without earning new orbs")

	# Trigger Zone 2 and clear it
	player.position = Vector2(1540, 520)
	await tick(2)
	check(arena.zone_active and arena.is_gate_locked() and arena.current_zone_index == 1, "Zone 2 triggers and locks forward gate")
	for enemy in arena.zone_enemies:
		enemy.take_damage(999, 0.0)
	await tick(2)
	check(not arena.zone_active and not arena.is_gate_locked() and arena.current_zone_index == 2, "Zone 2 clears and unlocks gate")
	check(player.orbs == 3 and player.can_transform(), "new kills earn 3 orbs again for reactivation")

	# Trigger Zone 3 (Boss zone)
	player.position = Vector2(2340, 520)
	await tick(2)
	check(arena.zone_active and arena.is_gate_locked() and arena.boss_enemy != null, "Zone 3 triggers, locks gate, and spawns boss")
	var brute_stats: Dictionary = arena.boss_enemy.VARIANT_STATS["brute"]
	check(
		arena.boss_enemy.max_health > brute_stats["max_health"]
		and arena.boss_enemy.telegraph_duration > brute_stats["telegraph_duration"],
		"boss has greater health and slower telegraph than brute"
	)

	# Defeat Boss -> Victory
	arena.boss_enemy.take_damage(999, 0.0)
	await tick(2)
	check(arena.game_state == arena.GameState.VICTORY and not arena.is_gate_locked(), "boss defeat triggers victory and unlocks gate")

	# Restart from Victory using R
	Input.action_press("restart")
	await tick(2)
	Input.action_release("restart")
	check(
		arena.game_state == arena.GameState.PLAYING
		and arena.current_zone_index == 0
		and not arena.zone_active
		and player.position.is_equal_approx(arena.PLAYER_SPAWN)
		and player.health == player.max_health
		and player.orbs == 0
		and not player.is_beast_mode
		and get_nodes_in_group("enemies").is_empty(),
		"R cleanly restarts from victory to fresh run"
	)

	# Player death -> Defeat -> Restart using R
	player.take_damage(999, 0.0)
	await tick(2)
	check(arena.game_state == arena.GameState.DEFEAT and player.is_dead, "player death triggers defeat")
	Input.action_press("restart")
	await tick(2)
	Input.action_release("restart")
	check(
		arena.game_state == arena.GameState.PLAYING
		and not player.is_dead
		and player.health == player.max_health
		and player.position.is_equal_approx(arena.PLAYER_SPAWN),
		"R cleanly restarts from defeat to fresh run"
	)

	if failed == 0:
		print("TASK 4 CHECK PASSED")
	quit(0 if failed == 0 else 1)
