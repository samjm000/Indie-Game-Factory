extends CanvasLayer

const LevelData := preload("res://scripts/level1_data.gd")
const SaveManagerRef := preload("res://scripts/data/save_manager.gd")
const EquipmentCatalogRef := preload("res://scripts/data/equipment_catalog.gd")

const TITLE_ART_PATH := "res://assets/art/title_bg.jpg"
const PORTRAIT_ART_PATH := "res://assets/art/warrior_portrait.jpg"

enum GameState {
	TITLE,
	INTRO,
	PLAYING,
	VICTORY,
	DEFEAT,
}

const HP_BAR_WIDTH: float = 250.0
const HP_BAR_HEIGHT: float = 18.0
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
var title_desc_label: Label
var title_buttons: Array[Button] = []
var title_selected_index: int = 0
var options_overlay: ColorRect
var sound_toggle_button: Button
var options_back_button: Button
var suppress_quit_for_test: bool = false
var quit_requested: bool = false

var _btn_style_idle: StyleBoxFlat
var _btn_style_active: StyleBoxFlat
var _btn_style_pressed: StyleBoxFlat

var intro_overlay: ColorRect
var intro_body_label: Label
var intro_prompt_label: Label

var gameplay_hud: Control
var health_label: Label
var power_status_label: Label
var rpg_stats_label: Label
var hp_bg: PanelContainer
var health_fill: ColorRect
var magic_orb_panels: Array[PanelContainer] = []
var magic_hint_label: Label
var boss_bar_panel: PanelContainer
var boss_name_label: Label
var boss_hp_bg: PanelContainer
var boss_hp_fill: ColorRect
var location_label: Label
var key_status_label: Label
var foes_label: Label
var toast_panel: PanelContainer
var toast_label: Label

var _orb_style_filled: StyleBoxFlat
var _orb_style_empty: StyleBoxFlat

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
		if _arena.has_signal("room_changed") and not _arena.room_changed.is_connected(_on_room_changed):
			_arena.room_changed.connect(_on_room_changed)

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
		_on_level_stats_changed(kills_val, LevelData.ENEMY_SPAWNS.size())

		var room_id: String = String(_arena.get("current_room_id"))
		if LevelData.ROOMS.has(room_id):
			_on_room_changed(room_id, String(LevelData.ROOMS[room_id]["title"]))

		var current_state: int = int(_arena.get("game_state"))
		_on_game_state_changed(current_state)


func _process(delta: float) -> void:
	_pulse_time += delta
	var pulse_alpha: float = 0.62 + 0.38 * (0.5 + 0.5 * sin(_pulse_time * 3.4))

	if title_overlay != null and title_overlay.visible:
		_process_title_input()
		if title_prompt_label != null:
			title_prompt_label.modulate.a = pulse_alpha
	if intro_overlay != null and intro_overlay.visible and intro_prompt_label != null:
		intro_prompt_label.modulate.a = pulse_alpha

	if _toast_timer > 0.0:
		_toast_timer = maxf(_toast_timer - delta, 0.0)
		if _toast_timer <= 0.0 and toast_panel != null:
			toast_panel.visible = false

	if gameplay_hud != null and gameplay_hud.visible and _player != null:
		if hp_bg != null and health_fill != null:
			var ratio: float = clampf(float(int(_player.get("health"))) / maxf(float(int(_player.get("max_health"))), 1.0), 0.0, 1.0)
			var inner_w: float = maxf(hp_bg.size.x - 4.0, HP_BAR_WIDTH)
			health_fill.size.x = inner_w * ratio
		if power_status_label != null:
			var h_cd: float = float(_player.get("heavy_cooldown_timer"))
			if h_cd <= 0.0:
				power_status_label.text = "POWER READY  [RMB / U]"
				power_status_label.add_theme_color_override("font_color", Color("ffd166"))
			else:
				power_status_label.text = "POWER  %.1fs" % h_cd
				power_status_label.add_theme_color_override("font_color", Color("9a8d82"))


func _on_player_health_changed(current_hp: int, max_hp: int) -> void:
	if health_fill == null or health_label == null:
		return
	var ratio: float = clampf(float(current_hp) / maxf(float(max_hp), 1.0), 0.0, 1.0)
	var inner_w: float = maxf(hp_bg.size.x - 4.0, HP_BAR_WIDTH) if hp_bg != null else HP_BAR_WIDTH
	health_fill.size.x = inner_w * ratio
	health_label.text = "HP  %d / %d" % [current_hp, max_hp]
	if ratio <= 0.3:
		health_fill.color = Color("ef3b2d")
	elif ratio <= 0.6:
		health_fill.color = Color("d95b26")
	else:
		health_fill.color = Color("c92424")


