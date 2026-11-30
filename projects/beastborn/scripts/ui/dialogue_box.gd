extends CanvasLayer

## Bottom-screen ornate RPG Dialogue Box overlay supporting multi-line
## NPC conversations and story room intros with keyboard/mouse advance.

signal dialogue_finished()

var is_open: bool = false
var _entries: Array[Dictionary] = []
var _index: int = 0

var _speaker_label: Label = null
var _body_label: Label = null
var _page_label: Label = null


func _ready() -> void:
	layer = 32
	visible = false
	_build_ui()


func open_dialogue(lines: Array) -> void:
	_entries.clear()
	for entry: Variant in lines:
		if entry is Dictionary:
			var d: Dictionary = entry
			_entries.append({
				"speaker": String(d.get("speaker", "Traveler")),
				"text": String(d.get("text", "...")),
			})
		elif entry is String:
			_entries.append({"speaker": "Narrator", "text": String(entry)})
	if _entries.is_empty():
		_entries.append({"speaker": "Narrator", "text": "..."})
	_index = 0
	is_open = true
	visible = true
	_refresh_line()


func start_dialogue(_id: String, speaker: String, lines: Array) -> void:
	var packed: Array = []
	for line: Variant in lines:
		packed.append({"speaker": speaker, "text": String(line)})
	open_dialogue(packed)


func advance() -> void:
	if not is_open:
		return
	_index += 1
	if _index >= _entries.size():
		close_dialogue()
	else:
		_refresh_line()


func close_dialogue() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	dialogue_finished.emit()


func is_dialogue_open() -> bool:
	return is_open


func get_current_text() -> String:
	if _index >= 0 and _index < _entries.size():
		return String(_entries[_index]["text"])
	return ""


func _refresh_line() -> void:
	if _index < 0 or _index >= _entries.size():
		return
	var cur: Dictionary = _entries[_index]
	if _speaker_label != null:
		_speaker_label.text = String(cur["speaker"]).to_upper()
	if _body_label != null:
		_body_label.text = String(cur["text"])
	if _page_label != null:
		_page_label.text = "%d / %d" % [_index + 1, _entries.size()]


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("confirm") or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		advance()
		get_viewport().set_input_as_handled()


func _make_style(bg: Color, border: Color, bw: int = 2, px: int = 24, py: int = 16, r: int = 8) -> StyleBoxFlat:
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


func _build_ui() -> void:
	var root_ctrl := Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root_ctrl)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -480.0
	panel.offset_right = 480.0
	panel.offset_top = -188.0
	panel.offset_bottom = -22.0
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.07, 0.04, 0.09, 0.96), Color(0.92, 0.74, 0.30, 1.0), 2, 26, 18, 10))
	root_ctrl.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	_speaker_label = Label.new()
	_speaker_label.text = "NARRATOR"
	_speaker_label.add_theme_font_size_override("font_size", 18)
	_speaker_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.38, 1.0))
	vbox.add_child(_speaker_label)

	_body_label = Label.new()
	_body_label.text = ""
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_label.add_theme_font_size_override("font_size", 16)
	_body_label.add_theme_color_override("font_color", Color(0.96, 0.92, 0.84, 1.0))
	vbox.add_child(_body_label)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	vbox.add_child(footer)

	_page_label = Label.new()
	_page_label.text = "1 / 1"
	_page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_label.add_theme_font_size_override("font_size", 13)
	_page_label.add_theme_color_override("font_color", Color(0.76, 0.72, 0.68, 1.0))
	footer.add_child(_page_label)

	var next_btn := Button.new()
	next_btn.text = "Continue  [E / ENTER]"
	next_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	next_btn.add_theme_stylebox_override("normal", _make_style(Color(0.22, 0.10, 0.12, 0.96), Color(0.92, 0.74, 0.30, 1.0), 2, 16, 6, 6))
	next_btn.add_theme_color_override("font_color", Color(1.0, 0.93, 0.72, 1.0))
	next_btn.pressed.connect(advance)
	footer.add_child(next_btn)
