extends Node2D

## Articulated dark-fantasy 2D enemy rig supporting ALL 15 Beastborne archetypes
## (Goblin, Undead Guard, Skeleton Archer, Night Bat, Orc Raider, Orc Shieldbearer,
## Horned Pig-Brute, Dark Mage, Crypt Necromancer, Crimson Vampire Thrall, and
## all 5 Bosses including The Shakan) with bold ink outlines, 2-tone cel shading,
## distinct silhouettes/weapons/shields, boss crowns, and Phase-2 enrage auras.

const INK := Color(0.06, 0.05, 0.09, 1.0)
const INK_W := 2.4

const BAT_FUR := Color(0.16, 0.12, 0.22, 1.0)
const BAT_FUR_SHADE := Color(0.09, 0.07, 0.14, 1.0)
const BAT_WING := Color(0.28, 0.18, 0.38, 1.0)
const BAT_WING_SHADE := Color(0.17, 0.11, 0.25, 1.0)
const BAT_WING_RIM := Color(0.42, 0.28, 0.56, 1.0)

var anim_state := "idle"
var _visual_style := "undead" # undead, goblin, bat, orc, orc_shield, brute, mage, vampire, shakan
var _projectile_type := ""
var _is_flying := false
var _is_boss := false
var _has_shield := false
var _shield_broken := false
var _is_enraged := false
var _facing := -1.0
var _visual_scale := 1.0
var _time := 0.0
var _walk_phase := 0.0
var _move_blend := 0.0
var _hurt_recoil := 0.0
var _death_progress := 0.0
var _slash_alpha := 0.0
var _slash_progress := 0.0
var _telegraph_pulse := 0.0
var _is_telegraph := false
var _is_attacking := false
var _is_dead := false
var _hit_flash := 0.0

# Dynamic archetype palette
var _skin_col := Color(0.84, 0.82, 0.74, 1.0)
var _skin_shade := Color(0.56, 0.54, 0.48, 1.0)
var _armor_col := Color(0.24, 0.26, 0.34, 1.0)
var _armor_shade := Color(0.13, 0.14, 0.20, 1.0)
var _armor_hi := Color(0.46, 0.50, 0.62, 1.0)
var _accent_col := Color(0.72, 0.18, 0.20, 1.0)
var _accent_shade := Color(0.42, 0.09, 0.12, 1.0)
var _weapon_col := Color(0.72, 0.76, 0.84, 1.0)
var _eye_col := Color(1.0, 0.24, 0.22, 1.0)

var _part_sprites: Dictionary = {}
var _part_nodes: Dictionary = {}
var _burst_particles: Array[Dictionary] = []

var humanoid_root: Node2D
var guard_cape_pivot: Node2D
var guard_back_arm: Node2D
var guard_back_leg: Node2D
var guard_front_leg: Node2D
var guard_torso: Node2D
var guard_head: Node2D
var guard_front_arm: Node2D
var guard_weapon: Node2D

var bat_root: Node2D
var bat_body_pivot: Node2D
var bat_left_wing: Node2D
var bat_left_tip: Node2D
var bat_right_wing: Node2D
var bat_right_tip: Node2D

var fx_layer: Node2D


func _ready() -> void:
	_build_rigs()


func configure(is_flying: bool, is_boss: bool, visual_scale: float) -> void:
	_is_flying = is_flying
	_is_boss = is_boss
	_visual_scale = visual_scale
	if humanoid_root != null:
		humanoid_root.visible = not is_flying
	if bat_root != null:
		bat_root.visible = is_flying
	_redraw_all_parts()


func configure_archetype(cfg: Dictionary) -> void:
	_visual_style = String(cfg.get("visual_style", "undead"))
	_projectile_type = String(cfg.get("projectile_type", ""))
	_is_flying = bool(cfg.get("is_flying", false))
	_is_boss = bool(cfg.get("is_boss", false))
	_has_shield = bool(cfg.get("has_shield", false))
	_shield_broken = false
	_is_enraged = false
	_visual_scale = float(cfg.get("visual_scale", 1.0))

	_skin_col = cfg.get("skin_color", Color(0.84, 0.82, 0.74, 1.0))
	_skin_shade = _skin_col.darkened(0.32)
	_armor_col = cfg.get("armor_color", Color(0.24, 0.26, 0.34, 1.0))
	_armor_shade = _armor_col.darkened(0.38)
	_armor_hi = _armor_col.lightened(0.30)
	_accent_col = cfg.get("accent_color", Color(0.72, 0.18, 0.20, 1.0))
	_accent_shade = _accent_col.darkened(0.38)
	_weapon_col = cfg.get("weapon_color", Color(0.72, 0.76, 0.84, 1.0))
	_eye_col = _accent_col.lightened(0.25) if _visual_style in ["mage", "shakan"] else Color(1.0, 0.24, 0.22, 1.0)

	if humanoid_root != null:
		humanoid_root.visible = not _is_flying
	if bat_root != null:
		bat_root.visible = _is_flying
	_redraw_all_parts()


func set_shield_broken(broken: bool) -> void:
	_shield_broken = broken
	_spawn_burst(Vector2(18.0, -56.0), 8, false)
	_redraw_all_parts()


func set_enraged(enraged: bool) -> void:
	_is_enraged = enraged
	_spawn_burst(Vector2(0.0, -64.0), 12, true)
	if fx_layer != null:
		fx_layer.queue_redraw()


