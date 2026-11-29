extends Node2D

signal escape_attempted()

const LevelData := preload("res://scripts/level1_data.gd")

var is_unlocked := false
var _open_progress := 0.0
var _time := 0.0
var _arena: Node2D = null
var _player: Node2D = null


func setup(arena: Node2D, player: Node2D) -> void:
	_arena = arena
	_player = player
	# Center portcullis inside the fortress archway (x: 1995..2165, center 2080)
	position = Vector2(LevelData.EXIT_GATE_X + 16.0, 0.0)
	z_index = 1
	reset()


func reset() -> void:
	is_unlocked = false
	_open_progress = 0.0
	queue_redraw()


func set_unlocked(unlocked: bool) -> void:
	if is_unlocked == unlocked:
		return
	is_unlocked = unlocked
	queue_redraw()


func _physics_process(delta: float) -> void:
	_time += delta
	var target_open := 1.0 if is_unlocked else 0.0
	if not is_equal_approx(_open_progress, target_open):
		_open_progress = move_toward(_open_progress, target_open, delta * 2.4)
		queue_redraw()
	elif is_unlocked:
		queue_redraw()

	if _arena != null and _arena.has_method("is_playing") and not _arena.is_playing():
		return
	if _player == null or not is_instance_valid(_player) or _player.get("is_dead"):
		return

	if _player.global_position.x >= LevelData.EXIT_GATE_TRIGGER_X:
		escape_attempted.emit()


func _draw() -> void:
	# Portcullis frame spanning the right castle exit across the walkable lane (y: 235..630)
	var gate_top := 235.0
	var gate_bottom := 628.0
	var lift := _open_progress * 210.0
	var bar_bottom := maxf(gate_bottom - lift, gate_top + 48.0)

	# Heavy iron side stanchions
	var frame_col := Color(0.18, 0.19, 0.24, 1.0)
	draw_rect(Rect2(-24.0, 225.0, 14.0, 412.0), frame_col)
	draw_rect(Rect2(58.0, 225.0, 14.0, 412.0), frame_col)
	draw_rect(Rect2(-28.0, 220.0, 104.0, 18.0), Color(0.24, 0.25, 0.31, 1.0))

	# Moonlit escape beacon when unlocked
	if is_unlocked:
		var glow := 0.20 + 0.08 * sin(_time * 5.0)
		draw_rect(Rect2(-10.0, 360.0, 68.0, 265.0), Color(0.55, 0.78, 0.98, glow))
		draw_circle(Vector2(24.0, 495.0), 46.0, Color(0.95, 0.84, 0.44, glow * 0.85))

	# Vertical iron portcullis bars
	var iron := Color(0.26, 0.28, 0.35, 1.0)
	var iron_hi := Color(0.42, 0.45, 0.54, 0.85)
	for bx: float in [-4.0, 10.0, 24.0, 38.0, 52.0]:
		draw_rect(Rect2(bx - 3.0, gate_top, 6.0, bar_bottom - gate_top), iron)
		draw_line(Vector2(bx - 1.0, gate_top), Vector2(bx - 1.0, bar_bottom), iron_hi, 1.5)
		# Spiked lower tip
		draw_colored_polygon(PackedVector2Array([
			Vector2(bx - 4.0, bar_bottom),
			Vector2(bx + 4.0, bar_bottom),
			Vector2(bx, bar_bottom + 11.0),
		]), iron)

	# Horizontal crossbars
	for ry: float in [290.0, 370.0, 455.0, 540.0]:
		var y: float = ry - lift
		if y > gate_top + 10.0 and y < bar_bottom - 6.0:
			draw_rect(Rect2(-12.0, y - 4.0, 72.0, 8.0), Color(0.22, 0.23, 0.29, 1.0))

	# Padlock / Seal badge on gate center
	if not is_unlocked:
		var lock_pos := Vector2(24.0, 480.0)
		draw_circle(lock_pos, 18.0, Color(0.82, 0.20, 0.18, 0.24))
		draw_rect(Rect2(lock_pos.x - 10.0, lock_pos.y - 6.0, 20.0, 18.0), Color(0.32, 0.24, 0.18, 1.0))
		draw_arc(lock_pos + Vector2(0.0, -6.0), 7.0, PI, TAU, 12, Color(0.62, 0.65, 0.72, 1.0), 3.0)
		draw_circle(lock_pos + Vector2(0.0, 2.0), 3.0, Color(0.96, 0.30, 0.22, 1.0))
