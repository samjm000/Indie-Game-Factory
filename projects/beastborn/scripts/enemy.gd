extends CharacterBody2D

const EnemyCatalog := preload("res://scripts/data/enemy_catalog.gd")

signal health_changed(current_health: int, max_health: int)
signal damaged(amount: int, current_health: int, max_health: int)
signal died(enemy: Node2D)
signal telegraph_started(enemy: Node2D)
signal attack_started(enemy: Node2D)
signal attack_hit(target: Node2D, amount: int)
signal projectile_requested(origin: Vector2, direction: Vector2, proj_kind: String, damage: int, speed: float)
signal summon_requested(enemy_type: String, spawn_pos: Vector2)
signal shield_blocked(enemy: Node2D, hit_pos: Vector2)
signal boss_phase_changed(enemy: Node2D, phase: int)

enum State {
	IDLE,
	APPROACH,
	TELEGRAPH,
	ATTACK,
	RECOVER,
	DEAD,
}

const KNOCKBACK_DECAY := 820.0
const HITSTOP_DURATION := 0.048
const VARIANT_ALIASES := {
	"brute": "pig_brute",
	"boss": "boss_ironjaw",
}

@export var variant: String = "undead_guard"

var ground_bounds: Rect2
var walk_map: RefCounted = null
var facing := -1.0

var display_name := "Undead Castle Guard"
var ai_type := "melee"
var visual_style := "undead"
var max_health := 65
var health := 65
var move_speed := 122.0
var attack_damage := 16
var attack_range := 84.0
var attack_depth_tolerance := 34.0
var telegraph_duration := 0.45
var attack_duration := 0.15
var recover_duration := 0.36
var attack_cooldown := 0.88
var knockback_force := 200.0
var knockback_resistance := 0.85
var invulnerability_duration := 0.14
var preferred_standoff := 62.0
var aggro_range := 660.0
var visual_scale := 1.0
var is_boss := false
var is_flying := false
var hover_height := 0.0
var has_shield := false
var shield_broken := false
var projectile_type := ""
var gold_reward := 18
var xp_reward := 25
var boss_phase := 1

var state: State = State.IDLE
var state_timer := 0.0
var attack_cooldown_timer := 0.0
var invulnerability_timer := 0.0
var hit_flash_timer := 0.0
var hitstop_timer := 0.0
var summon_cooldown := 4.5
var blink_cooldown := 5.5
var knockback_velocity := Vector2.ZERO
var is_dead := false
var _attack_applied := false
var _aggroed := false
var _anim_time := 0.0
var _move_ratio := 0.0

@onready var shadow: Polygon2D = get_node_or_null("Shadow")
@onready var silhouette: Node2D = get_node_or_null("Silhouette")
@onready var rig: Node2D = get_node_or_null("Silhouette/Rig")


func _ready() -> void:
	add_to_group("enemies")
	apply_variant(variant)


