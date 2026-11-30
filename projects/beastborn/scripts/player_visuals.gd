extends Node2D

## Articulated dark-fantasy 2D player rig with Magicraft-inspired bold ink outlines,
## cel-shading, secondary cape/scarf physics, alternating 2-hit sword sweep arcs,
## squash-and-stretch jumps, and per-part PNG sprite swap slots.

const INK := Color(0.06, 0.05, 0.09, 1.0)
const INK_W := 2.6

# Cel-shaded dark-fantasy escaped warrior palette
const SKIN_BASE := Color(0.88, 0.68, 0.54, 1.0)
const SKIN_SHADE := Color(0.68, 0.46, 0.36, 1.0)
const HAIR_BASE := Color(0.14, 0.11, 0.15, 1.0)
const HAIR_HI := Color(0.28, 0.23, 0.32, 1.0)
const TUNIC_BASE := Color(0.28, 0.21, 0.19, 1.0)
const TUNIC_SHADE := Color(0.17, 0.12, 0.12, 1.0)
const LEATHER_BASE := Color(0.42, 0.27, 0.18, 1.0)
const LEATHER_SHADE := Color(0.26, 0.16, 0.11, 1.0)
const BELT_GOLD := Color(0.84, 0.64, 0.28, 1.0)
const CLOAK_BASE := Color(0.64, 0.16, 0.17, 1.0)
const CLOAK_SHADE := Color(0.38, 0.09, 0.11, 1.0)
const CLOAK_HI := Color(0.82, 0.26, 0.24, 1.0)
const BOOT_BASE := Color(0.18, 0.15, 0.16, 1.0)
const BOOT_SHADE := Color(0.10, 0.08, 0.10, 1.0)
const STEEL_BASE := Color(0.84, 0.89, 0.96, 1.0)
const STEEL_SHADE := Color(0.46, 0.54, 0.66, 1.0)
const STEEL_HI := Color(0.98, 0.99, 1.0, 1.0)

var anim_state := "idle"
var _time := 0.0
var _walk_phase := 0.0
var _land_squash := 0.0
var _jump_stretch := 0.0
var _hurt_recoil := 0.0
var _death_progress := 0.0
var _move_blend := 0.0
var _slash_trail_alpha := 0.0
var _slash_combo_step := 0
var _slash_is_heavy := false
var _slash_progress := 0.0

var _facing := 1.0
var _is_attacking := false
var _attack_norm := 0.0
var _is_airborne := false
var _jump_vel := 0.0
var _is_dead := false
var _is_beast := false
var _hit_flash := 0.0
var _invuln := 0.0

# Dynamic equipment tier visuals (updated live from Blacksmith Shop / Save load)
var _blade_col := STEEL_BASE
var _blade_shade := STEEL_SHADE
var _blade_trail := Color(0.58, 0.82, 1.0, 1.0)
var _weapon_tier := 1
var _tunic_col := TUNIC_BASE
var _tunic_shade := TUNIC_SHADE
var _pauldron_col := Color(0.32, 0.35, 0.44, 1.0)
var _armor_tier := 1

# Optional per-part Texture2D overrides so illustrator PNGs drop straight in
# without rewriting animation or combat logic.
var _part_textures: Dictionary = {}
var _part_sprites: Dictionary = {}
var _part_nodes: Dictionary = {}

# Procedural ground dust puffs (in local rig space)
var _dust_puffs: Array[Dictionary] = []

# Articulated joint pivots (populated in _ready)
var root_pivot: Node2D
var cloak_pivot: Node2D
var back_arm_pivot: Node2D
var back_leg_pivot: Node2D
var front_leg_pivot: Node2D
var torso_pivot: Node2D
var head_pivot: Node2D
var front_arm_pivot: Node2D
var sword_pivot: Node2D
var slash_layer: Node2D
var dust_layer: Node2D


func _ready() -> void:
	_build_rig()


func set_part_texture(part_name: String, texture: Texture2D) -> void:
	_part_textures[part_name] = texture
	if _part_sprites.has(part_name):
		var sp: Sprite2D = _part_sprites[part_name]
		sp.texture = texture
		sp.visible = (texture != null)
	if _part_nodes.has(part_name):
		var drawer: Node2D = _part_nodes[part_name]
		drawer.visible = (texture == null)


func get_part_names() -> PackedStringArray:
	return PackedStringArray([
		"cloak", "back_arm", "back_leg", "front_leg",
		"torso", "head", "front_arm", "sword",
	])


func apply_equipment_visuals(weapon_cfg: Dictionary, armor_cfg: Dictionary) -> void:
	set_equipment_visuals(weapon_cfg, armor_cfg)


