extends CharacterBody2D

signal health_changed(current_health: int, max_health: int)
signal damaged(amount: int, current_health: int, max_health: int)
signal died()
signal attack_started()
signal attack_impact(combo_step: int, is_heavy: bool)
signal combo_attack_started(combo_step: int, is_heavy: bool)
signal attack_hit(target: Node2D, amount: int)
signal jumped()
signal landed()
signal footstep()
signal orbs_changed(current_orbs: int, required_orbs: int)
signal beast_mode_changed(active: bool, time_remaining: float)
signal magic_wave_cast(origin: Vector2, direction: Vector2, damage: int)
signal apple_consumed(heal_amount: int)
signal breakable_hit(prop: Node2D)

const SPEED := 385.0
const ACCEL := 2600.0
const DECEL := 2900.0
const BEAST_SPEED_MULTIPLIER := 1.15
const JUMP_SPEED := 470.0
const JUMP_GRAVITY := 1220.0

const MAX_HEALTH := 100
const ATTACK_DAMAGE := 24
const BEAST_DAMAGE_MULTIPLIER := 2.0
const ATTACK_RANGE := 98.0
const BEAST_ATTACK_RANGE := 114.0
const ATTACK_DEPTH_TOLERANCE := 40.0
const ATTACK_REAR_OVERLAP := 14.0

# 4-technique sword combo. Each step plays a different clip from player_sprite_rig.gd; the hit window
# (active_start..active_end, seconds) is placed on that clip's impact frames.
#   0 overhead cleave -> 1 backhand sweep -> 2 lunging thrust -> 3 floor-slam finisher
# "rear" lets a technique reach behind the hero (the slam's shockwave).
const COMBO_SPECS := [
	{
		"name": "slash_overhead",
		"duration": 0.36,
		"active_start": 0.14,
		"active_end": 0.23,
		"damage": 22,
		"range": 100.0,
		"depth": 40.0,
		"lunge": 150.0,
		"knockback": 185.0,
		"cooldown": 0.17,
	},
	{
		"name": "slash_backhand",
		"duration": 0.34,
		"active_start": 0.17,
		"active_end": 0.30,
		"damage": 26,
		"range": 108.0,
		"depth": 44.0,
		"lunge": 200.0,
		"knockback": 215.0,
		"cooldown": 0.18,
	},
	{
		"name": "thrust",
		"duration": 0.40,
		"active_start": 0.20,
		"active_end": 0.30,
		"damage": 30,
		"range": 130.0,
		"depth": 34.0,
		"lunge": 300.0,
		"knockback": 250.0,
		"cooldown": 0.20,
	},
	{
		"name": "ground_slam",
		"duration": 0.86,
		"active_start": 0.32,
		"active_end": 0.52,
		"damage": 52,
		"range": 132.0,
		"depth": 72.0,
		"rear": 70.0,
		"lunge": 90.0,
		"knockback": 380.0,
		"cooldown": 0.45,
	},
]

# Power Move (U or Right-Click): floor strike that throws a shockwave down the lane
const HEAVY_SPEC := {
	"name": "ground_wave",
	"duration": 0.78,
	"active_start": 0.26,
	"active_end": 0.48,
	"damage": 48,
	"range": 150.0,
	"depth": 60.0,
	"lunge": 280.0,
	"knockback": 360.0,
	"cooldown": 1.25,
}

const ATTACK_COMBO_WINDOW := 0.85
const INVULNERABILITY_DURATION := 0.65
const KNOCKBACK_DECAY := 940.0

const ORBS_REQUIRED := 3
const BEAST_DURATION := 12.0

var ground_bounds: Rect2
var walk_map: RefCounted = null
var stats: RefCounted = null
var facing := 1.0
var jump_height := 0.0
var jump_speed := 0.0
var height: float:
	get:
		return jump_height

var max_health := MAX_HEALTH
var health := MAX_HEALTH
var is_dead := false

var orbs := 0
var beast_form_unlocked := false
var is_beast_mode := false
var beast_timer := 0.0