func apply_variant(variant_name: String) -> void:
	var resolved := String(VARIANT_ALIASES.get(variant_name, variant_name))
	var cfg: Dictionary = EnemyCatalog.get_archetype(resolved)
	variant = String(cfg.get("id", "undead_guard"))
	display_name = String(cfg.get("display_name", "Undead Castle Guard"))
	ai_type = String(cfg.get("ai_type", "melee"))
	visual_style = String(cfg.get("visual_style", "undead"))
	max_health = int(cfg.get("max_health", 65))
	health = max_health
	move_speed = float(cfg.get("move_speed", 122.0))
	attack_damage = int(cfg.get("attack_damage", 16))
	attack_range = float(cfg.get("attack_range", 84.0))
	attack_depth_tolerance = float(cfg.get("attack_depth_tolerance", 34.0))
	telegraph_duration = float(cfg.get("telegraph_duration", 0.45))
	attack_duration = float(cfg.get("attack_duration", 0.15))
	recover_duration = float(cfg.get("recover_duration", 0.36))
	attack_cooldown = float(cfg.get("attack_cooldown", 0.88))
	knockback_force = float(cfg.get("knockback_force", 200.0))
	knockback_resistance = float(cfg.get("knockback_resistance", 0.85))
	invulnerability_duration = 0.13 if not bool(cfg.get("is_boss", false)) else 0.11
	preferred_standoff = float(cfg.get("preferred_standoff", 62.0))
	aggro_range = float(cfg.get("aggro_range", 660.0))
	visual_scale = float(cfg.get("visual_scale", 1.0))
	is_boss = bool(cfg.get("is_boss", false))
	is_flying = bool(cfg.get("is_flying", false))
	hover_height = float(cfg.get("hover_height", 0.0))
	has_shield = bool(cfg.get("has_shield", false))
	shield_broken = false
	projectile_type = String(cfg.get("projectile_type", ""))
	gold_reward = int(cfg.get("gold_reward", 18))
	xp_reward = int(cfg.get("xp_reward", 25))
	boss_phase = 1
	summon_cooldown = 4.2
	blink_cooldown = 5.0

	if shadow != null:
		var shadow_s: float = visual_scale * (0.72 if is_flying else 1.0)
		shadow.scale = Vector2(shadow_s, shadow_s)
	if rig != null:
		if rig.has_method("configure_archetype"):
			rig.configure_archetype(cfg)
		elif rig.has_method("configure"):
			rig.configure(is_flying, is_boss, visual_scale)
	_update_visuals(0.0)


func _physics_process(delta: float) -> void:
	if hitstop_timer > 0.0:
		hitstop_timer = maxf(hitstop_timer - delta, 0.0)
		if hit_flash_timer > 0.0:
			hit_flash_timer = maxf(hit_flash_timer - delta, 0.0)
		_update_visuals(0.0)
		return

	_anim_time += delta
	_update_timers(delta)

	if is_dead or state == State.DEAD:
		velocity = knockback_velocity
		_move_ratio = 0.0
		move_and_slide()
		_clamp_to_bounds()
		_update_visuals(delta)
		return

	if not _is_arena_playing():
		velocity = Vector2.ZERO
		_move_ratio = 0.0
		_update_visuals(delta)
		return

	var target := _find_player()
	if target == null or target.get("is_dead") == true:
		state = State.IDLE
		velocity = knockback_velocity
		_move_ratio = 0.0
		move_and_slide()
		_clamp_to_bounds()
		_update_visuals(delta)
		return

	match state:
		State.IDLE:
			var dist := global_position.distance_to(target.global_position)
			if _aggroed or is_boss or dist <= aggro_range:
				_aggroed = true
				state = State.APPROACH
			velocity = knockback_velocity
			_move_ratio = 0.0
		State.APPROACH:
			_process_approach(target, delta)
		State.TELEGRAPH:
			velocity = knockback_velocity
			_move_ratio = 0.0
			state_timer -= delta
			if state_timer <= 0.0:
				_enter_attack(target)
		State.ATTACK:
			velocity = knockback_velocity
			_move_ratio = 0.0
			if not _attack_applied:
				_try_execute_attack(target)
			state_timer -= delta
			if state_timer <= 0.0:
				_enter_recover()
		State.RECOVER:
			velocity = knockback_velocity
			_move_ratio = 0.0
			state_timer -= delta
			if state_timer <= 0.0:
				attack_cooldown_timer = attack_cooldown * (0.74 if boss_phase >= 2 else 1.0)
				state = State.APPROACH

	move_and_slide()
	_clamp_to_bounds()
	_update_visuals(delta)


func is_ranged_enemy() -> bool:
	return not projectile_type.is_empty()


func is_target_in_attack_range(target: Node2D) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var delta_pos: Vector2 = target.global_position - global_position
	var forward_dist: float = delta_pos.x * facing
	var depth_dist: float = absf(delta_pos.y)
	var min_dist: float = 0.0 if not is_ranged_enemy() else 40.0
	return forward_dist >= min_dist and forward_dist <= attack_range and depth_dist <= attack_depth_tolerance


