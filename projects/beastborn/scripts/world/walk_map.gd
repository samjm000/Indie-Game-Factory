class_name WalkMap
extends RefCounted

var polygon: PackedVector2Array = PackedVector2Array()
var obstacles: Array[Rect2] = []

static func from_rect(rect: Rect2) -> WalkMap:
	var wm: WalkMap = WalkMap.new()
	var poly: PackedVector2Array = PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y)
	])
	wm.configure(poly, [])
	return wm

func configure(poly: PackedVector2Array, obstacle_rects: Array[Rect2] = []) -> void:
	polygon = poly
	obstacles.clear()
	for obs in obstacle_rects:
		obstacles.append(obs)

func is_point_walkable(pt: Vector2) -> bool:
	if polygon.size() < 3:
		return false
	
	if not Geometry2D.is_point_in_polygon(pt, polygon):
		return false
	
	for obs in obstacles:
		if obs.has_point(pt):
			return false
			
	return true

func _closest_point_on_boundary(pt: Vector2) -> Vector2:
	var best_pt: Vector2 = polygon[0]
	var best_dist_sq: float = INF
	var count: int = polygon.size()
	for i in range(count):
		var a: Vector2 = polygon[i]
		var b: Vector2 = polygon[(i + 1) % count]
		var candidate: Vector2 = Geometry2D.get_closest_point_to_segment(pt, a, b)
		var d_sq: float = pt.distance_squared_to(candidate)
		if d_sq < best_dist_sq:
			best_dist_sq = d_sq
			best_pt = candidate
	return best_pt


func clamp_point(pt: Vector2) -> Vector2:
	if polygon.size() < 3:
		return pt

	var out: Vector2 = pt

	# Clamp to polygon boundary if outside
	if not Geometry2D.is_point_in_polygon(out, polygon):
		out = _closest_point_on_boundary(out)

	# Push out of obstacles iteratively to handle overlapping or edge cases
	var max_iterations: int = 4
	for _i in range(max_iterations):
		var changed: bool = false
		for obs in obstacles:
			if obs.has_point(out):
				var left_edge: float = obs.position.x - 0.5
				var right_edge: float = obs.end.x + 0.5
				var top_edge: float = obs.position.y - 0.5
				var bottom_edge: float = obs.end.y + 0.5

				var dist_l: float = absf(out.x - left_edge)
				var dist_r: float = absf(out.x - right_edge)
				var dist_t: float = absf(out.y - top_edge)
				var dist_b: float = absf(out.y - bottom_edge)

				var min_dist: float = minf(minf(dist_l, dist_r), minf(dist_t, dist_b))

				if min_dist == dist_l:
					out.x = left_edge
					changed = true
				elif min_dist == dist_r:
					out.x = right_edge
					changed = true
				elif min_dist == dist_t:
					out.y = top_edge
					changed = true
				else:
					out.y = bottom_edge
					changed = true

		if not Geometry2D.is_point_in_polygon(out, polygon):
			out = _closest_point_on_boundary(out)

		if not changed:
			break

	return out

func get_bounding_rect() -> Rect2:
	if polygon.is_empty():
		return Rect2()
	
	var min_x: float = INF
	var min_y: float = INF
	var max_x: float = -INF
	var max_y: float = -INF
	
	for p in polygon:
		min_x = min(min_x, p.x)
		min_y = min(min_y, p.y)
		max_x = max(max_x, p.x)
		max_y = max(max_y, p.y)
		
	return Rect2(Vector2(min_x, min_y), Vector2(max_x - min_x, max_y - min_y))