func _redraw_all_parts() -> void:
	for k: Variant in _part_nodes.keys():
		var n: Node2D = _part_nodes[k]
		if is_instance_valid(n):
			n.queue_redraw()
	if fx_layer != null:
		fx_layer.queue_redraw()


func set_part_texture(part_name: String, texture: Texture2D) -> void:
	if _part_sprites.has(part_name):
		var sp: Sprite2D = _part_sprites[part_name]
		sp.texture = texture
		sp.visible = (texture != null)
	if _part_nodes.has(part_name):
		var drawer: Node2D = _part_nodes[part_name]
		drawer.visible = (texture == null)


func get_part_names() -> PackedStringArray:
	return PackedStringArray([
		"guard_cape", "guard_back_arm", "guard_back_leg", "guard_front_leg",
		"guard_torso", "guard_head", "guard_front_arm", "guard_weapon",
		"bat_body", "bat_left_wing", "bat_right_wing",
	])


func trigger_hurt() -> void:
	_hurt_recoil = 1.0
	_spawn_burst(Vector2(0.0, -48.0 if not _is_flying else -24.0), 5, false)


func trigger_death() -> void:
	_spawn_burst(Vector2(0.0, -48.0 if not _is_flying else -24.0), 10, true)


func trigger_attack() -> void:
	_slash_alpha = 1.0
	_slash_progress = 0.0


func sync_state(
	delta: float,
	facing: float,
	state_name: String,
	move_ratio: float,
	state_norm: float,
	hit_flash_timer: float,
	is_dead: bool
) -> void:
	_time += delta
	_facing = facing
	_hit_flash = hit_flash_timer
	_is_dead = is_dead
	_is_telegraph = (state_name == "telegraph" and not is_dead)
	_is_attacking = (state_name == "attack" and not is_dead)

	if _is_dead:
		anim_state = "dead"
	elif _hurt_recoil > 0.35:
		anim_state = "hurt"
	else:
		anim_state = state_name

	var target_move := clampf(move_ratio, 0.0, 1.0) if (state_name == "approach" and not is_dead) else 0.0
	_move_blend = move_toward(_move_blend, target_move, delta * 9.0)
	if _move_blend > 0.05:
		_walk_phase += delta * lerpf(5.0, 9.8, _move_blend)

	_hurt_recoil = maxf(_hurt_recoil - delta * 4.6, 0.0)
	_death_progress = minf(_death_progress + delta * 4.2, 1.0) if is_dead else 0.0
	_telegraph_pulse = (0.5 + 0.5 * sin(_time * 26.0)) if _is_telegraph else 0.0

	if _is_attacking:
		_slash_progress = clampf(state_norm, 0.0, 1.0)
		_slash_alpha = 1.0
	else:
		_slash_alpha = maxf(_slash_alpha - delta * 7.5, 0.0)

	_update_burst(delta)
	_apply_pose(state_name, state_norm)


func _apply_pose(state_name: String, state_norm: float) -> void:
	if humanoid_root == null or bat_root == null:
		return

	scale = Vector2(_facing * _visual_scale, _visual_scale)

	if _is_dead:
		modulate = Color(0.54, 0.50, 0.56, 0.80)
	elif _hit_flash > 0.0:
		modulate = Color(1.65, 0.85, 0.82, 1.0)
	elif _is_telegraph:
		var glow := 1.08 + 0.22 * _telegraph_pulse
		modulate = Color(glow, 0.86, 0.82, 1.0)
	elif _is_enraged:
		var pulse := 0.5 + 0.5 * sin(_time * 9.0)
		modulate = Color(1.16 + 0.12 * pulse, 0.86, 0.86, 1.0)
	else:
		modulate = Color(1.0, 1.0, 1.0, 1.0)

	if _is_flying:
		_pose_bat(state_name, state_norm)
	else:
		_pose_humanoid(state_name, state_norm)

	if fx_layer != null:
		fx_layer.queue_redraw()
	if not _is_flying and _part_nodes.has("guard_cape"):
		(_part_nodes["guard_cape"] as Node2D).queue_redraw()


