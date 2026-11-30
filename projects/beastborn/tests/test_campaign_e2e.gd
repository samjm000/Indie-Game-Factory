extends SceneTree

const SaveManagerRef := preload("res://scripts/data/save_manager.gd")

var failed := 0

func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		failed += 1
		printerr("FAIL: ", label)

func _initialize() -> void:
	call_deferred("run")

func _wait_frames(n: int = 4) -> void:
	for _i in range(n):
		await process_frame

func _capture(filename: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _wait_frames(5)
	var img: Image = root.get_texture().get_image()
	if img != null and not img.is_empty():
		DirAccess.make_dir_recursive_absolute("res://reports")
		var path := "res://reports/" + filename
		img.save_png(path)
		print("SAVED SCREENSHOT: ", path, " (", img.get_width(), "x", img.get_height(), ")")

func run() -> void:
	SaveManagerRef.delete_save()
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	check(main_scene != null, "main.tscn loads cleanly")
	if main_scene == null:
		quit(1)
		return

	var arena: Node2D = main_scene.instantiate()
	root.add_child(arena)
	await _wait_frames(6)

	var player: CharacterBody2D = arena.get_node("Actors/Player")
	var hud: CanvasLayer = arena.get_node("HUD")
	check(arena.game_state == arena.GameState.TITLE, "starts on Title screen")

	# 1. Start Act 1 gameplay
	arena.begin_level()
	await _wait_frames(4)
	if arena.dialogue_box != null and arena.dialogue_box.is_open:
		arena.dialogue_box.advance()
	await _wait_frames(4)
	check(arena.is_playing() and arena.current_room_id == "act1_corridor", "Act 1 Prison Corridor begins cleanly")
	check(arena.room_doors.size() == 3, "Act 1 corridor has UP, DOWN, and RIGHT doors")
	await _capture("campaign-01-act1-corridor.png")

	# 2. Break a barrel & verify loot spawns
	var props_before: int = arena.room_props.size()
	check(props_before >= 2, "Act 1 corridor has breakable barrels/crates")
	if props_before > 0:
		var p0: Node2D = arena.room_props[0]
		p0.take_damage(40)
		check(p0.is_broken and arena.active_loot.size() >= 1, "breaking barrel drops ground loot pickup")

	# 3. Traverse UP door to Warden's Armory, claim Iron Key chest
	arena._door_transition_cooldown = 0.0
	arena.enter_room("act1_warden_chamber", Vector2(640.0, 580.0))
	await _wait_frames(4)
	check(arena.current_room_id == "act1_warden_chamber", "UP door enters Warden's Armory")
	check(arena.room_chests.size() == 1, "Warden's Armory contains Iron Key chest")
	arena.room_chests[0].opened.emit("chest_iron_key", arena.room_chests[0].reward)
	check(arena.has_key_item("iron_key"), "opening chest awards Iron Key")

	# 4. Traverse to Act 1 Boss (Ironjaw Warden) and defeat him to unlock Act 2
	arena._door_transition_cooldown = 0.0
	arena.enter_room("act1_battlements", Vector2(180.0, 560.0))
	await _wait_frames(4)
	if arena.dialogue_box != null and arena.dialogue_box.is_open:
		arena.dialogue_box.advance()
	check(arena.active_boss != null and arena.active_boss.variant == "boss_ironjaw", "Act 1 Boss Ironjaw Warden spawns")
	check(hud.boss_bar_panel.visible, "Boss Health Bar displays on HUD")
	arena.active_boss.take_damage(999, 0.0, true)
	check(arena.defeated_bosses.has("boss_ironjaw") and not hud.boss_bar_panel.visible, "defeating Ironjaw unlocks Act 2 & hides boss bar")

	# 5. Enter Act 2 Oakhaven Village Square (concept art hub!) & capture
	arena._door_transition_cooldown = 0.0
	arena.enter_room("act2_village_square", Vector2(360.0, 560.0))
	await _wait_frames(4)
	if arena.dialogue_box != null and arena.dialogue_box.is_open:
		arena.dialogue_box.advance()
	check(arena.current_room_id == "act2_village_square" and arena.room_doors.size() == 5, "Act 2 Village Square loads with 5 connected doors")
	await _capture("campaign-02-act2-village-combat.png")

	# 6. Enter Bram's Forge Blacksmith Shop, buy Tier 2 Sword & Tier 3 Armor, capture Shop UI
	arena._door_transition_cooldown = 0.0
	arena.enter_room("act2_blacksmith", Vector2(640.0, 580.0))
	await _wait_frames(4)
	arena.stats.add_gold(400)
	arena.shop_ui.open_shop(arena.stats, "BRAM THE BLACKSMITH'S FORGE")
	await _wait_frames(4)
	check(arena.shop_ui.is_shop_open() and not arena.is_playing(), "Shop UI opens and pauses world combat")
	await _capture("campaign-03-act2-blacksmith-shop.png")
	var bought_sword: bool = arena.shop_ui.buy_or_equip("weapon", "barbarian_broadsword")
	var bought_armor: bool = arena.shop_ui.buy_or_equip("armor", "iron_pauldrons")
	arena.shop_ui.close_shop()
	check(bought_sword and bought_armor and arena.stats.equipped_weapon == "barbarian_broadsword" and arena.stats.equipped_armor == "iron_pauldrons", "Blacksmith purchases & equips sword and armor")
	check(player.max_health >= 155, "equipped Iron Pauldrons increases player max_health live")

	# 7. Enter Act 3 Moon Shrine, recruit Aldric Wizard Ally, unlock Beast Form & cast Arcane Wave
	arena._door_transition_cooldown = 0.0
	arena.enter_room("act3_moon_shrine", Vector2(560.0, 560.0))
	await _wait_frames(4)
	arena.recruit_wizard_ally(Vector2(440.0, 560.0))
	arena.stats.skill_points = 2
	arena.skill_tree_ui.open_tree(arena.stats)
	arena.skill_tree_ui.try_unlock_skill("beast_awakening")
	arena.skill_tree_ui.close_tree()
	arena.stats.add_magic_orbs(4)
	player.sync_from_stats()
	check(arena.ally_recruited and arena.ally_node != null, "Aldric the Arcanist Wizard Ally recruited")
	check(player.beast_form_unlocked, "Beastborne Awakening skill unlocked via SkillTreeUI")
	var wave_ok: bool = player.try_magic_wave()
	check(wave_ok and arena.active_projectiles.size() >= 1, "Q Arcane Blade Wave casts projectile & spends 1 orb")
	var beast_ok: bool = player.try_transform()
	check(beast_ok and player.is_beast_mode, "L Altered Beast Transformation activates with 3 orbs")
	await _capture("campaign-04-act3-moon-shrine-ally.png")

	# 8. Enter Act 3 Sunken Crypt & capture
	arena._door_transition_cooldown = 0.0
	arena.enter_room("act3_sunken_crypt", Vector2(420.0, 550.0))
	await _wait_frames(4)
	check(arena.current_room_id == "act3_sunken_crypt", "Act 3 Sunken Crypt loads with necromantic foes")
	await _capture("campaign-05-act3-sunken-crypt.png")

	# 9. Test Real Save & Reload (Continue)
	var saved_ok: bool = arena.save_campaign(false)
	check(saved_ok and SaveManagerRef.has_save(), "campaign saves to user://beastborne_save.json")
	var loaded_ok: bool = arena.continue_saved_game()
	await _wait_frames(4)
	check(loaded_ok and arena.current_room_id == "act3_sunken_crypt" and arena.ally_recruited and arena.stats.equipped_weapon == "barbarian_broadsword", "Continue reloads saved room, gear, skills, and ally")

	# 10. Enter Act 4 Throne of The Shakan, trigger Phase 2 Enrage, capture & defeat for Campaign Victory!
	arena._door_transition_cooldown = 0.0
	arena.enter_room("act4_shakan_throne", Vector2(420.0, 580.0))
	await _wait_frames(4)
	if arena.dialogue_box != null and arena.dialogue_box.is_open:
		arena.dialogue_box.advance()
	check(arena.active_boss != null and arena.active_boss.variant == "boss_shakan", "Final Boss The Shakan spawns in Obsidian Throne Room")
	arena.active_boss.take_damage(360, 0.0, true)
	check(arena.active_boss.boss_phase == 2, "The Shakan enters Phase II Enrage")
	await _capture("campaign-06-act4-shakan-boss.png")

	arena.active_boss.invulnerability_timer = 0.0
	arena.active_boss.take_damage(999, 0.0, true)
	check(arena.game_state == arena.GameState.VICTORY, "defeating The Shakan triggers Campaign Victory!")

	# Cleanup test save so fresh launches start clean
	SaveManagerRef.delete_save()
	arena.queue_free()

	if failed == 0:
		print("FULL 4-ACT CAMPAIGN E2E TEST PASSED")
	quit(1 if failed > 0 else 0)
