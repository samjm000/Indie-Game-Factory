extends Node2D

## Crisp comic-style golden-white impact starbursts and bold outlined damage
## numbers matching the painted 1990s sword-and-sorcery arcade reference direction.

const INK := Color(0.06, 0.05, 0.09, 1.0)

var effects: Array[Dictionary] = []


func spawn_hit(world_pos: Vector2, damage: int, is_heavy: bool = false, is_player_hit: bool = false) -> void:
	var heavy_hit := is_heavy or damage >= 36
	var outer_col := Color(0.98, 0.28, 0.22, 1.0) if is_player_hit else (Color(1.0, 0.56, 0.14, 1.0) if heavy_hit else Color(1.0, 0.78, 0.22, 1.0))
	effects.append({
		"pos": world_pos,
		"damage": damage,
		"outer_col": outer_col,
		"is_heavy": heavy_hit,
		"is_player_hit": is_player_hit,
		"age": 0.0,
		"lifetime": 0.52 if heavy_hit else 0.44,
		"radius": 38.0 if heavy_hit else 27.0,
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
		item["age"] = float(item["age"]) + delta
		if float(item["age"]) < float(item["lifetime"]):
			kept.append(item)
	effects = kept
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for item in effects:
		var t: float = clampf(float(item["age"]) / maxf(float(item["lifetime"]), 0.001), 0.0, 1.0)
		var alpha := 1.0 - t
		var pos: Vector2 = item["pos"]
		var outer_col: Color = item["outer_col"]
		var is_heavy: bool = bool(item["is_heavy"])

		# Spiky comic golden-white impact starburst during first 45% of lifetime
		if t < 0.48:
			var burst_t := t / 0.48
			var scale_up := 0.55 + 0.75 * (1.0 - pow(1.0 - burst_t, 2.0))
			var burst_alpha := (1.0 - burst_t * burst_t)
			var r_outer: float = float(item["radius"]) * scale_up
			var r_inner: float = r_outer * 0.42
			var spikes := 9 if is_heavy else 7

			var outer_pts := _make_star_poly(pos, spikes, r_outer, r_inner, 0.22)
			var oc := Color(outer_col.r, outer_col.g, outer_col.b, 0.95 * burst_alpha)
			draw_colored_polygon(outer_pts, oc)
			var outline := PackedVector2Array(outer_pts)
			outline.append(outer_pts[0])
			draw_polyline(outline, Color(INK.r, INK.g, INK.b, 0.85 * burst_alpha), 2.2, true)

			var core_pts := _make_star_poly(pos, spikes, r_outer * 0.62, r_inner * 0.55, 0.22)
			draw_colored_polygon(core_pts, Color(1.0, 0.99, 0.88, 0.98 * burst_alpha))

		# Bold comic-outlined floating damage number
		var text := "-%d" % int(item["damage"])
		var font_size := 26 if is_heavy else 21
		var text_pos := pos + Vector2(-18.0, -26.0 - t * 42.0)
		var outline_col := Color(0.05, 0.04, 0.08, alpha * 0.95)
		for off: Vector2 in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2), Vector2(2, 2)]:
			draw_string(font, text_pos + off, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline_col)
		var num_col := Color(1.0, 0.42, 0.36, alpha) if bool(item["is_player_hit"]) else (Color(1.0, 0.90, 0.44, alpha) if is_heavy else Color(1.0, 0.97, 0.88, alpha))
		draw_string(font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, num_col)


func _make_star_poly(center: Vector2, spikes: int, r_outer: float, r_inner: float, phase: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var total := spikes * 2
	for i in range(total):
		var a := phase + TAU * float(i) / float(total)
		var r := r_outer if (i % 2 == 0) else r_inner
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts
