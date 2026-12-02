extends Node2D

## Frame-based Beastborne rig. Drop-in replacement for player_visuals.gd (same public API), built from the
## transparent PNG sequences that tools/Extract-BeastborneFrames.ps1 cuts out of the animation videos.
##
## Sword techniques (player.gd combo step -> clip):
##   0 slash_overhead  - overhead cleave
##   1 slash_backhand  - backhand-to-forehand sweep
##   2 thrust          - lunging stab
##   3 ground_slam     - leaping finisher that strikes the floor
##   heavy ground_wave - power move: floor strike that throws a shockwave
##
## Each attack maps its 0..1 progress onto a frame timeline so the impact flash lines up with the
## hit window in player.gd, whatever duration the combo spec chooses.
##
## To go back to the procedural rig, point Silhouette/Rig in scenes/main.tscn at player_visuals.gd again.

const FRAMES_DIR := "res://assets/art/Beastborne/frames"
const META_PATH := FRAMES_DIR + "/frames.json"

const COMBO_MOVES: Array[String] = ["slash_overhead", "slash_backhand", "thrust", "ground_slam"]
const HEAVY_MOVE := "ground_wave"

# [progress 0..1, frame index]; linear between keys. Frame numbers are from the extracted sequences.
const TIMELINES := {
	"slash_overhead": [[0.0, 2.0], [0.40, 8.0], [0.58, 10.0], [1.0, 16.0]],
	"slash_backhand": [[0.0, 5.0], [0.30, 8.0], [0.55, 10.0], [1.0, 13.0]],
	"thrust": [[0.0, 0.0], [0.25, 3.0], [0.50, 9.0], [1.0, 16.0]],
	"ground_slam": [[0.0, 0.0], [0.36, 15.0], [1.0, 36.0]],
	"ground_wave": [[0.0, 3.0], [0.34, 9.0], [1.0, 34.0]],
}

var anim_state := "idle"

var _textures: Dictionary = {}   # name -> Array[Texture2D]
var _offsets: Dictionary = {}    # name -> Vector2 (top-left of frame relative to the feet)
var _fps: Dictionary = {}
var _sprite: Sprite2D

var _time := 0.0
var _walk_phase := 0.0
var _move_blend := 0.0
var _land_squash := 0.0
var _jump_stretch := 0.0
var _hurt_recoil := 0.0
var _death_progress := 0.0

var _facing := 1.0
var _is_attacking := false
var _attack_norm := 0.0
var _is_airborne := false
var _jump_vel := 0.0
var _is_dead := false
var _is_beast := false
var _hit_flash := 0.0
var _invuln := 0.0

var _attack_move := "slash_overhead"
var _loaded := false


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	_sprite.centered = false
	add_child(_sprite)
	_loaded = _load_frames()
	_show("idle", 0)


func has_frames() -> bool:
	return _loaded


static func move_for_step(step: int, is_heavy: bool) -> String:
	if is_heavy:
		return HEAVY_MOVE
	return COMBO_MOVES[posmod(step, COMBO_MOVES.size())]


func get_part_names() -> PackedStringArray:
	return PackedStringArray()


func set_part_texture(_part_name: String, _texture: Texture2D) -> void:
	pass


func apply_equipment_visuals(weapon_cfg: Dictionary, armor_cfg: Dictionary) -> void:
	set_equipment_visuals(weapon_cfg, armor_cfg)


func set_equipment_visuals(_weapon_cfg: Dictionary, _armor_cfg: Dictionary) -> void:
	# The painted frames have the starter gear baked in; gear tiers are not re-coloured here.
	pass


func trigger_jump() -> void:
	_jump_stretch = 1.0


func trigger_land() -> void:
	_land_squash = 1.0


func trigger_footstep() -> void:
	pass


func trigger_hurt() -> void:
	_hurt_recoil = 1.0


func trigger_attack(combo_alt: bool) -> void:
	trigger_swing(1 if combo_alt else 0, false)


func trigger_swing(step: int, is_heavy: bool) -> void:
	_attack_move = move_for_step(step, is_heavy)
	_attack_norm = 0.0
	_is_attacking = true
	_apply_attack_frame()


func reset_visuals() -> void:
	anim_state = "idle"
	_walk_phase = 0.0
	_move_blend = 0.0
	_land_squash = 0.0
	_jump_stretch = 0.0
	_hurt_recoil = 0.0
	_death_progress = 0.0
	_is_attacking = false
	rotation_degrees = 0.0
	position = Vector2.ZERO
	modulate = Color.WHITE
	_show("idle", 0)


func sync_state(
	delta: float,
	facing: float,
	move_ratio: float,
	jump_height: float,
	jump_speed: float,
	is_attacking: bool,
	attack_elapsed: float,
	attack_duration: float,
	hit_flash_timer: float,
	invulnerability_timer: float,
	is_dead: bool,
	is_beast: bool
) -> void:
	_time += delta
	_facing = facing
	_is_attacking = is_attacking
	_attack_norm = clampf(attack_elapsed / maxf(attack_duration, 0.001), 0.0, 1.0) if is_attacking else 0.0
	_is_airborne = jump_height > 0.5
	_jump_vel = jump_speed
	_is_dead = is_dead
	_is_beast = is_beast
	_hit_flash = hit_flash_timer
	_invuln = invulnerability_timer

	var target_move := clampf(move_ratio, 0.0, 1.0) if (not is_dead and not is_attacking and not _is_airborne) else 0.0
	_move_blend = move_toward(_move_blend, target_move, delta * 14.0)
	if _move_blend > 0.05:
		_walk_phase += delta * float(_fps.get("walk", 24)) * lerpf(0.7, 1.2, _move_blend)

	_land_squash = maxf(_land_squash - delta * 6.5, 0.0)
	_jump_stretch = maxf(_jump_stretch - delta * 5.8, 0.0)
	_hurt_recoil = maxf(_hurt_recoil - delta * 4.8, 0.0)
	_death_progress = minf(_death_progress + delta * 3.0, 1.0) if is_dead else 0.0

	_update_anim_state_name()
	_update_frame()
	_apply_pose()