func set_equipment_visuals(weapon_cfg: Dictionary, armor_cfg: Dictionary) -> void:
	if not weapon_cfg.is_empty():
		_blade_col = weapon_cfg.get("blade_color", STEEL_BASE)
		_blade_shade = _blade_col.darkened(0.42)
		_blade_trail = weapon_cfg.get("trail_color", Color(0.58, 0.82, 1.0, 1.0))
		_weapon_tier = int(weapon_cfg.get("tier", 1))
	if not armor_cfg.is_empty():
		_tunic_col = armor_cfg.get("tunic_color", TUNIC_BASE)
		_tunic_shade = _tunic_col.darkened(0.38)
		_pauldron_col = armor_cfg.get("pauldron_color", Color(0.32, 0.35, 0.44, 1.0))
		_armor_tier = int(armor_cfg.get("tier", 1))
	for k: Variant in _part_nodes.keys():
		var n: Node2D = _part_nodes[k]
		if n != null:
			n.queue_redraw()


func trigger_jump() -> void:
	_jump_stretch = 1.0
	_spawn_dust(Vector2(0.0, 0.0), 4, 1.0)


func trigger_land() -> void:
	_land_squash = 1.0
	_spawn_dust(Vector2(0.0, 0.0), 5, 1.2)


func trigger_footstep() -> void:
	_spawn_dust(Vector2(-8.0, 0.0), 2, 0.65)


func trigger_hurt() -> void:
	_hurt_recoil = 1.0


func trigger_attack(combo_alt: bool) -> void:
	trigger_swing(1 if combo_alt else 0, false)


func trigger_swing(step: int, is_heavy: bool) -> void:
	_slash_combo_step = step
	_slash_is_heavy = is_heavy
	_slash_trail_alpha = 1.0
	_slash_progress = 0.0
	if is_heavy:
		_spawn_dust(Vector2(-10.0, 0.0), 6, 1.35)
	elif step == 2:
		_spawn_dust(Vector2(-8.0, 0.0), 4, 1.05)


func reset_visuals() -> void:
	anim_state = "idle"
	_walk_phase = 0.0
	_land_squash = 0.0
	_jump_stretch = 0.0
	_hurt_recoil = 0.0
	_death_progress = 0.0
	_move_blend = 0.0
	_slash_trail_alpha = 0.0
	_slash_progress = 0.0
	_dust_puffs.clear()
	if root_pivot != null:
		root_pivot.scale = Vector2.ONE
		root_pivot.rotation_degrees = 0.0
		root_pivot.position = Vector2.ZERO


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
		_walk_phase += delta * lerpf(8.0, 16.5, _move_blend)

	_land_squash = maxf(_land_squash - delta * 6.5, 0.0)
	_jump_stretch = maxf(_jump_stretch - delta * 5.8, 0.0)
	_hurt_recoil = maxf(_hurt_recoil - delta * 4.8, 0.0)

	if is_dead:
		_death_progress = minf(_death_progress + delta * 4.5, 1.0)
	else:
		_death_progress = 0.0

	if is_attacking:
		_slash_progress = _attack_norm
		if _attack_norm >= 0.14 and _attack_norm <= 0.78:
			_slash_trail_alpha = 1.0
		else:
			_slash_trail_alpha = maxf(_slash_trail_alpha - delta * 8.0, 0.0)
	else:
		_slash_trail_alpha = maxf(_slash_trail_alpha - delta * 9.0, 0.0)

	_update_anim_state_name()
	_update_dust(delta)
	_apply_pose()


func _update_anim_state_name() -> void:
	if _is_dead:
		anim_state = "dead"
	elif _hurt_recoil > 0.35:
		anim_state = "hurt"
	elif _is_attacking:
		if _slash_is_heavy:
			anim_state = "power_cleave"
		elif _slash_combo_step == 2:
			anim_state = "attack_finisher"
		elif _slash_combo_step == 1:
			anim_state = "attack_up"
		else:
			anim_state = "attack_down"
	elif _is_airborne:
		anim_state = "jump_rise" if _jump_vel > 0.0 else "jump_fall"
	elif _move_blend > 0.12:
		anim_state = "walk"
	else:
		anim_state = "idle"


