extends Node2D

signal collected()

const PICKUP_RADIUS_X := 54.0
const PICKUP_RADIUS_Y := 44.0

var is_collected := false
var _time := 0.0
var _player: Node2D = null
var _arena: Node2D = null


func setup(arena: Node2D, player: Node2D, spawn_pos: Vector2) -> void:
	_arena = arena
	_player = player
	position = spawn_pos
	reset()


func reset() -> void:
	is_collected = false
	visible = true
	queue_redraw()


func _physics_process(delta: float) -> void:
	if is_collected:
		return
	_time += delta
	queue_redraw()

	if _arena != null and _arena.has_method("is_playing") and not _arena.is_playing():
		return
	if _player == null or not is_instance_valid(_player) or _player.get("is_dead"):
		return

	var d: Vector2 = _player.global_position - global_position
	if absf(d.x) <= PICKUP_RADIUS_X and absf(d.y) <= PICKUP_RADIUS_Y:
		is_collected = true
		visible = false
		collected.emit()


func _draw() -> void:
	if is_collected:
		return

	var bob := sin(_time * 4.5) * 5.0
	var pulse := 0.85 + 0.15 * sin(_time * 6.0)
	var center := Vector2(0.0, -30.0 + bob)

	# Ground shadow
	draw_colored_polygon(PackedVector2Array([
		Vector2(-18, 0), Vector2(-12, -4), Vector2(0, -6),
		Vector2(12, -4), Vector2(18, 0), Vector2(12, 4),
		Vector2(0, 6), Vector2(-12, 4),
	]), Color(0.05, 0.04, 0.08, 0.55))

	# Warm golden-amber glow beacon
	draw_circle(center, 34.0 * pulse, Color(0.98, 0.78, 0.28, 0.14))
	draw_circle(center, 20.0 * pulse, Color(1.0, 0.86, 0.42, 0.24))

	# Ornate iron & brass Gate Key silhouette
	var gold := Color(0.95, 0.78, 0.32, 1.0)
	var rim := Color(0.56, 0.40, 0.14, 1.0)
	var bow_pos := center + Vector2(-12.0, 0.0)
	draw_circle(bow_pos, 10.5, rim)
	draw_circle(bow_pos, 8.5, gold)
	draw_circle(bow_pos, 4.0, Color(0.10, 0.09, 0.14, 1.0))

	# Shaft & teeth
	draw_rect(Rect2(center.x - 3.0, center.y - 3.0, 26.0, 6.0), gold)
	draw_rect(Rect2(center.x + 12.0, center.y + 3.0, 4.0, 8.0), gold)
	draw_rect(Rect2(center.x + 18.0, center.y + 3.0, 4.0, 10.0), gold)
	draw_line(Vector2(center.x - 2.0, center.y - 2.0), Vector2(center.x + 22.0, center.y - 2.0), Color(1.0, 0.96, 0.76, 0.85), 1.5)