func can_attack() -> bool:
	return not is_dead and state == State.APPROACH and attack_cooldown_timer <= 0.0


func start_telegraph() -> bool:
	if is_dead:
		return false
	_aggroed = true
	state = State.TELEGRAPH
	state_timer = telegraph_duration * (0.80 if boss_phase >= 2 else 1.0)
	_attack_applied = false
	telegraph_started.emit(self)
	_update_visuals()
	return true


func take_damage(amount: int, knockback_x: float = 0.0, is_heavy: bool = false) -> bool:
	if is_dead or amount <= 0 or invulnerability_timer > 0.0:
		return false

	_aggroed = true
	if state == State.IDLE:
		state = State.APPROACH

	# Shieldbearer frontal guard logic! Heavy Power Moves or flanking shatters the shield.
	if has_shield and not shield_broken:
		var hit_from_front: bool = (knockback_x != 0.0 and signf(knockback_x) == -facing)
		if hit_from_front and not is_heavy:
			invulnerability_timer = invulnerability_duration
			knockback_velocity = Vector2(knockback_x * 0.25, 0.0)
			health = maxi(health - 1, 1)
			shield_blocked.emit(self, global_position + Vector2(facing * 20.0, -48.0))
			queue_redraw()
			return true
		elif is_heavy:
			shield_broken = true
			if rig != null and rig.has_method("set_shield_broken"):
				rig.set_shield_broken(true)

	health = maxi(health - amount, 0)
	invulnerability_timer = invulnerability_duration
	hit_flash_timer = 0.14
	hitstop_timer = HITSTOP_DURATION
	knockback_velocity = Vector2(knockback_x * knockback_resistance, 0.0)
	if rig != null and rig.has_method("trigger_hurt"):
		rig.trigger_hurt()
	health_changed.emit(health, max_health)
	damaged.emit(amount, health, max_health)

	# Trigger Boss Phase 2 Enrage at <= 50% HP!
	if is_boss and boss_phase == 1 and health > 0 and health <= int(max_health * 0.5):
		_enter_boss_phase_two()

	if health <= 0:
		_die()

	queue_redraw()
	_update_visuals(0.0)
	return true


func _enter_boss_phase_two() -> void:
	boss_phase = 2
	move_speed *= 1.20
	attack_damage = int(round(float(attack_damage) * 1.18))
	if rig != null and rig.has_method("set_enraged"):
		rig.set_enraged(true)
	boss_phase_changed.emit(self, 2)


func _process_approach(target: Node2D, delta: float) -> void:
	var to_player: Vector2 = target.global_position - global_position
	if not is_zero_approx(to_player.x):
		facing = signf(to_player.x)

	# Necromancer & Boss Malakor summoning
	if (ai_type == "summoner" or ai_type == "boss_caster") and summon_cooldown <= 0.0:
		var live_enemies := 0
		for n in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(n) and n.get("is_dead") != true:
				live_enemies += 1
		if live_enemies < 5:
			summon_cooldown = 7.5 if boss_phase < 2 else 5.2
			var spawn_off := Vector2(facing * 95.0, randf_range(-42.0, 42.0))
			var minion := "bat" if ai_type == "summoner" else "undead_guard"
			summon_requested.emit(minion, global_position + spawn_off)

	# The Shakan shadow-blink dash in Phase 2
	if ai_type == "boss_shakan" and boss_phase >= 2 and blink_cooldown <= 0.0:
		blink_cooldown = 4.6
		var behind_x := target.global_position.x - facing * 150.0
		position = Vector2(behind_x, target.global_position.y)
		_clamp_to_bounds()
		facing = 1.0 if target.global_position.x >= global_position.x else -1.0

	if attack_cooldown_timer <= 0.0 and is_target_in_attack_range(target):
		velocity = knockback_velocity
		_move_ratio = 0.0
		start_telegraph()
		return

	var approach_side := -1.0 if global_position.x <= target.global_position.x else 1.0
	var desired_pos := Vector2(target.global_position.x + approach_side * preferred_standoff, target.global_position.y)
	if walk_map != null and walk_map.has_method("clamp_point"):
		desired_pos = walk_map.clamp_point(desired_pos)
	elif ground_bounds.size != Vector2.ZERO:
		desired_pos = desired_pos.clamp(ground_bounds.position, ground_bounds.end)

	var move_vec := desired_pos - global_position
	if move_vec.length() > 8.0:
		var speed_vec := move_vec.normalized() * move_speed
		if is_flying:
			speed_vec.y += sin(_anim_time * 5.2) * 32.0
		velocity = speed_vec + knockback_velocity
		_move_ratio = 1.0
	else:
		velocity = knockback_velocity
		_move_ratio = 0.0
		# Allow ranged casters to fire even when already standing at preferred_standoff
		if attack_cooldown_timer <= 0.0 and is_ranged_enemy() and absf(to_player.y) <= attack_depth_tolerance + 18.0:
			start_telegraph()


