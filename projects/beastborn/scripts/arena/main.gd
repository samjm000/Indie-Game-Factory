extends Node2D

signal game_state_changed(new_state: int)
signal key_state_changed(has_key: bool)
signal gate_locked_feedback(message: String)
signal level_stats_changed(kills: int, total_enemies: int)
signal room_changed(room_id: String, room_title: String)

enum GameState {
	TITLE,
	INTRO,
	PLAYING,
	VICTORY,
	DEFEAT,
}

const Player := preload("res://scripts/player.gd")
const WorldData := preload("res://scripts/maps/world_campaign_data.gd")
const WalkMapScript := preload("res://scripts/world/walk_map.gd")
const PlayerStatsScript := preload("res://scripts/data/player_stats.gd")
const SaveManagerRef := preload("res://scripts/data/save_manager.gd")
const EnemyScene := preload("res://scenes/enemy.tscn")
const CastleDoorScript := preload("res://scripts/castle_door.gd")
const DestructiblePropScript := preload("res://scripts/world/destructible_prop.gd")
const LootPickupScript := preload("res://scripts/world/loot_pickup.gd")
const TreasureChestScript := preload("res://scripts/world/treasure_chest.gd")
const WorldNpcScript := preload("res://scripts/world/world_npc.gd")
const ProjectileScript := preload("res://scripts/combat/projectile.gd")
const AllyCompanionScript := preload("res://scripts/allies/ally_companion.gd")
const ShopUiScript := preload("res://scripts/ui/shop_ui.gd")
const SkillTreeUiScript := preload("res://scripts/ui/skill_tree_ui.gd")
const DialogueBoxScript := preload("res://scripts/ui/dialogue_box.gd")
const PauseMenuScript := preload("res://scripts/ui/pause_menu.gd")
const SfxManagerScript := preload("res://scripts/sfx_manager.gd")

const CAMERA_HEIGHT := 360.0

var game_state: GameState = GameState.TITLE
var current_room_id: String = WorldData.START_ROOM_ID
var current_room_width: float = 1880.0
var walk_map: RefCounted = null
var stats: RefCounted = null

var has_key := false
var collected_keys: Array[String] = []
var opened_chests: Array[String] = []
var defeated_bosses: Array[String] = []
var seen_dialogues: Array[String] = []
var ally_recruited := false
var total_kills := 0
var _slain_room_spawns: Dictionary = {}

var level_enemies: Array[CharacterBody2D] = []
var active_boss: CharacterBody2D = null
var room_doors: Array[Node2D] = []
var room_props: Array[Node2D] = []
var room_chests: Array[Node2D] = []
var room_npcs: Array[Node2D] = []
var active_projectiles: Array[Node2D] = []
var active_loot: Array[Node2D] = []
var ally_node: Node2D = null

var sfx: Node = null
var shop_ui: CanvasLayer = null
var skill_tree_ui: CanvasLayer = null
var dialogue_box: CanvasLayer = null
var pause_menu: CanvasLayer = null

var shake_timer := 0.0
var shake_duration := 0.0
var shake_strength := 0.0
var _shake_phase := 0.0
var _locked_feedback_cooldown := 0.0
var _door_transition_cooldown := 0.0
var _fade_alpha := 0.0
var _fade_rect: ColorRect = null

@onready var actors: Node2D = $Actors
@onready var player: Player = $Actors/Player
@onready var camera: Camera2D = $Camera2D
@onready var backdrop: Node2D = get_node_or_null("CastleBackdrop")
@onready var hit_feedback: Node2D = get_node_or_null("HitFeedback")
@onready var hud: CanvasLayer = get_node_or_null("HUD")


func _ready() -> void:
	stats = PlayerStatsScript.new()
	stats.add_magic_orbs(1)
	player.stats = stats

	if not player.died.is_connected(_on_player_died):
		player.died.connect(_on_player_died)
	if not player.combo_attack_started.is_connected(_on_player_combo_attack_started):
		player.combo_attack_started.connect(_on_player_combo_attack_started)
	if not player.attack_impact.is_connected(_on_player_attack_impact):
		player.attack_impact.connect(_on_player_attack_impact)
	if not player.attack_hit.is_connected(_on_player_attack_hit):
		player.attack_hit.connect(_on_player_attack_hit)
	if not player.damaged.is_connected(_on_player_damaged):
		player.damaged.connect(_on_player_damaged)
	if not player.jumped.is_connected(_on_player_jumped):
		player.jumped.connect(_on_player_jumped)
	if not player.landed.is_connected(_on_player_landed):
		player.landed.connect(_on_player_landed)
	if not player.footstep.is_connected(_on_player_footstep):
		player.footstep.connect(_on_player_footstep)
	if not player.beast_mode_changed.is_connected(_on_player_beast_mode_changed):
		player.beast_mode_changed.connect(_on_player_beast_mode_changed)
	if player.has_signal("magic_wave_cast") and not player.magic_wave_cast.is_connected(_on_player_magic_wave_cast):
		player.magic_wave_cast.connect(_on_player_magic_wave_cast)
	if player.has_signal("apple_consumed") and not player.apple_consumed.is_connected(_on_player_apple_consumed):
		player.apple_consumed.connect(_on_player_apple_consumed)
	if player.has_signal("breakable_hit") and not player.breakable_hit.is_connected(_on_breakable_hit):
		player.breakable_hit.connect(_on_breakable_hit)

	_ensure_sfx()
	_ensure_fade_layer()
	_ensure_modals()
	player.sync_from_stats()

	var start_cfg: Dictionary = WorldData.get_room(WorldData.START_ROOM_ID)
	_load_room(WorldData.START_ROOM_ID, start_cfg["default_spawn"], false, false)

	if hud != null and hud.has_method("bind"):
		hud.bind(self, player)

	_set_game_state(GameState.TITLE, true)
	_refresh_hud_stats()
	_update_camera()


