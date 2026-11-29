extends Node2D

## Multi-direction interactive world door supporting UP (north wall oak door),
## DOWN (south cellar hatch/stairs), LEFT, and RIGHT passages with optional key locks.

signal entered(door_id: String, target_room: String, target_spawn: Vector2)
signal locked_attempted(message: String)

const INK := Color(0.06, 0.05, 0.09, 1.0)

var door_id := ""
var label_text := "Enter Door"
var target_room := ""
var target_spawn := Vector2.ZERO
var direction := "up" # "up", "down", "left", "right"
var required_key := ""
var is_boss_locked := false
var is_shop_door := false
var is_player_near := false

var _arena: Node2D = null
var _player: Node2D = null
var _time := 0.0
var _open_anim := 0.0
var _lock_cd := 0.0


func setup(
	arena: Node2D,
	player: Node2D,
	id: String,
	pos: Vector2,
	prompt_label: String,
	dest_room: String,
	dest_spawn: Vector2,
	dir: String = "up",
	req_key: String = "",
	shop_style: bool = false
) -> void:
	_arena = arena
	_player = player
	door_id = id
	position = pos
	label_text = prompt_label
	target_room = dest_room
	target_spawn = dest_spawn
	direction = dir
	required_key = req_key
	is_shop_door = shop_style
	z_index = 4 if direction == "down" else -3
	is_player_near = false
	_open_anim = 0.0
	queue_redraw()


func is_locked() -> bool:
	if is_boss_locked:
		return true
	if required_key.is_empty():
		return false
	if _arena != null and _arena.has_method("has_key_item"):
		return not bool(_arena.has_key_item(required_key))
	if _arena != null and _arena.get("has_key") == true:
		return false
	return true


func trigger_open() -> void:
	if is_locked():
		if _lock_cd <= 0.0:
			_lock_cd = 0.9
			var reason := "SEALED UNTIL THE BOSS FALLS!" if is_boss_locked else ("LOCKED — REQUIRES " + required_key.replace("_", " ").to_upper() + "!")
			locked_attempted.emit(reason)
		return
	_open_anim = 1.0
	entered.emit(door_id, target_room, target_spawn)


func _physics_process(delta: float) -> void:
	_time += delta
	if _open_anim > 0.0:
		_open_anim = maxf(_open_anim - delta * 3.0, 0.0)
	if _lock_cd > 0.0:
		_lock_cd = maxf(_lock_cd - delta, 0.0)

	if not visible:
		is_player_near = false
		return
	if _arena != null and _arena.has_method("is_playing") and not _arena.is_playing():
		is_player_near = false
		return
	if _player == null or not is_instance_valid(_player) or _player.get("is_dead"):
		is_player_near = false
		return

	var dx := absf(_player.global_position.x - global_position.x)
	var dy := _player.global_position.y - global_position.y
	var near_now := false
	match direction:
		"up":
			near_now = dx <= 84.0 and _player.global_position.y <= global_position.y + 56.0
		"down":
			near_now = dx <= 92.0 and _player.global_position.y >= global_position.y - 54.0
		_:
			near_now = dx <= 86.0 and absf(dy) <= 105.0

	if near_now != is_player_near:
		is_player_near = near_now
	queue_redraw()

	if is_player_near and Input.is_action_just_pressed("interact"):
		trigger_open()


func _draw() -> void:
	if not visible:
		return
	match direction:
		"up":
			_draw_up_door()
		"down":
			_draw_down_door()
		"left":
			_draw_side_passage(-1.0)
		"right":
			_draw_side_passage(1.0)

	if is_player_near:
		_draw_prompt()