func _apply_pose() -> void:
	if root_pivot == null:
		return

	var base_scale := 1.10 if _is_beast else 1.0
	var sx := 1.0 + _land_squash * 0.16 - _jump_stretch * 0.11
	var sy := 1.0 - _land_squash * 0.16 + _jump_stretch * 0.12
	scale = Vector2(_facing * base_scale, base_scale)
	root_pivot.scale = Vector2(sx, sy)

	# Modulate (hit flash / invulnerability blink / death tint)
	if _is_dead:
		modulate = Color(0.62, 0.56, 0.60, 0.90)
	elif _hit_flash > 0.0:
		modulate = Color(1.55, 0.82, 0.80, 1.0)
	elif _invuln > 0.0:
		var blink := fmod(_invuln * 18.0, 2.0) < 1.0
		modulate = Color(1.0, 1.0, 1.0, 0.55 if blink else 0.98)
	else:
		modulate = Color(1.0, 1.0, 1.0, 1.0)

	if _is_dead:
		var dp := _ease_out(_death_progress)
		root_pivot.position = Vector2(-10.0 * dp, 6.0 * dp)
		root_pivot.rotation_degrees = -86.0 * dp
		torso_pivot.rotation_degrees = 8.0 * dp
		head_pivot.rotation_degrees = -12.0 * dp
		front_leg_pivot.rotation_degrees = 14.0 * dp
		back_leg_pivot.rotation_degrees = -10.0 * dp
		front_arm_pivot.rotation_degrees = 42.0 * dp
		back_arm_pivot.rotation_degrees = -26.0 * dp
		sword_pivot.rotation_degrees = 32.0 * dp
		cloak_pivot.rotation_degrees = 18.0 * dp
		_queue_dynamic_redraws()
		return

	# Base idle breathing
	var breath := sin(_time * 3.1)
	var stride := sin(_walk_phase)
	var stride_lift := absf(cos(_walk_phase))

	var body_bob := breath * 1.6 * (1.0 - _move_blend) - stride_lift * 6.0 * _move_blend
	var body_lean := 12.0 * _move_blend - _hurt_recoil * 18.0

	var front_leg_rot := stride * 40.0 * _move_blend
	var back_leg_rot := -stride * 40.0 * _move_blend
	var back_arm_rot := stride * 34.0 * _move_blend - 10.0
	var front_arm_rot := -stride * 26.0 * _move_blend + 8.0 + breath * 2.5
	var sword_rot := -18.0 + breath * 3.0
	var head_rot := -body_lean * 0.35 + breath * 1.8
	var cloak_rot := 8.0 + _move_blend * 28.0 + sin(_time * 4.8 + _walk_phase * 0.5) * (4.5 + _move_blend * 6.5)

	# Airborne jump pose
	if _is_airborne:
		var air_t := clampf(_jump_vel / 440.0, -1.0, 1.0)
		body_bob = -2.0
		body_lean = 6.0 - air_t * 6.0
		front_leg_rot = -32.0 if air_t > 0.0 else 18.0
		back_leg_rot = 26.0 if air_t > 0.0 else -14.0
		back_arm_rot = -38.0 if air_t > 0.0 else -58.0
		front_arm_rot = -12.0
		cloak_rot = 28.0 + (1.0 - air_t) * 16.0

	# Hurt recoil pose
	if _hurt_recoil > 0.05:
		front_arm_rot -= _hurt_recoil * 26.0
		back_arm_rot += _hurt_recoil * 20.0
		head_rot -= _hurt_recoil * 16.0

	# Full 3-hit Combo + Power Move Sword Sweeps
	if _is_attacking:
		var u := _attack_norm
		if _slash_is_heavy:
			# Power Move: Deep molten coil -> huge lunging sundering cleave
			if u < 0.28:
				var p := u / 0.28
				body_lean = lerpf(0.0, -24.0, p)
				body_bob = 5.0 * p
				front_arm_rot = lerpf(8.0, -142.0, p)
				sword_rot = lerpf(-18.0, -48.0, p)
				back_arm_rot = lerpf(-10.0, 48.0, p)
				front_leg_rot = -22.0 * p
				back_leg_rot = 24.0 * p
				cloak_rot = 16.0
			elif u < 0.72:
				var p := _ease_out((u - 0.28) / 0.44)
				body_lean = lerpf(-24.0, 28.0, p)
				body_bob = lerpf(5.0, -5.0, p)
				front_arm_rot = lerpf(-142.0, 78.0, p)
				sword_rot = lerpf(-48.0, 70.0, p)
				back_arm_rot = lerpf(48.0, -64.0, p)
				front_leg_rot = lerpf(-22.0, 34.0, p)
				back_leg_rot = lerpf(24.0, -36.0, p)
				cloak_rot = 48.0 + 16.0 * p
			else:
				var p := (u - 0.72) / 0.28
				body_lean = lerpf(28.0, 6.0, p)
				front_arm_rot = lerpf(78.0, 14.0, p)
				sword_rot = lerpf(70.0, -14.0, p)
				back_arm_rot = lerpf(-64.0, -12.0, p)
		elif _slash_combo_step == 2:
			# Hit 3 Finisher: Heavy lunging overhead cleave
			if u < 0.24:
				var p := u / 0.24
				body_lean = lerpf(0.0, -19.0, p)
				front_arm_rot = lerpf(8.0, -132.0, p)
				sword_rot = lerpf(-18.0, -42.0, p)
				back_arm_rot = lerpf(-10.0, 40.0, p)
				front_leg_rot = -18.0 * p
				back_leg_rot = 20.0 * p
			elif u < 0.70:
				var p := _ease_out((u - 0.24) / 0.46)
				body_lean = lerpf(-19.0, 24.0, p)
				front_arm_rot = lerpf(-132.0, 72.0, p)
				sword_rot = lerpf(-42.0, 64.0, p)
				back_arm_rot = lerpf(40.0, -56.0, p)
				front_leg_rot = lerpf(-18.0, 28.0, p)
				back_leg_rot = lerpf(20.0, -30.0, p)
				cloak_rot = 44.0 + 14.0 * p
			else:
				var p := (u - 0.70) / 0.30
				body_lean = lerpf(24.0, 4.0, p)
				front_arm_rot = lerpf(72.0, 12.0, p)
				sword_rot = lerpf(64.0, -14.0, p)
				back_arm_rot = lerpf(-56.0, -12.0, p)
		elif _slash_combo_step == 1:
			# Hit 2: Rising diagonal riposte slash
			if u < 0.20:
				var p := u / 0.20
				body_lean = lerpf(4.0, 16.0, p)
				front_arm_rot = lerpf(12.0, 70.0, p)
				sword_rot = lerpf(-12.0, 60.0, p)
				back_arm_rot = -34.0 * p
			elif u < 0.68:
				var p := _ease_out((u - 0.20) / 0.48)
				body_lean = lerpf(16.0, -14.0, p)
				front_arm_rot = lerpf(70.0, -104.0, p)
				sword_rot = lerpf(60.0, -36.0, p)
				back_arm_rot = lerpf(-34.0, 38.0, p)
				cloak_rot = 34.0 + 14.0 * p
			else:
				var p := (u - 0.68) / 0.32
				body_lean = lerpf(-14.0, 2.0, p)
				front_arm_rot = lerpf(-104.0, 8.0, p)
				sword_rot = lerpf(-36.0, -18.0, p)
				back_arm_rot = lerpf(38.0, -10.0, p)
		else:
			# Hit 1: Snappy downward-forward slash
			if u < 0.20:
				var p := u / 0.20
				body_lean = lerpf(0.0, -13.0, p)
				front_arm_rot = lerpf(8.0, -106.0, p)
				sword_rot = lerpf(-18.0, -30.0, p)
				back_arm_rot = lerpf(-10.0, 28.0, p)
				front_leg_rot = -12.0 * p
				back_leg_rot = 14.0 * p
			elif u < 0.68:
				var p := _ease_out((u - 0.20) / 0.48)
				body_lean = lerpf(-13.0, 18.0, p)
				front_arm_rot = lerpf(-106.0, 58.0, p)
				sword_rot = lerpf(-30.0, 52.0, p)
				back_arm_rot = lerpf(28.0, -44.0, p)
				front_leg_rot = lerpf(-12.0, 22.0, p)
				back_leg_rot = lerpf(14.0, -24.0, p)
				cloak_rot = 36.0 + 12.0 * p
			else:
				var p := (u - 0.68) / 0.32
				body_lean = lerpf(18.0, 4.0, p)
				front_arm_rot = lerpf(58.0, 12.0, p)
				sword_rot = lerpf(52.0, -12.0, p)
				back_arm_rot = lerpf(-44.0, -12.0, p)

		head_rot = -body_lean * 0.45

	root_pivot.position = Vector2(-_hurt_recoil * 7.0, body_bob)
	root_pivot.rotation_degrees = 0.0
	torso_pivot.rotation_degrees = body_lean
	head_pivot.rotation_degrees = head_rot
	front_leg_pivot.rotation_degrees = front_leg_rot
	back_leg_pivot.rotation_degrees = back_leg_rot
	back_arm_pivot.rotation_degrees = back_arm_rot
	front_arm_pivot.rotation_degrees = front_arm_rot
	sword_pivot.rotation_degrees = sword_rot
	cloak_pivot.rotation_degrees = cloak_rot

	_queue_dynamic_redraws()