func _physics_process(delta: float) -> void:
	if _locked_feedback_cooldown > 0.0:
		_locked_feedback_cooldown = maxf(_locked_feedback_cooldown - delta, 0.0)
	if _door_transition_cooldown > 0.0:
		_door_transition_cooldown = maxf(_door_transition_cooldown - delta, 0.0)

	match game_state:
		GameState.TITLE:
			pass
		GameState.INTRO:
			if Input.is_action_just_pressed("confirm"):
				begin_level()
		GameState.VICTORY, GameState.DEFEAT:
			if Input.is_action_just_pressed("restart") or Input.is_action_just_pressed("confirm"):
				restart_run()
		GameState.PLAYING:
			if Input.is_action_just_pressed("pause"):
				_handle_pause_hotkey()
			elif Input.is_action_just_pressed("skill_tree") and not _is_other_modal_open("skill_tree"):
				_toggle_skill_tree()


func _process(delta: float) -> void:
	_update_camera()
	_update_camera_shake(delta)
	if _fade_alpha > 0.0:
		_fade_alpha = maxf(_fade_alpha - delta * 3.8, 0.0)
		if _fade_rect != null:
			_fade_rect.color = Color(0.02, 0.015, 0.04, _fade_alpha)
			_fade_rect.visible = _fade_alpha > 0.01


func is_playing() -> bool:
	return game_state == GameState.PLAYING and not is_any_modal_open()


func _modal_is_open(m: CanvasLayer) -> bool:
	if m == null or not is_instance_valid(m):
		return false
	if m.has_method("is_shop_open"):
		return bool(m.is_shop_open())
	if m.has_method("is_tree_open"):
		return bool(m.is_tree_open())
	if m.has_method("is_dialogue_open"):
		return bool(m.is_dialogue_open())
	if m.has_method("is_pause_open"):
		return bool(m.is_pause_open())
	return m.get("is_open") == true


func is_any_modal_open() -> bool:
	return _modal_is_open(shop_ui) or _modal_is_open(skill_tree_ui) or _modal_is_open(dialogue_box) or _modal_is_open(pause_menu)


func _is_other_modal_open(except_name: String) -> bool:
	if except_name != "shop" and _modal_is_open(shop_ui):
		return true
	if except_name != "skill_tree" and _modal_is_open(skill_tree_ui):
		return true
	if except_name != "dialogue" and _modal_is_open(dialogue_box):
		return true
	if except_name != "pause" and _modal_is_open(pause_menu):
		return true
	return false


func _handle_pause_hotkey() -> void:
	if _modal_is_open(shop_ui):
		shop_ui.close_shop()
		return
	if _modal_is_open(skill_tree_ui):
		skill_tree_ui.close_tree()
		return
	if _modal_is_open(dialogue_box):
		dialogue_box.advance()
		return
	if pause_menu != null:
		if _modal_is_open(pause_menu):
			pause_menu.close()
		else:
			var is_muted := bool(sfx.get("muted")) if sfx != null else false
			pause_menu.open(is_muted)


func _toggle_skill_tree() -> void:
	if skill_tree_ui == null:
		return
	if _modal_is_open(skill_tree_ui):
		skill_tree_ui.close_tree()
	else:
		skill_tree_ui.open_tree(stats)


func start_intro() -> void:
	if game_state != GameState.TITLE:
		return
	_play_sfx("ui_confirm", 0.98, 1.02)
	_set_game_state(GameState.INTRO)


func begin_level() -> void:
	if game_state != GameState.INTRO and game_state != GameState.TITLE:
		return
	_play_sfx("ui_confirm", 1.02, 1.06)
	_set_game_state(GameState.PLAYING)
	_refresh_hud_stats()
	_maybe_trigger_room_dialogue(current_room_id)


func continue_saved_game() -> bool:
	if not SaveManagerRef.has_save():
		begin_level()
		return false
	var data: Dictionary = SaveManagerRef.load_game()
	if data.is_empty():
		begin_level()
		return false

	_close_all_modals()
	stats = PlayerStatsScript.new()
	stats.load_from_save(data)
	player.stats = stats
	player.sync_from_stats()

	collected_keys.clear()
	for k: Variant in data.get("keys", []):
		collected_keys.append(String(k))
	has_key = collected_keys.has("iron_key")

	opened_chests.clear()
	for c: Variant in data.get("opened_chests", []):
		opened_chests.append(String(c))

	defeated_bosses.clear()
	for b: Variant in data.get("slain_bosses", []):
		defeated_bosses.append(String(b))

	ally_recruited = bool(data.get("ally_recruited", false))
	total_kills = int(data.get("total_kills", 0))
	_slain_room_spawns.clear()

	var target_room: String = String(data.get("room_id", WorldData.START_ROOM_ID))
	var cfg: Dictionary = WorldData.get_room(target_room)
	var pos_arr: Variant = data.get("player_pos", null)
	var spawn_x: float = float(pos_arr[0]) if (pos_arr is Array and (pos_arr as Array).size() >= 2) else float(cfg["default_spawn"].x)
	var spawn_y: float = float(pos_arr[1]) if (pos_arr is Array and (pos_arr as Array).size() >= 2) else float(cfg["default_spawn"].y)

	player.reset_for_new_run(Vector2(spawn_x, spawn_y), Rect2(0, 440, float(cfg["width"]), 220))
	player.stats = stats
	player.sync_from_stats()
	var saved_hp: int = int(data.get("hp", player.max_health))
	player.health = clampi(saved_hp, 1, player.max_health)
	player.health_changed.emit(player.health, player.max_health)

	_load_room(target_room, Vector2(spawn_x, spawn_y), false, false)
	_play_sfx("ui_confirm", 1.0, 1.05)
	_set_game_state(GameState.PLAYING, true)
	_refresh_hud_stats()
	_show_hud_banner("CAMPAIGN LOADED — " + String(cfg["name"]), true)
	return true