var is_attacking := false
var is_heavy_attack := false
var combo_step := 0
var attack_elapsed := 0.0
var current_attack_duration := 0.21
var current_attack_active_start := 0.04
var current_attack_active_end := 0.14
var current_attack_lunge := 180.0
var attack_cooldown_timer := 0.0
var heavy_cooldown_timer := 0.0
var invulnerability_timer := 0.0
var hit_flash_timer := 0.0
var knockback_velocity := Vector2.ZERO
var _move_velocity := Vector2.ZERO
var _lunge_dir := Vector2.RIGHT
var _queued_attack := ""
var _impact_emitted := false
var _hit_targets: Dictionary = {}
var _footstep_timer := 0.0
var _combo_timer := 0.0
var _move_ratio := 0.0
var _mouse_aim_active := false

@onready var shadow: Polygon2D = get_node_or_null("Shadow")
@onready var silhouette: Node2D = $Silhouette
@onready var rig: Node2D = get_node_or_null("Silhouette/Rig")
@onready var beast_overlay: Node2D = get_node_or_null("Silhouette/BeastOverlay")


func _ready() -> void:
	add_to_group("player")
	_update_visuals(0.0)


func _input(event: InputEvent) -> void:
	if not _is_arena_playing() or is_dead:
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.relative.length_squared() > 4.0:
			_mouse_aim_active = true
			if not is_attacking:
				_face_toward_mouse()


func reset_for_new_run(spawn_pos: Vector2, bounds: Rect2) -> void:
	position = spawn_pos
	ground_bounds = bounds
	facing = 1.0
	jump_height = 0.0
	jump_speed = 0.0
	max_health = MAX_HEALTH
	health = MAX_HEALTH
	is_dead = false
	orbs = 0
	is_beast_mode = false
	beast_timer = 0.0
	is_attacking = false
	is_heavy_attack = false
	combo_step = 0
	attack_elapsed = 0.0
	attack_cooldown_timer = 0.0
	heavy_cooldown_timer = 0.0
	invulnerability_timer = 0.0
	hit_flash_timer = 0.0
	knockback_velocity = Vector2.ZERO
	_move_velocity = Vector2.ZERO
	_lunge_dir = Vector2.RIGHT
	_queued_attack = ""
	velocity = Vector2.ZERO
	_hit_targets.clear()
	_combo_timer = 0.0
	_move_ratio = 0.0
	_mouse_aim_active = false
	if silhouette != null:
		silhouette.position.y = 0.0
	if rig != null and rig.has_method("reset_visuals"):
		rig.reset_visuals()
	health_changed.emit(health, max_health)
	orbs_changed.emit(orbs, ORBS_REQUIRED)
	beast_mode_changed.emit(false, 0.0)
	_update_visuals(0.0)


