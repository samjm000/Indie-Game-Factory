extends CharacterBody2D

const SPEED := 300.0
const JUMP_SPEED := 440.0
const JUMP_GRAVITY := 1150.0

var ground_bounds: Rect2
var facing := 1.0
var jump_height := 0.0
var jump_speed := 0.0

@onready var silhouette: Node2D = $Silhouette


func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * SPEED
	if not is_zero_approx(direction.x):
		facing = signf(direction.x)
		silhouette.scale.x = facing

	move_and_slide()
	position = position.clamp(ground_bounds.position, ground_bounds.end)

	if Input.is_action_just_pressed("jump") and is_zero_approx(jump_height):
		jump_speed = JUMP_SPEED
	if jump_speed != 0.0 or jump_height > 0.0:
		jump_height = maxf(jump_height + jump_speed * delta, 0.0)
		jump_speed = jump_speed - JUMP_GRAVITY * delta if jump_height > 0.0 else 0.0
		silhouette.position.y = -jump_height
