extends Node2D

signal game_state_changed(new_state: int)
signal key_state_changed(has_key: bool)
signal gate_locked_feedback(message: String)
signal level_stats_changed(kills: int, total_enemies: int)

enum GameState {
	TITLE,
	INTRO,
	PLAYING,
	VICTORY,
	DEFEAT,
}

const Player := preload("res://scripts/player.gd")
const LevelData := preload("res://scripts/level1_data.gd")
const EnemyScene := preload("res://scenes/enemy.tscn")
const CastleKeyScript := preload("res://scripts/castle_key.gd")
const ExitGateScript := preload("res://scripts/exit_gate.gd")
const SfxManagerScript := preload("res://scripts/sfx_manager.gd")

const STREET_WIDTH := LevelData.CORRIDOR_WIDTH
const CAMERA_HEIGHT := LevelData.CAMERA_HEIGHT
const PLAYER_SPAWN := LevelData.PLAYER_SPAWN
const WALKABLE_STREET := LevelData.WALKABLE_BOUNDS
const LOCKED_GATE_BOUNDS := Rect2(
	WALKABLE_STREET.position.x,
	WALKABLE_STREET.position.y,
	(LevelData.EXIT_GATE_TRIGGER_X + 12.0) - WALKABLE_STREET.position.x,
	WALKABLE_STREET.size.y
)

var game_state: GameState = GameState.TITLE
var has_key := false
var level_enemies: Array[CharacterBody2D] = []
var total_kills := 0
var castle_key: Node2D = null
var exit_gate: Node2D = null
var sfx: Node = null

var shake_timer := 0.0
var shake_duration := 0.0
var shake_strength := 0.0
var _shake_phase := 0.0
var _locked_feedback_cooldown := 0.0

@onready var actors: Node2D = $Actors
@onready var player: Player = $Actors/Player
@onready var camera: Camera2D = $Camera2D
@onready var backdrop: Node2D = get_node_or_null("CastleBackdrop")
@onready var hit_feedback: Node2D = get_node_or_null("HitFeedback")
@onready var hud: CanvasLayer = get_node_or_null("HUD")


func _ready() -> void:
	player.position = PLAYER_SPAWN
	player.ground_bounds = LOCKED_GATE_BOUNDS
	if not player.died.is_connected(_on_player_died):
		player.died.connect(_on_player_died)
	if not player.attack_started.is_connected(_on_player_attack_started):
		player.attack_started.connect(_on_player_attack_started)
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

	_ensure_sfx()
	_ensure_interactables()
	_apply_level_capabilities()
	_spawn_level_entities()

	if hud != null and hud.has_method("bind"):
		hud.bind(self, player)

	_set_game_state(GameState.TITLE, true)
	key_state_changed.emit(has_key)
	_update_camera()
	_emit_stats()


func _physics_process(delta: float) -> void:
	if _locked_feedback_cooldown > 0.0:
		_locked_feedback_cooldown = maxf(_locked_feedback_cooldown - delta, 0.0)

	match game_state:
		GameState.TITLE:
			if Input.is_action_just_pressed("confirm"):
				start_intro()
		GameState.INTRO:
			if Input.is_action_just_pressed("confirm"):
				begin_level()
		GameState.VICTORY, GameState.DEFEAT:
			if Input.is_action_just_pressed("restart") or Input.is_action_just_pressed("confirm"):
				restart_run()
		GameState.PLAYING:
			pass


func _process(delta: float) -> void:
	_update_camera()
	_update_camera_shake(delta)


func is_playing() -> bool:
	return game_state == GameState.PLAYING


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


func restart_run() -> void:
	_clear_level_entities()

	has_key = false
	total_kills = 0
	_locked_feedback_cooldown = 0.0

	shake_timer = 0.0
	shake_duration = 0.0
	shake_strength = 0.0
	camera.offset = Vector2.ZERO

	if hit_feedback != null and hit_feedback.has_method("clear_effects"):
		hit_feedback.clear_effects()

	player.reset_for_new_run(PLAYER_SPAWN, LOCKED_GATE_BOUNDS)
	_apply_level_capabilities()
	_ensure_interactables()
	castle_key.reset()
	exit_gate.reset()
	_spawn_level_entities()

	_set_game_state(GameState.PLAYING, true)
	key_state_changed.emit(has_key)
	_emit_stats()
	_update_camera()
	queue_redraw()
	if hud != null and hud.has_method("reset_hud"):
		hud.reset_hud()


func add_camera_shake(strength: float, duration: float) -> void:
	shake_strength = maxf(shake_strength, strength)
	shake_duration = maxf(shake_duration, duration)
	shake_timer = maxf(shake_timer, duration)


func spawn_enemy(variant_name: String, spawn_pos: Vector2, bounds: Rect2 = LOCKED_GATE_BOUNDS) -> CharacterBody2D:
	var enemy := EnemyScene.instantiate() as CharacterBody2D
	enemy.variant = variant_name
	enemy.position = spawn_pos.clamp(bounds.position, bounds.end)
	enemy.ground_bounds = bounds
	if enemy.has_signal("died"):
		enemy.died.connect(_on_enemy_died)
	if enemy.has_signal("telegraph_started"):
		enemy.telegraph_started.connect(_on_enemy_telegraph_started)
	actors.add_child(enemy)
	return enemy


