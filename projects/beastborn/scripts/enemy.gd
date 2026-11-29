extends CharacterBody2D

signal health_changed(current_health: int, max_health: int)
signal damaged(amount: int, current_health: int, max_health: int)
signal died(enemy: Node2D)
signal telegraph_started(enemy: Node2D)
signal attack_started(enemy: Node2D)
signal attack_hit(target: Node2D, amount: int)

enum State {
	IDLE,
	APPROACH,
	TELEGRAPH,
	ATTACK,
	RECOVER,
	DEAD,
}

const KNOCKBACK_DECAY := 820.0

const VARIANT_STATS := {
	"undead_guard": {
		"max_health": 65,
		"move_speed": 122.0,
		"attack_damage": 16,
		"attack_range": 84.0,
		"attack_depth_tolerance": 32.0,
		"telegraph_duration": 0.50,
		"attack_duration": 0.15,
		"recover_duration": 0.38,
		"attack_cooldown": 0.90,
		"knockback_force": 210.0,
		"knockback_resistance": 0.85,
		"invulnerability_duration": 0.15,
		"preferred_standoff": 62.0,
		"aggro_range": 520.0,
		"visual_scale": 1.0,
		"is_boss": false,
		"is_flying": false,
		"hover_height": 0.0,
		"skin_color": Color(0.76, 0.75, 0.68, 1.0),
		"armor_color": Color(0.18, 0.19, 0.24, 1.0),
		"accent_color": Color(0.84, 0.22, 0.18, 1.0),
		"weapon_color": Color(0.56, 0.60, 0.67, 1.0),
	},
	"bat": {
		"max_health": 35,
		"move_speed": 168.0,
		"attack_damage": 10,
		"attack_range": 74.0,
		"attack_depth_tolerance": 36.0,
		"telegraph_duration": 0.36,
		"attack_duration": 0.14,
		"recover_duration": 0.32,
		"attack_cooldown": 0.78,
		"knockback_force": 165.0,
		"knockback_resistance": 1.25,
		"invulnerability_duration": 0.14,
		"preferred_standoff": 52.0,
		"aggro_range": 560.0,
		"visual_scale": 0.96,
		"is_boss": false,
		"is_flying": true,
		"hover_height": 42.0,
		"skin_color": Color(0.14, 0.11, 0.19, 1.0),
		"armor_color": Color(0.24, 0.17, 0.32, 1.0),
		"accent_color": Color(0.95, 0.24, 0.24, 1.0),
		"weapon_color": Color(0.95, 0.24, 0.24, 1.0),
	},
	"goblin": {
		"max_health": 50,
		"move_speed": 135.0,
		"attack_damage": 12,
		"attack_range": 76.0,
		"attack_depth_tolerance": 30.0,
		"telegraph_duration": 0.45,
		"attack_duration": 0.14,
		"recover_duration": 0.35,
		"attack_cooldown": 0.85,
		"knockback_force": 190.0,
		"knockback_resistance": 1.0,
		"invulnerability_duration": 0.15,
		"preferred_standoff": 58.0,
		"aggro_range": 620.0,
		"visual_scale": 0.92,
		"is_boss": false,
		"is_flying": false,
		"hover_height": 0.0,
		"skin_color": Color(0.39, 0.56, 0.31, 1.0),
		"armor_color": Color(0.42, 0.30, 0.22, 1.0),
		"accent_color": Color(0.65, 0.24, 0.20, 1.0),
		"weapon_color": Color(0.58, 0.54, 0.48, 1.0),
	},
	"brute": {
		"max_health": 110,
		"move_speed": 92.0,
		"attack_damage": 22,
		"attack_range": 88.0,
		"attack_depth_tolerance": 36.0,
		"telegraph_duration": 0.65,
		"attack_duration": 0.16,
		"recover_duration": 0.45,
		"attack_cooldown": 1.10,
		"knockback_force": 270.0,
		"knockback_resistance": 0.55,
		"invulnerability_duration": 0.15,
		"preferred_standoff": 68.0,
		"aggro_range": 620.0,
		"visual_scale": 1.10,
		"is_boss": false,
		"is_flying": false,
		"hover_height": 0.0,
		"skin_color": Color(0.32, 0.45, 0.28, 1.0),
		"armor_color": Color(0.28, 0.26, 0.31, 1.0),
		"accent_color": Color(0.75, 0.42, 0.18, 1.0),
		"weapon_color": Color(0.45, 0.47, 0.52, 1.0),
	},
	"boss": {
		"max_health": 240,
		"move_speed": 84.0,
		"attack_damage": 28,
		"attack_range": 104.0,
		"attack_depth_tolerance": 40.0,
		"telegraph_duration": 0.95,
		"attack_duration": 0.20,
		"recover_duration": 0.55,
		"attack_cooldown": 1.25,
		"knockback_force": 320.0,
		"knockback_resistance": 0.25,
		"invulnerability_duration": 0.15,
		"preferred_standoff": 76.0,
		"aggro_range": 700.0,
		"visual_scale": 1.20,
		"is_boss": true,
		"is_flying": false,
		"hover_height": 0.0,
		"skin_color": Color(0.46, 0.26, 0.24, 1.0),
		"armor_color": Color(0.20, 0.18, 0.24, 1.0),
		"accent_color": Color(0.92, 0.25, 0.18, 1.0),
		"weapon_color": Color(0.74, 0.68, 0.54, 1.0),
	},
}