func _on_game_state_changed(new_state: int) -> void:
	_ensure_ui()
	title_overlay.visible = (new_state == GameState.TITLE)
	if options_overlay != null:
		options_overlay.visible = false
	intro_overlay.visible = (new_state == GameState.INTRO)
	gameplay_hud.visible = (new_state == GameState.PLAYING)
	end_overlay.visible = (new_state == GameState.VICTORY or new_state == GameState.DEFEAT)
	if new_state == GameState.TITLE:
		_select_title_index(0, false)

	if new_state != GameState.PLAYING:
		_toast_timer = 0.0
		if toast_panel != null:
			toast_panel.visible = false

	if new_state == GameState.VICTORY:
		end_title_label.text = "THE SHAKAN IS VANQUISHED!"
		end_title_label.add_theme_color_override("font_color", Color("ffd166"))
		end_subtitle_label.text = "The Eternal Night breaks across the realm.  Foes slain: %d" % _kills
		end_prompt_label.text = "Press R or ENTER to Play Again"
	elif new_state == GameState.DEFEAT:
		end_title_label.text = "FALLEN IN THE DARK"
		end_title_label.add_theme_color_override("font_color", Color("ef5350"))
		end_subtitle_label.text = "The forces of The Shakan claimed you. Rise again, Beastborne."
		end_prompt_label.text = "Press R or ENTER to Try Again"


func _on_key_state_changed(has_key: bool) -> void:
	_apply_key_status(has_key)
	if has_key:
		_show_toast("IRON KEY ACQUIRED — RETURN TO THE EXIT GATE!", _toast_style_key)


func _on_gate_locked_feedback(message: String) -> void:
	_show_toast(message, _toast_style_locked)


func _on_level_stats_changed(kills: int, total_enemies: int) -> void:
	_kills = kills
	_total_enemies = total_enemies
	if foes_label != null:
		foes_label.text = "FOES SLAIN: %d / %d" % [kills, total_enemies]


func _on_room_changed(_room_id: String, room_title: String) -> void:
	if location_label != null:
		location_label.text = room_title


func _apply_key_status(has_key: bool) -> void:
	if key_status_label == null:
		return
	if has_key:
		key_status_label.text = "IRON KEY: ACQUIRED  →  EXIT GATE OPEN"
		key_status_label.add_theme_color_override("font_color", Color("ffd166"))
	else:
		key_status_label.text = "IRON KEY: MISSING  ·  Search Warden's Chamber"
		key_status_label.add_theme_color_override("font_color", Color("d8c49b"))


func _show_toast(message: String, panel_style: StyleBoxFlat) -> void:
	if toast_panel == null or toast_label == null:
		return
	toast_label.text = message
	toast_panel.add_theme_stylebox_override("panel", panel_style)
	_toast_timer = TOAST_DURATION
	toast_panel.visible = true


func show_banner(message: String, is_gold: bool = true) -> void:
	_show_toast(message, _toast_style_key if is_gold else _toast_style_locked)


func update_rpg_stats(stats: RefCounted) -> void:
	if stats == null:
		return
	var lv: int = int(stats.get("level"))
	var g: int = int(stats.get("gold"))
	var sp: int = int(stats.get("skill_points"))
	var apples: int = int(stats.get_consumable_count("roasted_apple")) if stats.has_method("get_consumable_count") else 0
	var orbs: int = int(stats.get("magic_orbs"))
	var max_orbs: int = int(stats.get("max_magic_orbs"))
	var wep_id: String = String(stats.get("equipped_weapon"))
	var wep: Dictionary = EquipmentCatalogRef.get_weapon(wep_id)
	var wep_name: String = String(wep.get("name", "Sword"))
	var sp_tag := "  [+%d SP!]" % sp if sp > 0 else ""

	if rpg_stats_label != null:
		rpg_stats_label.text = "LV %d%s  ·  GOLD %d  ·  APPLES %d [H]  ·  %s" % [lv, sp_tag, g, apples, wep_name]

	for i in range(magic_orb_panels.size()):
		var p: PanelContainer = magic_orb_panels[i]
		p.visible = (i < max_orbs)
		p.add_theme_stylebox_override("panel", _orb_style_filled if i < orbs else _orb_style_empty)

	if magic_hint_label != null:
		var has_beast := false
		var unlocked: Variant = stats.get("unlocked_skills")
		if unlocked is Array:
			has_beast = (unlocked as Array).has("beast_awakening")
		magic_hint_label.text = "[Q] Wave (1) · [L] Beast (3)" if has_beast else "[Q] Arcane Wave (1 Orb)"


