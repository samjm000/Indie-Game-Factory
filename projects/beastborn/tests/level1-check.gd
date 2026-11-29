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
	await tick(3)
	await RenderingServer.frame_post_draw
	var out_path := "res://reports/" + filename
	var err := root.get_texture().get_image().save_png(out_path)
	check(err == OK, "captured rendered screenshot: " + filename)


func run() -> void:
	check(ProjectSettings.get_setting("application/config/name") == "Beastborne", "project title is Beastborne")
	for action in ["move_left", "move_right", "move_up", "move_down", "attack", "jump", "restart", "confirm"]:
		check(InputMap.has_action(action), "input action configured: " + action)

	var arena := load("res://scenes/main.tscn").instantiate() as Node2D
	root.add_child(arena)
	await tick(3)

	var player: CharacterBody2D = arena.get_node("Actors/Player")
	var silhouette: Node2D = player.get_node("Silhouette")
	var shadow: Node2D = player.get_node("Shadow")
	var camera: Camera2D = arena.get_node("Camera2D")
	var hud: CanvasLayer = arena.get_node("HUD")
	var backdrop: Node2D = arena.get_node("CastleBackdrop")
	var feedback: Node2D = arena.get_node("HitFeedback")

	check(backdrop != null and arena.get_node("Actors").y_sort_enabled and camera.is_current(), "castle backdrop, feet Y-sorting, and active camera ready")

	# --- 1. Start Screen (TITLE) -> Intro (INTRO) -> Gameplay (PLAYING) ---
	check(arena.game_state == arena.GameState.TITLE and hud.title_overlay.visible, "starts on TITLE screen")
	await capture_report("level1-01-title.png")

	var start_pos := player.position
	Input.action_press("move_right")
	await tick(4)
	Input.action_release("move_right")
	check(player.position == start_pos, "player stays paused during TITLE")

	Input.action_press("confirm")
	await tick(2)
	Input.action_release("confirm")
	check(arena.game_state == arena.GameState.INTRO and hud.intro_overlay.visible, "confirm enters Drunken Master INTRO")
	await capture_report("level1-02-intro.png")

	Input.action_press("confirm")
	await tick(2)
	Input.action_release("confirm")
	check(arena.game_state == arena.GameState.PLAYING and hud.gameplay_hud.visible, "confirm enters playable Level 1")

	# --- 2. Movement, Depth Bounds, Visual Jump & Ability Boundary ---
	check(not player.beast_form_unlocked and not player.try_transform(), "Beast Form stays locked in Level 1")

	player.position = Vector2(520.0, 520.0)
	Input.action_press("move_left")
	Input.action_press("move_up")
	await tick(3)
	check(is_equal_approx(player.velocity.length(), player.SPEED) and player.facing == -1.0, "normalized diagonal movement and facing")
	Input.action_release("move_left")
	Input.action_release("move_up")

	player.position = Vector2(520.0, 424.0)
	await tick(1)
	Input.action_press("move_up")
	Input.action_press("jump")
	await tick(4)
	check(is_equal_approx(player.position.y, 420.0) and silhouette.position.y < 0.0 and shadow.global_position == player.global_position, "depth bound and separate visual jump height")
	Input.action_release("jump")
	await tick(55)
	Input.action_release("move_up")
	check(silhouette.position.y == 0.0 and player.jump_height == 0.0, "jump lands cleanly on flagstones")

	# --- 3. Combat vs Undead Guard & Night Bat ---
	var guard: CharacterBody2D = arena.level_enemies[0]
	var bat: CharacterBody2D = arena.level_enemies[1]
	check(guard.variant == "undead_guard" and bat.variant == "bat" and bat.is_flying, "Undead Guard and flying Night Bat spawned")

	# Stage clean castle combat frame near the glowing Iron Key
	player.position = Vector2(1290.0, 525.0)
	player.facing = 1.0
	guard.position = Vector2(1365.0, 525.0)
	guard.facing = -1.0
	guard.attack_cooldown_timer = 10.0
	bat.position = Vector2(1425.0, 480.0)
	bat.attack_cooldown_timer = 10.0
	await tick(3)

	var guard_hp_before: int = guard.health
	Input.action_press("attack")
	await tick(4)
	Input.action_release("attack")
	await capture_report("level1-03-castle-combat.png")
	await tick(14)
	check(guard.health < guard_hp_before and feedback.effects.size() > 0, "player sword damages Undead Guard with hit feedback")

	# Guard telegraphs and damages player
	guard.position = Vector2(player.position.x + 64.0, player.position.y)
	guard.facing = -1.0
	guard.attack_cooldown_timer = 0.0
	var player_hp_before: int = player.health
	guard.start_telegraph()
	await tick(45)
	check(player.health < player_hp_before, "Undead Guard telegraphed melee damages player")

	# Defeat guard & bat
	guard.take_damage(200, 120.0)
	bat.take_damage(200, 120.0)
	await tick(2)
	check(guard.is_dead and bat.is_dead and arena.total_kills == 2, "defeating Undead Guard and Bat increments kills")

	# --- 4. Locked Exit Gate -> Key Pickup -> Escape Victory ---
	player.position = Vector2(1972.0, 525.0)
	await tick(3)
	check(arena.game_state == arena.GameState.PLAYING and hud.toast_panel.visible and hud.toast_label.text.contains("LOCKED"), "locked Exit Gate blocks escape without key and shows toast")

	# Collect Iron Gate Key
	player.position = arena.castle_key.position
	await tick(3)
	check(arena.has_key and not arena.castle_key.visible and arena.exit_gate.is_unlocked, "collecting Iron Gate Key unlocks Exit Gate")
	check(hud.key_status_label.text.contains("ACQUIRED"), "HUD reflects acquired key")

	# Approach open gate for visual capture before crossing trigger
	player.position = Vector2(1900.0, 525.0)
	player.facing = 1.0
	await tick(30)
	await capture_report("level1-04-exit-gate-open.png")

	# Step through unlocked Exit Gate -> VICTORY
	player.position = Vector2(1985.0, 525.0)
	await tick(3)
	check(arena.game_state == arena.GameState.VICTORY and hud.end_overlay.visible and hud.end_title_label.text == "ESCAPED THE CASTLE!", "reaching unlocked Exit Gate triggers Escape VICTORY")
	await capture_report("level1-05-victory.png")

	# --- 5. Instant Restart from Victory -> Defeat at 0 HP -> Instant Restart ---
	Input.action_press("restart")
	await tick(2)
	Input.action_release("restart")
	check(arena.game_state == arena.GameState.PLAYING and not arena.has_key and player.health == player.max_health, "R restarts cleanly from VICTORY")
	check(arena.castle_key.visible and not arena.exit_gate.is_unlocked and arena.get_active_enemies_remaining() == 3, "restart resets key, gate, and all 3 castle enemies")

	player.take_damage(player.max_health, -120.0)
	await tick(3)
	check(player.is_dead and arena.game_state == arena.GameState.DEFEAT and hud.end_title_label.text == "FALLEN IN THE DARK", "0 HP triggers DEFEAT overlay")

	Input.action_press("confirm")
	await tick(2)
	Input.action_release("confirm")
	check(arena.game_state == arena.GameState.PLAYING and not player.is_dead and player.health == player.max_health, "ENTER restarts cleanly from DEFEAT")

	if failed == 0:
		print("LEVEL 1 CHECK PASSED")
	else:
		printerr("LEVEL 1 CHECK FAILED: ", failed)
	quit(1 if failed > 0 else 0)