func _queue_dynamic_redraws() -> void:
	if slash_layer != null:
		slash_layer.queue_redraw()
	if dust_layer != null:
		dust_layer.queue_redraw()
	if _part_nodes.has("cloak"):
		(_part_nodes["cloak"] as Node2D).queue_redraw()
	if _part_nodes.has("head"):
		(_part_nodes["head"] as Node2D).queue_redraw()


func _ease_out(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - c, 3.0)


func _spawn_dust(offset: Vector2, count: int, power: float) -> void:
	for i in range(count):
		var spread := (float(i) - float(count - 1) * 0.5) * 9.0
		_dust_puffs.append({
			"pos": offset + Vector2(spread, -2.0),
			"vel": Vector2(spread * 2.2 - 24.0 * _move_blend, -18.0 * power - float(i % 2) * 10.0),
			"age": 0.0,
			"life": 0.28 + float(i % 3) * 0.06,
			"radius": (4.5 + float(i % 2) * 2.5) * power,
		})


func _update_dust(delta: float) -> void:
	if _dust_puffs.is_empty():
		return
	var kept: Array[Dictionary] = []
	for p in _dust_puffs:
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) < float(p["life"]):
			p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
			p["vel"] = (p["vel"] as Vector2) * (1.0 - minf(delta * 4.5, 0.9))
			kept.append(p)
	_dust_puffs = kept