func update_boss_bar(boss_name: String, current_hp: int, max_hp: int, is_enraged: bool = false) -> void:
	if boss_bar_panel == null or boss_hp_fill == null or boss_name_label == null:
		return
	boss_bar_panel.visible = true
	boss_name_label.text = (boss_name.to_upper() + "  —  PHASE II ENRAGED!") if is_enraged else boss_name.to_upper()
	boss_name_label.add_theme_color_override("font_color", Color("ff6b81") if is_enraged else Color("ffd166"))
	var ratio := clampf(float(current_hp) / maxf(float(max_hp), 1.0), 0.0, 1.0)
	var bar_w: float = maxf(boss_hp_bg.size.x - 4.0, 520.0) if boss_hp_bg != null else 520.0
	boss_hp_fill.size.x = bar_w * ratio
	boss_hp_fill.color = Color("d91e5b") if is_enraged else Color("c92424")


func hide_boss_bar() -> void:
	if boss_bar_panel != null:
		boss_bar_panel.visible = false


func _load_texture(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res := load(res_path)
		if res is Texture2D:
			return res as Texture2D
	return null


func _make_card_style(
	bg_color: Color,
	border_color: Color,
	border_width: int = 2,
	pad_x: int = 16,
	pad_y: int = 12,
	radius: int = 6
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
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
	_toast_style_locked = _make_card_style(Color(0.16, 0.05, 0.07, 0.94), Color("e29c44"), 2, 22, 10)
	_toast_style_key = _make_card_style(Color(0.14, 0.10, 0.04, 0.94), Color("ffd166"), 2, 22, 10)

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

	# Top-left: Ornate Gold-Rimmed Circular Portrait Medallion + Crimson Health Bar
	var top_left := HBoxContainer.new()
	top_left.name = "HeroStatusCluster"
	top_left.position = Vector2(18.0, 14.0)
	top_left.add_theme_constant_override("separation", 10)
	top_left.alignment = BoxContainer.ALIGNMENT_CENTER
	gameplay_hud.add_child(top_left)

	var portrait_wrap := PanelContainer.new()
	portrait_wrap.name = "PortraitFrame"
	portrait_wrap.custom_minimum_size = Vector2(78.0, 78.0)
	portrait_wrap.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color("e2ae46"), Color("4a2c0e"), 2, 4, 4, 39)
	)
	top_left.add_child(portrait_wrap)

	var portrait_ring := PanelContainer.new()
	portrait_ring.name = "PortraitMedallion"
	portrait_ring.custom_minimum_size = Vector2(70.0, 70.0)
	portrait_ring.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	portrait_ring.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.10, 0.07, 0.14, 1.0), Color("160e1c"), 0, 0, 0, 35)
	)
	portrait_wrap.add_child(portrait_ring)

	var portrait_tex := _load_texture(PORTRAIT_ART_PATH)
	if portrait_tex != null:
		var portrait_img := TextureRect.new()
		portrait_img.name = "WarriorPortrait"
		portrait_img.texture = portrait_tex
		portrait_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait_img.custom_minimum_size = Vector2(68.0, 68.0)
		portrait_ring.add_child(portrait_img)

	var status_card := PanelContainer.new()
	status_card.name = "StatusCard"
	status_card.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.09, 0.06, 0.09, 0.88), Color("c99842"), 2, 14, 8, 6)
	)
	top_left.add_child(status_card)

	var status_vbox := VBoxContainer.new()
	status_vbox.add_theme_constant_override("separation", 5)
	status_card.add_child(status_vbox)

	var hp_header := HBoxContainer.new()
	hp_header.add_theme_constant_override("separation", 14)
	status_vbox.add_child(hp_header)

	health_label = Label.new()
	health_label.name = "HealthLabel"
	health_label.text = "HP  100 / 100"
	health_label.add_theme_font_size_override("font_size", 15)
	health_label.add_theme_color_override("font_color", Color("f9eed7"))
	hp_header.add_child(health_label)

	power_status_label = Label.new()
	power_status_label.name = "PowerStatusLabel"
	power_status_label.text = "POWER READY  [RMB / U]"
	power_status_label.add_theme_font_size_override("font_size", 12)
	power_status_label.add_theme_color_override("font_color", Color("ffd166"))
	hp_header.add_child(power_status_label)

	hp_bg = PanelContainer.new()
	hp_bg.name = "HpBg"
	hp_bg.custom_minimum_size = Vector2(HP_BAR_WIDTH + 4.0, HP_BAR_HEIGHT + 4.0)
	hp_bg.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color("1c1216"), Color("d9a441"), 2, 0, 0, 4)
	)
	status_vbox.add_child(hp_bg)

	var hp_holder := Control.new()
	hp_holder.custom_minimum_size = Vector2(HP_BAR_WIDTH, HP_BAR_HEIGHT)
	hp_bg.add_child(hp_holder)

	health_fill = ColorRect.new()
	health_fill.name = "HealthFill"
	health_fill.size = Vector2(HP_BAR_WIDTH, HP_BAR_HEIGHT)
	health_fill.color = Color("c92424")
	hp_holder.add_child(health_fill)

	rpg_stats_label = Label.new()
	rpg_stats_label.name = "RpgStatsLabel"
	rpg_stats_label.text = "LV 1  ·  GOLD 0  ·  APPLES 1 [H]  ·  Iron Shortsword"
	rpg_stats_label.add_theme_font_size_override("font_size", 12)
	rpg_stats_label.add_theme_color_override("font_color", Color("f7d788"))
	status_vbox.add_child(rpg_stats_label)

	var controls_hint := Label.new()
	controls_hint.name = "ControlsHintLabel"
	controls_hint.text = "LMB: Combo · RMB: Power · Q: Magic · Space: Jump · E: Act · T: Skills"
	controls_hint.add_theme_font_size_override("font_size", 10)
	controls_hint.add_theme_color_override("font_color", Color("c8bca8"))
	status_vbox.add_child(controls_hint)

	# Top-center: Concept-Art MAGIC ORBS Display (4 glowing azure orbs)
	_orb_style_filled = _make_card_style(Color("3ec8ff"), Color("e0f8ff"), 2, 0, 0, 12)
	_orb_style_empty = _make_card_style(Color(0.10, 0.08, 0.16, 0.90), Color("584c6e"), 2, 0, 0, 12)

	var magic_card := PanelContainer.new()
	magic_card.name = "MagicOrbsCard"
	magic_card.anchor_left = 0.5
	magic_card.anchor_right = 0.5
	magic_card.offset_left = -50.0
	magic_card.offset_right = 154.0
	magic_card.offset_top = 14.0
	magic_card.offset_bottom = 80.0
	magic_card.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.08, 0.05, 0.11, 0.86), Color("c99842"), 2, 12, 6, 8)
	)
	gameplay_hud.add_child(magic_card)

	var magic_vbox := VBoxContainer.new()
	magic_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	magic_vbox.add_theme_constant_override("separation", 4)
	magic_card.add_child(magic_vbox)

	var magic_title := Label.new()
	magic_title.text = "MAGIC"
	magic_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	magic_title.add_theme_font_size_override("font_size", 12)
	magic_title.add_theme_color_override("font_color", Color("e6f4ff"))
	magic_vbox.add_child(magic_title)

	var orbs_row := HBoxContainer.new()
	orbs_row.alignment = BoxContainer.ALIGNMENT_CENTER
	orbs_row.add_theme_constant_override("separation", 8)
	magic_vbox.add_child(orbs_row)

	magic_orb_panels.clear()
	for idx in range(4):
		var orb := PanelContainer.new()
		orb.name = "MagicOrb%d" % idx
		orb.custom_minimum_size = Vector2(22.0, 22.0)
		orb.add_theme_stylebox_override("panel", _orb_style_filled if idx < 2 else _orb_style_empty)
		orbs_row.add_child(orb)
		magic_orb_panels.append(orb)

	magic_hint_label = Label.new()
	magic_hint_label.text = "[Q] Arcane Wave (1 Orb)"
	magic_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	magic_hint_label.add_theme_font_size_override("font_size", 10)
	magic_hint_label.add_theme_color_override("font_color", Color("9cd6f8"))
	magic_vbox.add_child(magic_hint_label)

	# Top-right: Ornate Gold-Etched Room & Objective Card
	var objective_card := PanelContainer.new()
	objective_card.name = "ObjectiveCard"
	objective_card.anchor_left = 1.0
	objective_card.anchor_right = 1.0
	objective_card.offset_left = -380.0
	objective_card.offset_right = -18.0
	objective_card.offset_top = 14.0
	objective_card.offset_bottom = 96.0
	objective_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	objective_card.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.09, 0.06, 0.09, 0.88), Color("c99842"), 2, 14, 8, 6)
	)
	gameplay_hud.add_child(objective_card)

	var obj_vbox := VBoxContainer.new()
	obj_vbox.add_theme_constant_override("separation", 3)
	objective_card.add_child(obj_vbox)

	location_label = Label.new()
	location_label.name = "LocationLabel"
	location_label.text = "ENTRAPMENT CASTLE CORRIDOR"
	location_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	location_label.add_theme_font_size_override("font_size", 14)
	location_label.add_theme_color_override("font_color", Color("f9eed7"))
	obj_vbox.add_child(location_label)

	key_status_label = Label.new()
	key_status_label.name = "KeyStatusLabel"
	key_status_label.text = "IRON KEY: MISSING  ·  Search Warden's Chamber"
	key_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	key_status_label.add_theme_font_size_override("font_size", 13)
	key_status_label.add_theme_color_override("font_color", Color("d8c49b"))
	obj_vbox.add_child(key_status_label)

	foes_label = Label.new()
	foes_label.name = "FoesLabel"
	foes_label.text = "FOES SLAIN: 0 / 4"
	foes_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	foes_label.add_theme_font_size_override("font_size", 12)
	foes_label.add_theme_color_override("font_color", Color("b0a6bc"))
	obj_vbox.add_child(foes_label)

	# Bottom-center Boss Health Bar Panel
	boss_bar_panel = PanelContainer.new()
	boss_bar_panel.name = "BossBarPanel"
	boss_bar_panel.visible = false
	boss_bar_panel.anchor_left = 0.5
	boss_bar_panel.anchor_right = 0.5
	boss_bar_panel.anchor_top = 1.0
	boss_bar_panel.anchor_bottom = 1.0
	boss_bar_panel.offset_left = -280.0
	boss_bar_panel.offset_right = 280.0
	boss_bar_panel.offset_top = -152.0
	boss_bar_panel.offset_bottom = -94.0
	boss_bar_panel.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.09, 0.04, 0.08, 0.92), Color("dca442"), 2, 16, 8, 6)
	)
	gameplay_hud.add_child(boss_bar_panel)

	var boss_vbox := VBoxContainer.new()
	boss_vbox.add_theme_constant_override("separation", 4)
	boss_bar_panel.add_child(boss_vbox)

	boss_name_label = Label.new()
	boss_name_label.name = "BossNameLabel"
	boss_name_label.text = "BOSS"
	boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name_label.add_theme_font_size_override("font_size", 14)
	boss_name_label.add_theme_color_override("font_color", Color("ffd166"))
	boss_vbox.add_child(boss_name_label)

	boss_hp_bg = PanelContainer.new()
	boss_hp_bg.custom_minimum_size = Vector2(524.0, 18.0)
	boss_hp_bg.add_theme_stylebox_override("panel", _make_card_style(Color("1a0e14"), Color("d9a441"), 2, 0, 0, 3))
	boss_vbox.add_child(boss_hp_bg)

	var boss_holder := Control.new()
	boss_holder.custom_minimum_size = Vector2(520.0, 14.0)
	boss_hp_bg.add_child(boss_holder)

	boss_hp_fill = ColorRect.new()
	boss_hp_fill.size = Vector2(520.0, 14.0)
	boss_hp_fill.color = Color("c92424")
	boss_holder.add_child(boss_hp_fill)

	# Bottom-center Toast Banner
	toast_panel = PanelContainer.new()
	toast_panel.name = "ToastPanel"
	toast_panel.visible = false
	toast_panel.anchor_left = 0.5
	toast_panel.anchor_right = 0.5
	toast_panel.anchor_top = 1.0
	toast_panel.anchor_bottom = 1.0
	toast_panel.offset_left = -330.0
	toast_panel.offset_right = 330.0
	toast_panel.offset_top = -78.0
	toast_panel.offset_bottom = -22.0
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
	toast_label.add_theme_color_override("font_color", Color("fff4dc"))
	toast_panel.add_child(toast_label)


