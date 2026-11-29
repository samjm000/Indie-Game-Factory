extends Node2D

signal encounter_started(zone_index: int, zone_name: String)
signal encounter_cleared(zone_index: int, zone_name: String)
signal encounter_state_changed(zone_index: int, total_zones: int, active: bool, enemies_remaining: int)
signal game_state_changed(new_state: int)

enum GameState {
	PLAYING,
	VICTORY,
	DEFEAT,
}

const Player := preload("res://scripts/player.gd")
const EnemyScene := preload("res://scenes/enemy.tscn")
const STREET_WIDTH := 3000.0
const CAMERA_HEIGHT := 360.0
const PLAYER_SPAWN := Vector2(330.0, 535.0)
const WALKABLE_STREET := Rect2(28.0, 420.0, STREET_WIDTH - 56.0, 200.0)

const ENCOUNTER_ZONES := [
	{
		"name": "Village Gate",
		"trigger_min_x": 680.0,
		"trigger_max_x": 1140.0,
		"gate_x": 1140.0,
		"is_boss_zone": false,
		"spawns": [
			{"variant": "goblin", "pos": Vector2(960.0, 480.0)},
			{"variant": "goblin", "pos": Vector2(1040.0, 575.0)},
			{"variant": "brute", "pos": Vector2(1080.0, 520.0)},
		],
	},
	{
		"name": "Market Row",
		"trigger_min_x": 1520.0,
		"trigger_max_x": 2060.0,
		"gate_x": 2060.0,
		"is_boss_zone": false,
		"spawns": [
			{"variant": "goblin", "pos": Vector2(1840.0, 470.0)},
			{"variant": "goblin", "pos": Vector2(1910.0, 585.0)},
			{"variant": "brute", "pos": Vector2(1960.0, 510.0)},
			{"variant": "brute", "pos": Vector2(2010.0, 555.0)},
		],
	},
	{
		"name": "Stone Doorway",
		"trigger_min_x": 2320.0,
		"trigger_max_x": 2900.0,
		"gate_x": 2900.0,
		"is_boss_zone": true,
		"spawns": [
			{"variant": "goblin", "pos": Vector2(2660.0, 470.0)},
			{"variant": "boss", "pos": Vector2(2780.0, 535.0)},
		],
	},
]

var game_state: GameState = GameState.PLAYING
var current_zone_index := 0
var zone_active := false
var active_gate_x := -1.0
var zone_enemies: Array[CharacterBody2D] = []
var boss_enemy: CharacterBody2D = null
var total_kills := 0

var shake_timer := 0.0
var shake_duration := 0.0
var shake_strength := 0.0
var _shake_phase := 0.0

@onready var actors: Node2D = $Actors
@onready var player: Player = $Actors/Player
@onready var camera: Camera2D = $Camera2D
@onready var hit_feedback: Node2D = get_node_or_null("HitFeedback")
@onready var hud: CanvasLayer = get_node_or_null("HUD")


func _ready() -> void:
	player.ground_bounds = WALKABLE_STREET
	if not player.died.is_connected(_on_player_died):
		player.died.connect(_on_player_died)
	if not player.attack_hit.is_connected(_on_player_attack_hit):
		player.attack_hit.connect(_on_player_attack_hit)
	if not player.damaged.is_connected(_on_player_damaged):
		player.damaged.connect(_on_player_damaged)
	if not player.beast_mode_changed.is_connected(_on_player_beast_mode_changed):
		player.beast_mode_changed.connect(_on_player_beast_mode_changed)

	for child in actors.get_children():
		if child != player and "ground_bounds" in child:
			child.ground_bounds = WALKABLE_STREET

	if hud != null and hud.has_method("bind"):
		hud.bind(self, player)

	_update_camera()
	_emit_encounter_state()


func _physics_process(_delta: float) -> void:
	if game_state != GameState.PLAYING:
		if Input.is_action_just_pressed("restart"):
			restart_run()
		return

	if not zone_active and current_zone_index < ENCOUNTER_ZONES.size():
		var zone: Dictionary = ENCOUNTER_ZONES[current_zone_index]
		if player.position.x >= zone["trigger_min_x"] and player.position.x <= zone["trigger_max_x"]:
			_start_encounter(current_zone_index)