func _physics_process(delta: float) -> void:
	if not _is_arena_playing():
		velocity = Vector2.ZERO
		_move_velocity = Vector2.ZERO
		_move_ratio = 0.0
		_update_visuals(delta)
		return

	_update_timers(delta)

	if is_dead:
		velocity = knockback_velocity
		move_and_slide()
		_clamp_to_bounds()
		_update_jump(delta, false)
		_move_ratio = 0.0
		_update_visuals(delta)
		return

	if Input.is_action_just_pressed("transform"):
		try_transform()
	if Input.is_action_just_pressed("magic_wave"):
		try_magic_wave()
	if Input.is_action_just_pressed("use_apple"):
		try_use_apple()

	# Read attack / power-move inputs (with input buffering for snappy chaining!)
	if Input.is_action_just_pressed("heavy_attack"):
		var from_mouse := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
		if is_attacking:
			_queued_attack = "heavy_mouse" if from_mouse else "heavy"
		else:
			try_heavy_attack(from_mouse)
	elif Input.is_action_just_pressed("attack"):
		var from_mouse := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		if is_attacking:
			_queued_attack = "light_mouse" if from_mouse else "light"
		else:
			try_attack(from_mouse)

	if is_attacking:
		attack_elapsed += delta
		if attack_elapsed >= current_attack_active_start and not _impact_emitted:
			_impact_emitted = true
			attack_impact.emit(combo_step, is_heavy_attack)
		if attack_elapsed >= current_attack_active_start and attack_elapsed <= current_attack_active_end:
			_apply_attack_hits()
		if attack_elapsed >= current_attack_duration:
			_finish_attack()
			_consume_queued_attack()

	var direction := Vector2.ZERO
	if not is_attacking:
		direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if not is_zero_approx(direction.x):
			facing = signf(direction.x)
			_mouse_aim_active = false
		elif _mouse_aim_active:
			_face_toward_mouse()

	var max_speed := SPEED * (BEAST_SPEED_MULTIPLIER if is_beast_mode else 1.0)
	var target_vel := direction * max_speed
	if is_attacking:
		# Smoothly accelerate into the strike lunge during windup -> active swing, then brake
		var lunge_curve := _compute_lunge_factor()
		_move_velocity = _lunge_dir * (current_attack_lunge * lunge_curve)
	else:
		var rate := ACCEL if direction.length_squared() > 0.01 else DECEL
		_move_velocity = _move_velocity.move_toward(target_vel, rate * delta)

	_move_ratio = clampf(_move_velocity.length() / maxf(max_speed, 1.0), 0.0, 1.0) if not is_attacking else 0.0
	velocity = _move_velocity + knockback_velocity
	move_and_slide()
	_clamp_to_bounds()
	_update_jump(delta, not is_attacking)

	if not is_attacking and is_zero_approx(jump_height) and _move_ratio > 0.22:
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			_footstep_timer = lerpf(0.29, 0.21, _move_ratio)
			footstep.emit()
			if rig != null and rig.has_method("trigger_footstep"):
				rig.trigger_footstep()
	else:
		_footstep_timer = minf(_footstep_timer, 0.05)
	_update_visuals(delta)


func can_attack() -> bool:
	return not is_dead and not is_attacking and attack_cooldown_timer <= 0.0


func can_heavy_attack() -> bool:
	return not is_dead and not is_attacking and heavy_cooldown_timer <= 0.0


func try_attack(aim_at_mouse: bool = false) -> bool:
	if not can_attack():
		return false
	if aim_at_mouse:
		_face_toward_mouse()
	if _combo_timer > 0.0:
		combo_step = (combo_step + 1) % COMBO_SPECS.size()
	else:
		combo_step = 0
	var spec: Dictionary = COMBO_SPECS[combo_step]
	_begin_swing(spec, false, aim_at_mouse)
	return true


func try_heavy_attack(aim_at_mouse: bool = false) -> bool:
	if not can_heavy_attack():
		return false
	if aim_at_mouse:
		_face_toward_mouse()
	combo_step = 0
	_begin_swing(HEAVY_SPEC, true, aim_at_mouse)
	heavy_cooldown_timer = float(HEAVY_SPEC["cooldown"])
	return true


func _begin_swing(spec: Dictionary, heavy: bool, aim_at_mouse: bool) -> void:
	is_attacking = true
	is_heavy_attack = heavy
	attack_elapsed = 0.0
	_impact_emitted = false
	current_attack_duration = float(spec["duration"])
	current_attack_active_start = float(spec["active_start"])
	current_attack_active_end = float(spec["active_end"])
	current_attack_lunge = float(spec["lunge"])
	attack_cooldown_timer = float(spec["cooldown"]) if not heavy else 0.34
	_combo_timer = 0.0 if heavy else ATTACK_COMBO_WINDOW
	_queued_attack = ""
	_hit_targets.clear()

	# Lunge direction blends facing X with subtle depth steer from WASD or mouse aim
	var steer_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if aim_at_mouse:
		var to_mouse := get_global_mouse_position() - global_position
		if to_mouse.length() > 12.0:
			var aim_y := clampf(to_mouse.y / maxf(absf(to_mouse.x), 80.0), -0.45, 0.45)
			_lunge_dir = Vector2(facing, aim_y).normalized()
		else:
			_lunge_dir = Vector2(facing, 0.0)
	elif not steer_dir.is_zero_approx():
		_lunge_dir = Vector2(facing, clampf(steer_dir.y * 0.45, -0.45, 0.45)).normalized()
	else:
		_lunge_dir = Vector2(facing, 0.0)

	if rig != null and rig.has_method("trigger_swing"):
		rig.trigger_swing(combo_step, heavy)
	elif rig != null and rig.has_method("trigger_attack"):
		rig.trigger_attack(combo_step % 2 == 1)

	attack_started.emit()
	combo_attack_started.emit(combo_step, heavy)
	_update_visuals(0.0)