func save_campaign(announce: bool = false) -> bool:
	var payload: Dictionary = stats.to_save_patch()
	payload["room_id"] = current_room_id
	payload["player_pos"] = [player.position.x, player.position.y]
	payload["hp"] = player.health
	payload["max_hp"] = player.max_health
	payload["keys"] = collected_keys.duplicate()
	payload["opened_chests"] = opened_chests.duplicate()
	payload["slain_bosses"] = defeated_bosses.duplicate()
	payload["ally_recruited"] = ally_recruited
	payload["total_kills"] = total_kills
	var ok: bool = SaveManagerRef.save_game(payload)
	if ok and announce:
		_show_hud_banner("CAMPAIGN PROGRESS SAVED!", true)
	return ok


func restart_run() -> void:
	_close_all_modals()
	_clear_room_objects()

	stats = PlayerStatsScript.new()
	stats.add_magic_orbs(1)
	player.stats = stats
	has_key = false
	collected_keys.clear()
	opened_chests.clear()
	defeated_bosses.clear()
	seen_dialogues.clear()
	ally_recruited = false
	total_kills = 0
	_slain_room_spawns.clear()
	if ally_node != null and is_instance_valid(ally_node):
		ally_node.queue_free()
		ally_node = null

	_locked_feedback_cooldown = 0.0
	_door_transition_cooldown = 0.0
	_fade_alpha = 0.0
	if _fade_rect != null:
		_fade_rect.visible = false

	shake_timer = 0.0
	shake_duration = 0.0
	shake_strength = 0.0
	camera.offset = Vector2.ZERO

	if hit_feedback != null and hit_feedback.has_method("clear_effects"):
		hit_feedback.clear_effects()

	var start_cfg: Dictionary = WorldData.get_room(WorldData.START_ROOM_ID)
	var def_spawn: Vector2 = start_cfg["default_spawn"]
	player.reset_for_new_run(def_spawn, Rect2(70, 446, 1740, 208))
	player.stats = stats
	player.sync_from_stats()

	_load_room(WorldData.START_ROOM_ID, def_spawn, false, false)
	_set_game_state(GameState.PLAYING, true)
	if hud != null and hud.has_method("reset_hud"):
		hud.reset_hud()
	_refresh_hud_stats()
	_update_camera()


func enter_room(room_id: String, spawn_pos: Vector2) -> bool:
	if _door_transition_cooldown > 0.0:
		return false
	var rooms: Dictionary = WorldData.get_all_rooms()
	if not rooms.has(room_id):
		return false
	_door_transition_cooldown = 0.28
	_play_sfx("door_creak", 0.94, 1.06)
	_fade_alpha = 0.85
	if _fade_rect != null:
		_fade_rect.visible = true
		_fade_rect.color = Color(0.02, 0.015, 0.04, _fade_alpha)
	_load_room(room_id, spawn_pos, true, true)
	save_campaign(false)
	return true


func has_key_item(key_id: String) -> bool:
	if key_id.is_empty():
		return true
	return collected_keys.has(key_id)


func grant_key(key_id: String) -> void:
	if key_id.is_empty() or collected_keys.has(key_id):
		return
	collected_keys.append(key_id)
	if key_id == "iron_key":
		has_key = true
		key_state_changed.emit(true)
	_play_sfx("key_pickup", 1.0, 1.0)
	_play_sfx("gate_open", 0.98, 1.02, -3.5)
	_show_hud_banner("ACQUIRED " + key_id.replace("_", " ").to_upper() + "!", true)
	_refresh_hud_stats()
	save_campaign(false)


func clamp_to_walk_map(pt: Vector2) -> Vector2:
	if walk_map != null and walk_map.has_method("clamp_point"):
		return walk_map.clamp_point(pt)
	return pt


func clamp_world_point(pt: Vector2) -> Vector2:
	return clamp_to_walk_map(pt)


func add_camera_shake(strength: float, duration: float) -> void:
	shake_strength = maxf(shake_strength, strength)
	shake_duration = maxf(shake_duration, duration)
	shake_timer = maxf(shake_timer, duration)


func spawn_enemy(variant_name: String, spawn_pos: Vector2, spawn_id: String = "") -> CharacterBody2D:
	var enemy := EnemyScene.instantiate() as CharacterBody2D
	enemy.variant = variant_name
	enemy.walk_map = walk_map
	enemy.position = clamp_to_walk_map(spawn_pos)
	if not spawn_id.is_empty():
		enemy.set_meta("spawn_id", spawn_id)
	if enemy.has_signal("died"):
		enemy.died.connect(_on_enemy_died)
	if enemy.has_signal("telegraph_started"):
		enemy.telegraph_started.connect(_on_enemy_telegraph_started)
	if enemy.has_signal("projectile_requested"):
		enemy.projectile_requested.connect(_on_enemy_projectile_requested)
	if enemy.has_signal("summon_requested"):
		enemy.summon_requested.connect(_on_enemy_summon_requested)
	if enemy.has_signal("shield_blocked"):
		enemy.shield_blocked.connect(_on_enemy_shield_blocked)
	if enemy.has_signal("boss_phase_changed"):
		enemy.boss_phase_changed.connect(_on_boss_phase_changed)
	if enemy.has_signal("health_changed"):
		enemy.health_changed.connect(_on_enemy_health_changed.bind(enemy))
	actors.add_child(enemy)
	level_enemies.append(enemy)
	return enemy