func collect_key() -> void:
	if has_key or game_state != GameState.PLAYING:
		return
	has_key = true
	player.ground_bounds = WALKABLE_STREET
	if exit_gate != null and exit_gate.has_method("set_unlocked"):
		exit_gate.set_unlocked(true)
	key_state_changed.emit(true)
	_play_sfx("key_pickup", 1.0, 1.0)
	_play_sfx("gate_open", 0.98, 1.02, -3.5)
	add_camera_shake(4.0, 0.14)


func try_exit_gate() -> bool:
	if game_state != GameState.PLAYING:
		return false
	if has_key:
		add_camera_shake(6.0, 0.20)
		_play_sfx("victory", 1.0, 1.0)
		_set_game_state(GameState.VICTORY)
		return true
	if _locked_feedback_cooldown <= 0.0:
		_locked_feedback_cooldown = 1.1
		_play_sfx("gate_locked", 0.96, 1.04)
		gate_locked_feedback.emit("EXIT GATE LOCKED — FIND THE IRON KEY!")
	return false


func get_active_enemies_remaining() -> int:
	var count := 0
	for enemy in level_enemies:
		if is_instance_valid(enemy) and not enemy.get("is_dead"):
			count += 1
	return count


func _ensure_sfx() -> void:
	if sfx == null or not is_instance_valid(sfx):
		sfx = SfxManagerScript.new()
		sfx.name = "SfxManager"
		add_child(sfx)


func _play_sfx(sfx_name: String, pitch_min: float = 0.96, pitch_max: float = 1.04, volume_db: float = 0.0) -> void:
	if sfx != null and sfx.has_method("play"):
		sfx.play(sfx_name, pitch_min, pitch_max, volume_db)


func _ensure_interactables() -> void:
	if castle_key == null or not is_instance_valid(castle_key):
		castle_key = CastleKeyScript.new()
		castle_key.name = "CastleKey"
		actors.add_child(castle_key)
		castle_key.setup(self, player, LevelData.KEY_POSITION)
		castle_key.collected.connect(collect_key)

	if exit_gate == null or not is_instance_valid(exit_gate):
		exit_gate = ExitGateScript.new()
		exit_gate.name = "ExitGate"
		add_child(exit_gate)
		exit_gate.setup(self, player)
		exit_gate.escape_attempted.connect(try_exit_gate)


func _apply_level_capabilities() -> void:
	if "beast_form_unlocked" in player:
		player.set("beast_form_unlocked", bool(LevelData.CAPABILITIES.get("beast_form_unlocked", false)))


func _clear_level_entities() -> void:
	for child in actors.get_children():
		if child != player and child != castle_key:
			if child.is_in_group("enemies"):
				child.remove_from_group("enemies")
			child.free()
	level_enemies.clear()


func _spawn_level_entities() -> void:
	_clear_level_entities()
	for spawn_info in LevelData.ENEMY_SPAWNS:
		var enemy := spawn_enemy(spawn_info["variant"], spawn_info["pos"], LOCKED_GATE_BOUNDS)
		level_enemies.append(enemy)


func _on_player_attack_started() -> void:
	_play_sfx("sword_swing", 0.93, 1.08, -1.0)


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
		add_camera_shake(7.5, 0.22)


func _on_enemy_telegraph_started(enemy: Node2D) -> void:
	_play_sfx("bat_telegraph" if bool(enemy.get("is_flying")) else "enemy_telegraph", 0.94, 1.08, -6.0)


func _on_enemy_died(enemy: Node2D) -> void:
	if game_state != GameState.PLAYING:
		return
	total_kills += 1
	_play_sfx("enemy_die_bat" if bool(enemy.get("is_flying")) else "enemy_die_guard", 0.92, 1.08)
	if player.get("beast_form_unlocked"):
		player.add_orb(1)
	_emit_stats()


func _on_player_died() -> void:
	if game_state == GameState.PLAYING:
		_play_sfx("defeat", 1.0, 1.0)
		_set_game_state(GameState.DEFEAT)


func _set_game_state(next_state: GameState, force_emit: bool = false) -> void:
	if game_state == next_state and not force_emit:
		return
	game_state = next_state
	game_state_changed.emit(game_state)


func _emit_stats() -> void:
	level_stats_changed.emit(total_kills, level_enemies.size())


func _update_camera() -> void:
	var half_width := minf(get_viewport_rect().size.x, STREET_WIDTH) * 0.5
	var center_x := clampf(player.position.x, half_width, STREET_WIDTH - half_width)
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


func _draw() -> void:
	if backdrop != null:
		return
	draw_rect(Rect2(0, 0, STREET_WIDTH, 720), Color("0e1018"))
	draw_rect(Rect2(0, 240, STREET_WIDTH, 180), Color("1f222d"))
	draw_rect(Rect2(0, 405, STREET_WIDTH, 245), Color("2b2c35"))
	draw_rect(Rect2(0, 650, STREET_WIDTH, 70), Color("14151c"))
