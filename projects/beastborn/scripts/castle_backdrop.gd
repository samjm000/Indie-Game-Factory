extends Node2D

## High-res painted dark-fantasy castle backdrop powered by imported sword-and-sorcery
## artwork, real Godot 2D PointLight2D flickering torchlight, and drifting rising embers.

const LevelData := preload("res://scripts/level1_data.gd")

const CORRIDOR_ART_PATH := "res://assets/art/castle_corridor_bg.jpg"
const CHAMBER_ART_PATH := "res://assets/art/warden_chamber_bg.jpg"

# Torch coordinates aligned with the painted sconces in each room
const CORRIDOR_TORCHES: Array[Vector2] = [
	Vector2(472.0, 318.0),
	Vector2(805.0, 318.0),
	Vector2(1106.0, 318.0),
	Vector2(1425.0, 318.0),
	Vector2(1755.0, 318.0),
	Vector2(2040.0, 318.0),
]
const CHAMBER_TORCHES: Array[Vector2] = [
	Vector2(192.0, 326.0),
	Vector2(544.0, 324.0),
	Vector2(880.0, 324.0),
	Vector2(1176.0, 324.0),
]

var _room_id: String = LevelData.START_ROOM_ID
var _time: float = 0.0
var _corridor_tex: Texture2D = null
var _chamber_tex: Texture2D = null
var _light_tex: Texture2D = null

var _corridor_group: Node2D
var _chamber_group: Node2D
var _lights_group: Node2D
var _embers_layer: Node2D
var _torch_lights: Array[PointLight2D] = []
var _embers: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 90421
	_corridor_tex = _load_texture(CORRIDOR_ART_PATH)
	_chamber_tex = _load_texture(CHAMBER_ART_PATH)
	_light_tex = _make_radial_light_texture()
	_build_layers()
	_seed_embers()
	set_room(_room_id)


func set_room(room_id: String) -> void:
	_room_id = room_id
	if _corridor_group != null:
		_corridor_group.visible = (room_id == LevelData.START_ROOM_ID)
	if _chamber_group != null:
		_chamber_group.visible = (room_id != LevelData.START_ROOM_ID)
	_rebuild_torch_lights()
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	for i in range(_torch_lights.size()):
		var light: PointLight2D = _torch_lights[i]
		if is_instance_valid(light):
			var wave := sin(_time * 8.4 + float(i) * 1.9) * 0.5 + cos(_time * 14.3 + float(i) * 3.1) * 0.5
			light.energy = 0.72 + 0.14 * wave
			light.texture_scale = 2.05 + 0.12 * wave

	_update_embers(delta)
	if _embers_layer != null:
		_embers_layer.queue_redraw()


func _load_texture(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res := load(res_path)
		if res is Texture2D:
			return res as Texture2D
	return null


func _make_radial_light_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 0.72, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.90, 0.65, 1.0),
		Color(1.0, 0.62, 0.24, 0.62),
		Color(0.85, 0.32, 0.12, 0.18),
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


