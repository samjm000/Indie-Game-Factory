extends CanvasLayer

const LevelData := preload("res://scripts/level1_data.gd")

enum GameState {
	TITLE,
	INTRO,
	PLAYING,
	VICTORY,
	DEFEAT,
}

const HP_BAR_WIDTH: float = 220.0
const HP_BAR_HEIGHT: float = 16.0
const TOAST_DURATION: float = 2.2

var _arena: Node2D = null
var _player: CharacterBody2D = null
var _ui_built: bool = false
var _toast_timer: float = 0.0
var _pulse_time: float = 0.0
var _kills: int = 0
var _total_enemies: int = LevelData.ENEMY_SPAWNS.size()

var _toast_style_locked: StyleBoxFlat
var _toast_style_key: StyleBoxFlat

var title_overlay: ColorRect
var title_prompt_label: Label

var intro_overlay: ColorRect
var intro_body_label: Label
var intro_prompt_label: Label

var gameplay_hud: Control
var health_label: Label
var hp_bg: ColorRect
var health_fill: ColorRect
var key_status_label: Label
var foes_label: Label
var toast_panel: PanelContainer
var toast_label: Label

var end_overlay: ColorRect
var end_title_label: Label
var end_subtitle_label: Label
var end_prompt_label: Label


func _ready() -> void:
	_ensure_ui()


func bind(arena: Node2D, player: CharacterBody2D) -> void:
	_ensure_ui()
	_arena = arena
	_player = player

	if _player != null:
		if not _player.health_changed.is_connected(_on_player_health_changed):
			_player.health_changed.connect(_on_player_health_changed)

	if _arena != null:
		if not _arena.game_state_changed.is_connected(_on_game_state_changed):
			_arena.game_state_changed.connect(_on_game_state_changed)
		if not _arena.key_state_changed.is_connected(_on_key_state_changed):
			_arena.key_state_changed.connect(_on_key_state_changed)
		if not _arena.gate_locked_feedback.is_connected(_on_gate_locked_feedback):
			_arena.gate_locked_feedback.connect(_on_gate_locked_feedback)
		if not _arena.level_stats_changed.is_connected(_on_level_stats_changed):
			_arena.level_stats_changed.connect(_on_level_stats_changed)

	reset_hud()


func reset_hud() -> void:
	_ensure_ui()
	_toast_timer = 0.0
	if toast_panel != null:
		toast_panel.visible = false

	if _player != null:
		var current_hp: int = int(_player.get("health"))
		var max_hp: int = int(_player.get("max_health"))
		_on_player_health_changed(current_hp, max_hp)

	if _arena != null:
		var has_key: bool = bool(_arena.get("has_key"))
		_apply_key_status(has_key)

		var kills_val: int = int(_arena.get("total_kills"))
		var enemies_val: Variant = _arena.get("level_enemies")
		var total_val: int = enemies_val.size() if enemies_val is Array else LevelData.ENEMY_SPAWNS.size()
		_on_level_stats_changed(kills_val, total_val)

		var current_state: int = int(_arena.get("game_state"))
		_on_game_state_changed(current_state)


func _process(delta: float) -> void:
	_pulse_time += delta
	var pulse_alpha: float = 0.55 + 0.45 * (0.5 + 0.5 * sin(_pulse_time * 3.2))

	if title_overlay != null and title_overlay.visible and title_prompt_label != null:
		title_prompt_label.modulate.a = pulse_alpha
	if intro_overlay != null and intro_overlay.visible and intro_prompt_label != null:
		intro_prompt_label.modulate.a = pulse_alpha

	if _toast_timer > 0.0:
		_toast_timer = maxf(_toast_timer - delta, 0.0)
		if _toast_timer <= 0.0 and toast_panel != null:
			toast_panel.visible = false

	if gameplay_hud != null and gameplay_hud.visible and _player != null and hp_bg != null and health_fill != null:
		var ratio: float = clampf(float(int(_player.get("health"))) / maxf(float(int(_player.get("max_health"))), 1.0), 0.0, 1.0)
		health_fill.size.x = maxf(hp_bg.size.x, HP_BAR_WIDTH) * ratio


func _on_player_health_changed(current_hp: int, max_hp: int) -> void:
	if health_fill == null or health_label == null:
		return
	var ratio: float = clampf(float(current_hp) / maxf(float(max_hp), 1.0), 0.0, 1.0)
	var bar_w: float = maxf(hp_bg.size.x, HP_BAR_WIDTH) if hp_bg != null else HP_BAR_WIDTH
	health_fill.size.x = bar_w * ratio
	health_label.text = "HP  %d / %d" % [current_hp, max_hp]
	if ratio <= 0.3:
		health_fill.color = Color("d94336")
	elif ratio <= 0.6:
		health_fill.color = Color("d98a36")
	else:
		health_fill.color = Color("4fb365")