func _consume_queued_attack() -> void:
	if _queued_attack.is_empty():
		return
	var q := _queued_attack
	_queued_attack = ""
	if q == "heavy" or q == "heavy_mouse":
		if can_heavy_attack():
			try_heavy_attack(q == "heavy_mouse")
	else:
		# Allow immediate seamless chaining into next hit of 3-hit combo!
		if not is_dead and not is_attacking:
			attack_cooldown_timer = 0.0
			try_attack(q == "light_mouse")


func _compute_lunge_factor() -> float:
	if not is_attacking:
		return 0.0
	var u := clampf(attack_elapsed / maxf(current_attack_duration, 0.001), 0.0, 1.0)
	if u < 0.20:
		# Slight coil-up acceleration
		return lerpf(0.25, 1.15, u / 0.20)
	elif u < 0.65:
		# Peak forward burst during active cleave
		return lerpf(1.15, 0.45, (u - 0.20) / 0.45)
	else:
		# Snappy deceleration into follow-through
		return lerpf(0.45, 0.0, (u - 0.65) / 0.35)


func _face_toward_mouse() -> void:
	var mx := get_global_mouse_position().x
	if absf(mx - global_position.x) > 8.0:
		facing = 1.0 if mx >= global_position.x else -1.0


func add_orb(count: int = 1) -> void:
	if not beast_form_unlocked or is_dead or is_beast_mode or count <= 0:
		return
	var next_orbs := mini(orbs + count, ORBS_REQUIRED)
	if next_orbs != orbs:
		orbs = next_orbs
		orbs_changed.emit(orbs, ORBS_REQUIRED)


func sync_from_stats() -> void:
	if stats == null:
		return
	var next_max: int = int(stats.get_max_hp())
	if next_max != max_health:
		var gain := maxi(next_max - max_health, 0)
		max_health = next_max
		health = mini(health + gain, max_health)
		health_changed.emit(health, max_health)
	var unlocked: Variant = stats.get("unlocked_skills")
	if unlocked is Array:
		beast_form_unlocked = (unlocked as Array).has("beast_awakening")
	orbs = int(stats.get("magic_orbs"))
	if rig != null and rig.has_method("set_equipment_visuals"):
		var eq_cat := load("res://scripts/data/equipment_catalog.gd")
		if eq_cat != null:
			var wep: Dictionary = eq_cat.get_weapon(String(stats.get("equipped_weapon")))
			var arm: Dictionary = eq_cat.get_armor(String(stats.get("equipped_armor")))
			rig.set_equipment_visuals(wep, arm)


