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
	var hud: CanvasLayer = arena.get_node("HUD")
	var feedback: Node2D = arena.get_node("HitFeedback")
	var camera: Camera2D = arena.get_node("Camera2D")

	check(hud != null and feedback != null, "HUD and HitFeedback nodes exist in main scene")
	check(hud.start_banner.visible and not hud.end_overlay.visible, "start instructions visible and end overlay hidden at start")
	check(hud.health_label.text == "HP  100 / 100", "initial health HUD displays full health")
	check(hud.orb_status_label.text == "ORBS  0 / 3", "initial orb HUD displays 0 / 3")

	# Player damage updates HUD, spawns feedback, and triggers modest camera shake
	player.take_damage(20, -100.0)
	await tick(2)
	check(hud.health_label.text == "HP  80 / 100", "health HUD updates when player takes damage")
	check(feedback.effects.size() >= 1, "hit feedback spawns on damage")
	check(arena.shake_timer > 0.0 and camera.offset != Vector2.ZERO, "modest camera shake activates via camera offset")
	await tick(20)
	check(camera.offset == Vector2.ZERO and arena.shake_timer == 0.0, "camera shake decays cleanly back to zero offset")

	# Trigger Zone 1 -> start banner dismisses, encounter indicator updates
	player.position = Vector2(700, 520)
	await tick(2)
	check(not hud.start_banner.visible, "start instructions dismiss once action starts")
	check("ZONE 1 / 3" in hud.encounter_title_label.text and "FOES: 3" in hud.encounter_detail_label.text, "encounter HUD shows active Zone 1 and remaining foes")

	# Player melee hit spawns hit feedback
	feedback.clear_effects()
	var foe: CharacterBody2D = arena.zone_enemies[0]
	player.facing = 1.0
	foe.position = player.position + Vector2(60, 0)
	foe.attack_cooldown_timer = 10.0
	Input.action_press("attack")
	await tick(2)
	Input.action_release("attack")
	await tick(10)
	check(feedback.effects.size() >= 1, "player melee hit spawns readable hit feedback")

	# Clear Zone 1 -> 3 orbs -> BEAST READY -> L -> BEAST FORM HUD
	for enemy in arena.zone_enemies:
		enemy.take_damage(999, 0.0)
	await tick(2)
	check("BEAST READY" in hud.orb_status_label.text and hud.advance_banner.visible, "HUD shows BEAST READY at 3 orbs and advance banner after clear")

	Input.action_press("transform")
	await tick(2)
	Input.action_release("transform")
	check(hud.beast_bar_bg.visible and "BEAST FORM" in hud.orb_status_label.text, "HUD displays active beast form timer bar")

	# Clear Zone 2 and enter Zone 3 -> Boss bar visible -> Victory overlay -> R restart restores HUD
	player.position = Vector2(1540, 520)
	await tick(2)
	for enemy in arena.zone_enemies:
		enemy.take_damage(999, 0.0)
	await tick(2)
	player.position = Vector2(2340, 520)
	await tick(2)
	check(hud.boss_panel.visible and "IRONJAW" in hud.boss_name_label.text, "boss health bar appears during final encounter")

	arena.boss_enemy.take_damage(999, 0.0)
	await tick(2)
	check(hud.end_overlay.visible and hud.end_title_label.text == "VICTORY" and not hud.boss_panel.visible, "victory overlay displays and boss bar hides on boss defeat")

	Input.action_press("restart")
	await tick(2)
	Input.action_release("restart")
	check(not hud.end_overlay.visible and hud.start_banner.visible and hud.health_label.text == "HP  100 / 100", "R restart restores HUD and start instructions")

	# Defeat overlay check
	player.take_damage(999, 0.0)
	await tick(2)
	check(hud.end_overlay.visible and hud.end_title_label.text == "DEFEATED", "defeat overlay displays on player death")

	if failed == 0:
		print("TASK 5 CHECK PASSED")
	quit(0 if failed == 0 else 1)
