extends Node2D

var effects: Array[Dictionary] = []


func spawn_hit(world_pos: Vector2, damage: int, is_beast: bool = false, is_player_hit: bool = false) -> void:
	var color := Color(1.0, 0.36, 0.30, 1.0) if is_player_hit else (Color(1.0, 0.68, 0.22, 1.0) if is_beast else Color(0.98, 0.96, 0.84, 1.0))
	effects.append({
		"pos": world_pos,
		"damage": damage,
		"color": color,
		"age": 0.0,
		"lifetime": 0.48,
		"radius": 24.0 if is_beast else 17.0,
	})
	queue_redraw()


func clear_effects() -> void:
	effects.clear()
	queue_redraw()


func _process(delta: float) -> void:
	if effects.is_empty():
		return
	var kept: Array[Dictionary] = []
	for item in effects:
		item["age"] += delta
		if item["age"] < item["lifetime"]:
			kept.append(item)
	effects = kept
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for item in effects:
		var t: float = clampf(item["age"] / item["lifetime"], 0.0, 1.0)
		var alpha := 1.0 - t
		var pos: Vector2 = item["pos"]
		var col: Color = item["color"]
		col.a = alpha

		# Impact starburst during first half of effect
		if t < 0.45:
			var spark_t := t / 0.45
			var inner_r: float = item["radius"] * (0.25 + 0.55 * spark_t)
			var outer_r: float = item["radius"] * (0.75 + 0.95 * spark_t)
			var spark_col := col
			spark_col.a = (1.0 - spark_t) * 0.95
			for i in range(6):
				var angle := float(i) * PI / 3.0 + 0.25
				var dir := Vector2(cos(angle), sin(angle))
				draw_line(pos + dir * inner_r, pos + dir * outer_r, spark_col, 3.0)

		# Floating damage number
		var text := "-%d" % int(item["damage"])
		var text_pos := pos + Vector2(-14.0, -24.0 - t * 34.0)
		var shadow_col := Color(0.08, 0.06, 0.06, alpha * 0.85)
		draw_string(font, text_pos + Vector2(2, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, shadow_col)
		draw_string(font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, col)