func _pose_humanoid(state_name: String, state_norm: float) -> void:
	if _is_dead:
		var dp := _ease_out(_death_progress)
		humanoid_root.position = Vector2(-12.0 * dp, 6.0 * dp)
		humanoid_root.rotation_degrees = -86.0 * dp
		guard_torso.rotation_degrees = 10.0 * dp
		guard_head.rotation_degrees = -18.0 * dp
		guard_front_arm.rotation_degrees = 46.0 * dp
		guard_weapon.rotation_degrees = 26.0 * dp
		return

	var breath := sin(_time * 2.6)
	var stride := sin(_walk_phase)
	var lift := absf(cos(_walk_phase))

	var hunch := 12.0 if _visual_style == "goblin" else (-4.0 if _visual_style == "shakan" else 0.0)
	var bob := breath * 1.4 * (1.0 - _move_blend) - lift * 4.4 * _move_blend
	var lean := hunch + 6.0 * _move_blend - _hurt_recoil * 20.0
	var f_leg := stride * 28.0 * _move_blend
	var b_leg := -stride * 28.0 * _move_blend
	var b_arm := stride * 20.0 * _move_blend + 6.0
	var f_arm := -stride * 16.0 * _move_blend + 4.0 + breath * 2.0
	var wep := -16.0 + breath * 2.0
	var head_rot := -lean * 0.25 + breath * 2.2
	var cape_rot := 6.0 + _move_blend * 16.0 + sin(_time * 3.8 + _walk_phase * 0.5) * 4.5

	match state_name:
		"telegraph":
			var p := _ease_out(clampf(state_norm * 1.4, 0.0, 1.0))
			lean = lerpf(hunch + 4.0, -16.0, p)
			f_arm = lerpf(4.0, -116.0 if _visual_style != "mage" else -74.0, p)
			wep = lerpf(-16.0, -34.0, p)
			b_arm = lerpf(6.0, 30.0, p)
			f_leg = -10.0 * p
			b_leg = 14.0 * p
			head_rot = 10.0 * p
		"attack":
			var p := _ease_out(state_norm)
			lean = lerpf(-16.0, 22.0, p)
			f_arm = lerpf(-116.0, 68.0 if _visual_style != "mage" else -26.0, p)
			wep = lerpf(-34.0, 56.0, p)
			b_arm = lerpf(30.0, -40.0, p)
			f_leg = lerpf(-10.0, 20.0, p)
			b_leg = lerpf(14.0, -22.0, p)
			cape_rot = 30.0 + 14.0 * p
		"recover":
			var p := clampf(state_norm, 0.0, 1.0)
			lean = lerpf(22.0, hunch + 2.0, p)
			f_arm = lerpf(68.0, 8.0, p)
			wep = lerpf(56.0, -14.0, p)
			b_arm = lerpf(-40.0, 6.0, p)

	humanoid_root.position = Vector2(-_hurt_recoil * 8.0, bob)
	humanoid_root.rotation_degrees = 0.0
	guard_torso.rotation_degrees = lean
	guard_head.rotation_degrees = head_rot
	guard_front_leg.rotation_degrees = f_leg
	guard_back_leg.rotation_degrees = b_leg
	guard_back_arm.rotation_degrees = b_arm
	guard_front_arm.rotation_degrees = f_arm
	guard_weapon.rotation_degrees = wep
	guard_cape_pivot.rotation_degrees = cape_rot


func _pose_bat(state_name: String, state_norm: float) -> void:
	if _is_dead:
		var dp := _ease_out(_death_progress)
		bat_root.position = Vector2(0.0, 14.0 * dp)
		bat_root.rotation_degrees = -92.0 * dp
		bat_left_wing.rotation_degrees = -52.0 * dp
		bat_right_wing.rotation_degrees = 52.0 * dp
		bat_left_tip.rotation_degrees = -35.0 * dp
		bat_right_tip.rotation_degrees = 35.0 * dp
		return

	var flap := sin(_time * 16.5)
	var outer_lag := sin(_time * 16.5 - 0.75)
	var wing_angle := flap * 32.0
	var tip_angle := outer_lag * 26.0
	var body_rot := 8.0 * _move_blend - _hurt_recoil * 26.0
	var body_y := -flap * 4.5

	match state_name:
		"telegraph":
			var p := _ease_out(state_norm)
			wing_angle = lerpf(wing_angle, -42.0, p)
			tip_angle = lerpf(tip_angle, -24.0, p)
			body_rot = lerpf(0.0, -18.0, p)
		"attack":
			var p := _ease_out(state_norm)
			wing_angle = lerpf(-42.0, 38.0, p)
			tip_angle = lerpf(-24.0, 22.0, p)
			body_rot = lerpf(-18.0, 24.0, p)
		"recover":
			wing_angle = flap * 24.0
			body_rot = lerpf(24.0, 4.0, state_norm)

	bat_root.position = Vector2(-_hurt_recoil * 9.0, body_y)
	bat_root.rotation_degrees = body_rot
	bat_left_wing.rotation_degrees = wing_angle
	bat_left_tip.rotation_degrees = tip_angle
	bat_right_wing.rotation_degrees = -wing_angle
	bat_right_tip.rotation_degrees = -tip_angle


func _ease_out(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - c, 3.0)


func _spawn_burst(origin: Vector2, count: int, is_death: bool) -> void:
	for i in range(count):
		var ang := TAU * float(i) / float(max(count, 1)) + 0.35
		var spd := (95.0 if is_death else 65.0) + float(i % 3) * 28.0
		var col := _skin_col if (not _is_flying and i % 2 == 0) else (BAT_WING_RIM if _is_flying else _accent_col)
		_burst_particles.append({
			"pos": origin,
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd - 45.0),
			"age": 0.0,
			"life": 0.36 if is_death else 0.24,
			"size": 4.2 if is_death else 3.0,
			"col": col,
		})


func _update_burst(delta: float) -> void:
	if _burst_particles.is_empty():
		return
	var kept: Array[Dictionary] = []
	for p in _burst_particles:
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) < float(p["life"]):
			var v: Vector2 = p["vel"]
			v.y += 280.0 * delta
			p["vel"] = v
			p["pos"] = (p["pos"] as Vector2) + v * delta
			kept.append(p)
	_burst_particles = kept


