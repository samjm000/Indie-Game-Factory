extends Node2D

const Player := preload("res://scripts/player.gd")
const EnemyScene := preload("res://scenes/enemy.tscn")
const STREET_WIDTH := 3000.0
const CAMERA_HEIGHT := 360.0
const WALKABLE_STREET := Rect2(28.0, 420.0, STREET_WIDTH - 56.0, 200.0)

@onready var actors: Node2D = $Actors
@onready var player: Player = $Actors/Player
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	player.ground_bounds = WALKABLE_STREET
	for child in actors.get_children():
		if child != player and "ground_bounds" in child:
			child.ground_bounds = WALKABLE_STREET
	_update_camera()


func spawn_enemy(variant_name: String, spawn_pos: Vector2) -> CharacterBody2D:
	var enemy := EnemyScene.instantiate() as CharacterBody2D
	enemy.variant = variant_name
	enemy.position = spawn_pos.clamp(WALKABLE_STREET.position, WALKABLE_STREET.end)
	enemy.ground_bounds = WALKABLE_STREET
	actors.add_child(enemy)
	return enemy


func _process(_delta: float) -> void:
	_update_camera()


func _update_camera() -> void:
	var half_width := minf(get_viewport_rect().size.x, STREET_WIDTH) * 0.5
	var center_x := clampf(player.position.x, half_width, STREET_WIDTH - half_width)
	camera.position = Vector2(center_x, CAMERA_HEIGHT)


func _draw() -> void:
	draw_rect(Rect2(0, 0, STREET_WIDTH, 720), Color("899f9a"))
	draw_rect(Rect2(0, 273, STREET_WIDTH, 149), Color("556a5a"))
	draw_rect(Rect2(0, 403, STREET_WIDTH, 255), Color("ab916e"))
	draw_rect(Rect2(0, 658, STREET_WIDTH, 62), Color("4b5e47"))
	for segment in range(34):
		var x := segment * 90
		var offset := 12 * (segment % 3)
		draw_line(Vector2(x, 432 + offset), Vector2(x + 48, 436 + offset), Color("cbb28b"), 3)
		draw_line(Vector2(x + 22, 615 - offset), Vector2(x + 75, 613 - offset), Color("927756"), 3)

	_draw_house(180, Color("bfaa8a"), Color("69455c"))
	_draw_house(750, Color("d0b292"), Color("825b3e"))
	_draw_house(1280, Color("d1be94"), Color("4f645c"))
	_draw_house(1890, Color("c2a286"), Color("805351"))
	_draw_house(2450, Color("d0bb9f"), Color("59465e"))
	draw_rect(Rect2(2790, 245, 110, 161), Color("687077"))
	draw_rect(Rect2(2824, 308, 42, 98), Color("313e46"))
	draw_rect(Rect2(2775, 235, 140, 24), Color("515960"))


func _draw_house(x: float, walls: Color, roof: Color) -> void:
	draw_rect(Rect2(x, 297, 194, 106), walls)
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - 18, 300), Vector2(x + 97, 222), Vector2(x + 212, 300),
	]), roof)
	draw_rect(Rect2(x + 78, 341, 39, 62), Color("493e3a"))
	draw_rect(Rect2(x + 23, 325, 29, 29), Color("e4c58a"))
	draw_rect(Rect2(x + 144, 325, 29, 29), Color("e4c58a"))