func _build_title_overlay(parent: Control) -> void:
	_btn_style_idle = _make_card_style(Color(0.0, 0.0, 0.0, 0.0), Color(0.95, 0.78, 0.34, 0.0), 2, 0, 0, 26)
	_btn_style_active = _make_card_style(Color(1.0, 0.80, 0.32, 0.16), Color(1.0, 0.84, 0.40, 0.96), 3, 0, 0, 26)
	_btn_style_pressed = _make_card_style(Color(1.0, 0.64, 0.20, 0.28), Color(1.0, 0.92, 0.58, 1.0), 3, 0, 0, 26)

	title_overlay = ColorRect.new()
	title_overlay.name = "TitleOverlay"
	title_overlay.visible = true
	title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	title_overlay.color = Color(0.03, 0.02, 0.05, 1.0)
	parent.add_child(title_overlay)

	var title_tex := _load_texture(TITLE_ART_PATH)
	if title_tex != null:
		var bg_art := TextureRect.new()
		bg_art.name = "TitleKeyArt"
		bg_art.texture = title_tex
		bg_art.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		title_overlay.add_child(bg_art)

	# Actionable button overlays aligned pixel-precisely over the 4 painted plaques
	title_buttons.clear()
	var menu_defs := [
		{"name": "NewGameButton", "y": 307.0, "action": _on_new_game_pressed},
		{"name": "ContinueButton", "y": 370.0, "action": _on_continue_pressed},
		{"name": "OptionsButton", "y": 433.0, "action": _on_options_pressed},
		{"name": "QuitButton", "y": 496.0, "action": _on_quit_pressed},
	]
	for idx in range(menu_defs.size()):
		var def: Dictionary = menu_defs[idx]
		var btn := Button.new()
		btn.name = String(def["name"])
		btn.text = ""
		btn.flat = false
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.anchor_left = 0.5
		btn.anchor_right = 0.5
		btn.offset_left = -134.0
		btn.offset_right = 134.0
		btn.offset_top = float(def["y"])
		btn.offset_bottom = float(def["y"]) + 56.0
		btn.add_theme_stylebox_override("normal", _btn_style_idle)
		btn.add_theme_stylebox_override("hover", _btn_style_active)
		btn.add_theme_stylebox_override("pressed", _btn_style_pressed)
		btn.add_theme_stylebox_override("focus", _btn_style_active)
		btn.mouse_entered.connect(_select_title_index.bind(idx, true))
		btn.pressed.connect(def["action"])
		title_overlay.add_child(btn)
		title_buttons.append(btn)

	# Bottom dark-crimson gold-etched status & controls bar
	var bottom_bar := PanelContainer.new()
	bottom_bar.name = "TitleActionBar"
	bottom_bar.anchor_left = 0.5
	bottom_bar.anchor_right = 0.5
	bottom_bar.anchor_top = 1.0
	bottom_bar.anchor_bottom = 1.0
	bottom_bar.offset_left = -430.0
	bottom_bar.offset_right = 430.0
	bottom_bar.offset_top = -114.0
	bottom_bar.offset_bottom = -16.0
	bottom_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_bar.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.11, 0.04, 0.06, 0.90), Color("dca442"), 2, 24, 12, 8)
	)
	title_overlay.add_child(bottom_bar)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 5)
	bottom_bar.add_child(vbox)

	title_desc_label = Label.new()
	title_desc_label.name = "TitleDescLabel"
	title_desc_label.text = "NEW GAME  ·  Begin Level 1: Escape from the Entrapment Castle"
	title_desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_desc_label.add_theme_font_size_override("font_size", 15)
	title_desc_label.add_theme_color_override("font_color", Color("f4d58d"))
	vbox.add_child(title_desc_label)

	var controls := Label.new()
	controls.text = "WASD/Arrows: Move   |   LMB / J: 4-Hit Combo   |   RMB / U: Ground Strike   |   Space: Jump   |   E: Doors"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_theme_font_size_override("font_size", 12)
	controls.add_theme_color_override("font_color", Color("e6dcc8"))
	vbox.add_child(controls)

	title_prompt_label = Label.new()
	title_prompt_label.name = "TitlePromptLabel"
	title_prompt_label.text = "Click an option or use W/S + ENTER"
	title_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_prompt_label.add_theme_font_size_override("font_size", 16)
	title_prompt_label.add_theme_color_override("font_color", Color("ffd166"))
	vbox.add_child(title_prompt_label)

	_build_options_overlay(title_overlay)
	_select_title_index(0, false)


