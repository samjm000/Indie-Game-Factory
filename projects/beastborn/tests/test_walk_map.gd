extends SceneTree

var failed := 0

func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		failed += 1
		printerr("FAIL: ", label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var wm_script: GDScript = load("res://scripts/world/walk_map.gd")
	check(wm_script != null, "walk_map.gd loads cleanly")
	if wm_script == null:
		quit(1)
		return

	# 1. Rectangle convenience factory
	var rect_map = wm_script.from_rect(Rect2(100.0, 460.0, 800.0, 180.0))
	check(rect_map.is_point_walkable(Vector2(500.0, 550.0)), "center of rect walk map is walkable")
	check(not rect_map.is_point_walkable(Vector2(50.0, 550.0)), "point outside left edge is not walkable")
	var clamped_left: Vector2 = rect_map.clamp_point(Vector2(20.0, 550.0))
	check(is_equal_approx(clamped_left.x, 100.0) and is_equal_approx(clamped_left.y, 550.0), "clamps left point onto x=100 edge")

	# 2. Perspective trapezoid floor polygon (wider at bottom foreground than back wall!)
	var trap := PackedVector2Array([
		Vector2(180.0, 460.0),
		Vector2(1100.0, 460.0),
		Vector2(1240.0, 640.0),
		Vector2(40.0, 640.0),
	])
	var pillar := Rect2(580.0, 500.0, 100.0, 60.0)
	var obs_arr: Array[Rect2] = [pillar]
	var trap_map = wm_script.new()
	trap_map.configure(trap, obs_arr)

	check(trap_map.is_point_walkable(Vector2(90.0, 620.0)), "lower-left wide corner of trapezoid is walkable")
	check(not trap_map.is_point_walkable(Vector2(90.0, 470.0)), "upper-left outside slanted wall is not walkable")
	check(not trap_map.is_point_walkable(Vector2(630.0, 530.0)), "point inside obstacle cutout is not walkable")

	var pushed: Vector2 = trap_map.clamp_point(Vector2(630.0, 508.0))
	check(not pillar.has_point(pushed) and pushed.y <= 500.0, "point near top of obstacle pushes out cleanly above obstacle")

	var clamped_wall: Vector2 = trap_map.clamp_point(Vector2(0.0, 470.0))
	var expected_wall: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(0.0, 470.0), Vector2(40.0, 640.0), Vector2(180.0, 460.0))
	check(clamped_wall.distance_to(expected_wall) < 0.01, "clamps outside slanted edge onto closest point on trapezoid wall")

	var bbox: Rect2 = trap_map.get_bounding_rect()
	check(is_equal_approx(bbox.position.x, 40.0) and is_equal_approx(bbox.end.x, 1240.0) and is_equal_approx(bbox.position.y, 460.0) and is_equal_approx(bbox.end.y, 640.0), "get_bounding_rect matches trapezoid extents")

	if failed == 0:
		print("WALK MAP TEST PASSED")
	quit(1 if failed > 0 else 0)
