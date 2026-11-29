extends Node2D

## Interactive arched oak-and-iron castle door with proximity prompt,
## warm torchlit highlight, and swing-open animation.

signal entered(door_id: String, target_room: String, target_spawn: Vector2)

const INK := Color(0.06, 0.05, 0.09, 1.0)
const INTERACT_RADIUS_X := 76.0
const INTERACT_MAX_Y := 472.0

var door_id := ""
var label_text := "Enter Door"
var target_room := ""
var target_spawn := Vector2.ZERO
var is_player_near := false

var _arena: Node2D = null
var _player: Node2D = null
var _time := 0.0
var _open_anim := 0.0


func setup(
	arena: Node2D,
	player: Node2D,
	id: String,
	pos: Vector2,
	prompt_label: String,
	dest_room: String,
	dest_spawn: Vector2
) -> void:
	_arena = arena
	_player = player
	door_id = id
	position = pos
	label_text = prompt_label
	target_room = dest_room
	target_spawn = dest_spawn
	z_index = -3
	is_player_near = false
	_open_anim = 0.0
	queue_redraw()


func trigger_open() -> void:
	_open_anim = 1.0
	entered.emit(door_id, target_room, target_spawn)


func _physics_process(delta: float) -> void:
	_time += delta
	if _open_anim > 0.0:
		_open_anim = maxf(_open_anim - delta * 3.0, 0.0)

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
	var near_now := dx <= INTERACT_RADIUS_X and _player.global_position.y <= INTERACT_MAX_Y
	if near_now != is_player_near:
		is_player_near = near_now
	queue_redraw()

	if is_player_near and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("confirm")):
		trigger_open()


func _draw() -> void:
	if not visible:
		return

	var arch_w := 88.0
	var half_w := arch_w * 0.5
	var door_h := 162.0
	var spring_y := -door_h + 44.0

	# Heavy carved stone archway surround
	draw_rect(Rect2(-half_w - 14.0, spring_y, arch_w + 28.0, door_h - 44.0 + 4.0), Color(0.20, 0.19, 0.25, 1.0))
	draw_circle(Vector2(0.0, spring_y), half_w + 14.0, Color(0.20, 0.19, 0.25, 1.0))
	draw_arc(Vector2(0.0, spring_y), half_w + 14.0, PI, TAU, 20, INK, 2.5, true)

	# Warm amber interior spill visible behind door frame
	var glow_alpha := (0.28 if is_player_near else 0.14) + 0.05 * sin(_time * 5.0)
	draw_rect(Rect2(-half_w, spring_y, arch_w, door_h - 44.0), Color(0.06, 0.05, 0.08, 1.0))
	draw_circle(Vector2(0.0, spring_y), half_w, Color(0.06, 0.05, 0.08, 1.0))
	draw_rect(Rect2(-half_w + 2.0, spring_y, arch_w - 4.0, door_h - 44.0), Color(0.96, 0.62, 0.20, glow_alpha * 0.55))

	# Studded dark oak door leaf (narrows slightly if swinging open)
	var leaf_w := (arch_w - 6.0) * (1.0 - _open_anim * 0.55)
	var leaf_x := -half_w + 3.0
	var wood_base := Color(0.32, 0.20, 0.13, 1.0) if not is_player_near else Color(0.40, 0.26, 0.16, 1.0)
	var wood_shade := Color(0.20, 0.12, 0.08, 1.0)

	draw_rect(Rect2(leaf_x, spring_y, leaf_w, door_h - 44.0), wood_base)
	draw_circle(Vector2(leaf_x + leaf_w * 0.5, spring_y), leaf_w * 0.5, wood_base)

	# Vertical plank seams
	for idx in range(1, 4):
		var px := leaf_x + leaf_w * (float(idx) / 4.0)
		draw_line(Vector2(px, spring_y - leaf_w * 0.35), Vector2(px, -2.0), wood_shade, 2.2)

	# Forged iron hinge straps & rivets
	var iron := Color(0.22, 0.23, 0.29, 1.0)
	for sy: float in [-112.0, -44.0]:
		draw_rect(Rect2(leaf_x, sy, leaf_w, 10.0), iron)
		draw_rect(Rect2(leaf_x, sy, leaf_w, 10.0), INK, false, 1.8)
		for rx_frac: float in [0.16, 0.50, 0.84]:
			draw_circle(Vector2(leaf_x + leaf_w * rx_frac, sy + 5.0), 2.4, Color(0.55, 0.58, 0.66, 1.0))

	# Brass pull ring handle
	var ring_pos := Vector2(leaf_x + leaf_w * 0.78, -74.0)
	draw_circle(ring_pos, 7.5, Color(0.88, 0.68, 0.28, 1.0) if is_player_near else Color(0.62, 0.48, 0.24, 1.0))
	draw_circle(ring_pos, 4.0, wood_shade)

	# Bold comic ink border around door leaf
	draw_rect(Rect2(leaf_x, spring_y, leaf_w, door_h - 44.0), INK, false, 2.4)

	# Warm threshold light pool on flagstones
	draw_circle(Vector2(0.0, 10.0), 54.0 if is_player_near else 38.0, Color(0.98, 0.68, 0.28, glow_alpha * 0.45))

	# Floating prompt pill when player approaches
	if is_player_near:
		var bob := sin(_time * 5.0) * 3.0
		var prompt := "[E / ENTER]  " + label_text
		var font := ThemeDB.fallback_font
		var font_size := 15
		var text_size := font.get_string_size(prompt, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		var pill_w := text_size.x + 26.0
		var pill_h := 30.0
		var pill_rect := Rect2(-pill_w * 0.5, -door_h - 44.0 + bob, pill_w, pill_h)
		draw_rect(pill_rect, Color(0.07, 0.06, 0.10, 0.92))
		draw_rect(pill_rect, Color(0.94, 0.76, 0.34, 0.96), false, 2.0)
		draw_string(
			font,
			Vector2(-text_size.x * 0.5, pill_rect.position.y + 20.0),
			prompt,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			Color(1.0, 0.92, 0.66, 1.0)
		)