func _build_rig() -> void:
	dust_layer = Node2D.new()
	dust_layer.name = "DustLayer"
	dust_layer.draw.connect(_draw_dust_layer)
	add_child(dust_layer)

	root_pivot = Node2D.new()
	root_pivot.name = "RootPivot"
	add_child(root_pivot)

	# 1. Flowing crimson warrior cloak (behind torso)
	cloak_pivot = _make_joint("CloakPivot", root_pivot, Vector2(-10.0, -78.0))
	_attach_part("cloak", cloak_pivot, _draw_cloak)

	# 2. Back arm (behind torso)
	back_arm_pivot = _make_joint("BackArmPivot", root_pivot, Vector2(-8.0, -72.0))
	_attach_part("back_arm", back_arm_pivot, _draw_back_arm)

	# 3. Back leg
	back_leg_pivot = _make_joint("BackLegPivot", root_pivot, Vector2(-7.0, -38.0))
	_attach_part("back_leg", back_leg_pivot, _draw_back_leg)

	# 4. Front leg
	front_leg_pivot = _make_joint("FrontLegPivot", root_pivot, Vector2(7.0, -38.0))
	_attach_part("front_leg", front_leg_pivot, _draw_front_leg)

	# 5. Torso (upper body parent for head & weapon arm)
	torso_pivot = _make_joint("TorsoPivot", root_pivot, Vector2(0.0, -40.0))
	_attach_part("torso", torso_pivot, _draw_torso)

	# 6. Head & windswept dark hair
	head_pivot = _make_joint("HeadPivot", torso_pivot, Vector2(1.0, -44.0))
	_attach_part("head", head_pivot, _draw_head)

	# 7. Front weapon arm + sword
	front_arm_pivot = _make_joint("FrontArmPivot", torso_pivot, Vector2(8.0, -32.0))
	_attach_part("front_arm", front_arm_pivot, _draw_front_arm)

	sword_pivot = _make_joint("SwordPivot", front_arm_pivot, Vector2(8.0, 22.0))
	_attach_part("sword", sword_pivot, _draw_sword)

	# 8. Glowing Magicraft-style crescent sword sweep overlay
	slash_layer = Node2D.new()
	slash_layer.name = "SlashLayer"
	slash_layer.z_index = 4
	slash_layer.draw.connect(_draw_slash_layer)
	add_child(slash_layer)


func _make_joint(joint_name: String, parent: Node2D, offset: Vector2) -> Node2D:
	var n := Node2D.new()
	n.name = joint_name
	n.position = offset
	parent.add_child(n)
	return n


func _attach_part(part_name: String, joint: Node2D, draw_cb: Callable) -> void:
	var drawer := Node2D.new()
	drawer.name = part_name.capitalize() + "Vector"
	drawer.draw.connect(draw_cb.bind(drawer))
	joint.add_child(drawer)
	_part_nodes[part_name] = drawer

	var sprite := Sprite2D.new()
	sprite.name = part_name.capitalize() + "Sprite"
	sprite.visible = false
	joint.add_child(sprite)
	_part_sprites[part_name] = sprite


func _draw_ink_poly(canvas: CanvasItem, pts: PackedVector2Array, fill: Color, outline_w: float = INK_W) -> void:
	canvas.draw_colored_polygon(pts, fill)
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	canvas.draw_polyline(closed, INK, outline_w, true)


func _draw_cloak(c: CanvasItem) -> void:
	var wave := sin(_time * 5.2 + _walk_phase * 0.6) * (4.0 + _move_blend * 4.5)
	var pts := PackedVector2Array([
		Vector2(-2.0, -4.0),
		Vector2(14.0, -2.0),
		Vector2(8.0, 44.0),
		Vector2(-12.0 + wave * 0.4, 58.0),
		Vector2(-26.0 + wave, 52.0),
		Vector2(-20.0 + wave * 0.6, 36.0),
		Vector2(-32.0 + wave * 0.8, 22.0),
		Vector2(-18.0, 4.0),
	])
	_draw_ink_poly(c, pts, CLOAK_BASE)
	# Cel shadow fold
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(-6.0, 6.0),
		Vector2(8.0, 4.0),
		Vector2(6.0, 42.0),
		Vector2(-10.0 + wave * 0.4, 52.0),
		Vector2(-15.0 + wave * 0.5, 30.0),
	]), CLOAK_SHADE)
	# Rim highlight on top fold
	c.draw_line(Vector2(-16.0, 4.0), Vector2(-26.0 + wave * 0.7, 22.0), CLOAK_HI, 2.2, true)


func _draw_back_leg(c: CanvasItem) -> void:
	var pts := PackedVector2Array([
		Vector2(-7.0, -2.0),
		Vector2(7.0, -2.0),
		Vector2(8.0, 26.0),
		Vector2(13.0, 34.0),
		Vector2(12.0, 38.0),
		Vector2(-7.0, 38.0),
		Vector2(-8.0, 22.0),
	])
	_draw_ink_poly(c, pts, BOOT_SHADE)
	# Leather knee wrap
	c.draw_rect(Rect2(-6.0, 12.0, 12.0, 6.0), LEATHER_SHADE)