func _on_game_state_changed(new_state: int) -> void:
	_ensure_ui()
	title_overlay.visible = (new_state == GameState.TITLE)
	intro_overlay.visible = (new_state == GameState.INTRO)
	gameplay_hud.visible = (new_state == GameState.PLAYING)
	end_overlay.visible = (new_state == GameState.VICTORY or new_state == GameState.DEFEAT)

	if new_state != GameState.PLAYING:
		_toast_timer = 0.0
		if toast_panel != null:
			toast_panel.visible = false

	if new_state == GameState.VICTORY:
		end_title_label.text = "ESCAPED THE CASTLE!"
		end_title_label.add_theme_color_override("font_color", Color("ffd166"))
		end_subtitle_label.text = "You broke free into the eternal night.  Foes slain: %d / %d" % [_kills, _total_enemies]
		end_prompt_label.text = "Press R or ENTER to Play Again"
	elif new_state == GameState.DEFEAT:
		end_title_label.text = "FALLEN IN THE DARK"
		end_title_label.add_theme_color_override("font_color", Color("ef5350"))
		end_subtitle_label.text = "The Shakan's guards claimed you in the castle halls."
		end_prompt_label.text = "Press R or ENTER to Try Again"


func _on_key_state_changed(has_key: bool) -> void:
	_apply_key_status(has_key)
	if has_key:
		_show_toast("IRON KEY ACQUIRED — THE EXIT GATE IS OPEN!", _toast_style_key)


func _on_gate_locked_feedback(message: String) -> void:
	_show_toast(message, _toast_style_locked)


func _on_level_stats_changed(kills: int, total_enemies: int) -> void:
	_kills = kills
	_total_enemies = total_enemies
	if foes_label != null:
		foes_label.text = "FOES SLAIN: %d / %d" % [kills, total_enemies]


func _apply_key_status(has_key: bool) -> void:
	if key_status_label == null:
		return
	if has_key:
		key_status_label.text = "IRON KEY: ACQUIRED  →  EXIT GATE OPEN"
		key_status_label.add_theme_color_override("font_color", Color("ffd166"))
	else:
		key_status_label.text = "IRON KEY: MISSING  ·  Search East"
		key_status_label.add_theme_color_override("font_color", Color("c7b899"))


func _show_toast(message: String, panel_style: StyleBoxFlat) -> void:
	if toast_panel == null or toast_label == null:
		return
	toast_label.text = message
	toast_panel.add_theme_stylebox_override("panel", panel_style)
	_toast_timer = TOAST_DURATION
	toast_panel.visible = true


func _make_card_style(
	bg_color: Color,
	border_color: Color,
	border_width: int = 2,
	pad_x: int = 16,
	pad_y: int = 12
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(6)
	style.content_margin_left = pad_x
	style.content_margin_right = pad_x
	style.content_margin_top = pad_y
	style.content_margin_bottom = pad_y
	return style


func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true
	_build_ui()


func _build_ui() -> void:
	_toast_style_locked = _make_card_style(Color(0.14, 0.06, 0.08, 0.92), Color("ef5350"), 2, 20, 10)
	_toast_style_key = _make_card_style(Color(0.12, 0.10, 0.05, 0.92), Color("ffd166"), 2, 20, 10)

	var root_ctrl := Control.new()
	root_ctrl.name = "Root"
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_ctrl)

	_build_gameplay_hud(root_ctrl)
	_build_title_overlay(root_ctrl)
	_build_intro_overlay(root_ctrl)
	_build_end_overlay(root_ctrl)


