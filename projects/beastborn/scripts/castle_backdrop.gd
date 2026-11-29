extends Node2D

const LevelData := preload("res://scripts/level1_data.gd")

const SCREEN_HEIGHT := 720.0
const SKY_BOTTOM := 160.0
const WALL_TOP := 135.0
const WALL_BOTTOM := 410.0
const FLOOR_BOTTOM := 645.0
const PILLAR_SPACING := 320.0

const TORCH_XS: Array[float] = [290.0, 610.0, 930.0, 1250.0, 1570.0, 1890.0]
const WINDOW_XS: Array[float] = [445.0, 765.0, 1085.0, 1725.0]
const BANNER_XS: Array[float] = [360.0, 680.0, 1000.0, 1320.0, 1650.0]
const CHAIN_XS: Array[float] = [520.0, 845.0, 1170.0, 1790.0]

var _time: float = 0.0
var _room_id: String = LevelData.START_ROOM_ID


func set_room(room_id: String) -> void:
	_room_id = room_id
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var width: float = LevelData.CORRIDOR_WIDTH if _room_id == LevelData.START_ROOM_ID else LevelData.CHAMBER_WIDTH
	_draw_night_sky(width)
	_draw_back_wall(width)
	_draw_windows()
	_draw_pillars_and_banners(width)
	_draw_chains()
	if _room_id == LevelData.START_ROOM_ID:
		_draw_prison_cell()
		_draw_exit_archway()
	else:
		_draw_key_alcove()
	_draw_flagstones(width)
	_draw_torches()
	_draw_foreground_parapet(width)


func _draw_night_sky(width: float) -> void:
	var bands: Array[Color] = [
		Color(0.03, 0.04, 0.09, 1.0),
		Color(0.05, 0.07, 0.14, 1.0),
		Color(0.07, 0.10, 0.19, 1.0),
		Color(0.10, 0.13, 0.23, 1.0),
	]
	var band_h: float = SKY_BOTTOM / float(bands.size())
	for i in range(bands.size()):
		draw_rect(Rect2(0.0, float(i) * band_h, width, band_h + 1.0), bands[i])

	for i in range(42):
		var sx: float = fmod(float(i * 197 + 53), width - 40.0) + 20.0
		var sy: float = fmod(float(i * 89 + 17), 110.0) + 12.0
		var twinkle: float = 0.35 + 0.25 * sin(_time * 1.4 + float(i))
		var star_col := Color(0.78, 0.84, 0.96, twinkle)
		draw_rect(Rect2(sx, sy, 2.0, 2.0), star_col)

	var moon_pos := Vector2(1420.0, 62.0)
	draw_circle(moon_pos, 46.0, Color(0.45, 0.56, 0.78, 0.10))
	draw_circle(moon_pos, 30.0, Color(0.62, 0.72, 0.90, 0.18))
	draw_circle(moon_pos, 19.0, Color(0.84, 0.89, 0.96, 0.92))
	draw_circle(moon_pos + Vector2(-5.0, -3.0), 4.0, Color(0.70, 0.76, 0.86, 0.45))
	draw_circle(moon_pos + Vector2(6.0, 5.0), 3.0, Color(0.70, 0.76, 0.86, 0.35))

	var cloud_col := Color(0.16, 0.20, 0.32, 0.42)
	for cx in [340.0, 820.0, 1280.0, 1680.0, 2040.0]:
		draw_polygon(PackedVector2Array([
			Vector2(cx - 85.0, 88.0),
			Vector2(cx - 25.0, 74.0),
			Vector2(cx + 55.0, 79.0),
			Vector2(cx + 105.0, 92.0),
			Vector2(cx + 20.0, 96.0),
		]), PackedColorArray([cloud_col, cloud_col, cloud_col, cloud_col, cloud_col]))

	var spire_col := Color(0.05, 0.06, 0.11, 1.0)
	var spire_xs: Array[float] = [190.0, 510.0, 950.0, 1340.0, 1790.0, 2110.0]
	for idx in range(spire_xs.size()):
		var bx: float = spire_xs[idx]
		var top_y: float = 52.0 if idx % 2 == 0 else 68.0
		draw_polygon(PackedVector2Array([
			Vector2(bx - 24.0, SKY_BOTTOM),
			Vector2(bx - 16.0, top_y + 28.0),
			Vector2(bx, top_y),
			Vector2(bx + 16.0, top_y + 28.0),
			Vector2(bx + 24.0, SKY_BOTTOM),
		]), PackedColorArray([spire_col, spire_col, spire_col, spire_col, spire_col]))