func _build_options_overlay(parent: Control) -> void:
	options_overlay = ColorRect.new()
	options_overlay.name = "OptionsOverlay"
	options_overlay.visible = false
	options_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	options_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	options_overlay.color = Color(0.02, 0.015, 0.04, 0.80)
	parent.add_child(options_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	options_overlay.add_child(center)

	var card := PanelContainer.new()
	card.name = "OptionsCard"
	card.custom_minimum_size = Vector2(560.0, 340.0)
	card.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.11, 0.05, 0.07, 0.96), Color("dca442"), 2, 32, 24, 8)
	)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var title := Label.new()
	title.text = "OPTIONS & CONTROLS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("ffd166"))
	vbox.add_child(title)

	var btn_normal := _make_card_style(Color(0.19, 0.08, 0.10, 0.95), Color("c99842"), 2, 18, 10, 6)
	var btn_hover := _make_card_style(Color(0.30, 0.12, 0.14, 0.98), Color("ffd166"), 2, 18, 10, 6)

	sound_toggle_button = Button.new()
	sound_toggle_button.name = "SoundToggleButton"
	sound_toggle_button.text = "Sound Effects & Ambience: ON"
	sound_toggle_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	sound_toggle_button.add_theme_font_size_override("font_size", 16)
	sound_toggle_button.add_theme_color_override("font_color", Color("fff4dc"))
	sound_toggle_button.add_theme_stylebox_override("normal", btn_normal)
	sound_toggle_button.add_theme_stylebox_override("hover", btn_hover)
	sound_toggle_button.add_theme_stylebox_override("pressed", btn_hover)
	sound_toggle_button.pressed.connect(_on_toggle_sound_pressed)
	vbox.add_child(sound_toggle_button)

	var ctrl_info := Label.new()
	ctrl_info.text = "Move / Aim: WASD, Arrows, or Mouse\n4-Hit Sword Combo (finisher slams the floor): Left-Click or J\nGround Strike: Right-Click or U\nJump: Space or K   ·   Open Doors: E\nRestart (on End Screen): R or Enter"
	ctrl_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ctrl_info.add_theme_font_size_override("font_size", 15)
	ctrl_info.add_theme_color_override("font_color", Color("ede3d2"))
	vbox.add_child(ctrl_info)

	options_back_button = Button.new()
	options_back_button.name = "OptionsBackButton"
	options_back_button.text = "Back to Title  [ESC]"
	options_back_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	options_back_button.add_theme_font_size_override("font_size", 16)
	options_back_button.add_theme_color_override("font_color", Color("ffd166"))
	options_back_button.add_theme_stylebox_override("normal", btn_normal)
	options_back_button.add_theme_stylebox_override("hover", btn_hover)
	options_back_button.add_theme_stylebox_override("pressed", btn_hover)
	options_back_button.pressed.connect(_close_options)
	vbox.add_child(options_back_button)