@export_enum("undead_guard", "bat", "goblin", "brute", "boss") var variant: String = "undead_guard"

var ground_bounds: Rect2
var facing := -1.0

var max_health := 65
var health := 65
var move_speed := 122.0
var attack_damage := 16
var attack_range := 84.0
var attack_depth_tolerance := 32.0
var telegraph_duration := 0.50
var attack_duration := 0.15
var recover_duration := 0.38
var attack_cooldown := 0.90
var knockback_force := 210.0
var knockback_resistance := 0.85
var invulnerability_duration := 0.15
var preferred_standoff := 62.0
var aggro_range := 520.0
var is_boss := false
var is_flying := false
var hover_height := 0.0

var state: State = State.IDLE
var state_timer := 0.0
var attack_cooldown_timer := 0.0
var invulnerability_timer := 0.0
var hit_flash_timer := 0.0
var knockback_velocity := Vector2.ZERO
var is_dead := false
var _attack_applied := false
var _aggroed := false
var _anim_time := 0.0

@onready var shadow: Polygon2D = $Shadow
@onready var silhouette: Node2D = $Silhouette
@onready var humanoid_visuals: Node2D = get_node_or_null("Silhouette/HumanoidVisuals")
@onready var bat_visuals: Node2D = get_node_or_null("Silhouette/BatVisuals")
@onready var bat_left_wing: Polygon2D = get_node_or_null("Silhouette/BatVisuals/LeftWing")
@onready var bat_right_wing: Polygon2D = get_node_or_null("Silhouette/BatVisuals/RightWing")
@onready var body_poly: Polygon2D = get_node_or_null("Silhouette/HumanoidVisuals/Body")
@onready var armor_poly: Polygon2D = get_node_or_null("Silhouette/HumanoidVisuals/Armor")
@onready var head_poly: Polygon2D = get_node_or_null("Silhouette/HumanoidVisuals/Head")
@onready var helm_crest: Polygon2D = get_node_or_null("Silhouette/HumanoidVisuals/HelmCrest")
@onready var boss_crown: Polygon2D = get_node_or_null("Silhouette/HumanoidVisuals/BossCrown")
@onready var weapon_pivot: Node2D = get_node_or_null("Silhouette/HumanoidVisuals/WeaponPivot")
@onready var weapon_poly: Polygon2D = get_node_or_null("Silhouette/HumanoidVisuals/WeaponPivot/Weapon")
@onready var telegraph_marker: Polygon2D = $Silhouette/TelegraphMarker
@onready var slash_arc: Polygon2D = $Silhouette/SlashArc


func _ready() -> void:
	add_to_group("enemies")
	apply_variant(variant)


