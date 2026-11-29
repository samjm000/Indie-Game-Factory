extends Node2D

## Interactive friendly NPC or Shrine (Blacksmith, Drunken Master, Wizard Ally, Moon Shrine).

signal interacted(npc_id: String, npc_role: String, payload: Dictionary)

const INK := Color(0.06, 0.05, 0.09, 1.0)

var npc_id := ""
var npc_name := ""
var npc_role := "dialogue" # "shop", "dialogue", "shrine", "recruit_ally"
var prompt_text := "Talk"
var payload: Dictionary = {}
var is_player_near := false

var _arena: Node2D = null
var _player: Node2D = null
var _time := 0.0


func setup(arena: Node2D, player: Node2D, cfg: Dictionary) -> void:
	_arena = arena
	_player = player
	npc_id = String(cfg.get("id", "npc"))
	npc_name = String(cfg.get("name", "Traveler"))
	npc_role = String(cfg.get("role", "dialogue"))
	prompt_text = String(cfg.get("prompt", "Talk to " + npc_name))
	payload = cfg
	position = cfg.get("pos", Vector2(500.0, 500.0))
	queue_redraw()


func _physics_process(delta: float) -> void:
	_time += delta
	if not visible:
		is_player_near = false
		return
	if _arena != null and _arena.has_method("is_playing") and not _arena.is_playing():
		is_player_near = false
		return
	if _player == null or not is_instance_valid(_player) or _player.get("is_dead"):
		is_player_near = false
		return

	is_player_near = global_position.distance_to(_player.global_position) <= 92.0
	queue_redraw()
	if is_player_near and Input.is_action_just_pressed("interact"):
		interacted.emit(npc_id, npc_role, payload)


func _draw() -> void:
	var bob := sin(_time * 2.8) * 1.8
	draw_colored_polygon(PackedVector2Array([
		Vector2(-24, 2), Vector2(-17, -4), Vector2(0, -6), Vector2(17, -4),
		Vector2(24, 2), Vector2(17, 7), Vector2(0, 8), Vector2(-17, 7),
	]), Color(0.05, 0.04, 0.08, 0.55))

	match npc_role:
		"shrine":
			var pulse := 0.78 + 0.22 * sin(_time * 3.8)
			draw_circle(Vector2(0.0, -56.0), 48.0 * pulse, Color(0.36, 0.74, 1.0, 0.18))
			draw_colored_polygon(PackedVector2Array([
				Vector2(-26, 0), Vector2(-20, -86), Vector2(0, -108), Vector2(20, -86), Vector2(26, 0),
			]), Color(0.28, 0.32, 0.42, 1.0))
			draw_polyline(PackedVector2Array([
				Vector2(-26, 0), Vector2(-20, -86), Vector2(0, -108), Vector2(20, -86), Vector2(26, 0), Vector2(-26, 0),
			]), INK, 2.6, true)
			draw_circle(Vector2(0.0, -64.0), 12.0, Color(0.42, 0.84, 1.0, 0.90 * pulse))
		"shop":
			# Burly Blacksmith with leather apron & hammer
			_draw_person(bob, Color(0.42, 0.24, 0.14, 1.0), Color(0.24, 0.16, 0.12, 1.0), Color(0.86, 0.68, 0.54, 1.0), Color(0.26, 0.16, 0.10, 1.0), true)
		"recruit_ally":
			# Hooded Arcane Wizard Ally holding glowing cyan staff
			_draw_person(bob, Color(0.18, 0.26, 0.56, 1.0), Color(0.12, 0.16, 0.36, 1.0), Color(0.86, 0.74, 0.62, 1.0), Color(0.82, 0.85, 0.92, 1.0), false)
			draw_line(Vector2(20, 0), Vector2(24, -102 + bob), Color(0.40, 0.26, 0.14, 1.0), 4.0)
			draw_circle(Vector2(24, -106 + bob), 9.0, Color(0.38, 0.82, 1.0, 0.95))
		_:
			# Drunken Master / Sage in warm brown cloak
			_draw_person(bob, Color(0.38, 0.28, 0.20, 1.0), Color(0.24, 0.18, 0.14, 1.0), Color(0.84, 0.68, 0.56, 1.0), Color(0.76, 0.76, 0.80, 1.0), false)

	if is_player_near:
		var prompt := "[E]  " + prompt_text
		var font := ThemeDB.fallback_font
		var sz := font.get_string_size(prompt, HORIZONTAL_ALIGNMENT_CENTER, -1, 15)
		var r := Rect2(-sz.x * 0.5 - 12.0, -144.0 + sin(_time * 5.0) * 3.0, sz.x + 24.0, 28.0)
		draw_rect(r, Color(0.08, 0.04, 0.07, 0.94))
		draw_rect(r, Color(0.96, 0.78, 0.34, 0.98), false, 2.0)
		draw_string(font, Vector2(r.position.x + 12.0, r.position.y + 19.0), prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.93, 0.68, 1.0))


func _draw_person(bob: float, robe: Color, shade: Color, skin: Color, hair: Color, has_hammer: bool) -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(-18, 0), Vector2(-21, -72 + bob), Vector2(21, -72 + bob), Vector2(18, 0),
	]), robe)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-17, 0), Vector2(-19, -70 + bob), Vector2(-2, -70 + bob), Vector2(-2, 0),
	]), shade)
	draw_polyline(PackedVector2Array([
		Vector2(-18, 0), Vector2(-21, -72 + bob), Vector2(21, -72 + bob), Vector2(18, 0), Vector2(-18, 0),
	]), INK, 2.4, true)
	draw_circle(Vector2(0, -86 + bob), 14.0, skin)
	draw_arc(Vector2(0, -86 + bob), 14.0, 0.0, TAU, 16, INK, 2.4, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-15, -88 + bob), Vector2(-10, -104 + bob), Vector2(10, -104 + bob), Vector2(15, -88 + bob),
	]), hair)
	if has_hammer:
		draw_line(Vector2(18, -44 + bob), Vector2(30, -76 + bob), Color(0.38, 0.24, 0.12, 1.0), 4.0)
		draw_rect(Rect2(22, -84 + bob, 18, 11), Color(0.42, 0.45, 0.54, 1.0))
		draw_rect(Rect2(22, -84 + bob, 18, 11), INK, false, 2.0)