func _process_title_input() -> void:
	if options_overlay != null and options_overlay.visible:
		if Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("confirm"):
			_close_options()
		return

	if Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("ui_down"):
		_select_title_index((title_selected_index + 1) % title_buttons.size(), true)
	elif Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("ui_up"):
		_select_title_index((title_selected_index - 1 + title_buttons.size()) % title_buttons.size(), true)
	elif Input.is_action_just_pressed("confirm"):
		_activate_selected_title_button()


func _select_title_index(index: int, play_tick: bool) -> void:
	if title_buttons.is_empty():
		return
	var clamped := clampi(index, 0, title_buttons.size() - 1)
	var changed := (clamped != title_selected_index)
	title_selected_index = clamped

	for i in range(title_buttons.size()):
		var btn: Button = title_buttons[i]
		var is_sel := (i == title_selected_index)
		btn.add_theme_stylebox_override("normal", _btn_style_active if is_sel else _btn_style_idle)

	var has_save := SaveManagerRef.has_save()
	var descs: Array[String] = [
		"NEW GAME  ·  Begin the 4-Act Campaign: Escape the Entrapment Castle",
		("CONTINUE  ·  Resume your saved Beastborne campaign" if has_save else "CONTINUE  ·  Jump straight into Act I (no save file yet)"),
		"OPTIONS  ·  Audio toggle & full keyboard/mouse controls",
		"QUIT  ·  Leave Beastborne",
	]
	if title_desc_label != null:
		title_desc_label.text = descs[title_selected_index]

	if play_tick and changed and _arena != null and _arena.has_method("_play_sfx"):
		_arena._play_sfx("footstep", 1.15, 1.25, -9.0)


