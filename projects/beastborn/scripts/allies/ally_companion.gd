extends Node2D

signal projectile_requested(origin: Vector2, direction: Vector2, damage: int)

@export_group("Movement & Combat")
@export var follow_offset: Vector2 = Vector2(-78.0, -14.0)
@export var move_speed: float = 290.0
@export var fire_cooldown: float = 1.35
@export var attack_range: float = 480.0
@export var bolt_damage: int = 20

var _arena: Node2D = null
var _player: Node2D = null
var _fire_timer: float = 0.25
var _cast_flash: float = 0.0
var _time: float = 0.0
var facing: int = 1


func setup(arena: Node2D, player: Node2D, start_pos: Vector2) -> void:
	_arena = arena
	_player = player
	position = start_pos
	_fire_timer = 0.25
	queue_redraw()


func snap_near_player(player_pos: Vector2) -> void:
	position = player_pos + Vector2(-68.0, -10.0)
	queue_redraw()


func _physics_process(delta: float) -> void:
	_time += delta

	if _arena != null and _arena.has_method("is_playing") and not _arena.is_playing():
		return
	if _player == null or not is_instance_valid(_player) or _player.get("is_dead") == true:
		return

	# Smoothly follow behind hero
	var target_pos: Vector2 = _player.global_position + follow_offset
	var dist_to_target: float = global_position.distance_to(target_pos)
	if dist_to_target > 24.0:
		var vel: Vector2 = (target_pos - global_position).normalized() * move_speed
		global_position += vel * delta
		facing = 1 if vel.x >= 0.0 else -1

	if _arena != null and _arena.has_method("clamp_to_walk_map"):
		global_position = _arena.clamp_to_walk_map(global_position)

	# Target nearest live enemy in range
	_fire_timer = maxf(_fire_timer - delta, 0.0)
	var nearest_enemy: Node2D = null
	var min_dist: float = INF
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is Node2D and is_instance_valid(enemy) and enemy.get("is_dead") != true:
			var d: float = global_position.distance_to((enemy as Node2D).global_position)
			if d < attack_range and d < min_dist:
				min_dist = d
				nearest_enemy = enemy as Node2D

	if nearest_enemy != null and _fire_timer <= 0.0:
		facing = 1 if nearest_enemy.global_position.x >= global_position.x else -1
		var dir: Vector2 = (nearest_enemy.global_position - global_position).normalized()
		projectile_requested.emit(global_position + Vector2(float(facing) * 24.0, 0.0), dir, bolt_damage)
		_fire_timer = fire_cooldown
		_cast_flash = 0.25

	if _cast_flash > 0.0:
		_cast_flash = maxf(_cast_flash - delta, 0.0)

	queue_redraw()


func _draw() -> void:
	var ink := Color(0.06, 0.05, 0.09, 1.0)
	var bob := sin(_time * 4.2) * 2.0
	var dir_x := float(facing)

	# Ground shadow at feet (0, 0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-24, 2), Vector2(-16, -4), Vector2(0, -6), Vector2(16, -4),
		Vector2(24, 2), Vector2(16, 7), Vector2(0, 8), Vector2(-16, 7),
	]), Color(0.05, 0.04, 0.08, 0.52))

	# Royal blue cel-shaded wizard robes with gold hem
	var royal_blue := Color(0.16, 0.28, 0.66, 1.0)
	var robe_shade := Color(0.10, 0.16, 0.42, 1.0)
	var gold := Color(0.92, 0.74, 0.28, 1.0)
	var robe_pts := PackedVector2Array([
		Vector2(-22, 0), Vector2(-16, -68 + bob), Vector2(16, -68 + bob), Vector2(22, 0),
	])
	draw_colored_polygon(robe_pts, royal_blue)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-20, 0), Vector2(-15, -66 + bob), Vector2(-2, -66 + bob), Vector2(-2, 0),
	]), robe_shade)
	draw_line(Vector2(-21, -4), Vector2(21, -4), gold, 3.0)
	var robe_closed := PackedVector2Array(robe_pts)
	robe_closed.append(robe_pts[0])
	draw_polyline(robe_closed, ink, 2.4, true)

	# Pointed arcane hood & glowing cyan eyes
	var hood_pts := PackedVector2Array([
		Vector2(-15, -66 + bob), Vector2(-17, -86 + bob), Vector2(-2 * dir_x, -104 + bob),
		Vector2(16, -86 + bob), Vector2(15, -66 + bob),
	])
	draw_colored_polygon(hood_pts, royal_blue)
	var hood_closed := PackedVector2Array(hood_pts)
	hood_closed.append(hood_pts[0])
	draw_polyline(hood_closed, ink, 2.4, true)
	draw_rect(Rect2(-6 + dir_x * 2.0, -84 + bob, 14, 13), Color(0.05, 0.04, 0.09, 1.0))
	draw_circle(Vector2(4.0 * dir_x, -77 + bob), 3.0, Color(0.36, 0.92, 1.0, 1.0))

	# Oak arcane staff & crystal orb
	var staff_base := Vector2(18.0 * dir_x, -2.0)
	var staff_top := Vector2(24.0 * dir_x, -100.0 + bob)
	draw_line(staff_base, staff_top, Color(0.40, 0.26, 0.14, 1.0), 4.2)
	var orb_r := 13.0 if _cast_flash > 0.0 else 9.0
	draw_circle(staff_top, orb_r + 9.0, Color(0.28, 0.80, 1.0, 0.30 if _cast_flash > 0.0 else 0.18))
	draw_circle(staff_top, orb_r, Color(0.84, 0.98, 1.0, 1.0) if _cast_flash > 0.0 else Color(0.32, 0.84, 1.0, 1.0))
	draw_arc(staff_top, orb_r, 0.0, TAU, 14, ink, 2.0, true)