func heal(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	health = mini(health + amount, max_health)
	health_changed.emit(health, max_health)


func try_use_apple() -> bool:
	if is_dead or stats == null or health >= max_health:
		return false
	var res: Dictionary = stats.use_consumable("roasted_apple")
	if res.is_empty():
		res = stats.use_consumable("healing_draught")
	var heal_amt: int = int(res.get("heal_amount", 0))
	if heal_amt <= 0:
		return false
	heal(heal_amt)
	apple_consumed.emit(heal_amt)
	return true


func try_magic_wave() -> bool:
	if is_dead or stats == null:
		return false
	if not bool(stats.spend_magic_orbs(1)):
		return false
	orbs = int(stats.get("magic_orbs"))
	orbs_changed.emit(orbs, ORBS_REQUIRED)
	var base_dmg := 34 + int(stats.get_weapon_damage_bonus())
	var unlocked: Variant = stats.get("unlocked_skills")
	if unlocked is Array and (unlocked as Array).has("arcane_wave"):
		base_dmg += 14
	if rig != null and rig.has_method("trigger_swing"):
		rig.trigger_swing(2, false)
	magic_wave_cast.emit(global_position + Vector2(facing * 36.0, 0.0), Vector2(facing, 0.0), base_dmg)
	return true


func can_transform() -> bool:
	if is_dead or is_beast_mode or not beast_form_unlocked:
		return false
	if stats != null:
		return int(stats.get("magic_orbs")) >= ORBS_REQUIRED
	return orbs >= ORBS_REQUIRED


func try_transform() -> bool:
	if not can_transform():
		return false
	if stats != null:
		if not bool(stats.spend_magic_orbs(ORBS_REQUIRED)):
			return false
		orbs = int(stats.get("magic_orbs"))
	else:
		orbs = 0
	is_beast_mode = true
	var dur := BEAST_DURATION
	if stats != null:
		var unlocked: Variant = stats.get("unlocked_skills")
		if unlocked is Array and (unlocked as Array).has("feral_fury"):
			dur += 5.0
	beast_timer = dur
	orbs_changed.emit(orbs, ORBS_REQUIRED)
	beast_mode_changed.emit(true, beast_timer)
	_update_visuals(0.0)
	return true


func get_attack_damage() -> int:
	var base: int = int(HEAVY_SPEC["damage"]) if is_heavy_attack else int(COMBO_SPECS[combo_step]["damage"])
	if stats != null:
		base += int(stats.get_weapon_damage_bonus())
	if is_beast_mode:
		return int(round(float(base) * BEAST_DAMAGE_MULTIPLIER))
	return base


func get_attack_range() -> float:
	var base: float = float(HEAVY_SPEC["range"]) if is_heavy_attack else float(COMBO_SPECS[combo_step]["range"])
	return base * 1.14 if is_beast_mode else base


func get_attack_rear() -> float:
	if is_heavy_attack:
		return ATTACK_REAR_OVERLAP
	return maxf(float(COMBO_SPECS[combo_step].get("rear", ATTACK_REAR_OVERLAP)), ATTACK_REAR_OVERLAP)


func get_attack_depth() -> float:
	return float(HEAVY_SPEC["depth"]) if is_heavy_attack else float(COMBO_SPECS[combo_step]["depth"])


func get_attack_knockback() -> float:
	var base: float = float(HEAVY_SPEC["knockback"]) if is_heavy_attack else float(COMBO_SPECS[combo_step]["knockback"])
	return base * 1.2 if is_beast_mode else base


func is_target_in_attack_range(target: Node2D) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var delta_pos: Vector2 = target.global_position - global_position
	var forward_dist: float = delta_pos.x * facing
	var depth_dist: float = absf(delta_pos.y)
	return forward_dist >= -get_attack_rear() and forward_dist <= get_attack_range() and depth_dist <= get_attack_depth()


func _is_arena_playing() -> bool:
	var actors_parent := get_parent()
	if actors_parent == null:
		return true
	var arena := actors_parent.get_parent()
	if arena != null and arena.has_method("is_playing"):
		return bool(arena.is_playing())
	return true


func take_damage(amount: int, knockback_x: float = 0.0) -> bool:
	if is_dead or amount <= 0 or invulnerability_timer > 0.0:
		return false

	var mitigated := amount
	if stats != null and stats.has_method("mitigate_damage"):
		mitigated = int(stats.mitigate_damage(amount))

	health = maxi(health - mitigated, 0)
	invulnerability_timer = INVULNERABILITY_DURATION
	hit_flash_timer = 0.14
	knockback_velocity = Vector2(knockback_x, 0.0)
	if rig != null and rig.has_method("trigger_hurt"):
		rig.trigger_hurt()
	health_changed.emit(health, max_health)
	damaged.emit(mitigated, health, max_health)

	if health <= 0:
		_die()

	_update_visuals(0.0)
	return true


func _apply_attack_hits() -> void:
	if is_dead:
		return
	var damage := get_attack_damage()
	var knockback := get_attack_knockback()
	for node in get_tree().get_nodes_in_group("enemies"):
		if not (node is Node2D):
			continue
		var enemy := node as Node2D
		var target_id := enemy.get_instance_id()
		if _hit_targets.has(target_id):
			continue
		if enemy.get("is_dead") == true:
			continue
		if not is_target_in_attack_range(enemy):
			continue
		if enemy.has_method("take_damage"):
			var applied: bool = enemy.take_damage(damage, facing * knockback, is_heavy_attack)
			if applied:
				_hit_targets[target_id] = true
				attack_hit.emit(enemy, damage)

	for bnode in get_tree().get_nodes_in_group("breakables"):
		if not (bnode is Node2D):
			continue
		var prop := bnode as Node2D
		var pid := prop.get_instance_id()
		if _hit_targets.has(pid) or prop.get("is_broken") == true:
			continue
		if not is_target_in_attack_range(prop):
			continue
		if prop.has_method("take_damage"):
			if bool(prop.take_damage(damage, facing * knockback)):
				_hit_targets[pid] = true
				breakable_hit.emit(prop)


func _finish_attack() -> void:
	is_attacking = false
	is_heavy_attack = false
	attack_elapsed = 0.0
	_hit_targets.clear()


func _die() -> void:
	is_dead = true
	is_attacking = false
	is_heavy_attack = false
	attack_elapsed = 0.0
	_queued_attack = ""
	if is_beast_mode:
		is_beast_mode = false
		beast_timer = 0.0
		beast_mode_changed.emit(false, 0.0)
	_hit_targets.clear()
	died.emit()


func _update_timers(delta: float) -> void:
	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer = maxf(attack_cooldown_timer - delta, 0.0)
	if heavy_cooldown_timer > 0.0:
		heavy_cooldown_timer = maxf(heavy_cooldown_timer - delta, 0.0)
	if _combo_timer > 0.0:
		_combo_timer = maxf(_combo_timer - delta, 0.0)
	if invulnerability_timer > 0.0:
		invulnerability_timer = maxf(invulnerability_timer - delta, 0.0)
	if hit_flash_timer > 0.0:
		hit_flash_timer = maxf(hit_flash_timer - delta, 0.0)
	if is_beast_mode:
		beast_timer = maxf(beast_timer - delta, 0.0)
		if beast_timer <= 0.0:
			is_beast_mode = false
			beast_timer = 0.0
			beast_mode_changed.emit(false, 0.0)
	if not knockback_velocity.is_zero_approx():
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)


