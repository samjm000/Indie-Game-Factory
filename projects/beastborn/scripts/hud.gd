extends CanvasLayer

var _arena: Node2D = null
var _player: CharacterBody2D = null

var health_fill: ColorRect
var health_label: Label
var orb_slots: Array[ColorRect] = []
var orb_status_label: Label
var beast_bar_bg: ColorRect
var beast_bar_fill: ColorRect

var encounter_title_label: Label
var encounter_detail_label: Label
var advance_banner: PanelContainer
var advance_label: Label

var boss_panel: PanelContainer
var boss_name_label: Label
var boss_bar_fill: ColorRect

var start_banner: PanelContainer
var start_banner_label: Label

var end_overlay: ColorRect
var end_title_label: Label
var end_subtitle_label: Label
var end_prompt_label: Label

var _start_dismissed := false


func _ready() -> void:
	_build_ui()


func bind(arena: Node2D, player: CharacterBody2D) -> void:
	_arena = arena
	_player = player

	if not _player.health_changed.is_connected(_on_player_health_changed):
		_player.health_changed.connect(_on_player_health_changed)
	if not _player.orbs_changed.is_connected(_on_player_orbs_changed):
		_player.orbs_changed.connect(_on_player_orbs_changed)
	if not _player.beast_mode_changed.is_connected(_on_beast_mode_changed):
		_player.beast_mode_changed.connect(_on_beast_mode_changed)
	if not _arena.encounter_state_changed.is_connected(_on_encounter_state_changed):
		_arena.encounter_state_changed.connect(_on_encounter_state_changed)
	if not _arena.game_state_changed.is_connected(_on_game_state_changed):
		_arena.game_state_changed.connect(_on_game_state_changed)

	reset_hud()


func reset_hud() -> void:
	_start_dismissed = false
	if start_banner != null:
		start_banner.visible = true
	if end_overlay != null:
		end_overlay.visible = false
	if _player != null:
		_on_player_health_changed(_player.health, _player.max_health)
		_on_player_orbs_changed(_player.orbs, _player.ORBS_REQUIRED)
		_on_beast_mode_changed(_player.is_beast_mode, _player.beast_timer)
	if _arena != null:
		_on_encounter_state_changed(
			_arena.current_zone_index,
			_arena.ENCOUNTER_ZONES.size(),
			_arena.zone_active,
			_arena.get_active_enemies_remaining()
		)
		_on_game_state_changed(_arena.game_state)
	_update_boss_bar()


func _process(_delta: float) -> void:
	if _player == null or _arena == null:
		return

	if not _start_dismissed and (_arena.zone_active or _player.position.x > 500.0 or _player.is_attacking):
		_start_dismissed = true
		if start_banner != null:
			start_banner.visible = false

	if _player.is_beast_mode:
		var ratio := clampf(_player.beast_timer / _player.BEAST_DURATION, 0.0, 1.0)
		beast_bar_fill.size.x = maxf(beast_bar_bg.size.x, beast_bar_bg.custom_minimum_size.x) * ratio
		orb_status_label.text = "BEAST FORM  %.1fs" % _player.beast_timer
		orb_status_label.add_theme_color_override("font_color", Color("ff9e44"))

	_update_boss_bar()


func _on_player_health_changed(current_hp: int, max_hp: int) -> void:
	var ratio := clampf(float(current_hp) / maxf(float(max_hp), 1.0), 0.0, 1.0)
	health_fill.size.x = 220.0 * ratio
	health_label.text = "HP  %d / %d" % [current_hp, max_hp]
	if ratio <= 0.3:
		health_fill.color = Color("d94336")
	elif ratio <= 0.6:
		health_fill.color = Color("d98a36")
	else:
		health_fill.color = Color("4fb365")


func _on_player_orbs_changed(current_orbs: int, required_orbs: int) -> void:
	for i in range(orb_slots.size()):
		var filled := i < current_orbs
		orb_slots[i].color = Color("f5b942") if filled else Color("343942")
	if _player != null and _player.is_beast_mode:
		return
	if current_orbs >= required_orbs:
		orb_status_label.text = "BEAST READY [L]"
		orb_status_label.add_theme_color_override("font_color", Color("ffd166"))
	else:
		orb_status_label.text = "ORBS  %d / %d" % [current_orbs, required_orbs]
		orb_status_label.add_theme_color_override("font_color", Color("d5dce0"))