func _build_rigs() -> void:
	humanoid_root = Node2D.new()
	humanoid_root.name = "HumanoidVisuals"
	add_child(humanoid_root)

	guard_cape_pivot = _make_joint("GuardCapePivot", humanoid_root, Vector2(-10.0, -78.0))
	_attach_part("guard_cape", guard_cape_pivot, _draw_guard_cape)

	guard_back_arm = _make_joint("GuardBackArmPivot", humanoid_root, Vector2(-9.0, -72.0))
	_attach_part("guard_back_arm", guard_back_arm, _draw_guard_back_arm)

	guard_back_leg = _make_joint("GuardBackLegPivot", humanoid_root, Vector2(-7.0, -38.0))
	_attach_part("guard_back_leg", guard_back_leg, _draw_guard_back_leg)

	guard_front_leg = _make_joint("GuardFrontLegPivot", humanoid_root, Vector2(7.0, -38.0))
	_attach_part("guard_front_leg", guard_front_leg, _draw_guard_front_leg)

	guard_torso = _make_joint("GuardTorsoPivot", humanoid_root, Vector2(0.0, -40.0))
	_attach_part("guard_torso", guard_torso, _draw_guard_torso)

	guard_head = _make_joint("GuardHeadPivot", guard_torso, Vector2(1.0, -44.0))
	_attach_part("guard_head", guard_head, _draw_guard_head)

	guard_front_arm = _make_joint("GuardFrontArmPivot", guard_torso, Vector2(9.0, -32.0))
	_attach_part("guard_front_arm", guard_front_arm, _draw_guard_front_arm)

	guard_weapon = _make_joint("GuardWeaponPivot", guard_front_arm, Vector2(8.0, 22.0))
	_attach_part("guard_weapon", guard_weapon, _draw_guard_weapon)

	bat_root = Node2D.new()
	bat_root.name = "BatVisuals"
	bat_root.visible = false
	add_child(bat_root)

	bat_left_wing = _make_joint("LeftWing", bat_root, Vector2(-9.0, -34.0))
	_attach_part("bat_left_wing", bat_left_wing, _draw_bat_left_wing)
	bat_left_tip = _make_joint("LeftWingTip", bat_left_wing, Vector2(-24.0, -10.0))
	_attach_part("bat_left_tip", bat_left_tip, _draw_bat_left_tip)

	bat_right_wing = _make_joint("RightWing", bat_root, Vector2(9.0, -34.0))
	_attach_part("bat_right_wing", bat_right_wing, _draw_bat_right_wing)
	bat_right_tip = _make_joint("RightWingTip", bat_right_wing, Vector2(24.0, -10.0))
	_attach_part("bat_right_tip", bat_right_tip, _draw_bat_right_tip)

	bat_body_pivot = _make_joint("BatBody", bat_root, Vector2(0.0, -32.0))
	_attach_part("bat_body", bat_body_pivot, _draw_bat_body)

	fx_layer = Node2D.new()
	fx_layer.name = "EnemyFxLayer"
	fx_layer.z_index = 4
	fx_layer.draw.connect(_draw_fx_layer)
	add_child(fx_layer)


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


func _draw_guard_cape(c: CanvasItem) -> void:
	if _visual_style in ["goblin", "orc", "orc_shield", "brute"] and not _is_boss:
		return
	var wave := sin(_time * 4.2 + _walk_phase * 0.5) * (3.5 + _move_blend * 3.5)
	var cape_len := 66.0 if _visual_style in ["vampire", "shakan", "mage"] else 54.0
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-2.0, -4.0), Vector2(16.0, -4.0),
		Vector2(10.0, cape_len - 8.0), Vector2(-6.0 + wave * 0.4, cape_len + 4.0),
		Vector2(-22.0 + wave * 0.7, cape_len - 6.0), Vector2(-28.0 + wave, cape_len),
		Vector2(-22.0 + wave * 0.5, 22.0), Vector2(-14.0, 2.0),
	]), _accent_col)
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(-8.0, 6.0), Vector2(10.0, 4.0),
		Vector2(8.0, cape_len - 10.0), Vector2(-10.0 + wave * 0.4, cape_len - 6.0),
	]), _accent_shade)


func _draw_guard_back_leg(c: CanvasItem) -> void:
	var w := 9.0 if _visual_style == "brute" else 6.0
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-w, -2.0), Vector2(w, -2.0),
		Vector2(w, 18.0), Vector2(w + 5.0, 35.0),
		Vector2(w + 4.0, 38.0), Vector2(-w, 38.0), Vector2(-w - 1.0, 18.0),
	]), _skin_shade)
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-w - 1.0, 18.0), Vector2(w + 2.0, 18.0),
		Vector2(w + 5.0, 38.0), Vector2(-w - 1.0, 38.0),
	]), _armor_shade, 2.0)


func _draw_guard_front_leg(c: CanvasItem) -> void:
	var w := 10.0 if _visual_style == "brute" else 7.0
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-w, -2.0), Vector2(w, -2.0),
		Vector2(w, 18.0), Vector2(w + 6.0, 35.0),
		Vector2(w + 5.0, 38.0), Vector2(-w, 38.0), Vector2(-w, 18.0),
	]), _skin_col)
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-w - 1.0, 17.0), Vector2(w + 2.0, 17.0),
		Vector2(w + 5.0, 38.0), Vector2(-w - 1.0, 38.0),
	]), _armor_col, 2.0)
	c.draw_line(Vector2(5.0, 19.0), Vector2(8.0, 34.0), _armor_hi, 1.8, true)