func _update_anim_state_name() -> void:
	if _is_dead:
		anim_state = "dead"
	elif _hurt_recoil > 0.35 and not _is_attacking:
		anim_state = "hurt"
	elif _is_attacking:
		anim_state = _attack_move
	elif _is_airborne:
		anim_state = "jump_rise" if _jump_vel > 0.0 else "jump_fall"
	elif _move_blend > 0.12:
		anim_state = "walk"
	else:
		anim_state = "idle"


func _update_frame() -> void:
	match anim_state:
		"walk":
			_show("walk", int(_walk_phase))
		"jump_rise":
			_show("walk", 2)
		"jump_fall":
			_show("walk", 6)
		"dead", "hurt", "idle":
			_show("idle", 0)
		_:
			_apply_attack_frame()


func _apply_attack_frame() -> void:
	if not _textures.has(_attack_move):
		return
	_show(_attack_move, int(round(_sample_timeline(_attack_move, _attack_norm))))


func _sample_timeline(move: String, u: float) -> float:
	var keys: Array = TIMELINES.get(move, [[0.0, 0.0], [1.0, 0.0]])
	for i in range(1, keys.size()):
		var a: Array = keys[i - 1]
		var b: Array = keys[i]
		if u <= float(b[0]) or i == keys.size() - 1:
			var span := maxf(float(b[0]) - float(a[0]), 0.0001)
			var t := clampf((u - float(a[0])) / span, 0.0, 1.0)
			return lerpf(float(a[1]), float(b[1]), t)
	return 0.0


func _show(anim: String, index: int) -> void:
	if _sprite == null or not _textures.has(anim):
		return
	var frames: Array = _textures[anim]
	if frames.is_empty():
		return
	var n := frames.size()
	var i := posmod(index, n) if bool(_loop_for(anim)) else clampi(index, 0, n - 1)
	_sprite.texture = frames[i]
	_sprite.position = _offsets.get(anim, Vector2.ZERO)


func _loop_for(anim: String) -> bool:
	return anim == "walk" or anim == "idle"


func _apply_pose() -> void:
	var base_scale := 1.10 if _is_beast else 1.0
	var breathe := 1.0 + sin(_time * 2.4) * 0.012 if anim_state == "idle" else 1.0
	var sx := 1.0 + _land_squash * 0.14 - _jump_stretch * 0.10
	var sy := (1.0 - _land_squash * 0.14 + _jump_stretch * 0.12) * breathe
	scale = Vector2(_facing * base_scale * sx, base_scale * sy)

	var tilt := 0.0
	var recoil_x := 0.0
	if anim_state == "jump_rise":
		tilt = -5.0
	elif anim_state == "jump_fall":
		tilt = 6.0
	if _hurt_recoil > 0.0:
		tilt -= 9.0 * _hurt_recoil
		recoil_x = -_facing * 7.0 * _hurt_recoil
	if _is_dead:
		tilt = 88.0 * _death_progress
		recoil_x = -_facing * 16.0 * _death_progress
	rotation_degrees = -_facing * tilt
	position = Vector2(recoil_x, 0.0)

	var tint := Color(1.12, 0.86, 0.82, 1.0) if _is_beast else Color.WHITE
	if _hit_flash > 0.0:
		tint = Color(1.0, 0.45, 0.45, 1.0)
	var alpha := 1.0
	if _is_dead:
		alpha = lerpf(1.0, 0.55, _death_progress)
	elif _invuln > 0.0:
		alpha = 0.6 + 0.4 * absf(sin(_time * 26.0))
	tint.a = alpha
	modulate = tint


# ---------------------------------------------------------------------------------------------
# Frame loading
# ---------------------------------------------------------------------------------------------

func _load_frames() -> bool:
	if not FileAccess.file_exists(META_PATH):
		push_warning("player_sprite_rig: %s missing - run tools/Extract-BeastborneFrames.ps1" % META_PATH)
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(META_PATH))
	if not (parsed is Dictionary) or not (parsed as Dictionary).has("animations"):
		push_warning("player_sprite_rig: could not parse %s" % META_PATH)
		return false
	var anims: Dictionary = (parsed as Dictionary)["animations"]
	for anim_name: String in anims.keys():
		var info: Dictionary = anims[anim_name]
		var list: Array[Texture2D] = []
		for i in range(int(info.get("frames", 0))):
			var tex := _load_texture("%s/%s/%s_%03d.png" % [FRAMES_DIR, anim_name, anim_name, i])
			if tex != null:
				list.append(tex)
		if list.is_empty():
			continue
		_textures[anim_name] = list
		var off: Array = info.get("offset", [0, 0])
		_offsets[anim_name] = Vector2(float(off[0]), float(off[1]))
		_fps[anim_name] = float(info.get("fps", 24))
	return _textures.has("idle")


func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is Texture2D:
			return res
	# Not imported yet (fresh checkout before the editor ran an import): decode the PNG directly.
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)