func _enter_attack(target: Node2D) -> void:
	if is_dead:
		return
	state = State.ATTACK
	state_timer = attack_duration
	_attack_applied = false
	if target != null and is_instance_valid(target):
		var dx := target.global_position.x - global_position.x
		if not is_zero_approx(dx):
			facing = signf(dx)
	# Heavy lunge for brutes & duelists
	if ai_type in ["brute", "boss_brute", "boss_duelist", "skirmisher"]:
		knockback_velocity += Vector2(facing * 155.0, 0.0)
	if rig != null and rig.has_method("trigger_attack"):
		rig.trigger_attack()
	attack_started.emit(self)
	_update_visuals(0.0)


func _try_execute_attack(target: Node2D) -> void:
	if is_dead or _attack_applied:
		return
	if target == null or not is_instance_valid(target) or target.get("is_dead") == true:
		return

	if is_ranged_enemy():
		# Close melee swipe for The Shakan if player is right up close!
		var dist := global_position.distance_to(target.global_position)
		if ai_type == "boss_shakan" and dist <= 92.0 and absf(target.global_position.y - global_position.y) <= 44.0:
			if target.has_method("take_damage"):
				var applied: bool = target.take_damage(attack_damage, facing * knockback_force)
				if applied:
					_attack_applied = true
					attack_hit.emit(target, attack_damage)
			return

		_attack_applied = true
		var dir: Vector2 = (target.global_position - global_position).normalized()
		if dir.length_squared() < 0.01:
			dir = Vector2(facing, 0.0)
		var origin := global_position + Vector2(facing * 32.0, 0.0)
		var speed := 430.0 if projectile_type == "shakan_dagger" else (390.0 if projectile_type == "arrow" else 330.0)

		if is_boss and boss_phase >= 2:
			# Phase 2 Boss 3-way fan volley!
			for angle_deg: float in [-14.0, 0.0, 14.0]:
				projectile_requested.emit(origin, dir.rotated(deg_to_rad(angle_deg)), projectile_type, attack_damage, speed)
		else:
			projectile_requested.emit(origin, dir, projectile_type, attack_damage, speed)
		return

	# Standard melee hit
	if not is_target_in_attack_range(target):
		return
	if target.has_method("take_damage"):
		var applied: bool = target.take_damage(attack_damage, facing * knockback_force)
		if applied:
			_attack_applied = true
			attack_hit.emit(target, attack_damage)


func _enter_recover() -> void:
	if is_dead:
		return
	state = State.RECOVER
	state_timer = recover_duration * (0.82 if boss_phase >= 2 else 1.0)
	_update_visuals()


func _die() -> void:
	is_dead = true
	state = State.DEAD
	state_timer = 0.0
	_attack_applied = true
	if rig != null and rig.has_method("trigger_death"):
		rig.trigger_death()
	died.emit(self)