func spawn_projectile(origin: Vector2, direction: Vector2, proj_kind: String, damage: int, team: String, speed: float = 380.0, max_life: float = 2.2) -> Node2D:
	var proj: Node2D = ProjectileScript.new()
	actors.add_child(proj)
	proj.setup(origin, direction, proj_kind, damage, team, speed, max_life)
	proj.hit_target.connect(_on_projectile_hit_target)
	active_projectiles.append(proj)
	return proj


func spawn_loot(pos: Vector2, kind: String, value: int, key_name: String = "", pop_up: bool = true) -> Node2D:
	var loot: Node2D = LootPickupScript.new()
	actors.add_child(loot)
	loot.setup(self, player, clamp_to_walk_map(pos), kind, value, key_name, pop_up)
	loot.collected.connect(_on_loot_collected)
	active_loot.append(loot)
	return loot


func recruit_wizard_ally(spawn_pos: Vector2 = Vector2.ZERO) -> void:
	if ally_recruited and ally_node != null and is_instance_valid(ally_node):
		return
	ally_recruited = true
	for npc in room_npcs:
		if is_instance_valid(npc) and String(npc.get("npc_role")) == "recruit_ally":
			npc.visible = false
			npc.set_physics_process(false)
	_ensure_ally_spawned(spawn_pos if spawn_pos != Vector2.ZERO else player.position + Vector2(-72.0, -10.0))
	_play_sfx("level_up", 1.0, 1.05)
	_show_hud_banner("ALDRIC THE ARCANIST HAS JOINED YOUR QUEST!", true)
	save_campaign(false)


func _ensure_ally_spawned(pos: Vector2) -> void:
	if not ally_recruited:
		return
	if ally_node == null or not is_instance_valid(ally_node):
		ally_node = AllyCompanionScript.new()
		ally_node.name = "AldricAlly"
		actors.add_child(ally_node)
		ally_node.setup(self, player, clamp_to_walk_map(pos))
		if ally_node.has_signal("projectile_requested"):
			ally_node.projectile_requested.connect(_on_ally_projectile_requested)
	else:
		ally_node.snap_near_player(player.position)