func _update_jump(delta: float, allow_jump_input: bool) -> void:
	var was_airborne := jump_height > 0.0
	if allow_jump_input and Input.is_action_just_pressed("jump") and is_zero_approx(jump_height):
		jump_speed = JUMP_SPEED
		jumped.emit()
		if rig != null and rig.has_method("trigger_jump"):
			rig.trigger_jump()
	if jump_speed != 0.0 or jump_height > 0.0:
		jump_height = maxf(jump_height + jump_speed * delta, 0.0)
		jump_speed = jump_speed - JUMP_GRAVITY * delta if jump_height > 0.0 else 0.0
		silhouette.position.y = -jump_height
		if was_airborne and is_zero_approx(jump_height):
			landed.emit()
			if rig != null and rig.has_method("trigger_land"):
				rig.trigger_land()


func _clamp_to_bounds() -> void:
	if walk_map != null and walk_map.has_method("clamp_point"):
		position = walk_map.clamp_point(position)
	elif ground_bounds.size != Vector2.ZERO:
		position = position.clamp(ground_bounds.position, ground_bounds.end)


func _update_visuals(delta: float = 0.0) -> void:
	if silhouette == null:
		return
	var visual_scale := 1.10 if is_beast_mode else 1.0
	if shadow != null:
		var air_shrink := clampf(1.0 - jump_height / 240.0, 0.52, 1.0)
		shadow.scale = Vector2(air_shrink * visual_scale, air_shrink * visual_scale)

	if beast_overlay != null:
		beast_overlay.visible = is_beast_mode and not is_dead
		beast_overlay.scale = Vector2(facing * visual_scale, visual_scale)

	if rig != null and rig.has_method("sync_state"):
		silhouette.scale = Vector2.ONE
		silhouette.rotation_degrees = 0.0
		silhouette.modulate = Color(1.0, 1.0, 1.0, 1.0)
		rig.sync_state(
			delta,
			facing,
			_move_ratio,
			jump_height,
			jump_speed,
			is_attacking,
			attack_elapsed,
			current_attack_duration,
			hit_flash_timer,
			invulnerability_timer,
			is_dead,
			is_beast_mode
		)
