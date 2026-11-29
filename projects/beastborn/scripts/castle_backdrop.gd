extends Node2D

## Dynamic painted dark-fantasy backdrop for all 16 rooms across Acts 1-4.
## Loads each room's painted 16:9 artwork, seamlessly extends wide rooms (>1440px)
## with a mirrored eastern wing, applies per-room ambient tinting, flickering
## Godot PointLight2D torch/brazier lighting, and rising atmospheric embers.

const WorldCampaign := preload("res://scripts/maps/world_campaign_data.gd")

var _room_id: String = WorldCampaign.START_ROOM_ID
var _room_width: float = 2160.0
var _torch_color: Color = Color(1.0, 0.68, 0.28, 1.0)
var _time: float = 0.0
var _tex_cache: Dictionary = {}
var _light_tex: Texture2D = null

var _art_group: Node2D
var _lights_group: Node2D
var _embers_layer: Node2D
var _torch_lights: Array[PointLight2D] = []
var _embers: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 90421
	_light_tex = _make_radial_light_texture()
	_art_group = Node2D.new()
	_art_group.name = "RoomArt"
	add_child(_art_group)

	_lights_group = Node2D.new()
	_lights_group.name = "TorchLights"
	add_child(_lights_group)

	_embers_layer = Node2D.new()
	_embers_layer.name = "EmbersLayer"
	_embers_layer.z_index = 2
	_embers_layer.draw.connect(_draw_embers)
	add_child(_embers_layer)

	_seed_embers()
	set_room(_room_id)


func set_room(room_id: String) -> void:
	_room_id = room_id
	var cfg: Dictionary = WorldCampaign.get_room(room_id)
	_room_width = float(cfg.get("width", 1360.0))
	_torch_color = cfg.get("torch_color", Color(1.0, 0.68, 0.28, 1.0))
	var art_path: String = String(cfg.get("art_path", cfg.get("art", "res://assets/art/castle_corridor_bg.jpg")))
	var tint: Color = cfg.get("tint", cfg.get("ambient_tint", Color(1.0, 1.0, 1.0, 1.0)))
	var torch_pts: Array = cfg.get("torches", [])

	_rebuild_art(art_path, _room_width, tint)
	_rebuild_torch_lights(_room_width, _torch_color, torch_pts)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	for i in range(_torch_lights.size()):
		var light: PointLight2D = _torch_lights[i]
		if is_instance_valid(light):
			var wave := sin(_time * 8.4 + float(i) * 1.9) * 0.5 + cos(_time * 14.3 + float(i) * 3.1) * 0.5
			light.energy = 0.68 + 0.14 * wave
			light.texture_scale = 2.0 + 0.12 * wave

	_update_embers(delta)
	if _embers_layer != null:
		_embers_layer.queue_redraw()


func _load_texture(res_path: String) -> Texture2D:
	if _tex_cache.has(res_path):
		return _tex_cache[res_path]
	if ResourceLoader.exists(res_path):
		var res := load(res_path)
		if res is Texture2D:
			_tex_cache[res_path] = res
			return res as Texture2D
	return null


func _make_radial_light_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 0.72, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.92, 0.75, 1.0),
		Color(1.0, 0.70, 0.35, 0.58),
		Color(0.85, 0.40, 0.18, 0.16),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 256
	tex.height = 256
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex


func _rebuild_art(art_path: String, room_w: float, tint: Color) -> void:
	if _art_group == null:
		return
	for child in _art_group.get_children():
		child.queue_free()

	var tex := _load_texture(art_path)
	if tex == null:
		return
	var tex_size := tex.get_size()
	var target_h := 756.0
	var s_y := target_h / maxf(tex_size.y, 1.0)

	if room_w <= 1480.0:
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.centered = false
		sp.position = Vector2(0.0, -34.0)
		sp.scale = Vector2(room_w / maxf(tex_size.x, 1.0), s_y)
		sp.modulate = tint
		_art_group.add_child(sp)
	else:
		# Seamless primary left half + mirrored right extension for long scrolling halls/streets/bridges
		var seg1_w := 1280.0
		var s1 := Sprite2D.new()
		s1.texture = tex
		s1.centered = false
		s1.position = Vector2(0.0, -34.0)
		s1.scale = Vector2(seg1_w / maxf(tex_size.x, 1.0), s_y)
		s1.modulate = tint
		_art_group.add_child(s1)

		var crop_x := tex_size.x * 0.22
		var crop_w := tex_size.x - crop_x
		var s2 := Sprite2D.new()
		s2.texture = tex
		s2.centered = false
		s2.flip_h = true
		s2.region_enabled = true
		s2.region_rect = Rect2(crop_x, 0.0, crop_w, tex_size.y)
		s2.position = Vector2(seg1_w - 2.0, -34.0)
		s2.scale = Vector2((room_w - (seg1_w - 2.0)) / maxf(crop_w, 1.0), s_y)
		s2.modulate = tint
		_art_group.add_child(s2)


func _rebuild_torch_lights(room_w: float, col: Color, custom_positions: Array = []) -> void:
	for light in _torch_lights:
		if is_instance_valid(light):
			light.queue_free()
	_torch_lights.clear()
	if _lights_group == null or _light_tex == null:
		return

	if not custom_positions.is_empty():
		for pt_pos: Variant in custom_positions:
			if pt_pos is Vector2:
				var pt := PointLight2D.new()
				pt.texture = _light_tex
				pt.position = pt_pos as Vector2
				pt.color = col
				pt.energy = 0.68
				pt.texture_scale = 2.0
				pt.blend_mode = Light2D.BLEND_MODE_ADD
				_lights_group.add_child(pt)
				_torch_lights.append(pt)
		return

	var count := clampi(int(round(room_w / 340.0)), 3, 7)
	var step := room_w / float(count + 1)
	for i in range(count):
		var pt := PointLight2D.new()
		pt.texture = _light_tex
		pt.position = Vector2(step * float(i + 1), 320.0)
		pt.color = col
		pt.energy = 0.68
		pt.texture_scale = 2.0
		pt.blend_mode = Light2D.BLEND_MODE_ADD
		_lights_group.add_child(pt)
		_torch_lights.append(pt)


func _seed_embers() -> void:
	_embers.clear()
	for i in range(44):
		_embers.append({
			"x": _rng.randf_range(40.0, 2240.0),
			"y": _rng.randf_range(120.0, 620.0),
			"vy": _rng.randf_range(18.0, 44.0),
			"sway": _rng.randf_range(0.0, TAU),
			"size": _rng.randf_range(1.6, 3.4),
			"warm": i % 4 != 0,
		})


func _update_embers(delta: float) -> void:
	for e in _embers:
		e["y"] = float(e["y"]) - float(e["vy"]) * delta
		e["x"] = float(e["x"]) + sin(_time * 1.8 + float(e["sway"])) * 14.0 * delta
		if float(e["y"]) < 70.0:
			e["y"] = _rng.randf_range(340.0, 630.0)
			e["x"] = _rng.randf_range(40.0, maxf(_room_width - 40.0, 100.0))


func _draw_embers() -> void:
	for e in _embers:
		var ex: float = float(e["x"])
		if ex > _room_width:
			continue
		var ey: float = float(e["y"])
		var pulse := 0.55 + 0.45 * sin(_time * 6.0 + float(e["sway"]))
		var sz: float = float(e["size"])
		if bool(e["warm"]):
			_embers_layer.draw_circle(Vector2(ex, ey), sz * 2.1, Color(_torch_color.r, _torch_color.g, _torch_color.b, 0.22 * pulse))
			_embers_layer.draw_circle(Vector2(ex, ey), sz, Color(minf(_torch_color.r + 0.2, 1.0), minf(_torch_color.g + 0.25, 1.0), minf(_torch_color.b + 0.25, 1.0), 0.88 * pulse))
		else:
			_embers_layer.draw_circle(Vector2(ex, ey), sz, Color(0.66, 0.78, 1.0, 0.30 * pulse))

	# Subtle dark bottom vignette to ground foreground depth
	_embers_layer.draw_rect(Rect2(0.0, 668.0, _room_width, 52.0), Color(0.03, 0.02, 0.05, 0.42))