func _process(delta: float) -> void:
	_update_camera()
	_update_camera_shake(delta)


func add_camera_shake(strength: float, duration: float) -> void:
	shake_strength = maxf(shake_strength, strength)
	shake_duration = maxf(shake_duration, duration)
	shake_timer = maxf(shake_timer, duration)


func spawn_enemy(variant_name: String, spawn_pos: Vector2, bounds: Rect2 = WALKABLE_STREET) -> CharacterBody2D:
	var enemy := EnemyScene.instantiate() as CharacterBody2D
	enemy.variant = variant_name
	enemy.position = spawn_pos.clamp(bounds.position, bounds.end)
	enemy.ground_bounds = bounds
	if enemy.has_signal("died"):
		enemy.died.connect(_on_enemy_died)
	actors.add_child(enemy)
	return enemy


func restart_run() -> void:
	for child in actors.get_children():
		if child != player:
			child.remove_from_group("enemies")
			child.free()

	zone_enemies.clear()
	boss_enemy = null
	current_zone_index = 0
	zone_active = false
	active_gate_x = -1.0
	total_kills = 0
	game_state = GameState.PLAYING

	shake_timer = 0.0
	shake_duration = 0.0
	shake_strength = 0.0
	camera.offset = Vector2.ZERO

	if hit_feedback != null and hit_feedback.has_method("clear_effects"):
		hit_feedback.clear_effects()

	player.reset_for_new_run(PLAYER_SPAWN, WALKABLE_STREET)
	_update_camera()
	queue_redraw()
	game_state_changed.emit(game_state)
	_emit_encounter_state()
	if hud != null and hud.has_method("reset_hud"):
		hud.reset_hud()


func get_active_enemies_remaining() -> int:
	var count := 0
	for enemy in zone_enemies:
		if is_instance_valid(enemy) and not enemy.get("is_dead"):
			count += 1
	return count


func is_gate_locked() -> bool:
	return zone_active and active_gate_x > 0.0


func _start_encounter(index: int) -> void:
	var zone: Dictionary = ENCOUNTER_ZONES[index]
	zone_active = true
	active_gate_x = zone["gate_x"]
	zone_enemies.clear()
	boss_enemy = null

	var locked_bounds := Rect2(
		WALKABLE_STREET.position.x,
		WALKABLE_STREET.position.y,
		active_gate_x - WALKABLE_STREET.position.x,
		WALKABLE_STREET.size.y
	)
	player.ground_bounds = locked_bounds

	for spawn_info in zone["spawns"]:
		var enemy := spawn_enemy(spawn_info["variant"], spawn_info["pos"], locked_bounds)
		zone_enemies.append(enemy)
		if enemy.get("is_boss"):
			boss_enemy = enemy

	queue_redraw()
	encounter_started.emit(index, zone["name"])
	_emit_encounter_state()


func _on_player_attack_hit(target: Node2D, amount: int) -> void:
	if hit_feedback != null and hit_feedback.has_method("spawn_hit"):
		hit_feedback.spawn_hit(target.global_position + Vector2(0, -64), amount, player.is_beast_mode, false)
	add_camera_shake(7.0 if player.is_beast_mode else 4.5, 0.16 if player.is_beast_mode else 0.12)


func _on_player_damaged(amount: int, _current_hp: int, _max_hp: int) -> void:
	if hit_feedback != null and hit_feedback.has_method("spawn_hit"):
		hit_feedback.spawn_hit(player.global_position + Vector2(0, -70), amount, false, true)
	add_camera_shake(8.5, 0.20)


func _on_player_beast_mode_changed(active: bool, _time_remaining: float) -> void:
	if active:
		add_camera_shake(7.5, 0.22)


func _on_enemy_died(enemy: Node2D) -> void:
	if game_state != GameState.PLAYING:
		return

	total_kills += 1
	player.add_orb(1)

	if zone_active:
		if boss_enemy != null and enemy == boss_enemy:
			add_camera_shake(11.0, 0.30)
			_clear_remaining_zone_minions()
			_complete_current_zone()
			_set_game_state(GameState.VICTORY)
			return

		var remaining := get_active_enemies_remaining()
		_emit_encounter_state()
		if remaining == 0:
			_complete_current_zone()