func _draw_back_wall(width: float) -> void:
	draw_rect(Rect2(0.0, WALL_TOP, width, WALL_BOTTOM - WALL_TOP), Color(0.11, 0.11, 0.15, 1.0))

	draw_rect(Rect2(0.0, WALL_TOP - 8.0, width, 12.0), Color(0.16, 0.16, 0.21, 1.0))
	var merlon_x: float = 0.0
	while merlon_x < width:
		draw_rect(Rect2(merlon_x, WALL_TOP - 22.0, 44.0, 14.0), Color(0.15, 0.15, 0.20, 1.0))
		merlon_x += 78.0

	var brick_h: float = 22.0
	var brick_w: float = 56.0
	var mortar_col := Color(0.07, 0.07, 0.10, 0.85)
	var row: int = 0
	var y: float = WALL_TOP + 6.0
	while y < WALL_BOTTOM:
		draw_line(Vector2(0.0, y), Vector2(width, y), mortar_col, 2.0)
		var offset: float = (brick_w * 0.5) if (row % 2 == 1) else 0.0
		var x: float = offset
		while x < width:
			var shade: float = 0.015 * float((int(x) + row * 7) % 3)
			draw_rect(
				Rect2(x + 2.0, y + 2.0, brick_w - 4.0, minf(brick_h - 3.0, WALL_BOTTOM - y - 2.0)),
				Color(0.12 + shade, 0.12 + shade, 0.16 + shade, 0.65)
			)
			draw_line(Vector2(x, y), Vector2(x, minf(y + brick_h, WALL_BOTTOM)), mortar_col, 2.0)
			x += brick_w
		y += brick_h
		row += 1

	draw_rect(Rect2(0.0, WALL_BOTTOM - 14.0, width, 14.0), Color(0.08, 0.08, 0.11, 1.0))


func _draw_windows() -> void:
	var frame_col := Color(0.18, 0.19, 0.24, 1.0)
	var sky_slit_col := Color(0.06, 0.09, 0.18, 1.0)
	var moon_beam_col := Color(0.42, 0.54, 0.78, 0.08)

	for wx in WINDOW_XS:
		draw_rect(Rect2(wx - 22.0, 200.0, 44.0, 108.0), frame_col)
		draw_circle(Vector2(wx, 200.0), 22.0, frame_col)
		draw_rect(Rect2(wx - 12.0, 206.0, 24.0, 94.0), sky_slit_col)
		draw_circle(Vector2(wx, 206.0), 12.0, sky_slit_col)
		draw_line(Vector2(wx, 194.0), Vector2(wx, 300.0), frame_col, 3.0)
		draw_line(Vector2(wx - 12.0, 248.0), Vector2(wx + 12.0, 248.0), frame_col, 3.0)
		draw_polygon(PackedVector2Array([
			Vector2(wx - 12.0, 300.0),
			Vector2(wx + 12.0, 300.0),
			Vector2(wx + 48.0, 470.0),
			Vector2(wx - 36.0, 470.0),
		]), PackedColorArray([moon_beam_col, moon_beam_col, Color(0.42, 0.54, 0.78, 0.0), Color(0.42, 0.54, 0.78, 0.0)]))