func _draw_front_leg(c: CanvasItem) -> void:
	var pts := PackedVector2Array([
		Vector2(-8.0, -2.0),
		Vector2(8.0, -2.0),
		Vector2(9.0, 26.0),
		Vector2(15.0, 34.0),
		Vector2(14.0, 38.0),
		Vector2(-7.0, 38.0),
		Vector2(-8.0, 22.0),
	])
	_draw_ink_poly(c, pts, BOOT_BASE)
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(-6.0, 0.0), Vector2(0.0, 0.0), Vector2(0.0, 36.0), Vector2(-6.0, 36.0),
	]), BOOT_SHADE)
	# Fur-trimmed barbarian boot cuff (matches reference art!)
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-10.0, 11.0), Vector2(-4.0, 14.0), Vector2(2.0, 10.0),
		Vector2(10.0, 13.0), Vector2(10.0, 22.0), Vector2(4.0, 20.0),
		Vector2(-3.0, 23.0), Vector2(-10.0, 20.0),
	]), Color(0.76, 0.65, 0.50, 1.0), 1.9)


func _draw_back_arm(c: CanvasItem) -> void:
	var pts := PackedVector2Array([
		Vector2(-6.0, -4.0),
		Vector2(6.0, -4.0),
		Vector2(7.0, 24.0),
		Vector2(-5.0, 24.0),
	])
	_draw_ink_poly(c, pts, SKIN_SHADE)
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-6.0, 11.0), Vector2(7.0, 11.0), Vector2(7.0, 22.0), Vector2(-5.0, 22.0),
	]), LEATHER_SHADE, 1.8)


func _draw_torso(c: CanvasItem) -> void:
	# Heroic tapered dark-fantasy tunic
	var pts := PackedVector2Array([
		Vector2(-17.0, -38.0),
		Vector2(18.0, -38.0),
		Vector2(21.0, -18.0),
		Vector2(15.0, 4.0),
		Vector2(-16.0, 4.0),
		Vector2(-20.0, -18.0),
	])
	_draw_ink_poly(c, pts, _tunic_col)

	# Cel-shaded left torso shadow
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(-16.0, -36.0),
		Vector2(-2.0, -36.0),
		Vector2(-3.0, 2.0),
		Vector2(-15.0, 2.0),
		Vector2(-18.0, -18.0),
	]), _tunic_shade)

	# Diagonal leather baldric strap across chest (or plate chestband at Tier 3+)
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-15.0, -36.0),
		Vector2(-6.0, -36.0),
		Vector2(15.0, -6.0),
		Vector2(6.0, -6.0),
	]), _pauldron_col if _armor_tier >= 3 else LEATHER_BASE, 1.8)

	# Armored left shoulder pauldron (scales up at higher tiers)
	var p_scale := 1.0 + float(maxi(_armor_tier - 1, 0)) * 0.08
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-22.0 * p_scale, -37.0),
		Vector2(-5.0, -43.0 * p_scale),
		Vector2(2.0, -34.0),
		Vector2(-12.0, -25.0),
		Vector2(-23.0 * p_scale, -29.0),
	]), _pauldron_col, 2.2)

	# Waist belt + bronze buckle
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-17.0, -10.0), Vector2(17.0, -10.0),
		Vector2(16.0, -1.0), Vector2(-17.0, -1.0),
	]), LEATHER_SHADE, 2.0)
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(1.0, -11.0), Vector2(11.0, -11.0),
		Vector2(11.0, 0.0), Vector2(1.0, 0.0),
	]), BELT_GOLD, 1.8)

	# Crimson collar scarf wrap
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-16.0, -42.0),
		Vector2(16.0, -41.0),
		Vector2(14.0, -31.0),
		Vector2(-15.0, -32.0),
	]), CLOAK_BASE, 2.0)