func _load_room(room_id: String, spawn_pos: Vector2, announce_room: bool, trigger_dialogue: bool) -> void:
	var cfg: Dictionary = WorldData.get_room(room_id)
	current_room_id = String(cfg["id"])
	current_room_width = float(cfg.get("width", 1280.0))

	# Configure WalkMap for accurate ground navigation
	walk_map = WalkMapScript.new()
	var obs: Array[Rect2] = []
	for o: Variant in cfg.get("obstacles", []):
		if o is Rect2:
			obs.append(o as Rect2)
	walk_map.configure(cfg["walk_polygon"], obs)

	player.walk_map = walk_map
	player.ground_bounds = Rect2(0.0, 440.0, current_room_width, 230.0)
	player.position = clamp_to_walk_map(spawn_pos)
	player.velocity = Vector2.ZERO
	player.knockback_velocity = Vector2.ZERO

	if hit_feedback != null and hit_feedback.has_method("clear_effects"):
		hit_feedback.clear_effects()

	_clear_room_objects()

	# 1. Spawn UP / DOWN / LEFT / RIGHT doors
	var boss_cfg: Dictionary = cfg.get("boss", {})
	var room_boss_id: String = String(boss_cfg.get("id", ""))
	var boss_alive_here := (not room_boss_id.is_empty() and not defeated_bosses.has(room_boss_id))

	for d_raw: Variant in cfg.get("doors", []):
		var d: Dictionary = d_raw
		var door: Node2D = CastleDoorScript.new()
		door.name = "Door_" + String(d["id"])
		add_child(door)
		var is_shop: bool = String(d["target_room"]).contains("blacksmith") or String(d["target_room"]).contains("apothecary")
		door.setup(
			self,
			player,
			String(d["id"]),
			d["pos"],
			String(d["label"]),
			String(d["target_room"]),
			d["target_spawn"],
			String(d.get("direction", "up")),
			String(d.get("required_key", "")),
			is_shop
		)
		var req_boss: String = String(d.get("requires_boss", ""))
		if not req_boss.is_empty() and not defeated_bosses.has(req_boss):
			door.is_boss_locked = true
		door.entered.connect(_on_door_entered)
		door.locked_attempted.connect(_on_door_locked_attempted)
		room_doors.append(door)

	# 2. Spawn breakable barrels & crates
	var prop_idx := 0
	for p_raw: Variant in cfg.get("props", []):
		var p: Dictionary = p_raw
		var prop: Node2D = DestructiblePropScript.new()
		prop.name = "Prop_%d" % prop_idx
		actors.add_child(prop)
		prop.setup(
			"%s_p%d" % [current_room_id, prop_idx],
			String(p.get("style", "barrel")),
			clamp_to_walk_map(p["pos"]),
			String(p.get("loot", "gold")),
			int(p.get("amount", 20))
		)
		prop.broken.connect(_on_prop_broken)
		room_props.append(prop)
		prop_idx += 1

	# 3. Spawn treasure chests
	for c_raw: Variant in cfg.get("chests", []):
		var c: Dictionary = c_raw
		var cid: String = String(c["id"])
		var chest: Node2D = TreasureChestScript.new()
		chest.name = "Chest_" + cid
		actors.add_child(chest)
		chest.setup(self, player, cid, clamp_to_walk_map(c["pos"]), c, opened_chests.has(cid))
		chest.opened.connect(_on_chest_opened)
		room_chests.append(chest)

	# 4. Spawn Shrines & NPCs
	for sh_raw: Variant in cfg.get("shrines", []):
		var sh: Dictionary = sh_raw
		var npc: Node2D = WorldNpcScript.new()
		npc.name = "Shrine_" + String(sh["id"])
		actors.add_child(npc)
		var sh_cfg := {
			"id": String(sh["id"]),
			"name": String(sh.get("label", "Shrine")),
			"role": "shrine",
			"kind": String(sh.get("kind", "campfire")),
			"prompt": String(sh.get("label", "Rest & Save")),
			"pos": clamp_to_walk_map(sh["pos"]),
		}
		npc.setup(self, player, sh_cfg)
		npc.interacted.connect(_on_npc_interacted)
		room_npcs.append(npc)

	for n_raw: Variant in cfg.get("npcs", []):
		var n: Dictionary = n_raw
		var role_raw: String = String(n.get("role", "dialogue"))
		var mapped_role := "dialogue"
		if role_raw == "blacksmith" or role_raw == "apothecary" or role_raw == "shop":
			mapped_role = "shop"
		elif role_raw == "mage_mentor" or role_raw == "recruit_ally":
			if ally_recruited:
				continue
			mapped_role = "recruit_ally"
		var npc: Node2D = WorldNpcScript.new()
		npc.name = "Npc_" + String(n["id"])
		actors.add_child(npc)
		var n_cfg := n.duplicate(true)
		n_cfg["role"] = mapped_role
		n_cfg["pos"] = clamp_to_walk_map(n["pos"])
		npc.setup(self, player, n_cfg)
		npc.interacted.connect(_on_npc_interacted)
		room_npcs.append(npc)

	# 5. Spawn enemies & room boss
	active_boss = null
	if hud != null and hud.has_method("hide_boss_bar"):
		hud.hide_boss_bar()

	var e_idx := 0
	for e_raw: Variant in cfg.get("enemies", []):
		var e: Dictionary = e_raw
		var sid := "%s_e%d" % [current_room_id, e_idx]
		e_idx += 1
		if _slain_room_spawns.has(sid):
			continue
		spawn_enemy(String(e["type"]), e["pos"], sid)

	if boss_alive_here:
		active_boss = spawn_enemy(room_boss_id, boss_cfg["pos"], "boss_" + room_boss_id)
		_play_sfx("boss_roar", 0.96, 1.04)
		if hud != null and hud.has_method("update_boss_bar"):
			hud.update_boss_bar(active_boss.display_name, active_boss.health, active_boss.max_health, false)

	# 6. Bring recruited Wizard Ally into the new room
	if ally_recruited:
		_ensure_ally_spawned(player.position + Vector2(-70.0, -10.0))

	# 7. Update painted room backdrop & lighting
	if backdrop != null and backdrop.has_method("set_room"):
		backdrop.set_room(current_room_id)

	_update_camera()
	queue_redraw()
	var room_title: String = String(cfg["name"])
	room_changed.emit(current_room_id, room_title)
	_refresh_hud_stats()

	if announce_room:
		_show_hud_banner(room_title, true)
	if trigger_dialogue and game_state == GameState.PLAYING:
		_maybe_trigger_room_dialogue(current_room_id)


func _maybe_trigger_room_dialogue(room_id: String) -> void:
	if seen_dialogues.has(room_id):
		return
	var cfg: Dictionary = WorldData.get_room(room_id)
	var intro: Array = cfg.get("intro_dialogue", [])
	if intro.is_empty() or dialogue_box == null:
		return
	seen_dialogues.append(room_id)
	dialogue_box.open_dialogue(intro)


func _on_door_entered(_door_id: String, target_room: String, target_spawn: Vector2) -> void:
	enter_room(target_room, target_spawn)


func _on_door_locked_attempted(message: String) -> void:
	_play_sfx("gate_locked", 0.95, 1.05)
	_show_hud_banner(message, false)


func _on_prop_broken(world_pos: Vector2, loot_kind: String, loot_value: int) -> void:
	_play_sfx("wood_break", 0.92, 1.08)
	add_camera_shake(3.0, 0.10)
	spawn_loot(world_pos, loot_kind, loot_value, "", true)


func _on_breakable_hit(_prop: Node2D) -> void:
	_play_sfx("wood_break", 1.05, 1.18, -3.0)


func _on_loot_collected(kind: String, value: int, item_id: String) -> void:
	match kind:
		"gold":
			stats.add_gold(value)
			_play_sfx("coin", 0.96, 1.08)
			_show_hud_banner("+%d GOLD" % value, true)
		"apple":
			if player.health < player.max_health:
				player.heal(value)
				_show_hud_banner("+%d HP (ROASTED APPLE)" % value, true)
			else:
				stats.add_consumable("roasted_apple", 1)
				_show_hud_banner("STASHED ROASTED APPLE (+1)", true)
			_play_sfx("apple", 0.96, 1.06)
		"magic_orb":
			stats.add_magic_orbs(maxi(value, 1))
			player.sync_from_stats()
			_play_sfx("magic_cast", 1.12, 1.24, -4.0)
			_show_hud_banner("+%d BLUE MAGIC ORB!" % maxi(value, 1), true)
		"key":
			grant_key(item_id)
	_refresh_hud_stats()