func _on_beast_mode_changed(active: bool, time_remaining: float) -> void:
	beast_bar_bg.visible = active
	if active:
		var ratio := clampf(time_remaining / _player.BEAST_DURATION, 0.0, 1.0)
		beast_bar_fill.size.x = maxf(beast_bar_bg.size.x, beast_bar_bg.custom_minimum_size.x) * ratio
		orb_status_label.text = "BEAST FORM  %.1fs" % time_remaining
		orb_status_label.add_theme_color_override("font_color", Color("ff9e44"))
	elif _player != null:
		_on_player_orbs_changed(_player.orbs, _player.ORBS_REQUIRED)


func _on_encounter_state_changed(zone_index: int, total_zones: int, active: bool, enemies_remaining: int) -> void:
	if _arena == null:
		return
	if zone_index >= total_zones:
		encounter_title_label.text = "STREET CLEARED"
		encounter_detail_label.text = "ALL 3 ZONES COMPLETE"
		advance_banner.visible = false
		return

	var zone_name: String = _arena.ENCOUNTER_ZONES[zone_index]["name"].to_upper()
	var display_num := mini(zone_index + 1, total_zones)
	encounter_title_label.text = "ZONE %d / %d · %s" % [display_num, total_zones, zone_name]
	if active:
		if _arena.ENCOUNTER_ZONES[zone_index]["is_boss_zone"]:
			encounter_detail_label.text = "BOSS ENCOUNTER · FOES: %d" % enemies_remaining
		else:
			encounter_detail_label.text = "GATE LOCKED · FOES: %d" % enemies_remaining
		advance_banner.visible = false
	else:
		encounter_detail_label.text = "PATH OPEN · MOVE RIGHT"
		advance_banner.visible = (zone_index > 0 and _arena.game_state == _arena.GameState.PLAYING)
		advance_label.text = "GATE OPEN  →  ADVANCE"


func _on_game_state_changed(new_state: int) -> void:
	if _arena == null:
		return
	if new_state == _arena.GameState.PLAYING:
		end_overlay.visible = false
		return

	if start_banner != null:
		start_banner.visible = false
	advance_banner.visible = false
	boss_panel.visible = false
	end_overlay.visible = true

	if new_state == _arena.GameState.VICTORY:
		end_title_label.text = "VICTORY"
		end_title_label.add_theme_color_override("font_color", Color("ffd166"))
		end_subtitle_label.text = "The village street is saved!  Enemies defeated: %d" % _arena.total_kills
		end_prompt_label.text = "Press R to Play Again"
	else:
		end_title_label.text = "DEFEATED"
		end_title_label.add_theme_color_override("font_color", Color("ef5b5b"))
		end_subtitle_label.text = "You fell on the village street.  Enemies defeated: %d" % _arena.total_kills
		end_prompt_label.text = "Press R to Try Again"


func _update_boss_bar() -> void:
	if boss_panel == null or _arena == null:
		return
	var boss: CharacterBody2D = _arena.boss_enemy
	var show_boss: bool = (
		_arena.game_state == _arena.GameState.PLAYING
		and boss != null
		and is_instance_valid(boss)
		and not bool(boss.get("is_dead"))
	)
	boss_panel.visible = show_boss
	if show_boss:
		var ratio := clampf(float(boss.health) / maxf(float(boss.max_health), 1.0), 0.0, 1.0)
		var boss_bg := boss_bar_fill.get_parent() as Control
		var bar_w := maxf(boss_bg.size.x, boss_bg.custom_minimum_size.x) if boss_bg != null else 380.0
		boss_bar_fill.size.x = bar_w * ratio
		boss_name_label.text = "IRONJAW WARCHIEF   %d / %d" % [boss.health, boss.max_health]


