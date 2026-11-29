extends Node2D

## Bouncy ground pickup for Gold Coins, Red Health Apples (concept art!),
## Blue Magic Orbs, and Named Keys with magnetic pull & sparkle.

signal collected(kind: String, value: int, item_id: String)

const INK := Color(0.06, 0.05, 0.09, 1.0)
const PICKUP_DIST := 44.0
const MAGNET_DIST := 96.0

var kind := "gold" # "gold", "apple", "magic_orb", "key"
var value := 15
var item_id := ""
var is_collected := false

var _player: Node2D = null
var _arena: Node2D = null
var _time := 0.0
var _height := 0.0
var _vz := 0.0
var _vx := 0.0


func setup(arena: Node2D, player: Node2D, pos: Vector2, pickup_kind: String, pickup_val: int = 15, key_name: String = "", pop_up: bool = true) -> void:
	_arena = arena
	_player = player
	position = pos
	kind = pickup_kind
	value = pickup_val
	item_id = key_name
	is_collected = false
	visible = true
	if pop_up:
		_height = 6.0
		_vz = 210.0
		_vx = randf_range(-48.0, 48.0)
	else:
		_height = 0.0
		_vz = 0.0
		_vx = 0.0
	queue_redraw()


func _physics_process(delta: float) -> void:
	if is_collected or not visible:
		return
	_time += delta

	if _height > 0.0 or _vz != 0.0:
		_height = maxf(_height + _vz * delta, 0.0)
		_vz -= 780.0 * delta
		position.x += _vx * delta
		if _height <= 0.0:
			if absf(_vz) > 95.0:
				_vz = absf(_vz) * 0.42
				_vx *= 0.55
			else:
				_vz = 0.0
				_vx = 0.0

	queue_redraw()

	if _arena != null and _arena.has_method("is_playing") and not _arena.is_playing():
		return
	if _player == null or not is_instance_valid(_player) or _player.get("is_dead"):
		return

	var to_player: Vector2 = _player.global_position - global_position
	var dist := to_player.length()
	if dist <= MAGNET_DIST and _vz == 0.0:
		position += to_player.normalized() * 210.0 * delta
		dist = (_player.global_position - global_position).length()

	if dist <= PICKUP_DIST:
		is_collected = true
		visible = false
		collected.emit(kind, value, item_id)
		queue_free()


func _draw() -> void:
	if is_collected:
		return
	var bob := sin(_time * 5.2) * 3.5
	var c := Vector2(0.0, -16.0 - _height + bob)

	draw_colored_polygon(PackedVector2Array([
		Vector2(-12, 0), Vector2(-7, -3), Vector2(0, -4), Vector2(7, -3),
		Vector2(12, 0), Vector2(7, 3), Vector2(0, 4), Vector2(-7, 3),
	]), Color(0.05, 0.04, 0.08, 0.50))

	match kind:
		"gold":
			draw_circle(c, 16.0, Color(1.0, 0.82, 0.24, 0.22))
			draw_circle(c, 9.5, Color(0.96, 0.78, 0.24, 1.0))
			draw_arc(c, 9.5, 0.0, TAU, 14, INK, 2.0, true)
			draw_circle(c + Vector2(-2.0, -2.0), 3.5, Color(1.0, 0.96, 0.72, 0.9))
		"apple":
			draw_circle(c, 17.0, Color(0.95, 0.24, 0.22, 0.20))
			draw_circle(c, 10.5, Color(0.84, 0.16, 0.18, 1.0))
			draw_arc(c, 10.5, 0.0, TAU, 14, INK, 2.0, true)
			draw_circle(c + Vector2(-3.0, -3.0), 3.2, Color(1.0, 0.65, 0.62, 0.85))
			draw_line(c + Vector2(0.0, -9.0), c + Vector2(2.0, -16.0), Color(0.38, 0.24, 0.12, 1.0), 2.2)
			draw_colored_polygon(PackedVector2Array([c + Vector2(2, -14), c + Vector2(10, -17), c + Vector2(7, -10)]), Color(0.28, 0.68, 0.28, 1.0))
		"magic_orb":
			var pulse := 0.85 + 0.15 * sin(_time * 7.0)
			draw_circle(c, 22.0 * pulse, Color(0.22, 0.62, 1.0, 0.26))
			draw_circle(c, 11.5, Color(0.28, 0.72, 1.0, 1.0))
			draw_arc(c, 11.5, 0.0, TAU, 16, INK, 2.0, true)
			draw_circle(c + Vector2(-3.0, -3.0), 4.5, Color(0.85, 0.96, 1.0, 0.95))
		"key":
			var pulse := 0.85 + 0.15 * sin(_time * 6.0)
			draw_circle(c, 28.0 * pulse, Color(0.98, 0.78, 0.28, 0.22))
			draw_circle(c + Vector2(-10, 0), 8.0, Color(0.95, 0.78, 0.32, 1.0))
			draw_arc(c + Vector2(-10, 0), 8.0, 0.0, TAU, 12, INK, 2.0, true)
			draw_circle(c + Vector2(-10, 0), 3.0, INK)
			draw_rect(Rect2(c.x - 2.0, c.y - 3.0, 22.0, 6.0), Color(0.95, 0.78, 0.32, 1.0))
			draw_rect(Rect2(c.x + 12.0, c.y + 3.0, 4.0, 7.0), Color(0.95, 0.78, 0.32, 1.0))
			draw_rect(Rect2(c.x + 17.0, c.y + 3.0, 4.0, 9.0), Color(0.95, 0.78, 0.32, 1.0))