func _draw_guard_back_arm(c: CanvasItem) -> void:
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-5.0, -4.0), Vector2(6.0, -4.0),
		Vector2(7.0, 24.0), Vector2(-4.0, 24.0),
	]), _skin_shade)
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-7.0, 12.0), Vector2(8.0, 12.0),
		Vector2(8.0, 26.0), Vector2(-7.0, 26.0),
	]), _armor_shade, 2.0)

	# Heavy Orc Tower Shield!
	if _has_shield and not _shield_broken:
		_draw_ink_poly(c, PackedVector2Array([
			Vector2(6.0, -24.0), Vector2(30.0, -20.0),
			Vector2(34.0, 14.0), Vector2(20.0, 32.0),
			Vector2(6.0, 24.0),
		]), Color(0.38, 0.24, 0.14, 1.0), 2.6)
		c.draw_rect(Rect2(14.0, -18.0, 12.0, 42.0), _armor_col)
		c.draw_circle(Vector2(20.0, 4.0), 6.0, _accent_col)
		c.draw_arc(Vector2(20.0, 4.0), 6.0, 0.0, TAU, 10, INK, 1.8, true)


func _draw_guard_torso(c: CanvasItem) -> void:
	if _visual_style == "mage":
		# Flowing dark sorcerer robes
		_draw_ink_poly(c, PackedVector2Array([
			Vector2(-18.0, -40.0), Vector2(18.0, -40.0),
			Vector2(24.0, 18.0), Vector2(-24.0, 18.0),
		]), _armor_col)
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(-17.0, -38.0), Vector2(-2.0, -38.0),
			Vector2(-2.0, 16.0), Vector2(-22.0, 16.0),
		]), _armor_shade)
		# Glowing rune sash
		c.draw_rect(Rect2(-5.0, -36.0, 10.0, 50.0), _accent_col)
		c.draw_rect(Rect2(-5.0, -36.0, 10.0, 50.0), INK, false, 1.8)
		return

	if _visual_style == "brute":
		# Broad bare muscular horned pig-brute chest + leather cross straps (matching concept art!)
		_draw_ink_poly(c, PackedVector2Array([
			Vector2(-27.0, -44.0), Vector2(27.0, -44.0),
			Vector2(29.0, -16.0), Vector2(22.0, 8.0),
			Vector2(-22.0, 8.0), Vector2(-29.0, -16.0),
		]), _skin_col)
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(-26.0, -42.0), Vector2(-3.0, -42.0),
			Vector2(-4.0, 6.0), Vector2(-21.0, 6.0), Vector2(-27.0, -16.0),
		]), _skin_shade)
		# Leather X harness & iron belt buckle
		c.draw_line(Vector2(-22.0, -40.0), Vector2(20.0, 2.0), _armor_col, 7.0)
		c.draw_line(Vector2(22.0, -40.0), Vector2(-20.0, 2.0), _armor_col, 7.0)
		_draw_ink_poly(c, PackedVector2Array([
			Vector2(-24.0, -4.0), Vector2(24.0, -4.0),
			Vector2(22.0, 16.0), Vector2(-22.0, 16.0),
		]), _accent_col, 2.2)
		c.draw_circle(Vector2(2.0, 2.0), 7.0, Color(0.84, 0.78, 0.64, 1.0))
		return

	var bw := 22.0 if _visual_style in ["orc", "orc_shield", "shakan"] else (15.0 if _visual_style == "goblin" else 19.0)
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-bw, -39.0), Vector2(bw + 1.0, -39.0),
		Vector2(bw + 3.0, -17.0), Vector2(bw - 3.0, 6.0),
		Vector2(-bw + 2.0, 6.0), Vector2(-bw - 2.0, -17.0),
	]), _armor_col)
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(-bw + 1.0, -37.0), Vector2(-2.0, -37.0),
		Vector2(-3.0, 4.0), Vector2(-bw + 3.0, 4.0), Vector2(-bw, -17.0),
	]), _armor_shade)
	c.draw_line(Vector2(-12.0, -24.0), Vector2(14.0, -24.0), INK, 2.0, true)
	c.draw_line(Vector2(bw - 4.0, -34.0), Vector2(bw - 1.0, -16.0), _armor_hi, 2.0, true)

	# High crimson collar for Vampire / Shakan
	if _visual_style in ["vampire", "shakan"]:
		_draw_ink_poly(c, PackedVector2Array([
			Vector2(-22.0, -36.0), Vector2(-26.0, -58.0),
			Vector2(-6.0, -42.0), Vector2(10.0, -42.0),
			Vector2(22.0, -56.0), Vector2(20.0, -36.0),
		]), _accent_col, 2.2)

	# Shoulder pauldron & tabard
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-bw - 6.0, -34.0), Vector2(-bw + 1.0, -47.0),
		Vector2(-5.0, -43.0), Vector2(4.0, -34.0),
		Vector2(-10.0, -24.0), Vector2(-bw - 5.0, -26.0),
	]), _armor_col, 2.2)
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-14.0, -6.0), Vector2(15.0, -6.0),
		Vector2(13.0, 15.0), Vector2(3.0, 9.0),
		Vector2(-4.0, 17.0), Vector2(-13.0, 10.0),
	]), _accent_col, 2.0)