func _build_gameplay_hud(parent: Control) -> void:
	gameplay_hud = Control.new()
	gameplay_hud.name = "GameplayHUD"
	gameplay_hud.visible = false
	gameplay_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	gameplay_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(gameplay_hud)

	var status_card := PanelContainer.new()
	status_card.name = "StatusCard"
	status_card.position = Vector2(20.0, 18.0)
	status_card.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.07, 0.08, 0.11, 0.86), Color(0.55, 0.46, 0.32, 0.92), 2, 14, 10)
	)
	gameplay_hud.add_child(status_card)

	var status_vbox := VBoxContainer.new()
	status_vbox.add_theme_constant_override("separation", 6)
	status_card.add_child(status_vbox)

	health_label = Label.new()
	health_label.name = "HealthLabel"
	health_label.text = "HP  100 / 100"
	health_label.add_theme_font_size_override("font_size", 15)
	health_label.add_theme_color_override("font_color", Color("f4efe6"))
	status_vbox.add_child(health_label)

	hp_bg = ColorRect.new()
	hp_bg.name = "HpBg"
	hp_bg.custom_minimum_size = Vector2(HP_BAR_WIDTH, HP_BAR_HEIGHT)
	hp_bg.color = Color("1f232b")
	status_vbox.add_child(hp_bg)

	health_fill = ColorRect.new()
	health_fill.name = "HealthFill"
	health_fill.size = Vector2(HP_BAR_WIDTH, HP_BAR_HEIGHT)
	health_fill.color = Color("4fb365")
	hp_bg.add_child(health_fill)

	var controls_hint := Label.new()
	controls_hint.name = "ControlsHintLabel"
	controls_hint.text = "WASD/Arrows: Move  ·  J: Sword  ·  K: Jump"
	controls_hint.add_theme_font_size_override("font_size", 12)
	controls_hint.add_theme_color_override("font_color", Color("a8a296"))
	status_vbox.add_child(controls_hint)

	var objective_card := PanelContainer.new()
	objective_card.name = "ObjectiveCard"
	objective_card.anchor_left = 1.0
	objective_card.anchor_right = 1.0
	objective_card.offset_left = -360.0
	objective_card.offset_right = -20.0
	objective_card.offset_top = 18.0
	objective_card.offset_bottom = 104.0
	objective_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	objective_card.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.07, 0.08, 0.11, 0.86), Color(0.55, 0.46, 0.32, 0.92), 2, 14, 10)
	)
	gameplay_hud.add_child(objective_card)

	var obj_vbox := VBoxContainer.new()
	obj_vbox.add_theme_constant_override("separation", 4)
	objective_card.add_child(obj_vbox)

	var location_label := Label.new()
	location_label.name = "LocationLabel"
	location_label.text = "ENTRAPMENT CASTLE"
	location_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	location_label.add_theme_font_size_override("font_size", 14)
	location_label.add_theme_color_override("font_color", Color("f4efe6"))
	obj_vbox.add_child(location_label)

	key_status_label = Label.new()
	key_status_label.name = "KeyStatusLabel"
	key_status_label.text = "IRON KEY: MISSING  ·  Search East"
	key_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	key_status_label.add_theme_font_size_override("font_size", 13)
	key_status_label.add_theme_color_override("font_color", Color("c7b899"))
	obj_vbox.add_child(key_status_label)

	foes_label = Label.new()
	foes_label.name = "FoesLabel"
	foes_label.text = "FOES SLAIN: 0 / 3"
	foes_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	foes_label.add_theme_font_size_override("font_size", 13)
	foes_label.add_theme_color_override("font_color", Color("9aa5b1"))
	obj_vbox.add_child(foes_label)

	toast_panel = PanelContainer.new()
	toast_panel.name = "ToastPanel"
	toast_panel.visible = false
	toast_panel.anchor_left = 0.5
	toast_panel.anchor_right = 0.5
	toast_panel.anchor_top = 1.0
	toast_panel.anchor_bottom = 1.0
	toast_panel.offset_left = -310.0
	toast_panel.offset_right = 310.0
	toast_panel.offset_top = -84.0
	toast_panel.offset_bottom = -26.0
	toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	toast_panel.add_theme_stylebox_override("panel", _toast_style_locked)
	gameplay_hud.add_child(toast_panel)

	toast_label = Label.new()
	toast_label.name = "ToastLabel"
	toast_label.text = ""
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 16)
	toast_label.add_theme_color_override("font_color", Color("f6efe2"))
	toast_panel.add_child(toast_label)


func _build_title_overlay(parent: Control) -> void:
	title_overlay = ColorRect.new()
	title_overlay.name = "TitleOverlay"
	title_overlay.visible = true
	title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_overlay.color = Color(0.03, 0.035, 0.06, 0.62)
	parent.add_child(title_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_overlay.add_child(center)

	var card := PanelContainer.new()
	card.name = "TitleCard"
	card.custom_minimum_size = Vector2(720.0, 320.0)
	card.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.06, 0.065, 0.095, 0.92), Color(0.72, 0.58, 0.34, 0.95), 2, 36, 28)
	)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var title_label := Label.new()
	title_label.name = "GameTitleLabel"
	title_label.text = "BEASTBORNE"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 52)
	title_label.add_theme_color_override("font_color", Color("f3dfb0"))
	vbox.add_child(title_label)

	var subtitle_label := Label.new()
	subtitle_label.name = "LevelSubtitleLabel"
	subtitle_label.text = "LEVEL 1  ·  ESCAPE FROM THE ENTRAPMENT CASTLE"
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.add_theme_font_size_override("font_size", 17)
	subtitle_label.add_theme_color_override("font_color", Color("c4a87a"))
	vbox.add_child(subtitle_label)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 6.0)
	vbox.add_child(spacer)

	var controls_label := Label.new()
	controls_label.name = "TitleControlsLabel"
	controls_label.text = "WASD / Arrows: Move    |    J: Sword    |    K: Jump"
	controls_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_label.add_theme_font_size_override("font_size", 15)
	controls_label.add_theme_color_override("font_color", Color("e4dccb"))
	vbox.add_child(controls_label)

	var objective_label := Label.new()
	objective_label.name = "TitleObjectiveLabel"
	objective_label.text = "Claim the Iron Gate Key and reach the Exit Gate to escape."
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective_label.add_theme_font_size_override("font_size", 15)
	objective_label.add_theme_color_override("font_color", Color("b9b4a8"))
	vbox.add_child(objective_label)

	var bottom_spacer := Control.new()
	bottom_spacer.custom_minimum_size = Vector2(0.0, 8.0)
	vbox.add_child(bottom_spacer)

	title_prompt_label = Label.new()
	title_prompt_label.name = "TitlePromptLabel"
	title_prompt_label.text = "Press ENTER or SPACE to Begin"
	title_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_prompt_label.add_theme_font_size_override("font_size", 18)
	title_prompt_label.add_theme_color_override("font_color", Color("ffd166"))
	vbox.add_child(title_prompt_label)