func _draw_pillars_and_banners(width: float) -> void:
	for idx in range(BANNER_XS.size()):
		var bx: float = BANNER_XS[idx]
		var cloth_col := Color(0.36, 0.09, 0.11, 0.92) if idx % 2 == 0 else Color(0.15, 0.15, 0.18, 0.94)
		var trim_col := Color(0.48, 0.38, 0.22, 0.75)
		draw_rect(Rect2(bx - 22.0, 174.0, 44.0, 6.0), Color(0.24, 0.20, 0.18, 1.0))
		draw_polygon(PackedVector2Array([
			Vector2(bx - 18.0, 180.0),
			Vector2(bx + 18.0, 180.0),
			Vector2(bx + 16.0, 286.0),
			Vector2(bx + 5.0, 266.0),
			Vector2(bx - 4.0, 294.0),
			Vector2(bx - 16.0, 270.0),
		]), PackedColorArray([cloth_col, cloth_col, cloth_col, cloth_col, cloth_col, cloth_col]))
		draw_line(Vector2(bx, 188.0), Vector2(bx, 258.0), trim_col, 2.0)

	var px: float = 16.0
	while px < width:
		if px < 1975.0 or px > 2170.0:
			draw_rect(Rect2(px - 22.0, WALL_TOP - 4.0, 44.0, WALL_BOTTOM - WALL_TOP + 12.0), Color(0.15, 0.15, 0.20, 1.0))
			draw_rect(Rect2(px - 28.0, WALL_TOP - 8.0, 56.0, 18.0), Color(0.20, 0.20, 0.26, 1.0))
			draw_rect(Rect2(px - 28.0, WALL_BOTTOM - 14.0, 56.0, 22.0), Color(0.18, 0.18, 0.24, 1.0))
			draw_line(Vector2(px + 18.0, WALL_TOP + 10.0), Vector2(px + 18.0, WALL_BOTTOM - 14.0), Color(0.07, 0.07, 0.10, 0.9), 4.0)
		px += PILLAR_SPACING


func _draw_chains() -> void:
	var chain_col := Color(0.24, 0.25, 0.29, 0.95)
	for idx in range(CHAIN_XS.size()):
		var cx: float = CHAIN_XS[idx]
		var length: float = 95.0 if idx % 2 == 0 else 130.0
		var y: float = WALL_TOP + 18.0
		while y < WALL_TOP + 18.0 + length:
			draw_rect(Rect2(cx - 3.0, y, 6.0, 9.0), chain_col, false, 2.0)
			y += 11.0


func _draw_prison_cell() -> void:
	var cell_x: float = 50.0
	var cell_w: float = 210.0
	var cell_top: float = 175.0
	var cell_bottom: float = WALL_BOTTOM

	draw_rect(Rect2(cell_x, cell_top, cell_w, cell_bottom - cell_top), Color(0.05, 0.05, 0.08, 1.0))
	draw_rect(Rect2(cell_x - 8.0, cell_top - 10.0, cell_w + 16.0, 14.0), Color(0.19, 0.19, 0.25, 1.0))
	draw_rect(Rect2(cell_x - 8.0, cell_top, 10.0, cell_bottom - cell_top), Color(0.18, 0.18, 0.24, 1.0))
	draw_rect(Rect2(cell_x + cell_w - 2.0, cell_top, 10.0, cell_bottom - cell_top), Color(0.18, 0.18, 0.24, 1.0))

	var bar_col := Color(0.30, 0.32, 0.38, 1.0)
	for bx in [72.0, 96.0, 120.0, 144.0, 168.0]:
		draw_line(Vector2(bx, cell_top + 4.0), Vector2(bx, cell_bottom), bar_col, 4.0)
	draw_line(Vector2(cell_x + 4.0, cell_top + 48.0), Vector2(174.0, cell_top + 48.0), bar_col, 3.5)
	draw_line(Vector2(cell_x + 4.0, cell_bottom - 52.0), Vector2(174.0, cell_bottom - 52.0), bar_col, 3.5)

	draw_polygon(PackedVector2Array([
		Vector2(248.0, cell_top + 10.0),
		Vector2(212.0, cell_top + 24.0),
		Vector2(212.0, cell_bottom + 14.0),
		Vector2(248.0, cell_bottom),
	]), PackedColorArray([Color(0.24, 0.26, 0.31, 0.22), Color(0.24, 0.26, 0.31, 0.22), Color(0.24, 0.26, 0.31, 0.22), Color(0.24, 0.26, 0.31, 0.22)]))
	for g_off in [0.0, 14.0, 28.0]:
		draw_line(Vector2(248.0 - g_off, cell_top + 10.0 + g_off * 0.4), Vector2(248.0 - g_off, cell_bottom + g_off * 0.4), bar_col, 3.5)
	draw_line(Vector2(248.0, cell_top + 10.0), Vector2(212.0, cell_top + 24.0), bar_col, 3.5)
	draw_line(Vector2(248.0, cell_bottom), Vector2(212.0, cell_bottom + 14.0), bar_col, 3.5)

	# Fallen flask & lantern detail (nod to the drunken master)
	draw_polygon(PackedVector2Array([
		Vector2(198.0, cell_bottom + 6.0),
		Vector2(214.0, cell_bottom + 2.0),
		Vector2(217.0, cell_bottom + 10.0),
		Vector2(200.0, cell_bottom + 12.0),
	]), PackedColorArray([Color(0.38, 0.28, 0.16, 1.0), Color(0.45, 0.33, 0.19, 1.0), Color(0.32, 0.22, 0.12, 1.0), Color(0.28, 0.19, 0.11, 1.0)]))
	draw_rect(Rect2(224.0, cell_bottom + 3.0, 11.0, 8.0), Color(0.28, 0.26, 0.24, 1.0))
	draw_circle(Vector2(229.0, cell_bottom + 7.0), 3.0, Color(0.92, 0.62, 0.22, 0.55))