func _draw_guard_head(c: CanvasItem) -> void:
	if _visual_style == "goblin":
		# Pointy goblin ears + fierce green face + jagged grin (matching concept art!)
		_draw_ink_poly(c, PackedVector2Array([Vector2(-10, -16), Vector2(-32, -26), Vector2(-14, -8)]), _skin_col, 2.2)
		_draw_ink_poly(c, PackedVector2Array([Vector2(10, -16), Vector2(26, -24), Vector2(12, -9)]), _skin_col, 2.2)
		_draw_ink_poly(c, PackedVector2Array([
			Vector2(-12, -2), Vector2(-14, -18), Vector2(-8, -28),
			Vector2(10, -27), Vector2(18, -14), Vector2(13, -2),
		]), _skin_col)
		c.draw_rect(Rect2(3.0, -19.0, 8.0, 6.0), Color(1.0, 0.88, 0.24, 1.0))
		c.draw_rect(Rect2(6.0, -17.5, 3.5, 3.5), INK)
		c.draw_line(Vector2(2.0, -8.0), Vector2(14.0, -6.0), Color(0.95, 0.94, 0.86, 1.0), 2.2)
		return

	if _visual_style == "brute":
		# Horned Pig-Brute boar head, snout, tusks, iron bull-horned helmet!
		_draw_ink_poly(c, PackedVector2Array([
			Vector2(-16, -2), Vector2(-18, -22), Vector2(-12, -34),
			Vector2(14, -34), Vector2(22, -16), Vector2(18, -2),
		]), _skin_col)
		# Snout & lower tusks
		_draw_ink_poly(c, PackedVector2Array([
			Vector2(10, -18), Vector2(26, -16), Vector2(25, -6), Vector2(10, -6),
		]), _skin_col.lightened(0.08), 2.2)
		c.draw_colored_polygon(PackedVector2Array([Vector2(16, -6), Vector2(24, -16), Vector2(20, -4)]), Color(0.96, 0.94, 0.84, 1.0))
		c.draw_rect(Rect2(4.0, -23.0, 8.0, 5.0), Color(1.0, 0.82, 0.24, 1.0))
		# Iron horned cap
		_draw_ink_poly(c, PackedVector2Array([
			Vector2(-19, -22), Vector2(-16, -36), Vector2(0, -42), Vector2(16, -36), Vector2(20, -22),
		]), _armor_col, 2.4)
		# Curved bull horns!
		_draw_ink_poly(c, PackedVector2Array([Vector2(-14, -30), Vector2(-28, -46), Vector2(-20, -48), Vector2(-8, -34)]), Color(0.90, 0.86, 0.74, 1.0), 2.0)
		_draw_ink_poly(c, PackedVector2Array([Vector2(12, -30), Vector2(28, -46), Vector2(20, -48), Vector2(6, -34)]), Color(0.90, 0.86, 0.74, 1.0), 2.0)
		if _is_boss:
			_draw_boss_crown(c, -44.0)
		return

	if _visual_style == "mage":
		# Pointed dark sorcerer hood + shadowed face + glowing arcane eyes
		_draw_ink_poly(c, PackedVector2Array([
			Vector2(-18, -4), Vector2(-20, -24), Vector2(-6, -46),
			Vector2(16, -30), Vector2(18, -4),
		]), _armor_col, 2.4)
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(-10, -6), Vector2(-10, -26), Vector2(13, -24), Vector2(12, -6),
		]), INK)
		c.draw_rect(Rect2(2.0, -20.0, 6.0, 4.0), _eye_col)
		c.draw_rect(Rect2(-6.0, -20.0, 5.0, 4.0), _eye_col)
		if _is_boss:
			_draw_boss_crown(c, -46.0)
		return

	# Undead, Orc, Vampire, Shakan head
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-12.0, -2.0), Vector2(-14.0, -16.0),
		Vector2(-10.0, -28.0), Vector2(11.0, -28.0),
		Vector2(16.0, -15.0), Vector2(13.0, -2.0),
	]), _skin_col)
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(-12.0, -4.0), Vector2(-13.0, -16.0),
		Vector2(-2.0, -16.0), Vector2(-2.0, -4.0),
	]), _skin_shade)
	c.draw_rect(Rect2(2.0, -18.0, 10.0, 7.0), INK)
	c.draw_rect(Rect2(5.0, -16.5, 5.0, 4.0), _eye_col)
	c.draw_line(Vector2(2.0, -7.0), Vector2(12.0, -7.0), INK, 1.8, true)

	if _visual_style in ["orc", "orc_shield"]:
		# Orc tusks & spiked iron helm
		c.draw_colored_polygon(PackedVector2Array([Vector2(11, -5), Vector2(17, -14), Vector2(15, -4)]), Color(0.95, 0.93, 0.84, 1.0))
		_draw_ink_poly(c, PackedVector2Array([
			Vector2(-17, -16), Vector2(-15, -33), Vector2(0, -40), Vector2(15, -33), Vector2(18, -18),
		]), _armor_col, 2.4)
	elif _visual_style in ["vampire", "shakan"]:
		# Sleek swept black aristocratic vampire hair + Shakan's obsidian crown
		_draw_ink_poly(c, PackedVector2Array([
			Vector2(-16, -12), Vector2(-18, -32), Vector2(0, -36),
			Vector2(15, -30), Vector2(14, -20), Vector2(-6, -24),
		]), Color(0.08, 0.06, 0.12, 1.0), 2.2)
		if _visual_style == "shakan" or _is_boss:
			_draw_boss_crown(c, -36.0)
	else:
		# Castle iron helm
		_draw_ink_poly(c, PackedVector2Array([
			Vector2(-17.0, -14.0), Vector2(-15.0, -31.0),
			Vector2(0.0, -37.0), Vector2(15.0, -31.0),
			Vector2(19.0, -18.0), Vector2(2.0, -21.0),
			Vector2(-10.0, -18.0),
		]), _armor_col, 2.4)
		c.draw_line(Vector2(-4.0, -33.0), Vector2(12.0, -28.0), _armor_hi, 2.0, true)
		if _is_boss:
			_draw_boss_crown(c, -38.0)