func _activate_selected_title_button() -> void:
	match title_selected_index:
		0:
			_on_new_game_pressed()
		1:
			_on_continue_pressed()
		2:
			_on_options_pressed()
		3:
			_on_quit_pressed()


func _on_new_game_pressed() -> void:
	if _arena != null and _arena.has_method("start_intro"):
		_arena.start_intro()


func _on_continue_pressed() -> void:
	if _arena != null and _arena.has_method("continue_saved_game") and SaveManagerRef.has_save():
		_arena.continue_saved_game()
	elif _arena != null and _arena.has_method("begin_level"):
		_arena.begin_level()


func _on_options_pressed() -> void:
	if _arena != null and _arena.has_method("_play_sfx"):
		_arena._play_sfx("ui_confirm", 0.96, 1.02)
	_refresh_sound_button_text()
	if options_overlay != null:
		options_overlay.visible = true


func _close_options() -> void:
	if _arena != null and _arena.has_method("_play_sfx"):
		_arena._play_sfx("ui_confirm", 0.88, 0.94, -2.0)
	if options_overlay != null:
		options_overlay.visible = false


func _on_toggle_sound_pressed() -> void:
	if _arena != null and _arena.get("sfx") != null:
		var sfx_node: Node = _arena.get("sfx")
		var next_muted: bool = not bool(sfx_node.get("muted"))
		if sfx_node.has_method("set_muted"):
			sfx_node.set_muted(next_muted)
		else:
			sfx_node.set("muted", next_muted)
		if not next_muted and sfx_node.has_method("play"):
			sfx_node.play("ui_confirm", 1.0, 1.04)
	_refresh_sound_button_text()