func _clear_remaining_zone_minions() -> void:
	for enemy in zone_enemies:
		if is_instance_valid(enemy) and not enemy.get("is_dead"):
			enemy.is_dead = true
			enemy.state = enemy.State.DEAD
			enemy.velocity = Vector2.ZERO
			enemy.knockback_velocity = Vector2.ZERO
			enemy._update_visuals()


func _complete_current_zone() -> void:
	var cleared_index := current_zone_index
	var zone_name: String = ENCOUNTER_ZONES[cleared_index]["name"]
	zone_active = false
	active_gate_x = -1.0
	player.ground_bounds = WALKABLE_STREET
	current_zone_index += 1
	queue_redraw()
	encounter_cleared.emit(cleared_index, zone_name)
	_emit_encounter_state()


func _on_player_died() -> void:
	if game_state == GameState.PLAYING:
		_set_game_state(GameState.DEFEAT)


func _set_game_state(next_state: GameState) -> void:
	if game_state == next_state:
		return
	game_state = next_state
	game_state_changed.emit(game_state)


func _emit_encounter_state() -> void:
	encounter_state_changed.emit(
		current_zone_index,
		ENCOUNTER_ZONES.size(),
		zone_active,
		get_active_enemies_remaining()
	)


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
	draw_rect(Rect2(0, 0, STREET_WIDTH, 720), Color("899f9a"))
	draw_rect(Rect2(0, 273, STREET_WIDTH, 149), Color("556a5a"))
	draw_rect(Rect2(0, 403, STREET_WIDTH, 255), Color("ab916e"))
	draw_rect(Rect2(0, 658, STREET_WIDTH, 62), Color("4b5e47"))
	for segment in range(34):
		var x := segment * 90
		var offset := 12 * (segment % 3)
		draw_line(Vector2(x, 432 + offset), Vector2(x + 48, 436 + offset), Color("cbb28b"), 3)
		draw_line(Vector2(x + 22, 615 - offset), Vector2(x + 75, 613 - offset), Color("927756"), 3)

	_draw_house(180, Color("bfaa8a"), Color("69455c"))
	_draw_house(750, Color("d0b292"), Color("825b3e"))
	_draw_house(1280, Color("d1be94"), Color("4f645c"))
	_draw_house(1890, Color("c2a286"), Color("805351"))
	_draw_house(2450, Color("d0bb9f"), Color("59465e"))
	draw_rect(Rect2(2790, 245, 110, 161), Color("687077"))
	draw_rect(Rect2(2824, 308, 42, 98), Color("313e46"))
	draw_rect(Rect2(2775, 235, 140, 24), Color("515960"))

	if is_gate_locked():
		_draw_gate(active_gate_x)


func _draw_gate(gate_x: float) -> void:
	var bar_x := gate_x + 14.0
	draw_rect(Rect2(bar_x - 6.0, 408.0, 12.0, 224.0), Color("4c3728"))
	draw_rect(Rect2(bar_x - 10.0, 404.0, 20.0, 16.0), Color("b83a2d"))
	draw_rect(Rect2(bar_x - 10.0, 620.0, 20.0, 16.0), Color("b83a2d"))
	for rail_y in [445.0, 505.0, 565.0]:
		draw_line(Vector2(bar_x - 12.0, rail_y), Vector2(bar_x + 12.0, rail_y), Color("d96b38"), 5.0)


func _draw_house(x: float, walls: Color, roof: Color) -> void:
	draw_rect(Rect2(x, 297, 194, 106), walls)
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - 18, 300), Vector2(x + 97, 222), Vector2(x + 212, 300),
	]), roof)
	draw_rect(Rect2(x + 78, 341, 39, 62), Color("493e3a"))
	draw_rect(Rect2(x + 23, 325, 29, 29), Color("e4c58a"))
	draw_rect(Rect2(x + 144, 325, 29, 29), Color("e4c58a"))
