extends CanvasLayer

## In-game Pause Menu modal (ESC) with Resume, Skill Tree, Save Game,
## Sound ON/OFF toggle, and Return to Title.

signal resume_requested()
signal skill_tree_requested()
signal save_requested()
signal sound_toggled(muted: bool)
signal title_requested()

var is_open: bool = false
var sound_muted: bool = false

var _sound_btn: Button = null
var _status_label: Label = null


func _ready() -> void:
	layer = 34
	visible = false
	_build_ui()


func open(is_muted: bool = false, status_msg: String = "") -> void:
	is_open = true
	visible = true
	sound_muted = is_muted
	_refresh_sound_label()
	if _status_label != null:
		_status_label.text = status_msg


func open_pause(is_muted: bool = false, status_msg: String = "") -> void:
	open(is_muted, status_msg)


func close() -> void:
	is_open = false
	visible = false


func close_pause() -> void:
	close()


func is_pause_open() -> bool:
	return is_open


func set_status_message(msg: String) -> void:
	if _status_label != null:
		_status_label.text = msg


func trigger_save() -> void:
	set_status_message("Campaign progress saved!")
	save_requested.emit()


func toggle_sound() -> void:
	sound_muted = not sound_muted
	_refresh_sound_label()
	sound_toggled.emit(sound_muted)


func _refresh_sound_label() -> void:
	if _sound_btn != null:
		_sound_btn.text = "Sound Effects & Ambience: OFF" if sound_muted else "Sound Effects & Ambience: ON"


func _on_resume_pressed() -> void:
	close()
	resume_requested.emit()


func _on_skill_tree_pressed() -> void:
	close()
	skill_tree_requested.emit()


func _on_title_pressed() -> void:
	close()
	title_requested.emit()


func _make_style(bg: Color, border: Color, bw: int = 2, px: int = 18, py: int = 10, r: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(r)
	s.content_margin_left = px
	s.content_margin_right = px
	s.content_margin_top = py
	s.content_margin_bottom = py
	return s


func _add_menu_button(parent: VBoxContainer, text: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.80, 1.0))
	btn.add_theme_stylebox_override("normal", _make_style(Color(0.18, 0.08, 0.11, 0.95), Color(0.84, 0.66, 0.28, 0.95)))
	btn.add_theme_stylebox_override("hover", _make_style(Color(0.30, 0.13, 0.16, 0.98), Color(1.0, 0.86, 0.42, 1.0)))
	btn.add_theme_stylebox_override("pressed", _make_style(Color(0.36, 0.16, 0.18, 1.0), Color(1.0, 0.92, 0.54, 1.0)))
	btn.pressed.connect(cb)
	parent.add_child(btn)
	return btn


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.015, 0.04, 0.78)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(440.0, 390.0)
	card.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.05, 0.08, 0.97), Color(0.88, 0.68, 0.28, 1.0), 2, 30, 24, 10))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.38, 1.0))
	v.add_child(title)

	_status_label = Label.new()
	_status_label.text = ""
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 14)
	_status_label.add_theme_color_override("font_color", Color(0.60, 0.96, 0.66, 1.0))
	v.add_child(_status_label)

	_add_menu_button(v, "Resume Game  [ESC]", _on_resume_pressed)
	_add_menu_button(v, "Skill Tree & Beastborne Arts  [T]", _on_skill_tree_pressed)
	_add_menu_button(v, "Save Campaign Progress", trigger_save)
	_sound_btn = _add_menu_button(v, "Sound Effects & Ambience: ON", toggle_sound)
	_add_menu_button(v, "Return to Title Screen", _on_title_pressed)