func _on_chest_opened(chest_id: String, reward: Dictionary) -> void:
	if not opened_chests.has(chest_id):
		opened_chests.append(chest_id)
	_play_sfx("chest_open", 0.98, 1.04)
	add_camera_shake(4.0, 0.14)

	var rtype: String = String(reward.get("reward_type", "gold"))
	var rval: String = String(reward.get("reward_value", ""))
	var ramt: int = int(reward.get("reward_amount", 50))
	match rtype:
		"key":
			grant_key(rval)
		"gold":
			stats.add_gold(ramt)
			_show_hud_banner("TREASURE CHEST: +%d GOLD!" % ramt, true)
		"magic_orb":
			stats.add_magic_orbs(ramt)
			player.sync_from_stats()
			_show_hud_banner("TREASURE CHEST: +%d MAGIC ORBS!" % ramt, true)
		"apple":
			stats.add_consumable("roasted_apple", ramt)
			_show_hud_banner("TREASURE CHEST: +%d ROASTED APPLES!" % ramt, true)
	_refresh_hud_stats()
	save_campaign(false)


func _on_npc_interacted(_npc_id: String, npc_role: String, payload: Dictionary) -> void:
	match npc_role:
		"shop":
			_play_sfx("ui_confirm", 0.96, 1.04)
			var shop_title := String(payload.get("name", "BLACKSMITH")).to_upper() + "'S SHOP"
			if shop_ui != null:
				shop_ui.open_shop(stats, shop_title)
		"shrine":
			player.sync_from_stats()
			player.health = player.max_health
			player.health_changed.emit(player.health, player.max_health)
			stats.add_magic_orbs(stats.max_magic_orbs)
			player.sync_from_stats()
			_play_sfx("level_up", 0.96, 1.04)
			save_campaign(false)
			_refresh_hud_stats()
			var kind := String(payload.get("kind", "campfire"))
			if kind == "moon_shrine":
				_show_hud_banner("MOON SHRINE RESTORED HP & ORBS — AWAKEN YOUR SKILLS!", true)
				if skill_tree_ui != null:
					skill_tree_ui.open_tree(stats)
			else:
				_show_hud_banner("RESTED AT CAMPFIRE — FULL HP, ORBS & GAME SAVED!", true)
		"recruit_ally":
			if not ally_recruited:
				recruit_wizard_ally(player.position + Vector2(-72.0, -10.0))
				if dialogue_box != null:
					dialogue_box.open_dialogue([
						{"speaker": "Aldric the Arcanist", "text": "The Blood Moon weakens the realm, Beastborne! My arcane bolts are yours—together we shall strike down The Shakan!"},
					])
			else:
				_show_hud_banner("Aldric fights beside you!", true)
		_:
			if dialogue_box != null:
				var lines: Array = payload.get("lines", [{"speaker": String(payload.get("name", "Traveler")), "text": "Stay vigilant under the Eternal Night, warrior."}])
				dialogue_box.open_dialogue(lines)


func _on_shop_gear_changed(_category: String, _item_id: String) -> void:
	_play_sfx("shop_buy", 0.96, 1.06)
	player.sync_from_stats()
	_refresh_hud_stats()
	save_campaign(false)


func _on_skill_unlocked(skill_id: String) -> void:
	_play_sfx("level_up", 1.02, 1.08)
	player.sync_from_stats()
	_refresh_hud_stats()
	_show_hud_banner("LEARNED SKILL: " + skill_id.replace("_", " ").to_upper() + "!", true)
	save_campaign(false)


func _on_player_combo_attack_started(combo_step: int, is_heavy: bool) -> void:
	if is_heavy:
		_play_sfx("sword_swing", 0.68, 0.74, 2.5)
	elif combo_step == 3:
		_play_sfx("sword_swing", 0.62, 0.68, 3.0)
	elif combo_step == 2:
		_play_sfx("sword_swing", 0.84, 0.90, 1.0)
	elif combo_step == 1:
		_play_sfx("sword_swing", 1.06, 1.14, -1.0)
	else:
		_play_sfx("sword_swing", 0.94, 1.02, -1.0)


# The floor-striking techniques shake the camera the moment the blade lands, not when the swing starts.
func _on_player_attack_impact(combo_step: int, is_heavy: bool) -> void:
	if is_heavy:
		add_camera_shake(7.0, 0.22)
	elif combo_step == 3:
		add_camera_shake(10.0, 0.30)


func _on_player_magic_wave_cast(origin: Vector2, direction: Vector2, damage: int) -> void:
	_play_sfx("magic_cast", 0.94, 1.06)
	add_camera_shake(4.5, 0.14)
	spawn_projectile(origin, direction, "arcane_wave", damage, "player", 520.0, 1.8)
	_refresh_hud_stats()


func _on_player_apple_consumed(heal_amount: int) -> void:
	_play_sfx("apple", 0.96, 1.04)
	_show_hud_banner("ATE ROASTED APPLE  +%d HP" % heal_amount, true)
	_refresh_hud_stats()


func _on_ally_projectile_requested(origin: Vector2, direction: Vector2, damage: int) -> void:
	_play_sfx("magic_cast", 1.24, 1.38, -8.0)
	spawn_projectile(origin, direction, "ally_bolt", damage, "player", 500.0, 2.0)


func _on_enemy_projectile_requested(origin: Vector2, direction: Vector2, proj_kind: String, damage: int, speed: float) -> void:
	_play_sfx("magic_cast" if proj_kind != "arrow" else "sword_swing", 0.86, 1.06, -5.0)
	spawn_projectile(origin, direction, proj_kind, damage, "enemy", speed, 2.4)


func _on_enemy_summon_requested(enemy_type: String, spawn_pos: Vector2) -> void:
	_play_sfx("magic_cast", 0.72, 0.84, -3.0)
	spawn_enemy(enemy_type, spawn_pos, "")