func _make_card_style(bg_color: Color, border_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style


func _build_ui() -> void:
	var root_ctrl := Control.new()
	root_ctrl.name = "Root"
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_ctrl)

	# Top-left: Player Health & Orb Meter
	var status_card := PanelContainer.new()
	status_card.name = "StatusCard"
	status_card.position = Vector2(20, 18)
	status_card.add_theme_stylebox_override("panel", _make_card_style(Color(0.11, 0.12, 0.15, 0.84), Color(0.55, 0.48, 0.36, 0.9)))
	root_ctrl.add_child(status_card)

	var status_vbox := VBoxContainer.new()
	status_vbox.add_theme_constant_override("separation", 6)
	status_card.add_child(status_vbox)

	health_label = Label.new()
	health_label.name = "HealthLabel"
	health_label.text = "HP  100 / 100"
	health_label.add_theme_font_size_override("font_size", 15)
	health_label.add_theme_color_override("font_color", Color("f4efe6"))
	status_vbox.add_child(health_label)

	var hp_bg := ColorRect.new()
	hp_bg.custom_minimum_size = Vector2(220, 16)
	hp_bg.color = Color("23272e")
	status_vbox.add_child(hp_bg)

	health_fill = ColorRect.new()
	health_fill.name = "HealthFill"
	health_fill.size = Vector2(220, 16)
	health_fill.color = Color("4fb365")
	hp_bg.add_child(health_fill)

	var orb_row := HBoxContainer.new()
	orb_row.add_theme_constant_override("separation", 8)
	status_vbox.add_child(orb_row)

	orb_slots.clear()
	for i in range(3):
		var slot := ColorRect.new()
		slot.name = "OrbSlot%d" % (i + 1)
		slot.custom_minimum_size = Vector2(18, 18)
		slot.color = Color("343942")
		orb_row.add_child(slot)
		orb_slots.append(slot)

	orb_status_label = Label.new()
	orb_status_label.name = "OrbStatusLabel"
	orb_status_label.text = "ORBS  0 / 3"
	orb_status_label.add_theme_font_size_override("font_size", 14)
	orb_status_label.add_theme_color_override("font_color", Color("d5dce0"))
	orb_row.add_child(orb_status_label)

	beast_bar_bg = ColorRect.new()
	beast_bar_bg.name = "BeastBarBg"
	beast_bar_bg.visible = false
	beast_bar_bg.custom_minimum_size = Vector2(180, 10)
	beast_bar_bg.color = Color("2b1b14")
	status_vbox.add_child(beast_bar_bg)

	beast_bar_fill = ColorRect.new()
	beast_bar_fill.name = "BeastBarFill"
	beast_bar_fill.size = Vector2(180, 10)
	beast_bar_fill.color = Color("ff8c38")
	beast_bar_bg.add_child(beast_bar_fill)

	# Top-right: Encounter Indicator
	var encounter_card := PanelContainer.new()
	encounter_card.name = "EncounterCard"
	encounter_card.anchor_left = 1.0
	encounter_card.anchor_right = 1.0
	encounter_card.offset_left = -310
	encounter_card.offset_right = -20
	encounter_card.offset_top = 18
	encounter_card.offset_bottom = 86
	encounter_card.add_theme_stylebox_override("panel", _make_card_style(Color(0.11, 0.12, 0.15, 0.84), Color(0.55, 0.48, 0.36, 0.9)))
	root_ctrl.add_child(encounter_card)

	var enc_vbox := VBoxContainer.new()
	enc_vbox.add_theme_constant_override("separation", 4)
	encounter_card.add_child(enc_vbox)

	encounter_title_label = Label.new()
	encounter_title_label.name = "EncounterTitleLabel"
	encounter_title_label.text = "ZONE 1 / 3 · VILLAGE GATE"
	encounter_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	encounter_title_label.add_theme_font_size_override("font_size", 15)
	encounter_title_label.add_theme_color_override("font_color", Color("f4efe6"))
	enc_vbox.add_child(encounter_title_label)

	encounter_detail_label = Label.new()
	encounter_detail_label.name = "EncounterDetailLabel"
	encounter_detail_label.text = "PATH OPEN · MOVE RIGHT"
	encounter_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	encounter_detail_label.add_theme_font_size_override("font_size", 13)
	encounter_detail_label.add_theme_color_override("font_color", Color("cfd6d8"))
	enc_vbox.add_child(encounter_detail_label)

	# Advance indicator when a gate unlocks
	advance_banner = PanelContainer.new()
	advance_banner.name = "AdvanceBanner"
	advance_banner.visible = false
	advance_banner.anchor_left = 1.0
	advance_banner.anchor_right = 1.0
	advance_banner.offset_left = -250
	advance_banner.offset_right = -20
	advance_banner.offset_top = 96
	advance_banner.offset_bottom = 136
	advance_banner.add_theme_stylebox_override("panel", _make_card_style(Color(0.16, 0.28, 0.18, 0.88), Color("88c98a")))
	root_ctrl.add_child(advance_banner)

	advance_label = Label.new()
	advance_label.text = "GATE OPEN  →  ADVANCE"
	advance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	advance_label.add_theme_font_size_override("font_size", 15)
	advance_label.add_theme_color_override("font_color", Color("e9fbe9"))
	advance_banner.add_child(advance_label)

	# Start Instructions Banner (bottom-center, non-blocking)
	start_banner = PanelContainer.new()
	start_banner.name = "StartBanner"
	start_banner.anchor_left = 0.5
	start_banner.anchor_right = 0.5
	start_banner.anchor_top = 1.0
	start_banner.anchor_bottom = 1.0
	start_banner.offset_left = -430
	start_banner.offset_right = 430
	start_banner.offset_top = -76
	start_banner.offset_bottom = -20
	start_banner.add_theme_stylebox_override("panel", _make_card_style(Color(0.10, 0.11, 0.14, 0.86), Color(0.75, 0.63, 0.42, 0.95)))
	root_ctrl.add_child(start_banner)

	start_banner_label = Label.new()
	start_banner_label.name = "StartBannerLabel"
	start_banner_label.text = "BEASTBORN  ·  WASD / Arrows: Move   |   J: Sword   |   K: Jump   |   L: Beast Form (3 Orbs)   |   Walk right to fight"
	start_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	start_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	start_banner_label.add_theme_font_size_override("font_size", 15)
	start_banner_label.add_theme_color_override("font_color", Color("f6ebd6"))
	start_banner.add_child(start_banner_label)

	# Boss Health Bar (bottom-center during final encounter)
	boss_panel = PanelContainer.new()
	boss_panel.name = "BossPanel"
	boss_panel.visible = false
	boss_panel.anchor_left = 0.5
	boss_panel.anchor_right = 0.5
	boss_panel.anchor_top = 1.0
	boss_panel.anchor_bottom = 1.0
	boss_panel.offset_left = -210
	boss_panel.offset_right = 210
	boss_panel.offset_top = -78
	boss_panel.offset_bottom = -18
	boss_panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.14, 0.09, 0.10, 0.90), Color("d9534f")))
	root_ctrl.add_child(boss_panel)

	var boss_vbox := VBoxContainer.new()
	boss_vbox.add_theme_constant_override("separation", 6)
	boss_panel.add_child(boss_vbox)

	boss_name_label = Label.new()
	boss_name_label.name = "BossNameLabel"
	boss_name_label.text = "IRONJAW WARCHIEF"
	boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name_label.add_theme_font_size_override("font_size", 15)
	boss_name_label.add_theme_color_override("font_color", Color("ffdede"))
	boss_vbox.add_child(boss_name_label)

	var boss_bg := ColorRect.new()
	boss_bg.custom_minimum_size = Vector2(380, 16)
	boss_bg.color = Color("2a1a1c")
	boss_vbox.add_child(boss_bg)

	boss_bar_fill = ColorRect.new()
	boss_bar_fill.name = "BossBarFill"
	boss_bar_fill.size = Vector2(380, 16)
	boss_bar_fill.color = Color("d94336")
	boss_bg.add_child(boss_bar_fill)

	# Win / Lose Modal Overlay
	end_overlay = ColorRect.new()
	end_overlay.name = "EndOverlay"
	end_overlay.visible = false
	end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_overlay.color = Color(0.06, 0.06, 0.08, 0.68)
	root_ctrl.add_child(end_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_overlay.add_child(center)

	var end_card := PanelContainer.new()
	end_card.custom_minimum_size = Vector2(480, 210)
	end_card.add_theme_stylebox_override("panel", _make_card_style(Color(0.11, 0.12, 0.16, 0.96), Color(0.76, 0.64, 0.42, 0.95)))
	center.add_child(end_card)

	var end_vbox := VBoxContainer.new()
	end_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	end_vbox.add_theme_constant_override("separation", 14)
	end_card.add_child(end_vbox)

	end_title_label = Label.new()
	end_title_label.name = "EndTitleLabel"
	end_title_label.text = "VICTORY"
	end_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_title_label.add_theme_font_size_override("font_size", 36)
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
	end_prompt_label.text = "Press R to Play Again"
	end_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_prompt_label.add_theme_font_size_override("font_size", 18)
	end_prompt_label.add_theme_color_override("font_color", Color("ffd166"))
	end_vbox.add_child(end_prompt_label)
