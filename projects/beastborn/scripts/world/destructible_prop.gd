extends Node2D

## Breakable wooden barrel or crate with bold ink outline, hit wobble,
## splinter particles, and guaranteed loot drop when smashed.

signal broken(world_pos: Vector2, loot_kind: String, loot_value: int)

const INK := Color(0.06, 0.05, 0.09, 1.0)

var prop_id := ""
var kind := "barrel" # "barrel" or "crate"
var loot_kind := "gold" # "gold", "apple", "magic_orb"
var loot_value := 15
var health := 25
var is_broken := false

var _wobble := 0.0
var _flash := 0.0
var _splinters: Array[Dictionary] = []


func setup(id: String, prop_kind: String, pos: Vector2, drop_kind: String = "gold", drop_value: int = 18) -> void:
	prop_id = id
	kind = prop_kind
	position = pos
	loot_kind = drop_kind
	loot_value = drop_value
	health = 24
	is_broken = false
	_splinters.clear()
	add_to_group("breakables")
	queue_redraw()


func take_damage(amount: int, _knockback_x: float = 0.0) -> bool:
	if is_broken or amount <= 0:
		return false
	health -= amount
	_wobble = 1.0
	_flash = 0.12
	if health <= 0:
		_break_open()
	queue_redraw()
	return true


func _break_open() -> void:
	is_broken = true
	remove_from_group("breakables")
	for i in range(8):
		var ang := TAU * float(i) / 8.0 + 0.3
		_splinters.append({
			"pos": Vector2(0.0, -24.0),
			"vel": Vector2(cos(ang) * (70.0 + float(i % 3) * 28.0), sin(ang) * 55.0 - 95.0),
			"age": 0.0,
			"life": 0.45,
			"rot": float(i) * 0.8,
		})
	broken.emit(global_position, loot_kind, loot_value)


func _process(delta: float) -> void:
	var dirty := false
	if _wobble > 0.0:
		_wobble = maxf(_wobble - delta * 6.0, 0.0)
		dirty = true
	if _flash > 0.0:
		_flash = maxf(_flash - delta, 0.0)
		dirty = true
	if not _splinters.is_empty():
		var kept: Array[Dictionary] = []
		for s in _splinters:
			s["age"] = float(s["age"]) + delta
			if float(s["age"]) < float(s["life"]):
				var v: Vector2 = s["vel"]
				v.y += 380.0 * delta
				s["vel"] = v
				s["pos"] = (s["pos"] as Vector2) + v * delta
				kept.append(s)
		_splinters = kept
		dirty = true
	if dirty:
		queue_redraw()


func _draw() -> void:
	if is_broken:
		for s in _splinters:
			var t := clampf(float(s["age"]) / maxf(float(s["life"]), 0.001), 0.0, 1.0)
			var pos: Vector2 = s["pos"]
			draw_rect(Rect2(pos - Vector2(5.0, 2.5), Vector2(10.0, 5.0)), Color(0.48, 0.30, 0.16, 1.0 - t))
			draw_rect(Rect2(pos - Vector2(5.0, 2.5), Vector2(10.0, 5.0)), Color(0.06, 0.05, 0.09, 0.8 * (1.0 - t)), false, 1.5)
		return

	var shake_x := sin(_wobble * 34.0) * 5.0 * _wobble
	var wood := Color(0.68, 0.48, 0.32, 1.0) if _flash > 0.0 else Color(0.46, 0.29, 0.16, 1.0)
	var shade := Color(0.30, 0.18, 0.10, 1.0)
	var band := Color(0.24, 0.25, 0.31, 1.0)

	# Ground shadow
	draw_colored_polygon(PackedVector2Array([
		Vector2(-24, 2), Vector2(-16, -4), Vector2(0, -6), Vector2(16, -4),
		Vector2(24, 2), Vector2(16, 7), Vector2(0, 8), Vector2(-16, 7),
	]), Color(0.05, 0.04, 0.08, 0.54))

	if kind == "barrel":
		var pts := PackedVector2Array([
			Vector2(-16.0 + shake_x, -50.0), Vector2(16.0 + shake_x, -50.0),
			Vector2(22.0 + shake_x, -26.0), Vector2(17.0 + shake_x, 0.0),
			Vector2(-17.0 + shake_x, 0.0), Vector2(-22.0 + shake_x, -26.0),
		])
		draw_colored_polygon(pts, wood)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-15.0 + shake_x, -48.0), Vector2(-2.0 + shake_x, -48.0),
			Vector2(-2.0 + shake_x, -2.0), Vector2(-16.0 + shake_x, -2.0), Vector2(-20.0 + shake_x, -26.0),
		]), shade)
		for by: float in [-40.0, -14.0]:
			draw_rect(Rect2(-20.0 + shake_x, by, 40.0, 6.0), band)
			draw_rect(Rect2(-20.0 + shake_x, by, 40.0, 6.0), INK, false, 1.6)
		var closed := PackedVector2Array(pts)
		closed.append(pts[0])
		draw_polyline(closed, INK, 2.4, true)
	else:
		var r := Rect2(-22.0 + shake_x, -44.0, 44.0, 44.0)
		draw_rect(r, wood)
		draw_rect(Rect2(-22.0 + shake_x, -44.0, 18.0, 44.0), shade)
		draw_line(Vector2(-20.0 + shake_x, -42.0), Vector2(20.0 + shake_x, -2.0), band, 4.0)
		draw_line(Vector2(-20.0 + shake_x, -2.0), Vector2(20.0 + shake_x, -42.0), band, 4.0)
		draw_rect(r, INK, false, 2.4)