func _is_arena_playing() -> bool:
	var actors_parent := get_parent()
	if actors_parent == null:
		return true
	var arena := actors_parent.get_parent()
	if arena != null and arena.has_method("is_playing"):
		return bool(arena.is_playing())
	return true


func _find_player() -> Node2D:
	var players := get_tree().get_nodes_in_group("player")
	for node in players:
		if node is Node2D and is_instance_valid(node):
			return node as Node2D
	return null


func _update_timers(delta: float) -> void:
	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer = maxf(attack_cooldown_timer - delta, 0.0)
	if invulnerability_timer > 0.0:
		invulnerability_timer = maxf(invulnerability_timer - delta, 0.0)
	if hit_flash_timer > 0.0:
		hit_flash_timer = maxf(hit_flash_timer - delta, 0.0)
	if summon_cooldown > 0.0:
		summon_cooldown = maxf(summon_cooldown - delta, 0.0)
	if blink_cooldown > 0.0:
		blink_cooldown = maxf(blink_cooldown - delta, 0.0)
	if not knockback_velocity.is_zero_approx():
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)


func _clamp_to_bounds() -> void:
	if walk_map != null and walk_map.has_method("clamp_point"):
		position = walk_map.clamp_point(position)
	elif ground_bounds.size != Vector2.ZERO:
		position = position.clamp(ground_bounds.position, ground_bounds.end)


func _state_name() -> String:
	match state:
		State.APPROACH:
			return "approach"
		State.TELEGRAPH:
			return "telegraph"
		State.ATTACK:
			return "attack"
		State.RECOVER:
			return "recover"
		State.DEAD:
			return "dead"
		_:
			return "idle"


func _state_norm() -> float:
	match state:
		State.TELEGRAPH:
			return clampf(1.0 - state_timer / maxf(telegraph_duration, 0.001), 0.0, 1.0)
		State.ATTACK:
			return clampf(1.0 - state_timer / maxf(attack_duration, 0.001), 0.0, 1.0)
		State.RECOVER:
			return clampf(1.0 - state_timer / maxf(recover_duration, 0.001), 0.0, 1.0)
		_:
			return 0.0


func _update_visuals(delta: float = 0.0) -> void:
	if silhouette == null:
		return
	silhouette.scale = Vector2.ONE
	silhouette.rotation_degrees = 0.0
	silhouette.modulate = Color(1.0, 1.0, 1.0, 1.0)

	if is_dead or state == State.DEAD:
		silhouette.position.y = 0.0
	elif is_flying:
		var swoop_drop := 18.0 if (state == State.ATTACK or state == State.TELEGRAPH) else 0.0
		var bob := sin(_anim_time * 9.0) * 6.5
		silhouette.position.y = -(hover_height - swoop_drop) + bob
	else:
		silhouette.position.y = 0.0

	if rig != null and rig.has_method("sync_state"):
		rig.sync_state(
			delta,
			facing,
			_state_name(),
			_move_ratio,
			_state_norm(),
			hit_flash_timer,
			is_dead or state == State.DEAD
		)


func _draw() -> void:
	if is_dead or is_boss or health >= max_health:
		return
	var bar_w := 48.0
	var bar_h := 6.0
	var top_offset := -104.0 if is_flying else -118.0
	var bar_pos := Vector2(-bar_w * 0.5, top_offset * visual_scale)
	var ratio := clampf(float(health) / maxf(float(max_health), 1.0), 0.0, 1.0)
	draw_rect(Rect2(bar_pos - Vector2(1, 1), Vector2(bar_w + 2, bar_h + 2)), Color(0.08, 0.08, 0.10, 0.88))
	draw_rect(Rect2(bar_pos, Vector2(bar_w * ratio, bar_h)), Color(0.90, 0.24, 0.22, 0.96))
	if has_shield and not shield_broken:
		draw_circle(bar_pos + Vector2(-9.0, 3.0), 4.5, Color(0.72, 0.78, 0.92, 0.95))