func _draw_head(c: CanvasItem) -> void:
	# Face silhouette with strong chin & jaw
	var face := PackedVector2Array([
		Vector2(-12.0, -2.0),
		Vector2(-14.0, -16.0),
		Vector2(-8.0, -28.0),
		Vector2(10.0, -28.0),
		Vector2(16.0, -17.0),
		Vector2(19.0, -11.0),
		Vector2(14.0, -7.0),
		Vector2(12.0, -1.0),
	])
	_draw_ink_poly(c, face, SKIN_BASE)
	# Chin & cheek cel shadow
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(-12.0, -4.0), Vector2(-13.0, -16.0),
		Vector2(-3.0, -16.0), Vector2(-2.0, -3.0),
	]), SKIN_SHADE)

	# Expressive fierce eye & brow (Conan/Magicraft readability)
	c.draw_rect(Rect2(5.0, -17.0, 6.0, 4.0), Color(0.96, 0.96, 0.98, 1.0))
	c.draw_rect(Rect2(8.0, -16.5, 3.0, 3.0), Color(0.10, 0.12, 0.18, 1.0))
	c.draw_line(Vector2(3.0, -20.0), Vector2(13.0, -18.0), INK, 2.4, true)

	# Windswept dark warrior hair + highlight crest
	var hair := PackedVector2Array([
		Vector2(-18.0, -8.0),
		Vector2(-24.0, -16.0),
		Vector2(-17.0, -25.0),
		Vector2(-14.0, -34.0),
		Vector2(1.0, -37.0),
		Vector2(15.0, -32.0),
		Vector2(20.0, -23.0),
		Vector2(11.0, -25.0),
		Vector2(-3.0, -23.0),
		Vector2(-9.0, -15.0),
		Vector2(-11.0, -6.0),
	])
	_draw_ink_poly(c, hair, HAIR_BASE)
	c.draw_line(Vector2(-10.0, -31.0), Vector2(11.0, -29.0), HAIR_HI, 2.4, true)

	# Iconic flowing crimson Conan headband + trailing ribbon
	var tail_wave := sin(_time * 7.0 + _walk_phase * 0.7) * (3.0 + _move_blend * 4.5)
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-16.0, -24.0), Vector2(16.0, -24.0),
		Vector2(17.0, -19.0), Vector2(-16.0, -19.0),
	]), CLOAK_BASE, 1.8)
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-15.0, -23.0), Vector2(-34.0, -27.0 + tail_wave),
		Vector2(-29.0, -19.0 + tail_wave), Vector2(-15.0, -20.0),
	]), CLOAK_HI, 1.7)


func _draw_front_arm(c: CanvasItem) -> void:
	# Muscular upper arm + leather gauntlet bracer + gripping hand
	var arm := PackedVector2Array([
		Vector2(-6.0, -4.0),
		Vector2(7.0, -4.0),
		Vector2(10.0, 24.0),
		Vector2(-2.0, 25.0),
	])
	_draw_ink_poly(c, arm, SKIN_BASE)
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-4.0, 10.0), Vector2(9.0, 9.0),
		Vector2(11.0, 22.0), Vector2(-2.0, 23.0),
	]), LEATHER_BASE, 2.0)
	# Hand gripping hilt
	c.draw_circle(Vector2(6.0, 23.0), 5.5, SKIN_BASE)
	c.draw_arc(Vector2(6.0, 23.0), 5.5, 0.0, TAU, 12, INK, 2.0, true)


func _draw_sword(c: CanvasItem) -> void:
	# Dynamic dark-fantasy sword scaling up from Shortsword (Tier 1) to Beastborne Greatsword (Tier 6)
	var len_mul := 1.0 + float(maxi(_weapon_tier - 1, 0)) * 0.08
	var wid_mul := 1.0 + float(maxi(_weapon_tier - 1, 0)) * 0.07
	var blade := PackedVector2Array([
		Vector2(-4.5 * wid_mul, -2.0),
		Vector2(5.5 * wid_mul, -2.0),
		Vector2(7.5 * wid_mul, -48.0 * len_mul),
		Vector2(1.0, -62.0 * len_mul),
		Vector2(-5.5 * wid_mul, -48.0 * len_mul),
	])
	_draw_ink_poly(c, blade, _blade_col, 2.4)

	# Shaded back edge & bright front edge highlight
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(-4.0 * wid_mul, -4.0), Vector2(0.5, -4.0),
		Vector2(0.8, -58.0 * len_mul), Vector2(-4.5 * wid_mul, -47.0 * len_mul),
	]), _blade_shade)
	c.draw_line(Vector2(4.2 * wid_mul, -5.0), Vector2(5.5 * wid_mul, -46.0 * len_mul), STEEL_HI, 2.0, true)
	c.draw_line(Vector2(0.8, -6.0), Vector2(0.8, -42.0 * len_mul), _blade_trail if _weapon_tier >= 4 else Color(0.32, 0.38, 0.48, 0.8), 1.8, true)

	# Ornate crossguard & pommel
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-13.0, -3.0), Vector2(14.0, -3.0),
		Vector2(11.0, 4.0), Vector2(-10.0, 4.0),
	]), BELT_GOLD, 2.0)
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-3.0, 4.0), Vector2(4.0, 4.0),
		Vector2(4.0, 15.0), Vector2(-3.0, 15.0),
	]), LEATHER_SHADE, 1.8)
	c.draw_circle(Vector2(0.5, 17.5), 4.2, BELT_GOLD)
	c.draw_arc(Vector2(0.5, 17.5), 4.2, 0.0, TAU, 10, INK, 1.8, true)