func _on_enemy_shield_blocked(_enemy: Node2D, _hit_pos: Vector2 = Vector2.ZERO) -> void:
	_play_sfx("shield_clang", 0.94, 1.08)
	if _locked_feedback_cooldown <= 0.0:
		_locked_feedback_cooldown = 1.6
		_show_hud_banner("SHIELD BLOCKED! USE POWER MOVE [RMB / U] TO SHATTER GUARD!", false)


func _on_boss_phase_changed(enemy: Node2D, phase: int) -> void:
	if phase >= 2:
		var boss_name := String(enemy.get("display_name"))
		_play_sfx("boss_roar", 0.86, 0.94, 2.0)
		add_camera_shake(10.0, 0.35)
		_show_hud_banner(boss_name.to_upper() + " ENRAGES — PHASE II!", false)
		if hud != null and hud.has_method("update_boss_bar"):
			hud.update_boss_bar(boss_name, int(enemy.get("health")), int(enemy.get("max_health")), true)


func _on_enemy_health_changed(current_hp: int, max_hp: int, enemy: CharacterBody2D) -> void:
	if enemy == active_boss and hud != null and hud.has_method("update_boss_bar"):
		hud.update_boss_bar(enemy.display_name, current_hp, max_hp, int(enemy.get("boss_phase")) >= 2)


func _on_projectile_hit_target(target: Node2D, amount: int, _kind: String) -> void:
	if hit_feedback != null and hit_feedback.has_method("spawn_hit"):
		hit_feedback.spawn_hit(target.global_position + Vector2(0, -56), amount, false, target == player)


func _on_player_jumped() -> void:
	_play_sfx("jump", 0.95, 1.06, -3.0)


func _on_player_landed() -> void:
	_play_sfx("land", 0.92, 1.06, -4.0)


func _on_player_footstep() -> void:
	_play_sfx("footstep", 0.86, 1.16, -7.0)


func _on_player_attack_hit(target: Node2D, amount: int) -> void:
	if hit_feedback != null and hit_feedback.has_method("spawn_hit"):
		hit_feedback.spawn_hit(target.global_position + Vector2(0, -64), amount, player.is_beast_mode, false)
	_play_sfx("hit_bat" if bool(target.get("is_flying")) else "hit_guard", 0.93, 1.08)
	add_camera_shake(7.0 if player.is_beast_mode else 4.5, 0.16 if player.is_beast_mode else 0.12)


func _on_player_damaged(amount: int, _current_hp: int, _max_hp: int) -> void:
	if hit_feedback != null and hit_feedback.has_method("spawn_hit"):
		hit_feedback.spawn_hit(player.global_position + Vector2(0, -70), amount, false, true)
	_play_sfx("player_hurt", 0.94, 1.04)
	add_camera_shake(8.5, 0.20)


func _on_player_beast_mode_changed(active: bool, _time_remaining: float) -> void:
	if active:
		_play_sfx("boss_roar", 1.05, 1.15, 1.0)
		add_camera_shake(8.5, 0.28)
		_show_hud_banner("BEASTBORNE FORM UNLEASHED!", true)
	_refresh_hud_stats()


func _on_enemy_telegraph_started(enemy: Node2D) -> void:
	_play_sfx("bat_telegraph" if bool(enemy.get("is_flying")) else "enemy_telegraph", 0.94, 1.08, -6.0)


func _on_enemy_died(enemy: Node2D) -> void:
	if game_state != GameState.PLAYING:
		return
	if enemy.has_meta("spawn_id"):
		var sid := String(enemy.get_meta("spawn_id"))
		if not sid.is_empty():
			_slain_room_spawns[sid] = true

	total_kills += 1
	_play_sfx("enemy_die_bat" if bool(enemy.get("is_flying")) else "enemy_die_guard", 0.92, 1.08)

	# Award XP & spawn bouncy Gold / Magic Orb loot
	var xp_gain: int = int(enemy.get("xp_reward"))
	var gold_gain: int = int(enemy.get("gold_reward"))
	var levels_gained: int = int(stats.add_xp(xp_gain))
	if levels_gained > 0:
		player.sync_from_stats()
		player.heal(25)
		_play_sfx("level_up", 1.0, 1.05)
		_show_hud_banner("LEVEL UP! LEVEL %d (+1 SKILL POINT — PRESS [T])" % int(stats.level), true)

	spawn_loot(enemy.global_position, "gold", maxi(gold_gain, 10), "", true)
	if total_kills % 3 == 0:
		spawn_loot(enemy.global_position + Vector2(18, 0), "magic_orb", 1, "", true)

	# Boss defeat unlocks boss doors, awards bonus orbs, saves, or triggers Final Victory!
	if bool(enemy.get("is_boss")):
		var bid: String = String(enemy.get("variant"))
		if not defeated_bosses.has(bid):
			defeated_bosses.append(bid)
		for d in room_doors:
			if is_instance_valid(d):
				d.is_boss_locked = false
		if enemy == active_boss:
			active_boss = null
			if hud != null and hud.has_method("hide_boss_bar"):
				hud.hide_boss_bar()
		add_camera_shake(9.0, 0.30)
		save_campaign(false)
		if bid == WorldData.FINAL_BOSS_ID:
			_play_sfx("victory", 1.0, 1.0)
			_set_game_state(GameState.VICTORY)
			return
		else:
			_play_sfx("victory", 1.04, 1.08, -2.0)
			_show_hud_banner(String(enemy.get("display_name")).to_upper() + " SLAIN — PASSAGE UNLOCKED!", true)

	_refresh_hud_stats()


