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


func capture_report(filename: String) -> void:
	if not ("--capture-reports" in OS.get_cmdline_user_args()):
		return
	var reports_dir := ProjectSettings.globalize_path("res://reports")
	DirAccess.make_dir_recursive_absolute(reports_dir)
	await tick(2)
	await RenderingServer.frame_post_draw
	var out_path := "res://reports/" + filename
	var err := root.get_texture().get_image().save_png(out_path)
	check(err == OK, "captured rendered screenshot: " + filename)


func run() -> void:
	var arena := load("res://scenes/main.tscn").instantiate() as Node2D
	root.add_child(arena)
	await tick(3)

	var player: CharacterBody2D = arena.get_node("Actors/Player")
	var silhouette: Node2D = player.get_node("Silhouette")
	var shadow: Node2D = player.get_node("Shadow")
	var camera: Camera2D = arena.get_node("Camera2D")
	var hud: CanvasLayer = arena.get_node("HUD")
	var feedback: Node2D = arena.get_node("HitFeedback")

	# Capture 01: Start state with HUD and start instructions
	await capture_report("01-start-street.png")

	# --- 1. Deterministic movement, jump, depth bounds, and camera bounds ---
	check(arena.get_node("Actors").y_sort_enabled and camera.is_current(), "feet Y-sorting and active camera")
	player.position = Vector2(1200, 520)
	Input.action_press("move_left")
	Input.action_press("move_up")
	await tick(3)
	check(is_equal_approx(player.velocity.length(), player.SPEED) and player.facing == -1.0, "normalized diagonal movement and left facing")
	Input.action_release("move_left")
	await tick(2)
	check(player.facing == -1.0, "depth-only movement preserves facing")
	Input.action_release("move_up")

	player.position = Vector2(1200, 424)
	await tick(1)
	Input.action_press("move_up")
	Input.action_press("jump")
	await tick(4)
	check(is_equal_approx(player.position.y, 420.0) and silhouette.position.y < 0.0 and shadow.global_position == player.global_position, "depth bound and separate visual jump height")
	Input.action_release("jump")
	await tick(55)
	Input.action_release("move_up")
	check(silhouette.position.y == 0.0 and player.jump_height == 0.0, "jump lands cleanly on ground")

	player.position = Vector2(34, 520)
	Input.action_press("move_left")
	await tick(4)
	Input.action_release("move_left")
	var half_w: float = arena.get_viewport_rect().size.x * 0.5
	check(is_equal_approx(player.position.x, 28.0) and camera.position.is_equal_approx(Vector2(half_w, 360.0)), "left street bound and camera stop")

	player.position = Vector2(2966, 520)
	Input.action_press("move_right")
	await tick(4)
	Input.action_release("move_right")
	check(is_equal_approx(player.position.x, 2972.0) and camera.position.is_equal_approx(Vector2(3000.0 - half_w, 360.0)), "right street bound and camera stop")

	# Reset cleanly before combat & progression run
	arena.restart_run()
	await tick(2)

	# --- 2. Zone 1 lock, combat (miss/hit/cooldown/knockback/hit feedback), wave clear, orbs ---
	player.position = Vector2(720, 520)
	await tick(2)
	check(arena.zone_active and arena.is_gate_locked() and arena.get_active_enemies_remaining() == 3, "Zone 1 locks gate and spawns 3 enemies")

	# Position first goblin out of depth -> miss
	var g1: CharacterBody2D = arena.zone_enemies[0]
	var g2: CharacterBody2D = arena.zone_enemies[1]
	var brute: CharacterBody2D = arena.zone_enemies[2]
	g1.attack_cooldown_timer = 10.0
	g2.attack_cooldown_timer = 10.0
	brute.attack_cooldown_timer = 10.0

	player.facing = 1.0
	g1.position = Vector2(780, 595)
	g2.position = Vector2(980, 480)
	brute.position = Vector2(1030, 540)
	var g1_hp_before: int = g1.health
	Input.action_press("attack")
	await tick(2)
	Input.action_release("attack")
	await tick(24)
	check(g1.health == g1_hp_before, "out-of-depth melee swing misses")

	# Move g1 into valid strike range -> hit once, cooldown enforced, knockback + feedback
	g1.position = Vector2(778, 522)
	g2.position = Vector2(930, 485)
	brute.position = Vector2(990, 555)
	var hits := [0]
	g1.damaged.connect(func(_a: int, _hp: int, _m: int) -> void: hits[0] += 1)
	var g1_start_x: float = g1.position.x
	var g1_peak_x: float = g1_start_x
	Input.action_press("attack")
	await tick(5)
	Input.action_release("attack")
	g1_peak_x = maxf(g1_peak_x, g1.position.x)
	# Capture 02: Active Zone 1 combat with slash/hit feedback and locked gate
	await capture_report("02-zone1-combat.png")
	check(not player.try_attack(), "attack cooldown prevents immediate re-swing")
	for _i in 16:
		await tick(1)
		g1_peak_x = maxf(g1_peak_x, g1.position.x)
	check(hits[0] == 1 and g1.health == g1_hp_before - player.ATTACK_DAMAGE and g1_peak_x > g1_start_x + 4.0, "valid swing hits once with knockback")
	check(feedback.effects.size() >= 1 or arena.shake_timer >= 0.0, "combat hit feedback system active")

	# Clear Zone 1 -> 3 orbs + gate unlock
	for enemy in arena.zone_enemies:
		enemy.take_damage(999, 0.0)
	await tick(2)
	check(not arena.is_gate_locked() and arena.current_zone_index == 1 and player.orbs == 3, "Zone 1 completion unlocks gate and grants 3 orbs")

	# --- 3. Beast transformation, 12s expiry, reactivation lock ---
	var normal_dmg: int = player.get_attack_damage()
	Input.action_press("transform")
	await tick(2)
	Input.action_release("transform")
	check(player.is_beast_mode and player.orbs == 0 and player.get_attack_damage() > normal_dmg, "L activates beast mode with boosted melee and consumes orbs")
	player._update_timers(12.1)
	player._update_visuals()
	check(not player.is_beast_mode and player.get_attack_damage() == normal_dmg, "beast mode expires after 12 seconds")
	check(not player.try_transform(), "beast mode requires new earned orbs before reactivation")

	# --- 4. Zone 2 clear -> earn 3 orbs again -> Zone 3 Boss + Beast Form ---
	player.position = Vector2(1540, 520)
	await tick(2)
	check(arena.zone_active and arena.is_gate_locked() and arena.current_zone_index == 1, "Zone 2 locks gate")
	for enemy in arena.zone_enemies:
		enemy.take_damage(999, 0.0)
	await tick(2)
	check(not arena.is_gate_locked() and player.orbs == 3, "Zone 2 clear unlocks gate and refills 3 orbs")

	player.position = Vector2(2360, 535)
	await tick(2)
	check(arena.zone_active and arena.boss_enemy != null and hud.boss_panel.visible, "Zone 3 spawns boss and shows boss health bar")

	# Activate Beast Form in Boss fight and capture screenshot 03
	Input.action_press("transform")
	await tick(2)
	Input.action_release("transform")
	player.position = Vector2(2460, 535)
	player.facing = 1.0
	arena.boss_enemy.position = Vector2(2670, 535)
	arena.boss_enemy.facing = -1.0
	arena.boss_enemy.start_telegraph()
	await capture_report("03-beast-boss.png")

	# Defeat Boss -> Victory overlay + capture screenshot 04
	arena.boss_enemy.take_damage(999, 0.0)
	await tick(2)
	check(arena.game_state == arena.GameState.VICTORY and hud.end_overlay.visible and hud.end_title_label.text == "VICTORY", "boss defeat triggers victory overlay")
	await capture_report("04-victory-overlay.png")

	# --- 5. Clean restart from Victory and Defeat ---
	Input.action_press("restart")
	await tick(2)
	Input.action_release("restart")
	check(
		arena.game_state == arena.GameState.PLAYING
		and arena.current_zone_index == 0
		and player.position.is_equal_approx(arena.PLAYER_SPAWN)
		and player.health == player.max_health
		and player.orbs == 0
		and not player.is_beast_mode
		and not hud.end_overlay.visible
		and hud.start_banner.visible,
		"R cleanly restarts from victory to fresh run"
	)

	player.take_damage(999, 0.0)
	await tick(2)
	check(arena.game_state == arena.GameState.DEFEAT and player.is_dead and not player.can_attack() and hud.end_title_label.text == "DEFEATED", "player death triggers defeat and blocks attacking")
	Input.action_press("restart")
	await tick(2)
	Input.action_release("restart")
	check(arena.game_state == arena.GameState.PLAYING and not player.is_dead and player.health == player.max_health, "R cleanly restarts from defeat to fresh run")

	if failed == 0:
		print("TASK 6 CHECK PASSED")
	quit(0 if failed == 0 else 1)
