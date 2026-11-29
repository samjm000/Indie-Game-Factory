extends CharacterBody2D

signal health_changed(current_health: int, max_health: int)
signal damaged(amount: int, current_health: int, max_health: int)
signal died()
signal attack_started()
signal attack_hit(target: Node2D, amount: int)
signal jumped()
signal landed()
signal footstep()
signal orbs_changed(current_orbs: int, required_orbs: int)
signal beast_mode_changed(active: bool, time_remaining: float)

const SPEED := 300.0
const BEAST_SPEED_MULTIPLIER := 1.15
const JUMP_SPEED := 440.0
const JUMP_GRAVITY := 1150.0

const MAX_HEALTH := 100
const ATTACK_DAMAGE := 25
const BEAST_DAMAGE_MULTIPLIER := 2.0
const ATTACK_RANGE := 94.0
const BEAST_ATTACK_RANGE := 108.0
const ATTACK_DEPTH_TOLERANCE := 38.0
const ATTACK_REAR_OVERLAP := 12.0
const ATTACK_DURATION := 0.22
const ATTACK_ACTIVE_START := 0.04
const ATTACK_ACTIVE_END := 0.16
const ATTACK_COOLDOWN := 0.38
const ATTACK_KNOCKBACK := 220.0
const BEAST_ATTACK_KNOCKBACK := 280.0
const INVULNERABILITY_DURATION := 0.65
const KNOCKBACK_DECAY := 900.0

const ORBS_REQUIRED := 3
const BEAST_DURATION := 12.0

var ground_bounds: Rect2
var facing := 1.0
var jump_height := 0.0
var jump_speed := 0.0

var max_health := MAX_HEALTH
var health := MAX_HEALTH
var is_dead := false

var orbs := 0
var beast_form_unlocked := false
var is_beast_mode := false
var beast_timer := 0.0

var is_attacking := false
var attack_elapsed := 0.0
var attack_cooldown_timer := 0.0
var invulnerability_timer := 0.0
var hit_flash_timer := 0.0
var knockback_velocity := Vector2.ZERO
var _hit_targets: Dictionary = {}
var _footstep_timer := 0.0

@onready var silhouette: Node2D = $Silhouette
@onready var sword_pivot: Node2D = get_node_or_null("Silhouette/SwordPivot")
@onready var slash_arc: Polygon2D = get_node_or_null("Silhouette/SlashArc")
@onready var beast_overlay: Node2D = get_node_or_null("Silhouette/BeastOverlay")


func _ready() -> void:
	add_to_group("player")
	_update_visuals()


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
	attack_elapsed = 0.0
	attack_cooldown_timer = 0.0
	invulnerability_timer = 0.0
	hit_flash_timer = 0.0
	knockback_velocity = Vector2.ZERO
	velocity = Vector2.ZERO
	_hit_targets.clear()
	if silhouette != null:
		silhouette.position.y = 0.0
	health_changed.emit(health, max_health)
	orbs_changed.emit(orbs, ORBS_REQUIRED)
	beast_mode_changed.emit(false, 0.0)
	_update_visuals()


func _physics_process(delta: float) -> void:
	if not _is_arena_playing():
		velocity = Vector2.ZERO
		_update_visuals()
		return

	_update_timers(delta)

	if is_dead:
		velocity = knockback_velocity
		move_and_slide()
		_clamp_to_bounds()
		_update_jump(delta, false)
		_update_visuals()
		return

	if Input.is_action_just_pressed("transform"):
		try_transform()

	if Input.is_action_just_pressed("attack"):
		try_attack()

	if is_attacking:
		attack_elapsed += delta
		if attack_elapsed >= ATTACK_ACTIVE_START and attack_elapsed <= ATTACK_ACTIVE_END:
			_apply_attack_hits()
		if attack_elapsed >= ATTACK_DURATION:
			_finish_attack()

	var direction := Vector2.ZERO
	if not is_attacking:
		direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if not is_zero_approx(direction.x):
			facing = signf(direction.x)

	var move_speed := SPEED * (BEAST_SPEED_MULTIPLIER if is_beast_mode else 1.0)
	velocity = direction * move_speed + knockback_velocity
	move_and_slide()
	_clamp_to_bounds()
	_update_jump(delta, not is_attacking)
	if not is_attacking and is_zero_approx(jump_height) and direction.length() > 0.1:
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			_footstep_timer = 0.28
			footstep.emit()
	else:
		_footstep_timer = minf(_footstep_timer, 0.06)
	_update_visuals()


func can_attack() -> bool:
	return not is_dead and not is_attacking and attack_cooldown_timer <= 0.0


func try_attack() -> bool:
	if not can_attack():
		return false
	is_attacking = true
	attack_elapsed = 0.0
	attack_cooldown_timer = ATTACK_COOLDOWN
	_hit_targets.clear()
	attack_started.emit()
	_update_visuals()
	return true


func add_orb(count: int = 1) -> void:
	if not beast_form_unlocked or is_dead or is_beast_mode or count <= 0:
		return
	var next_orbs := mini(orbs + count, ORBS_REQUIRED)
	if next_orbs != orbs:
		orbs = next_orbs
		orbs_changed.emit(orbs, ORBS_REQUIRED)