func _draw_boss_crown(c: CanvasItem, top_y: float) -> void:
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-14, top_y), Vector2(-16, top_y - 16), Vector2(-6, top_y - 7),
		Vector2(0, top_y - 22), Vector2(6, top_y - 7), Vector2(16, top_y - 16), Vector2(14, top_y),
	]), Color(0.95, 0.76, 0.24, 1.0), 2.0)


func _draw_guard_front_arm(c: CanvasItem) -> void:
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-5.0, -4.0), Vector2(6.0, -4.0),
		Vector2(9.0, 23.0), Vector2(-2.0, 24.0),
	]), _skin_col)
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-4.0, 9.0), Vector2(9.0, 8.0),
		Vector2(10.0, 23.0), Vector2(-2.0, 24.0),
	]), _armor_col, 2.0)


func _draw_guard_weapon(c: CanvasItem) -> void:
	if _visual_style == "brute":
		# Massive spiked iron mace (matching concept art!)
		c.draw_line(Vector2(0.0, 12.0), Vector2(4.0, -46.0), Color(0.36, 0.24, 0.14, 1.0), 6.0)
		c.draw_circle(Vector2(4.0, -52.0), 15.0, _weapon_col)
		c.draw_arc(Vector2(4.0, -52.0), 15.0, 0.0, TAU, 16, INK, 2.6, true)
		for i in range(6):
			var a := TAU * float(i) / 6.0
			var base := Vector2(4.0, -52.0) + Vector2(cos(a), sin(a)) * 13.0
			var tip := Vector2(4.0, -52.0) + Vector2(cos(a), sin(a)) * 24.0
			c.draw_line(base, tip, INK, 4.0)
			c.draw_line(base, tip, Color(0.92, 0.94, 0.98, 1.0), 2.0)
		return

	if _visual_style == "mage":
		# Runed sorcerer staff with glowing crystal orb
		c.draw_line(Vector2(0.0, 22.0), Vector2(2.0, -64.0), Color(0.32, 0.20, 0.14, 1.0), 5.0)
		c.draw_circle(Vector2(2.0, -72.0), 18.0, Color(_accent_col.r, _accent_col.g, _accent_col.b, 0.30))
		c.draw_circle(Vector2(2.0, -72.0), 9.5, _weapon_col)
		c.draw_arc(Vector2(2.0, -72.0), 9.5, 0.0, TAU, 14, INK, 2.0, true)
		return

	if _projectile_type == "arrow":
		# Curved wooden skeleton warbow
		c.draw_arc(Vector2(4.0, -24.0), 26.0, -1.35, 1.35, 14, Color(0.56, 0.36, 0.18, 1.0), 4.5, true)
		c.draw_line(Vector2(10.0, -49.0), Vector2(10.0, 1.0), Color(0.88, 0.86, 0.80, 0.8), 1.6)
		return

	# Sword / Cleaver / Shakan Crimson-Gold Blade
	var blade_len := -68.0 if _visual_style in ["shakan", "vampire"] or _is_boss else (-42.0 if _visual_style == "goblin" else -56.0)
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-4.0, -2.0), Vector2(6.0, -2.0),
		Vector2(9.0, blade_len + 14.0), Vector2(2.0, blade_len),
		Vector2(-5.0, blade_len + 10.0), Vector2(-3.0, -24.0),
	]), _weapon_col, 2.3)
	c.draw_line(Vector2(4.5, -6.0), Vector2(7.0, blade_len + 14.0), Color(1.0, 0.98, 0.96, 0.88), 1.8, true)
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-12.0, -3.0), Vector2(13.0, -3.0),
		Vector2(10.0, 4.0), Vector2(-9.0, 4.0),
	]), _accent_col if _visual_style == "shakan" else _armor_col, 2.0)


func _draw_bat_left_wing(c: CanvasItem) -> void:
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(2.0, -4.0), Vector2(-14.0, -18.0),
		Vector2(-25.0, -10.0), Vector2(-20.0, 10.0),
		Vector2(-9.0, 5.0), Vector2(0.0, 10.0),
	]), BAT_WING, 2.2)
	c.draw_line(Vector2(0.0, -4.0), Vector2(-23.0, -10.0), BAT_WING_RIM, 2.0, true)