func _on_player_died() -> void:
	if game_state == GameState.PLAYING:
		_play_sfx("defeat", 1.0, 1.0)
		_set_game_state(GameState.DEFEAT)


func _ensure_sfx() -> void:
	if sfx == null or not is_instance_valid(sfx):
		sfx = SfxManagerScript.new()
		sfx.name = "SfxManager"
		add_child(sfx)


func _ensure_fade_layer() -> void:
	if _fade_rect != null and is_instance_valid(_fade_rect):
		return
	var fade_layer := CanvasLayer.new()
	fade_layer.name = "RoomFadeLayer"
	fade_layer.layer = 5
	add_child(fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.visible = false
	_fade_rect.color = Color(0.02, 0.015, 0.04, 0.0)
	fade_layer.add_child(_fade_rect)


func _ensure_modals() -> void:
	if shop_ui == null:
		shop_ui = ShopUiScript.new()
		shop_ui.name = "ShopUI"
		add_child(shop_ui)
		shop_ui.item_purchased.connect(_on_shop_gear_changed)
		shop_ui.gear_equipped.connect(_on_shop_gear_changed)
	if skill_tree_ui == null:
		skill_tree_ui = SkillTreeUiScript.new()
		skill_tree_ui.name = "SkillTreeUI"
		add_child(skill_tree_ui)
		skill_tree_ui.skill_unlocked.connect(_on_skill_unlocked)
	if dialogue_box == null:
		dialogue_box = DialogueBoxScript.new()
		dialogue_box.name = "DialogueBox"
		add_child(dialogue_box)
	if pause_menu == null:
		pause_menu = PauseMenuScript.new()
		pause_menu.name = "PauseMenu"
		add_child(pause_menu)
		pause_menu.skill_tree_requested.connect(_toggle_skill_tree)
		pause_menu.save_requested.connect(func() -> void: save_campaign(true))
		pause_menu.sound_toggled.connect(func(m: bool) -> void:
			if sfx != null and sfx.has_method("set_muted"):
				sfx.set_muted(m)
		)
		pause_menu.title_requested.connect(func() -> void:
			_close_all_modals()
			_set_game_state(GameState.TITLE, true)
		)


func _close_all_modals() -> void:
	if _modal_is_open(shop_ui):
		shop_ui.close_shop()
	if _modal_is_open(skill_tree_ui):
		skill_tree_ui.close_tree()
	if _modal_is_open(dialogue_box):
		dialogue_box.close_dialogue()
	if _modal_is_open(pause_menu):
		pause_menu.close()


func _clear_room_objects() -> void:
	for e in level_enemies:
		if is_instance_valid(e):
			if e.is_in_group("enemies"):
				e.remove_from_group("enemies")
			e.visible = false
			e.set_physics_process(false)
			e.queue_free()
	level_enemies.clear()
	active_boss = null

	for arr: Array in [room_doors, room_props, room_chests, room_npcs, active_projectiles, active_loot]:
		for node in arr:
			if is_instance_valid(node):
				if node.is_in_group("breakables"):
					node.remove_from_group("breakables")
				node.visible = false
				node.set_physics_process(false)
				node.queue_free()
		arr.clear()


func _play_sfx(sfx_name: String, pitch_min: float = 0.96, pitch_max: float = 1.04, volume_db: float = 0.0) -> void:
	if sfx != null and sfx.has_method("play"):
		sfx.play(sfx_name, pitch_min, pitch_max, volume_db)


func _show_hud_banner(msg: String, is_gold: bool = true) -> void:
	if hud != null and hud.has_method("show_banner"):
		hud.show_banner(msg, is_gold)
	else:
		gate_locked_feedback.emit(msg)


func _refresh_hud_stats() -> void:
	level_stats_changed.emit(total_kills, total_kills)
	if hud != null and hud.has_method("update_rpg_stats"):
		hud.update_rpg_stats(stats)
	if hud != null and hud.get("key_status_label") != null:
		var lbl: Label = hud.get("key_status_label")
		var keys_txt := ", ".join(PackedStringArray(collected_keys)).replace("_", " ").to_upper() if not collected_keys.is_empty() else "NONE"
		var ally_txt := " · ALLY: ALDRIC" if ally_recruited else ""
		lbl.text = "KEYS: %s%s" % [keys_txt, ally_txt]
	if hud != null and hud.get("foes_label") != null:
		var flbl: Label = hud.get("foes_label")
		flbl.text = "FOES SLAIN: %d  ·  BOSSES: %d / 5" % [total_kills, defeated_bosses.size()]


func _set_game_state(next_state: GameState, force_emit: bool = false) -> void:
	if game_state == next_state and not force_emit:
		return
	game_state = next_state
	game_state_changed.emit(game_state)


func _update_camera() -> void:
	var half_width := minf(get_viewport_rect().size.x, current_room_width) * 0.5
	var center_x := clampf(player.position.x, half_width, maxf(current_room_width - half_width, half_width))
	camera.position = Vector2(center_x, CAMERA_HEIGHT)


func _update_camera_shake(delta: float) -> void:
	if shake_timer > 0.0:
		shake_timer = maxf(shake_timer - delta, 0.0)
		_shake_phase += delta * 58.0
		var decay := shake_timer / maxf(shake_duration, 0.001)
		var mag := shake_strength * decay
		camera.offset = Vector2(sin(_shake_phase) * mag, cos(_shake_phase * 1.37) * mag * 0.65)
		if shake_timer <= 0.0:
			shake_strength = 0.0
			shake_duration = 0.0
			camera.offset = Vector2.ZERO
	elif camera.offset != Vector2.ZERO:
		camera.offset = Vector2.ZERO