func _build_intro_overlay(parent: Control) -> void:
	intro_overlay = ColorRect.new()
	intro_overlay.name = "IntroOverlay"
	intro_overlay.visible = false
	intro_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	intro_overlay.color = Color(0.025, 0.028, 0.05, 0.78)
	parent.add_child(intro_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	intro_overlay.add_child(center)

	var card := PanelContainer.new()
	card.name = "IntroCard"
	card.custom_minimum_size = Vector2(720.0, 290.0)
	card.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.075, 0.072, 0.095, 0.95), Color(0.68, 0.56, 0.34, 0.95), 2, 36, 28)
	)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	card.add_child(vbox)

	var header_label := Label.new()
	header_label.name = "IntroTitleLabel"
	header_label.text = LevelData.INTRO_TITLE
	header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_label.add_theme_font_size_override("font_size", 26)
	header_label.add_theme_color_override("font_color", Color("ffd166"))
	vbox.add_child(header_label)

	intro_body_label = Label.new()
	intro_body_label.name = "IntroBodyLabel"
	intro_body_label.text = "\n".join(PackedStringArray(LevelData.INTRO_LINES))
	intro_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro_body_label.custom_minimum_size = Vector2(640.0, 0.0)
	intro_body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_body_label.add_theme_font_size_override("font_size", 18)
	intro_body_label.add_theme_color_override("font_color", Color("ede3d2"))
	vbox.add_child(intro_body_label)

	intro_prompt_label = Label.new()
	intro_prompt_label.name = "IntroPromptLabel"
	intro_prompt_label.text = "Press ENTER or SPACE to Escape"
	intro_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_prompt_label.add_theme_font_size_override("font_size", 18)
	intro_prompt_label.add_theme_color_override("font_color", Color("ffd166"))
	vbox.add_child(intro_prompt_label)


func _build_end_overlay(parent: Control) -> void:
	end_overlay = ColorRect.new()
	end_overlay.name = "EndOverlay"
	end_overlay.visible = false
	end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_overlay.color = Color(0.03, 0.03, 0.05, 0.74)
	parent.add_child(end_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_overlay.add_child(center)

	var end_card := PanelContainer.new()
	end_card.name = "EndCard"
	end_card.custom_minimum_size = Vector2(560.0, 230.0)
	end_card.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.075, 0.08, 0.115, 0.96), Color(0.74, 0.61, 0.38, 0.95), 2, 32, 24)
	)
	center.add_child(end_card)

	var end_vbox := VBoxContainer.new()
	end_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	end_vbox.add_theme_constant_override("separation", 14)
	end_card.add_child(end_vbox)

	end_title_label = Label.new()
	end_title_label.name = "EndTitleLabel"
	end_title_label.text = "ESCAPED THE CASTLE!"
	end_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_title_label.add_theme_font_size_override("font_size", 34)
	end_vbox.add_child(end_title_label)

	end_subtitle_label = Label.new()
	end_subtitle_label.name = "EndSubtitleLabel"
	end_subtitle_label.text = ""
	end_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_subtitle_label.add_theme_font_size_override("font_size", 17)
	end_subtitle_label.add_theme_color_override("font_color", Color("e6e1d6"))
	end_vbox.add_child(end_subtitle_label)

	end_prompt_label = Label.new()
	end_prompt_label.name = "EndPromptLabel"
	end_prompt_label.text = "Press R or ENTER to Play Again"
	end_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_prompt_label.add_theme_font_size_override("font_size", 18)
	end_prompt_label.add_theme_color_override("font_color", Color("ffd166"))
	end_vbox.add_child(end_prompt_label)