func _draw_bat_left_tip(c: CanvasItem) -> void:
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(2.0, -2.0), Vector2(-18.0, -14.0),
		Vector2(-28.0, 4.0), Vector2(-14.0, 18.0),
		Vector2(-5.0, 10.0), Vector2(2.0, 14.0),
	]), BAT_WING_SHADE, 2.2)
	c.draw_line(Vector2(0.0, -2.0), Vector2(-18.0, -13.0), BAT_WING_RIM, 1.8, true)


func _draw_bat_right_wing(c: CanvasItem) -> void:
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-2.0, -4.0), Vector2(14.0, -18.0),
		Vector2(25.0, -10.0), Vector2(20.0, 10.0),
		Vector2(9.0, 5.0), Vector2(0.0, 10.0),
	]), BAT_WING, 2.2)
	c.draw_line(Vector2(0.0, -4.0), Vector2(23.0, -10.0), BAT_WING_RIM, 2.0, true)


func _draw_bat_right_tip(c: CanvasItem) -> void:
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-2.0, -2.0), Vector2(18.0, -14.0),
		Vector2(28.0, 4.0), Vector2(14.0, 18.0),
		Vector2(5.0, 10.0), Vector2(-2.0, 14.0),
	]), BAT_WING_SHADE, 2.2)
	c.draw_line(Vector2(0.0, -2.0), Vector2(18.0, -13.0), BAT_WING_RIM, 1.8, true)


func _draw_bat_body(c: CanvasItem) -> void:
	_draw_ink_poly(c, PackedVector2Array([
		Vector2(-12.0, -12.0), Vector2(-15.0, -27.0),
		Vector2(-5.0, -18.0), Vector2(5.0, -18.0),
		Vector2(15.0, -27.0), Vector2(12.0, -12.0),
		Vector2(14.0, 7.0), Vector2(0.0, 16.0), Vector2(-14.0, 7.0),
	]), BAT_FUR, 2.4)
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(-11.0, -10.0), Vector2(-1.0, -10.0),
		Vector2(-1.0, 13.0), Vector2(-12.0, 5.0),
	]), BAT_FUR_SHADE)
	c.draw_rect(Rect2(-8.0, -10.0, 5.0, 4.0), Color(1.0, 0.24, 0.22, 1.0))
	c.draw_rect(Rect2(3.0, -10.0, 5.0, 4.0), Color(1.0, 0.24, 0.22, 1.0))


func _draw_fx_layer() -> void:
	if _is_enraged and not _is_dead:
		var pulse := 0.8 + 0.2 * sin(_time * 8.0)
		fx_layer.draw_circle(Vector2(0.0, -56.0), 54.0 * pulse, Color(0.95, 0.14, 0.20, 0.16))

	if _is_telegraph:
		var top_y := -82.0 if _is_flying else -134.0
		var pulse_s := 1.0 + 0.18 * _telegraph_pulse
		var p := Vector2(0.0, top_y)
		fx_layer.draw_circle(p, 16.0 * pulse_s, Color(1.0, 0.22, 0.18, 0.26))
		_draw_ink_poly(fx_layer, PackedVector2Array([
			p + Vector2(-5.0 * pulse_s, -13.0 * pulse_s),
			p + Vector2(5.0 * pulse_s, -13.0 * pulse_s),
			p + Vector2(2.5 * pulse_s, 3.0 * pulse_s),
			p + Vector2(-2.5 * pulse_s, 3.0 * pulse_s),
		]), Color(1.0, 0.36, 0.24, 1.0), 1.8)
		fx_layer.draw_circle(p + Vector2(0.0, 9.0 * pulse_s), 3.2 * pulse_s, Color(1.0, 0.85, 0.45, 1.0))

	if _slash_alpha > 0.02 and not _is_dead:
		var center := Vector2(14.0, -34.0 if _is_flying else -58.0)
		var r_in := 30.0 if _is_flying else 42.0
		var r_out := 60.0 if _is_flying else 78.0
		var a0 := deg_to_rad(-102.0)
		var a1 := deg_to_rad(lerpf(-40.0, 56.0, _ease_out(_slash_progress)))
		_draw_crescent_arc(fx_layer, center, r_in, r_out, a0, a1, Color(_accent_col.r, _accent_col.g, _accent_col.b, 0.68 * _slash_alpha))
		_draw_crescent_arc(fx_layer, center, r_in + 10.0, r_out - 4.0, lerpf(a0, a1, 0.25), a1, Color(1.0, 0.78, 0.48, 0.90 * _slash_alpha))

	for p in _burst_particles:
		var t := clampf(float(p["age"]) / maxf(float(p["life"]), 0.001), 0.0, 1.0)
		var col: Color = p["col"]
		col.a = 1.0 - t
		var pos: Vector2 = p["pos"]
		var sz: float = float(p["size"]) * (1.0 - t * 0.4)
		fx_layer.draw_rect(Rect2(pos - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), col)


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
	var steps := 12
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
		var c0 := Color(col.r, col.g, col.b, col.a * (0.15 + 0.85 * u0))
		var c1 := Color(col.r, col.g, col.b, col.a * (0.15 + 0.85 * u1))
		canvas.draw_polygon(
			PackedVector2Array([
				center + d0 * (r_mid + w0),
				center + d1 * (r_mid + w1),
				center + d1 * (r_mid - w1),
				center + d0 * (r_mid - w0),
			]),
			PackedColorArray([c0, c1, c1, c0])
		)