func _draw_slash_layer() -> void:
	if _is_dead:
		return

	# Charge flare during Power Move wind-up
	if _is_attacking and _slash_is_heavy and _slash_progress < 0.28:
		var charge_t := _slash_progress / 0.28
		var charge_pos := Vector2(-12.0, -96.0)
		slash_layer.draw_circle(charge_pos, 26.0 * (0.5 + 0.6 * charge_t), Color(1.0, 0.52, 0.14, 0.32 * charge_t))
		slash_layer.draw_circle(charge_pos, 12.0 * (0.5 + 0.5 * charge_t), Color(1.0, 0.92, 0.54, 0.72 * charge_t))
		return

	if _slash_trail_alpha <= 0.02:
		return

	var alpha := clampf(_slash_trail_alpha, 0.0, 1.0)
	var center := Vector2(18.0 if _slash_is_heavy else 14.0, -60.0)
	var start_deg := -112.0
	var end_deg := 52.0
	var r_in := 44.0
	var r_out := 86.0
	var outer_col := Color(_blade_trail.r, _blade_trail.g, _blade_trail.b, 0.62 * alpha)
	var core_col := Color(0.96, 0.98, 1.0, 0.94 * alpha)

	if _slash_is_heavy:
		start_deg = -142.0
		end_deg = 70.0
		r_in = 48.0
		r_out = 122.0
		outer_col = Color(0.98, 0.34, 0.16, 0.78 * alpha)
		core_col = Color(1.0, 0.92, 0.54, 0.96 * alpha)
	elif _slash_combo_step == 2:
		start_deg = -130.0
		end_deg = 62.0
		r_in = 46.0
		r_out = 104.0
		outer_col = Color(1.0, 0.70, 0.24, 0.72 * alpha)
		core_col = Color(1.0, 0.96, 0.78, 0.95 * alpha)
	elif _slash_combo_step == 1:
		start_deg = 60.0
		end_deg = -104.0
		r_in = 44.0
		r_out = 90.0

	if _is_beast:
		outer_col = Color(1.0, 0.48, 0.18, 0.78 * alpha)
		core_col = Color(1.0, 0.92, 0.60, 0.96 * alpha)

	var sweep_start := 0.24 if _slash_is_heavy else 0.16
	var sweep_t := clampf((_slash_progress - sweep_start) / 0.52, 0.05, 1.0)
	var cur_end := lerpf(start_deg, end_deg, _ease_out(sweep_t))
	var tail_start := lerpf(start_deg, cur_end, maxf(sweep_t - 0.58, 0.0))

	_draw_crescent_arc(slash_layer, center, r_in, r_out, deg_to_rad(tail_start), deg_to_rad(cur_end), outer_col)
	_draw_crescent_arc(slash_layer, center, r_in + 14.0, r_out - 4.0, deg_to_rad(lerpf(tail_start, cur_end, 0.22)), deg_to_rad(cur_end), core_col)

	# Trailing sparks along the slash edge
	var spark_count := 7 if _slash_is_heavy else 4
	for i in range(spark_count):
		var a := deg_to_rad(lerpf(tail_start, cur_end, float(i + 1) / float(spark_count + 0.5)))
		var r := (r_out - 10.0) + float(i % 2) * 14.0
		var sp := center + Vector2(cos(a), sin(a)) * r
		slash_layer.draw_circle(sp, (3.8 if _slash_is_heavy else 2.8) * alpha, core_col)


func _draw_crescent_arc(
	canvas: CanvasItem,
	center: Vector2,
	r_inner: float,
	r_outer: float,
	a0: float,
	a1: float,
	col: Color
) -> void:
	if absf(a1 - a0) < 0.03:
		return
	var steps := 14
	var r_mid := (r_inner + r_outer) * 0.5
	var max_half := maxf((r_outer - r_inner) * 0.5, 1.5)
	for i in range(steps):
		var u0 := float(i) / float(steps)
		var u1 := float(i + 1) / float(steps)
		var ang0 := lerpf(a0, a1, u0)
		var ang1 := lerpf(a0, a1, u1)
		var w0 := maxf(max_half * pow(sin(u0 * PI), 0.7), 0.6)
		var w1 := maxf(max_half * pow(sin(u1 * PI), 0.7), 0.6)
		var d0 := Vector2(cos(ang0), sin(ang0))
		var d1 := Vector2(cos(ang1), sin(ang1))
		var p_out0 := center + d0 * (r_mid + w0)
		var p_out1 := center + d1 * (r_mid + w1)
		var p_in1 := center + d1 * (r_mid - w1)
		var p_in0 := center + d0 * (r_mid - w0)
		var c0 := Color(col.r, col.g, col.b, col.a * (0.15 + 0.85 * u0))
		var c1 := Color(col.r, col.g, col.b, col.a * (0.15 + 0.85 * u1))
		canvas.draw_polygon(
			PackedVector2Array([p_out0, p_out1, p_in1, p_in0]),
			PackedColorArray([c0, c1, c1, c0])
		)


func _draw_dust_layer() -> void:
	for p in _dust_puffs:
		var t := clampf(float(p["age"]) / maxf(float(p["life"]), 0.001), 0.0, 1.0)
		var r: float = float(p["radius"]) * (0.65 + 0.75 * t)
		var pos: Vector2 = p["pos"]
		dust_layer.draw_circle(pos, r, Color(0.55, 0.56, 0.64, (1.0 - t) * 0.40))