func apply_variant(variant_name: String) -> void:
	variant = variant_name if VARIANT_STATS.has(variant_name) else "undead_guard"
	var cfg: Dictionary = VARIANT_STATS[variant]
	max_health = cfg["max_health"]
	health = max_health
	move_speed = cfg["move_speed"]
	attack_damage = cfg["attack_damage"]
	attack_range = cfg["attack_range"]
	attack_depth_tolerance = cfg["attack_depth_tolerance"]
	telegraph_duration = cfg["telegraph_duration"]
	attack_duration = cfg["attack_duration"]
	recover_duration = cfg["recover_duration"]
	attack_cooldown = cfg["attack_cooldown"]
	knockback_force = cfg["knockback_force"]
	knockback_resistance = cfg["knockback_resistance"]
	invulnerability_duration = cfg["invulnerability_duration"]
	preferred_standoff = cfg["preferred_standoff"]
	aggro_range = cfg["aggro_range"]
	is_boss = cfg["is_boss"]
	is_flying = cfg["is_flying"]
	hover_height = cfg["hover_height"]

	if silhouette != null:
		var s: float = cfg["visual_scale"]
		silhouette.scale = Vector2(facing * s, s)
		if shadow != null:
			var shadow_s: float = s * (0.72 if is_flying else 1.0)
			shadow.scale = Vector2(shadow_s, shadow_s)
		if humanoid_visuals != null:
			humanoid_visuals.visible = not is_flying
		if bat_visuals != null:
			bat_visuals.visible = is_flying
		if body_poly != null:
			body_poly.color = cfg["skin_color"]
		if armor_poly != null:
			armor_poly.color = cfg["armor_color"]
		if head_poly != null:
			head_poly.color = cfg["skin_color"].lightened(0.08)
		if helm_crest != null:
			helm_crest.visible = (variant == "undead_guard")
		if boss_crown != null:
			boss_crown.visible = is_boss
		if weapon_poly != null:
			weapon_poly.color = cfg["weapon_color"]
		if telegraph_marker != null:
			telegraph_marker.color = cfg["accent_color"].lightened(0.28)
			telegraph_marker.position = Vector2(0.0, 42.0 if is_flying else 0.0)
		if slash_arc != null:
			slash_arc.color = Color(0.92, 0.28, 0.26, 0.78) if is_flying else Color(0.95, 0.72, 0.36, 0.75)
	_update_visuals()


func _physics_process(delta: float) -> void:
	_anim_time += delta
	_update_timers(delta)

	if is_dead or state == State.DEAD:
		velocity = knockback_velocity
		move_and_slide()
		_clamp_to_bounds()
		_update_visuals()
		return

	if not _is_arena_playing():
		velocity = Vector2.ZERO
		_update_visuals()
		return

	var target := _find_player()
	if target == null or target.get("is_dead"):
		state = State.IDLE
		velocity = knockback_velocity
		move_and_slide()
		_clamp_to_bounds()
		_update_visuals()
		return

	match state:
		State.IDLE:
			var dist := global_position.distance_to(target.global_position)
			if _aggroed or dist <= aggro_range:
				_aggroed = true
				state = State.APPROACH
			velocity = knockback_velocity
		State.APPROACH:
			_process_approach(target)
		State.TELEGRAPH:
			velocity = knockback_velocity
			state_timer -= delta
			if state_timer <= 0.0:
				_enter_attack()
		State.ATTACK:
			velocity = knockback_velocity
			if not _attack_applied:
				_try_hit_player(target)
			state_timer -= delta
			if state_timer <= 0.0:
				_enter_recover()
		State.RECOVER:
			velocity = knockback_velocity
			state_timer -= delta
			if state_timer <= 0.0:
				attack_cooldown_timer = attack_cooldown
				state = State.APPROACH

	move_and_slide()
	_clamp_to_bounds()
	_update_visuals()


func is_target_in_attack_range(target: Node2D) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var delta_pos: Vector2 = target.global_position - global_position
	var forward_dist: float = delta_pos.x * facing
	var depth_dist: float = absf(delta_pos.y)
	return forward_dist >= 0.0 and forward_dist <= attack_range and depth_dist <= attack_depth_tolerance


func can_attack() -> bool:
	return not is_dead and state == State.APPROACH and attack_cooldown_timer <= 0.0


func start_telegraph() -> bool:
	if is_dead:
		return false
	_aggroed = true
	state = State.TELEGRAPH
	state_timer = telegraph_duration
	_attack_applied = false
	telegraph_started.emit(self)
	_update_visuals()
	return true


func take_damage(amount: int, knockback_x: float = 0.0) -> bool:
	if is_dead or amount <= 0 or invulnerability_timer > 0.0:
		return false

	_aggroed = true
	if state == State.IDLE:
		state = State.APPROACH

	health = maxi(health - amount, 0)
	invulnerability_timer = invulnerability_duration
	hit_flash_timer = 0.14
	knockback_velocity = Vector2(knockback_x * knockback_resistance, 0.0)
	health_changed.emit(health, max_health)
	damaged.emit(amount, health, max_health)

	if health <= 0:
		_die()

	queue_redraw()
	_update_visuals()
	return true