func _build_layers() -> void:
	_corridor_group = Node2D.new()
	_corridor_group.name = "CorridorArt"
	add_child(_corridor_group)

	if _corridor_tex != null:
		var tex_size := _corridor_tex.get_size()
		# Stretch slightly upward (-28px) so the painted wall-floor seam aligns cleanly
		# with the walkable belt lane (Y: 420..620)
		var target_h := 756.0
		var s_y := target_h / maxf(tex_size.y, 1.0)
		var seg1_w := 1280.0
		var s1 := Sprite2D.new()
		s1.texture = _corridor_tex
		s1.centered = false
		s1.position = Vector2(0.0, -34.0)
		s1.scale = Vector2(seg1_w / maxf(tex_size.x, 1.0), s_y)
		_corridor_group.add_child(s1)

		# Seamless horizontally-mirrored eastern battlement extension (zero seam!)
		var crop_x := tex_size.x * 0.24
		var crop_w := tex_size.x - crop_x
		var s2 := Sprite2D.new()
		s2.texture = _corridor_tex
		s2.centered = false
		s2.flip_h = true
		s2.region_enabled = true
		s2.region_rect = Rect2(crop_x, 0.0, crop_w, tex_size.y)
		s2.position = Vector2(1278.0, -34.0)
		s2.scale = Vector2((LevelData.CORRIDOR_WIDTH - 1278.0) / maxf(crop_w, 1.0), s_y)
		_corridor_group.add_child(s2)

	_chamber_group = Node2D.new()
	_chamber_group.name = "ChamberArt"
	_chamber_group.visible = false
	add_child(_chamber_group)

	if _chamber_tex != null:
		var c_size := _chamber_tex.get_size()
		var sc := Sprite2D.new()
		sc.texture = _chamber_tex
		sc.centered = false
		sc.position = Vector2(0.0, -34.0)
		sc.scale = Vector2(LevelData.CHAMBER_WIDTH / maxf(c_size.x, 1.0), 756.0 / maxf(c_size.y, 1.0))
		_chamber_group.add_child(sc)

	_lights_group = Node2D.new()
	_lights_group.name = "TorchLights"
	add_child(_lights_group)

	# Atmospheric ember particles & soft moonlight rim drawn over backdrop
	_embers_layer = Node2D.new()
	_embers_layer.name = "EmbersLayer"
	_embers_layer.z_index = 2
	_embers_layer.draw.connect(_draw_embers)
	add_child(_embers_layer)


func _rebuild_torch_lights() -> void:
	for light in _torch_lights:
		if is_instance_valid(light):
			light.queue_free()
	_torch_lights.clear()
	if _lights_group == null or _light_tex == null:
		return

	var coords := CORRIDOR_TORCHES if _room_id == LevelData.START_ROOM_ID else CHAMBER_TORCHES
	for pos in coords:
		var pt := PointLight2D.new()
		pt.texture = _light_tex
		pt.position = pos
		pt.color = Color(1.0, 0.68, 0.28, 1.0)
		pt.energy = 0.72
		pt.texture_scale = 2.05
		pt.blend_mode = Light2D.BLEND_MODE_ADD
		_lights_group.add_child(pt)
		_torch_lights.append(pt)


func _seed_embers() -> void:
	_embers.clear()
	for i in range(42):
		_embers.append({
			"x": _rng.randf_range(40.0, LevelData.CORRIDOR_WIDTH - 40.0),
			"y": _rng.randf_range(120.0, 620.0),
			"vy": _rng.randf_range(18.0, 44.0),
			"sway": _rng.randf_range(0.0, TAU),
			"size": _rng.randf_range(1.6, 3.4),
			"warm": i % 4 != 0,
		})


func _update_embers(delta: float) -> void:
	var max_w := LevelData.CORRIDOR_WIDTH if _room_id == LevelData.START_ROOM_ID else LevelData.CHAMBER_WIDTH
	for e in _embers:
		e["y"] = float(e["y"]) - float(e["vy"]) * delta
		e["x"] = float(e["x"]) + sin(_time * 1.8 + float(e["sway"])) * 14.0 * delta
		if float(e["y"]) < 70.0:
			e["y"] = _rng.randf_range(340.0, 630.0)
			e["x"] = _rng.randf_range(40.0, max_w - 40.0)


func _draw_embers() -> void:
	var max_w := LevelData.CORRIDOR_WIDTH if _room_id == LevelData.START_ROOM_ID else LevelData.CHAMBER_WIDTH
	for e in _embers:
		var ex: float = float(e["x"])
		if ex > max_w:
			continue
		var ey: float = float(e["y"])
		var pulse := 0.55 + 0.45 * sin(_time * 6.0 + float(e["sway"]))
		var sz: float = float(e["size"])
		if bool(e["warm"]):
			_embers_layer.draw_circle(Vector2(ex, ey), sz * 2.1, Color(1.0, 0.56, 0.18, 0.22 * pulse))
			_embers_layer.draw_circle(Vector2(ex, ey), sz, Color(1.0, 0.88, 0.46, 0.88 * pulse))
		else:
			_embers_layer.draw_circle(Vector2(ex, ey), sz, Color(0.66, 0.78, 1.0, 0.32 * pulse))

	# Subtle dark bottom vignette to ground foreground depth
	_embers_layer.draw_rect(Rect2(0.0, 668.0, max_w, 52.0), Color(0.03, 0.02, 0.05, 0.42))
