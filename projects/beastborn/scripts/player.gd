extends CharacterBody2D

signal health_changed(current_health: int, max_health: int)
signal damaged(amount: int, current_health: int, max_health: int)
signal died()
signal attack_started()
signal attack_hit(target: Node2D, amount: int)

const SPEED := 300.0
const JUMP_SPEED := 440.0
const JUMP_GRAVITY := 1150.0

const MAX_HEALTH := 100
const ATTACK_DAMAGE := 25
const ATTACK_RANGE := 94.0
const ATTACK_DEPTH_TOLERANCE := 34.0
const ATTACK_DURATION := 0.22
const ATTACK_ACTIVE_START := 0.04
const ATTACK_ACTIVE_END := 0.16
const ATTACK_COOLDOWN := 0.38
const ATTACK_KNOCKBACK := 220.0
const INVULNERABILITY_DURATION := 0.65
const KNOCKBACK_DECAY := 900.0

var ground_bounds: Rect2
var facing := 1.0
var jump_height := 0.0
var jump_speed := 0.0

var max_health := MAX_HEALTH
var health := MAX_HEALTH
var is_dead := false

var is_attacking := false
var attack_elapsed := 0.0
var attack_cooldown_timer := 0.0
var invulnerability_timer := 0.0
var hit_flash_timer := 0.0
var knockback_velocity := Vector2.ZERO
var _hit_targets: Dictionary = {}

@onready var silhouette: Node2D = $Silhouette
@onready var sword_pivot: Node2D = get_node_or_null("Silhouette/SwordPivot")
@onready var slash_arc: Polygon2D = get_node_or_null("Silhouette/SlashArc")


func _ready() -> void:
	add_to_group("player")
	_update_visuals()


func _physics_process(delta: float) -> void:
	_update_timers(delta)

	if is_dead:
		velocity = knockback_velocity
		move_and_slide()
		_clamp_to_bounds()
		_update_jump(delta, false)
		_update_visuals()
		return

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
			silhouette.scale.x = facing

	velocity = direction * SPEED + knockback_velocity
	move_and_slide()
	_clamp_to_bounds()
	_update_jump(delta, not is_attacking)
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


func get_attack_damage() -> int:
	return ATTACK_DAMAGE


func is_target_in_attack_range(target: Node2D) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var delta_pos: Vector2 = target.global_position - global_position
	var forward_dist: float = delta_pos.x * facing
	var depth_dist: float = absf(delta_pos.y)
	return forward_dist >= 0.0 and forward_dist <= ATTACK_RANGE and depth_dist <= ATTACK_DEPTH_TOLERANCE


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
			var applied: bool = enemy.take_damage(damage, facing * ATTACK_KNOCKBACK)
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
	_hit_targets.clear()
	died.emit()


func _update_timers(delta: float) -> void:
	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer = maxf(attack_cooldown_timer - delta, 0.0)
	if invulnerability_timer > 0.0:
		invulnerability_timer = maxf(invulnerability_timer - delta, 0.0)
	if hit_flash_timer > 0.0:
		hit_flash_timer = maxf(hit_flash_timer - delta, 0.0)
	if not knockback_velocity.is_zero_approx():
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)


func _update_jump(delta: float, allow_jump_input: bool) -> void:
	if allow_jump_input and Input.is_action_just_pressed("jump") and is_zero_approx(jump_height):
		jump_speed = JUMP_SPEED
	if jump_speed != 0.0 or jump_height > 0.0:
		jump_height = maxf(jump_height + jump_speed * delta, 0.0)
		jump_speed = jump_speed - JUMP_GRAVITY * delta if jump_height > 0.0 else 0.0
		silhouette.position.y = -jump_height


func _clamp_to_bounds() -> void:
	if ground_bounds.size != Vector2.ZERO:
		position = position.clamp(ground_bounds.position, ground_bounds.end)


func _update_visuals() -> void:
	if silhouette == null:
		return
	silhouette.scale.x = facing

	if is_dead:
		silhouette.rotation_degrees = -88.0 * facing
		silhouette.modulate = Color(0.55, 0.45, 0.45, 0.85)
	else:
		silhouette.rotation_degrees = 0.0
		if hit_flash_timer > 0.0:
			silhouette.modulate = Color(1.4, 0.7, 0.7, 1.0)
		elif invulnerability_timer > 0.0:
			var blink := fmod(invulnerability_timer * 18.0, 2.0) < 1.0
			silhouette.modulate = Color(1.0, 1.0, 1.0, 0.55 if blink else 0.95)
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
