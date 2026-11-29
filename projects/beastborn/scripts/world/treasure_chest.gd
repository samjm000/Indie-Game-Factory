extends Node2D

## Interactive iron-and-gold dungeon treasure chest awarding gold, gear, or keys.

signal opened(chest_id: String, reward: Dictionary)

const INK := Color(0.06, 0.05, 0.09, 1.0)

var chest_id := ""
var reward: Dictionary = {}
var is_opened := false
var is_player_near := false

var _arena: Node2D = null
var _player: Node2D = null
var _time := 0.0


func setup(arena: Node2D, player: Node2D, id: String, pos: Vector2, chest_reward: Dictionary, already_opened: bool = false) -> void:
	_arena = arena
	_player = player
	chest_id = id
	position = pos
	reward = chest_reward
	is_opened = already_opened
	queue_redraw()


func _physics_process(delta: float) -> void:
	_time += delta
	if is_opened or not visible:
		is_player_near = false
		return
	if _arena != null and _arena.has_method("is_playing") and not _arena.is_playing():
		is_player_near = false
		return
	if _player == null or not is_instance_valid(_player) or _player.get("is_dead"):
		is_player_near = false
		return

	is_player_near = global_position.distance_to(_player.global_position) <= 78.0
	queue_redraw()
	if is_player_near and Input.is_action_just_pressed("interact"):
		is_opened = true
		is_player_near = false
		opened.emit(chest_id, reward)
		queue_redraw()


func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(-32, 2), Vector2(-22, -4), Vector2(0, -6), Vector2(22, -4),
		Vector2(32, 2), Vector2(22, 8), Vector2(0, 9), Vector2(-22, 8),
	]), Color(0.05, 0.04, 0.08, 0.55))

	var wood := Color(0.42, 0.24, 0.14, 1.0)
	var gold := Color(0.92, 0.72, 0.26, 1.0)
	if not is_opened:
		draw_circle(Vector2(0.0, -20.0), 34.0, Color(1.0, 0.80, 0.28, 0.12 + 0.06 * sin(_time * 4.5)))
		draw_rect(Rect2(-26.0, -34.0, 52.0, 34.0), wood)
		draw_rect(Rect2(-26.0, -34.0, 52.0, 12.0), Color(0.50, 0.30, 0.17, 1.0))
		draw_rect(Rect2(-26.0, -24.0, 52.0, 5.0), gold)
		draw_rect(Rect2(-5.0, -27.0, 10.0, 12.0), gold)
		draw_rect(Rect2(-26.0, -34.0, 52.0, 34.0), INK, false, 2.4)
	else:
		draw_rect(Rect2(-26.0, -24.0, 52.0, 24.0), wood)
		draw_rect(Rect2(-26.0, -40.0, 52.0, 16.0), Color(0.24, 0.14, 0.09, 1.0))
		draw_rect(Rect2(-26.0, -24.0, 52.0, 24.0), INK, false, 2.2)

	if is_player_near and not is_opened:
		var prompt := "[E]  Open Chest"
		var font := ThemeDB.fallback_font
		var sz := font.get_string_size(prompt, HORIZONTAL_ALIGNMENT_CENTER, -1, 15)
		var r := Rect2(-sz.x * 0.5 - 12.0, -76.0 + sin(_time * 5.0) * 3.0, sz.x + 24.0, 28.0)
		draw_rect(r, Color(0.08, 0.04, 0.07, 0.94))
		draw_rect(r, Color(0.96, 0.78, 0.34, 0.98), false, 2.0)
		draw_string(font, Vector2(r.position.x + 12.0, r.position.y + 19.0), prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.93, 0.68, 1.0))