func _refresh_sound_button_text() -> void:
	if sound_toggle_button == null:
		return
	var is_muted := false
	if _arena != null and _arena.get("sfx") != null:
		is_muted = bool(_arena.get("sfx").get("muted"))
	sound_toggle_button.text = "Sound Effects & Ambience: OFF" if is_muted else "Sound Effects & Ambience: ON"


func _on_quit_pressed() -> void:
	quit_requested = true
	if suppress_quit_for_test:
		return
	get_tree().quit()


func _build_intro_overlay(parent: Control) -> void:
	intro_overlay = ColorRect.new()
	intro_overlay.name = "IntroOverlay"
	intro_overlay.visible = false
	intro_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	intro_overlay.color = Color(0.03, 0.02, 0.05, 0.78)
	parent.add_child(intro_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	intro_overlay.add_child(center)

	var card := PanelContainer.new()
	card.name = "IntroCard"
	card.custom_minimum_size = Vector2(740.0, 290.0)
	card.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.10, 0.05, 0.07, 0.95), Color("dca442"), 2, 36, 28, 8)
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
	intro_body_label.custom_minimum_size = Vector2(650.0, 0.0)
	intro_body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_body_label.add_theme_font_size_override("font_size", 18)
	intro_body_label.add_theme_color_override("font_color", Color("f4e9d6"))
	vbox.add_child(intro_body_label)

	intro_prompt_label = Label.new()
	intro_prompt_label.name = "IntroPromptLabel"
	intro_prompt_label.text = "Press ENTER to Escape"
	intro_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_prompt_label.add_theme_font_size_override("font_size", 19)
	intro_prompt_label.add_theme_color_override("font_color", Color("ffd166"))
	vbox.add_child(intro_prompt_label)


func _build_end_overlay(parent: Control) -> void:
	end_overlay = ColorRect.new()
	end_overlay.name = "EndOverlay"
	end_overlay.visible = false
	end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_overlay.color = Color(0.03, 0.02, 0.05, 0.74)
	parent.add_child(end_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_overlay.add_child(center)

	var end_card := PanelContainer.new()
	end_card.name = "EndCard"
	end_card.custom_minimum_size = Vector2(580.0, 236.0)
	end_card.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.10, 0.05, 0.07, 0.96), Color("dca442"), 2, 32, 24, 8)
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
	end_subtitle_label.add_theme_color_override("font_color", Color("efe5d6"))
	end_vbox.add_child(end_subtitle_label)

	end_prompt_label = Label.new()
	end_prompt_label.name = "EndPromptLabel"
	end_prompt_label.text = "Press R or ENTER to Play Again"
	end_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_prompt_label.add_theme_font_size_override("font_size", 18)
	end_prompt_label.add_theme_color_override("font_color", Color("ffd166"))
	end_vbox.add_child(end_prompt_label)