func can_transform() -> bool:
	return beast_form_unlocked and not is_dead and not is_beast_mode and orbs >= ORBS_REQUIRED


func try_transform() -> bool:
	if not can_transform():
		return false
	orbs = 0
	is_beast_mode = true
	beast_timer = BEAST_DURATION
	orbs_changed.emit(orbs, ORBS_REQUIRED)
	beast_mode_changed.emit(true, beast_timer)
	_update_visuals()
	return true


func get_attack_damage() -> int:
	if is_beast_mode:
		return int(round(float(ATTACK_DAMAGE) * BEAST_DAMAGE_MULTIPLIER))
	return ATTACK_DAMAGE


func get_attack_range() -> float:
	return BEAST_ATTACK_RANGE if is_beast_mode else ATTACK_RANGE


func is_target_in_attack_range(target: Node2D) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var delta_pos: Vector2 = target.global_position - global_position
	var forward_dist: float = delta_pos.x * facing
	var depth_dist: float = absf(delta_pos.y)
	return forward_dist >= -ATTACK_REAR_OVERLAP and forward_dist <= get_attack_range() and depth_dist <= ATTACK_DEPTH_TOLERANCE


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

	health = maxi(health - amount, 0)
	invulnerability_timer = INVULNERABILITY_DURATION
	hit_flash_timer = 0.14
	knockback_velocity = Vector2(knockback_x, 0.0)
	health_changed.emit(health, max_health)
	damaged.emit(amount, health, max_health)

	if health <= 0:
		_die()

	_update_visuals()
	return true


func _apply_attack_hits() -> void:
	if is_dead:
		return
	var damage := get_attack_damage()
	var knockback := BEAST_ATTACK_KNOCKBACK if is_beast_mode else ATTACK_KNOCKBACK
	for node in get_tree().get_nodes_in_group("enemies"):
		if not (node is Node2D):
			continue
		var enemy := node as Node2D
		var target_id := enemy.get_instance_id()
		if _hit_targets.has(target_id):
			continue
		if enemy.get("is_dead"):
			continue
		if not is_target_in_attack_range(enemy):
			continue
		if enemy.has_method("take_damage"):
			var applied: bool = enemy.take_damage(damage, facing * knockback)
			if applied:
				_hit_targets[target_id] = true
				attack_hit.emit(enemy, damage)


func _finish_attack() -> void:
	is_attacking = false
	attack_elapsed = 0.0
	_hit_targets.clear()


func _die() -> void:
	is_dead = true
	is_attacking = false
	attack_elapsed = 0.0
	if is_beast_mode:
		is_beast_mode = false
		beast_timer = 0.0
		beast_mode_changed.emit(false, 0.0)
	_hit_targets.clear()
	died.emit()


func _update_timers(delta: float) -> void:
	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer = maxf(attack_cooldown_timer - delta, 0.0)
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
	if jump_speed != 0.0 or jump_height > 0.0:
		jump_height = maxf(jump_height + jump_speed * delta, 0.0)
		jump_speed = jump_speed - JUMP_GRAVITY * delta if jump_height > 0.0 else 0.0
		silhouette.position.y = -jump_height
		if was_airborne and is_zero_approx(jump_height):
			landed.emit()


func _clamp_to_bounds() -> void:
	if ground_bounds.size != Vector2.ZERO:
		position = position.clamp(ground_bounds.position, ground_bounds.end)


func _update_visuals() -> void:
	if silhouette == null:
		return
	var visual_scale := 1.10 if is_beast_mode else 1.0
	silhouette.scale = Vector2(facing * visual_scale, visual_scale)

	if beast_overlay != null:
		beast_overlay.visible = is_beast_mode and not is_dead

	if is_dead:
		silhouette.rotation_degrees = -88.0 * facing
		silhouette.modulate = Color(0.55, 0.45, 0.45, 0.85)
	else:
		silhouette.rotation_degrees = 0.0
		if hit_flash_timer > 0.0:
			silhouette.modulate = Color(1.4, 0.7, 0.7, 1.0)
		elif invulnerability_timer > 0.0:
			var blink := fmod(invulnerability_timer * 18.0, 2.0) < 1.0
			var base_tint := Color(1.18, 0.88, 0.68, 1.0) if is_beast_mode else Color(1.0, 1.0, 1.0, 1.0)
			silhouette.modulate = Color(base_tint.r, base_tint.g, base_tint.b, 0.55 if blink else 0.95)
		elif is_beast_mode:
			silhouette.modulate = Color(1.18, 0.88, 0.68, 1.0)
		else:
			silhouette.modulate = Color(1.0, 1.0, 1.0, 1.0)

	var active_swing := is_attacking and attack_elapsed >= ATTACK_ACTIVE_START and attack_elapsed <= ATTACK_ACTIVE_END
	if sword_pivot != null:
		if is_dead:
			sword_pivot.rotation_degrees = 15.0
		elif active_swing:
			sword_pivot.rotation_degrees = 52.0
		elif is_attacking:
			sword_pivot.rotation_degrees = -35.0
		else:
			sword_pivot.rotation_degrees = -12.0
	if slash_arc != null:
		slash_arc.visible = active_swing and not is_dead
		slash_arc.color = Color(1.0, 0.52, 0.22, 0.88) if is_beast_mode else Color(0.95, 0.96, 0.85, 0.78)