func _draw_key_alcove() -> void:
	var kx: float = LevelData.KEY_POSITION.x
	draw_rect(Rect2(kx - 58.0, 198.0, 116.0, WALL_BOTTOM - 198.0), Color(0.17, 0.17, 0.23, 1.0))
	draw_circle(Vector2(kx, 198.0), 58.0, Color(0.17, 0.17, 0.23, 1.0))
	draw_rect(Rect2(kx - 44.0, 208.0, 88.0, WALL_BOTTOM - 208.0), Color(0.06, 0.06, 0.09, 1.0))
	draw_circle(Vector2(kx, 208.0), 44.0, Color(0.06, 0.06, 0.09, 1.0))

	draw_circle(Vector2(kx, 370.0), 74.0, Color(0.88, 0.72, 0.34, 0.07))
	draw_polygon(PackedVector2Array([
		Vector2(kx - 28.0, 212.0),
		Vector2(kx + 28.0, 212.0),
		Vector2(kx + 56.0, 445.0),
		Vector2(kx - 56.0, 445.0),
	]), PackedColorArray([Color(0.55, 0.68, 0.90, 0.09), Color(0.55, 0.68, 0.90, 0.09), Color(0.88, 0.72, 0.34, 0.02), Color(0.88, 0.72, 0.34, 0.02)]))

	draw_rect(Rect2(kx - 42.0, 408.0, 84.0, 10.0), Color(0.24, 0.24, 0.30, 1.0))
	draw_rect(Rect2(kx - 34.0, 418.0, 68.0, 14.0), Color(0.18, 0.18, 0.24, 1.0))
	draw_line(Vector2(kx - 42.0, 408.0), Vector2(kx + 42.0, 408.0), Color(0.45, 0.48, 0.58, 0.55), 2.0)


func _draw_exit_archway() -> void:
	var arch_left: float = 1995.0
	var arch_right: float = 2165.0
	var arch_w: float = arch_right - arch_left
	var arch_center_x: float = (arch_left + arch_right) * 0.5
	var arch_spring_y: float = 248.0

	draw_rect(Rect2(arch_left - 24.0, 148.0, arch_w + 48.0, WALL_BOTTOM - 148.0 + 18.0), Color(0.17, 0.17, 0.23, 1.0))
	draw_rect(Rect2(arch_left + 12.0, arch_spring_y, arch_w - 24.0, WALL_BOTTOM - arch_spring_y + 12.0), Color(0.06, 0.09, 0.17, 1.0))
	draw_circle(Vector2(arch_center_x, arch_spring_y), (arch_w - 24.0) * 0.5, Color(0.06, 0.09, 0.17, 1.0))
	draw_rect(Rect2(arch_left + 12.0, WALL_BOTTOM - 64.0, arch_w - 24.0, 76.0), Color(0.32, 0.42, 0.62, 0.16))
	draw_rect(Rect2(arch_left + 12.0, WALL_BOTTOM - 28.0, arch_w - 24.0, 40.0), Color(0.48, 0.58, 0.78, 0.20))

	draw_arc(Vector2(arch_center_x, arch_spring_y), (arch_w - 16.0) * 0.5, PI, TAU, 24, Color(0.24, 0.24, 0.31, 1.0), 10.0)


