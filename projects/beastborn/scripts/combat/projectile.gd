extends Node2D

signal hit_target(target: Node2D, damage: int, kind: String)

@export var kind: String = "arrow" # supports: arcane_wave, ally_bolt, arrow, shadow_bolt, cursed_orb, shakan_dagger
@export var damage: int = 15
@export var owner_team: String = "enemy" # "player" hits "enemies", "enemy" hits "player"
@export var velocity: Vector2 = Vector2.RIGHT * 360.0
@export var lifetime: float = 2.0
@export var age: float = 0.0
@export var is_expired: bool = false
@export var hit_radius: float = 34.0
@export var depth_tolerance: float = 38.0
@export var pierce: bool = false

var _hit_ids: Array[int] = []


func setup(start_pos: Vector2, dir: Vector2, proj_kind: String, proj_damage: int, team: String = "enemy", speed: float = 360.0, max_life: float = 2.0) -> void:
	position = start_pos
	kind = proj_kind
	damage = proj_damage
	owner_team = team

	var normalized_dir: Vector2 = dir.normalized()
	if normalized_dir == Vector2.ZERO:
		velocity = Vector2.RIGHT * speed
	else:
		velocity = normalized_dir * speed

	lifetime = max_life
	age = 0.0
	is_expired = false
	pierce = (proj_kind == "arcane_wave")
	hit_radius = 48.0 if proj_kind == "arcane_wave" else 30.0
	depth_tolerance = 48.0 if proj_kind == "arcane_wave" else 38.0

	_hit_ids.clear()
	queue_redraw()


func _physics_process(delta: float) -> void:
	if is_expired:
		return

	age += delta
	position += velocity * delta
	queue_redraw()

	if age >= lifetime:
		_expire()
		return

	var target_group: String = "enemies" if owner_team == "player" else "player"
	var targets: Array = get_tree().get_nodes_in_group(target_group)
	if owner_team == "player":
		targets.append_array(get_tree().get_nodes_in_group("breakables"))

	for target in targets:
		if not target is Node2D or not is_instance_valid(target):
			continue
		if target.get("is_dead") == true or target.get("is_broken") == true:
			continue
		if _hit_ids.has(target.get_instance_id()):
			continue
		if owner_team == "enemy":
			var h: Variant = target.get("height")
			if h != null and float(h) > 54.0:
				continue

		var dist_x: float = absf(target.global_position.x - global_position.x)
		var dist_y: float = absf(target.global_position.y - global_position.y)

		if dist_x <= hit_radius and dist_y <= depth_tolerance:
			_hit_ids.append(target.get_instance_id())

			if target.has_method("take_damage"):
				target.take_damage(damage, signf(velocity.x) * 140.0)

			hit_target.emit(target, damage, kind)

			if not pierce:
				_expire()
				return


func _expire() -> void:
	is_expired = true
	visible = false
	queue_free()


func _draw() -> void:
	if is_expired:
		return

	var dir_x: float = 1.0 if velocity.x >= 0.0 else -1.0
	var ink := Color(0.06, 0.05, 0.09, 1.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-14, 0), Vector2(-8, -3), Vector2(0, -4), Vector2(8, -3),
		Vector2(14, 0), Vector2(8, 3), Vector2(0, 4), Vector2(-8, 3),
	]), Color(0.05, 0.04, 0.08, 0.44))

	var c := Vector2(0.0, -38.0)
	match kind:
		"arcane_wave":
			var outer := PackedVector2Array([
				c + Vector2(-8.0 * dir_x, -44.0),
				c + Vector2(18.0 * dir_x, -26.0),
				c + Vector2(28.0 * dir_x, 0.0),
				c + Vector2(18.0 * dir_x, 26.0),
				c + Vector2(-8.0 * dir_x, 44.0),
				c + Vector2(6.0 * dir_x, 18.0),
				c + Vector2(10.0 * dir_x, 0.0),
				c + Vector2(6.0 * dir_x, -18.0),
			])
			draw_colored_polygon(outer, Color(0.28, 0.84, 1.0, 0.88))
			draw_circle(c + Vector2(10.0 * dir_x, 0.0), 16.0, Color(0.84, 0.98, 1.0, 0.52))
		"ally_bolt":
			draw_circle(c, 16.0, Color(0.24, 0.72, 1.0, 0.28))
			draw_circle(c, 9.0, Color(0.38, 0.86, 1.0, 1.0))
			draw_arc(c, 9.0, 0.0, TAU, 12, ink, 2.0, true)
			draw_circle(c + Vector2(-12.0 * dir_x, 0.0), 5.0, Color(0.50, 0.90, 1.0, 0.55))
		"arrow":
			draw_line(c + Vector2(-18.0 * dir_x, 0.0), c + Vector2(16.0 * dir_x, 0.0), Color(0.56, 0.36, 0.18, 1.0), 3.4)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(14.0 * dir_x, -5.0), c + Vector2(24.0 * dir_x, 0.0), c + Vector2(14.0 * dir_x, 5.0),
			]), Color(0.84, 0.88, 0.94, 1.0))
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-16.0 * dir_x, -5.0), c + Vector2(-22.0 * dir_x, 0.0), c + Vector2(-16.0 * dir_x, 5.0),
			]), Color(0.92, 0.86, 0.74, 1.0))
		"shadow_bolt":
			draw_circle(c, 17.0, Color(0.52, 0.18, 0.88, 0.30))
			draw_circle(c, 9.0, Color(0.28, 0.10, 0.44, 1.0))
			draw_circle(c, 4.5, Color(0.82, 0.54, 1.0, 1.0))
			draw_arc(c, 9.0, 0.0, TAU, 12, ink, 2.0, true)
		"cursed_orb":
			var pulse := 1.0 + 0.16 * sin(age * 11.0)
			draw_circle(c, 20.0 * pulse, Color(0.20, 0.92, 0.48, 0.28))
			draw_circle(c, 10.5, Color(0.18, 0.76, 0.40, 1.0))
			draw_circle(c + Vector2(-2.0, -2.0), 4.0, Color(0.76, 1.0, 0.84, 0.95))
			draw_arc(c, 10.5, 0.0, TAU, 14, ink, 2.0, true)
		"shakan_dagger":
			var rot := age * 22.0 * dir_x
			var fwd := Vector2(cos(rot), sin(rot))
			var perp := Vector2(-fwd.y, fwd.x)
			draw_circle(c, 16.0, Color(0.96, 0.18, 0.28, 0.25))
			draw_colored_polygon(PackedVector2Array([
				c + fwd * 18.0, c + perp * 4.5, c - fwd * 12.0, c - perp * 4.5,
			]), Color(0.98, 0.84, 0.36, 1.0))
			draw_line(c - fwd * 12.0, c + fwd * 18.0, Color(0.96, 0.16, 0.28, 1.0), 2.2)