func _process_approach(target: Node2D) -> void:
	var to_player: Vector2 = target.global_position - global_position
	if not is_zero_approx(to_player.x):
		facing = signf(to_player.x)

	if attack_cooldown_timer <= 0.0 and is_target_in_attack_range(target):
		velocity = knockback_velocity
		start_telegraph()
		return

	var approach_side := -1.0 if global_position.x <= target.global_position.x else 1.0
	var desired_pos := Vector2(target.global_position.x + approach_side * preferred_standoff, target.global_position.y)
	if ground_bounds.size != Vector2.ZERO:
		desired_pos = desired_pos.clamp(ground_bounds.position, ground_bounds.end)

	var move_vec := desired_pos - global_position
	if move_vec.length() > 6.0:
		var speed_vec := move_vec.normalized() * move_speed
		if is_flying:
			speed_vec.y += sin(_anim_time * 5.2) * 32.0
		velocity = speed_vec + knockback_velocity
	else:
		velocity = knockback_velocity


func _enter_attack() -> void:
	if is_dead:
		return
	state = State.ATTACK
	state_timer = attack_duration
	_attack_applied = false
	attack_started.emit(self)
	_update_visuals()


func _try_hit_player(target: Node2D) -> void:
	if is_dead or _attack_applied:
		return
	if target.get("is_dead"):
		return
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
	state_timer = recover_duration
	_update_visuals()


func _die() -> void:
	is_dead = true
	state = State.DEAD
	state_timer = 0.0
	_attack_applied = true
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
	if not knockback_velocity.is_zero_approx():
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)


func _clamp_to_bounds() -> void:
	if ground_bounds.size != Vector2.ZERO:
		position = position.clamp(ground_bounds.position, ground_bounds.end)


func _update_visuals() -> void:
	if silhouette == null:
		return
	var visual_scale: float = VARIANT_STATS.get(variant, VARIANT_STATS["undead_guard"])["visual_scale"]
	silhouette.scale = Vector2(facing * visual_scale, visual_scale)

	if is_dead or state == State.DEAD:
		silhouette.position.y = 0.0
		silhouette.rotation_degrees = -88.0 * facing
		silhouette.modulate = Color(0.45, 0.42, 0.46, 0.72)
	else:
		silhouette.rotation_degrees = 0.0
		if is_flying:
			var swoop_drop := 18.0 if (state == State.ATTACK or state == State.TELEGRAPH) else 0.0
			var bob := sin(_anim_time * 9.0) * 6.5
			silhouette.position.y = -(hover_height - swoop_drop) + bob
			var flap := sin(_anim_time * 18.0) * 26.0
			if state == State.TELEGRAPH:
				flap = -34.0
			elif state == State.ATTACK:
				flap = 28.0
			if bat_left_wing != null:
				bat_left_wing.rotation_degrees = flap
			if bat_right_wing != null:
				bat_right_wing.rotation_degrees = -flap
		else:
			silhouette.position.y = 0.0

		if hit_flash_timer > 0.0:
			silhouette.modulate = Color(1.5, 0.85, 0.85, 1.0)
		elif state == State.TELEGRAPH:
			var pulse := 1.0 + 0.25 * sin(state_timer * 24.0)
			silhouette.modulate = Color(1.26 * pulse, 0.78, 0.72, 1.0)
		else:
			silhouette.modulate = Color(1.0, 1.0, 1.0, 1.0)

	if weapon_pivot != null:
		match state:
			State.TELEGRAPH:
				weapon_pivot.rotation_degrees = -68.0
			State.ATTACK:
				weapon_pivot.rotation_degrees = 55.0
			State.RECOVER:
				weapon_pivot.rotation_degrees = 24.0
			_:
				weapon_pivot.rotation_degrees = -14.0

	if telegraph_marker != null:
		telegraph_marker.visible = (state == State.TELEGRAPH and not is_dead)
	if slash_arc != null:
		slash_arc.visible = (state == State.ATTACK and not is_dead)


func _draw() -> void:
	if is_dead or is_boss or health >= max_health:
		return
	var visual_scale: float = VARIANT_STATS.get(variant, VARIANT_STATS["undead_guard"])["visual_scale"]
	var bar_w := 46.0
	var bar_h := 6.0
	var top_offset := -104.0 if is_flying else -118.0
	var bar_pos := Vector2(-bar_w * 0.5, top_offset * visual_scale)
	var ratio := clampf(float(health) / maxf(float(max_health), 1.0), 0.0, 1.0)
	draw_rect(Rect2(bar_pos - Vector2(1, 1), Vector2(bar_w + 2, bar_h + 2)), Color(0.08, 0.08, 0.10, 0.85))
	draw_rect(Rect2(bar_pos, Vector2(bar_w * ratio, bar_h)), Color(0.88, 0.26, 0.24, 0.95))