func _draw_flagstones(width: float) -> void:
	draw_rect(Rect2(0.0, WALL_BOTTOM, width, FLOOR_BOTTOM - WALL_BOTTOM), Color(0.13, 0.14, 0.18, 1.0))

	var mortar := Color(0.07, 0.08, 0.10, 0.85)
	var row_ys: Array[float] = [410.0, 444.0, 484.0, 530.0, 584.0, 645.0]
	for r in range(row_ys.size() - 1):
		var y0: float = row_ys[r]
		var y1: float = row_ys[r + 1]
		draw_line(Vector2(0.0, y0), Vector2(width, y0), mortar, 2.5)
		var step: float = 92.0 + float(r) * 14.0
		var x: float = (step * 0.5) if (r % 2 == 1) else 0.0
		while x < width:
			var slant: float = 14.0 if x < width * 0.5 else -14.0
			draw_line(Vector2(x, y0), Vector2(x + slant, y1), mortar, 2.0)
			x += step

	var moss_col := Color(0.14, 0.22, 0.16, 0.42)
	var crack_col := Color(0.06, 0.06, 0.09, 0.70)
	for mx in [230.0, 570.0, 910.0, 1310.0, 1740.0]:
		draw_circle(Vector2(mx, 446.0), 11.0, moss_col)
		draw_line(Vector2(mx + 22.0, 502.0), Vector2(mx + 38.0, 514.0), crack_col, 2.0)
		draw_line(Vector2(mx + 38.0, 514.0), Vector2(mx + 34.0, 526.0), crack_col, 1.5)


func _draw_torches() -> void:
	for idx in range(TORCH_XS.size()):
		var tx: float = TORCH_XS[idx]
		var ty: float = 258.0
		var flicker: float = sin(_time * 9.5 + float(idx) * 2.1) * 0.5 + cos(_time * 15.0 + float(idx)) * 0.5
		var pulse: float = 1.0 + 0.10 * flicker

		draw_circle(Vector2(tx, ty - 12.0), 88.0 * pulse, Color(0.98, 0.54, 0.16, 0.08))
		draw_circle(Vector2(tx, ty - 12.0), 48.0 * pulse, Color(1.0, 0.68, 0.24, 0.13))
		draw_circle(Vector2(tx, 465.0), 74.0 * pulse, Color(0.95, 0.52, 0.16, 0.07))

		draw_rect(Rect2(tx - 4.0, ty - 4.0, 8.0, 26.0), Color(0.20, 0.21, 0.25, 1.0))
		draw_rect(Rect2(tx - 9.0, ty - 8.0, 18.0, 7.0), Color(0.26, 0.27, 0.32, 1.0))

		var sway: float = flicker * 3.5
		var h: float = 22.0 * pulse
		var outer_col := Color(0.96, 0.42, 0.10, 0.92)
		var inner_col := Color(1.0, 0.84, 0.32, 0.96)
		draw_polygon(PackedVector2Array([
			Vector2(tx - 7.0, ty - 8.0),
			Vector2(tx - 5.0, ty - 16.0),
			Vector2(tx + sway, ty - 8.0 - h),
			Vector2(tx + 5.0, ty - 16.0),
			Vector2(tx + 7.0, ty - 8.0),
		]), PackedColorArray([outer_col, outer_col, outer_col, outer_col, outer_col]))
		draw_polygon(PackedVector2Array([
			Vector2(tx - 3.5, ty - 9.0),
			Vector2(tx + sway * 0.5, ty - 9.0 - h * 0.62),
			Vector2(tx + 3.5, ty - 9.0),
		]), PackedColorArray([inner_col, inner_col, inner_col]))


func _draw_foreground_parapet(width: float) -> void:
	draw_rect(Rect2(0.0, FLOOR_BOTTOM, width, SCREEN_HEIGHT - FLOOR_BOTTOM), Color(0.05, 0.05, 0.08, 1.0))
	draw_rect(Rect2(0.0, FLOOR_BOTTOM, width, 8.0), Color(0.11, 0.11, 0.15, 1.0))
	var px: float = 0.0
	while px < width:
		draw_rect(Rect2(px, FLOOR_BOTTOM + 8.0, 84.0, 16.0), Color(0.08, 0.08, 0.12, 1.0))
		px += 140.0