func _draw_up_door() -> void:
	var arch_w := 88.0
	var half_w := arch_w * 0.5
	var door_h := 156.0
	var spring_y := -door_h + 44.0
	var locked := is_locked()

	# Stone archway surround
	draw_rect(Rect2(-half_w - 14.0, spring_y, arch_w + 28.0, door_h - 44.0 + 4.0), Color(0.20, 0.19, 0.25, 1.0))
	draw_circle(Vector2(0.0, spring_y), half_w + 14.0, Color(0.20, 0.19, 0.25, 1.0))
	draw_arc(Vector2(0.0, spring_y), half_w + 14.0, PI, TAU, 20, INK, 2.5, true)

	var glow_col := Color(0.95, 0.28, 0.22, 1.0) if locked else (Color(1.0, 0.80, 0.30, 1.0) if is_shop_door else Color(0.96, 0.62, 0.20, 1.0))
	var glow_alpha := (0.30 if is_player_near else 0.15) + 0.05 * sin(_time * 5.0)
	draw_rect(Rect2(-half_w, spring_y, arch_w, door_h - 44.0), Color(0.06, 0.05, 0.08, 1.0))
	draw_circle(Vector2(0.0, spring_y), half_w, Color(0.06, 0.05, 0.08, 1.0))
	draw_rect(Rect2(-half_w + 2.0, spring_y, arch_w - 4.0, door_h - 44.0), Color(glow_col.r, glow_col.g, glow_col.b, glow_alpha * 0.55))

	var leaf_w := (arch_w - 6.0) * (1.0 - _open_anim * 0.55)
	var leaf_x := -half_w + 3.0
	var wood_base := Color(0.32, 0.20, 0.13, 1.0) if not is_player_near else Color(0.42, 0.27, 0.16, 1.0)
	var wood_shade := Color(0.20, 0.12, 0.08, 1.0)
	draw_rect(Rect2(leaf_x, spring_y, leaf_w, door_h - 44.0), wood_base)
	draw_circle(Vector2(leaf_x + leaf_w * 0.5, spring_y), leaf_w * 0.5, wood_base)

	for idx in range(1, 4):
		var px := leaf_x + leaf_w * (float(idx) / 4.0)
		draw_line(Vector2(px, spring_y - leaf_w * 0.35), Vector2(px, -2.0), wood_shade, 2.2)

	var iron := Color(0.22, 0.23, 0.29, 1.0)
	for sy: float in [-106.0, -42.0]:
		draw_rect(Rect2(leaf_x, sy, leaf_w, 10.0), iron)
		draw_rect(Rect2(leaf_x, sy, leaf_w, 10.0), INK, false, 1.8)

	var ring_pos := Vector2(leaf_x + leaf_w * 0.78, -72.0)
	draw_circle(ring_pos, 7.5, Color(0.92, 0.72, 0.30, 1.0) if is_player_near else Color(0.64, 0.48, 0.24, 1.0))
	draw_circle(ring_pos, 4.0, wood_shade)
	draw_rect(Rect2(leaf_x, spring_y, leaf_w, door_h - 44.0), INK, false, 2.4)

	# Upward indicator chevron & lock badge
	var bob := sin(_time * 4.5) * 3.0
	if locked:
		draw_circle(Vector2(0.0, -76.0), 14.0, Color(0.86, 0.22, 0.18, 0.35))
		draw_rect(Rect2(-8.0, -80.0, 16.0, 14.0), Color(0.42, 0.30, 0.18, 1.0))
		draw_rect(Rect2(-8.0, -80.0, 16.0, 14.0), INK, false, 1.8)
	else:
		var arrow_col := Color(1.0, 0.86, 0.42, 0.85 if is_player_near else 0.50)
		draw_colored_polygon(PackedVector2Array([
			Vector2(0.0, -door_h - 14.0 + bob),
			Vector2(-10.0, -door_h - 2.0 + bob),
			Vector2(10.0, -door_h - 2.0 + bob),
		]), arrow_col)


func _draw_down_door() -> void:
	# Foreground cellar stairway / south passage marker at bottom of walkable lane
	var locked := is_locked()
	var pulse := 0.75 + 0.25 * sin(_time * 5.0)
	var bob := sin(_time * 4.8) * 4.0

	# Stone stair landing frame
	draw_rect(Rect2(-56.0, -14.0, 112.0, 34.0), Color(0.14, 0.12, 0.18, 0.92))
	draw_rect(Rect2(-56.0, -14.0, 112.0, 34.0), INK, false, 2.4)
	# Descending stair steps
	for step in range(3):
		var sy := -8.0 + float(step) * 8.0
		draw_rect(Rect2(-46.0 + float(step) * 4.0, sy, 92.0 - float(step) * 8.0, 6.0), Color(0.24 - float(step) * 0.05, 0.22 - float(step) * 0.04, 0.30 - float(step) * 0.05, 1.0))
		draw_line(Vector2(-46.0 + float(step) * 4.0, sy), Vector2(46.0 - float(step) * 4.0, sy), INK, 1.5)

	# Glowing amber or crimson chevron pointing DOWN
	var col := Color(0.95, 0.28, 0.24, 0.90) if locked else Color(1.0, 0.84, 0.38, (0.95 if is_player_near else 0.65) * pulse)
	draw_circle(Vector2(0.0, -26.0 + bob), 18.0, Color(col.r, col.g, col.b, 0.22))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-13.0, -34.0 + bob),
		Vector2(13.0, -34.0 + bob),
		Vector2(0.0, -18.0 + bob),
	]), col)
	draw_polyline(PackedVector2Array([
		Vector2(-13.0, -34.0 + bob), Vector2(13.0, -34.0 + bob),
		Vector2(0.0, -18.0 + bob), Vector2(-13.0, -34.0 + bob),
	]), INK, 2.0, true)


func _draw_side_passage(dir_x: float) -> void:
	var locked := is_locked()
	var pulse := 0.72 + 0.28 * sin(_time * 5.0)
	var sway := sin(_time * 4.5) * 4.0 * dir_x
	var col := Color(0.95, 0.28, 0.22, 0.9) if locked else Color(1.0, 0.84, 0.38, (0.95 if is_player_near else 0.68) * pulse)

	# Glowing misty archway portal band
	draw_rect(Rect2(-16.0, -110.0, 32.0, 125.0), Color(col.r, col.g, col.b, 0.16 * pulse))
	var tip := Vector2(16.0 * dir_x + sway, -48.0)
	var back_top := Vector2(-8.0 * dir_x + sway, -62.0)
	var back_bot := Vector2(-8.0 * dir_x + sway, -34.0)
	draw_colored_polygon(PackedVector2Array([back_top, tip, back_bot]), col)
	draw_polyline(PackedVector2Array([back_top, tip, back_bot, back_top]), INK, 2.0, true)


func _draw_prompt() -> void:
	var bob := sin(_time * 5.0) * 3.0
	var locked := is_locked()
	var prefix := "[LOCKED]  " if locked else "[E]  "
	var prompt := prefix + label_text
	var font := ThemeDB.fallback_font
	var font_size := 15
	var text_size := font.get_string_size(prompt, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	var pill_w := text_size.x + 26.0
	var pill_h := 30.0
	var y_off := -196.0 if direction == "up" else (-84.0 if direction == "down" else -132.0)
	var x_off := -pill_w * 0.5
	if direction == "left":
		x_off = 12.0
	elif direction == "right":
		x_off = -pill_w - 12.0
	var pill_rect := Rect2(x_off, y_off + bob, pill_w, pill_h)
	draw_rect(pill_rect, Color(0.08, 0.04, 0.07, 0.94))
	draw_rect(pill_rect, Color(0.95, 0.32, 0.26, 0.96) if locked else Color(0.96, 0.78, 0.34, 0.98), false, 2.0)
	draw_string(
		font,
		Vector2(pill_rect.position.x + 13.0, pill_rect.position.y + 20.0),
		prompt,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		Color(1.0, 0.72, 0.68, 1.0) if locked else Color(1.0, 0.93, 0.68, 1.0)
	)
