extends CanvasLayer

## Dark-fantasy Beastborne Skill Tree Modal (Warrior / Beastborne / Arcane).

const SkillTreeData := preload("res://scripts/data/skill_tree_data.gd")

signal tree_closed()
signal skill_unlocked(skill_id: String)

var _stats: RefCounted = null
var _is_open: bool = false
var _header_label: Label = null
var _status_label: Label = null
var _skills_box: VBoxContainer = null

func _ready() -> void:
	layer = 25
	visible = false
	_build_ui()

func open_tree(stats: RefCounted) -> void:
	_stats = stats
	_is_open = true
	visible = true
	if _status_label != null:
		_status_label.text = ""
	refresh_ui()

func close_tree() -> void:
	if _is_open:
		_is_open = false
		visible = false
		tree_closed.emit()

func is_tree_open() -> bool:
	return _is_open

func try_unlock_skill(skill_id: String) -> bool:
	if _stats == null:
		return false
	
	var can_unlock: bool = SkillTreeData.can_unlock(skill_id, _stats.unlocked_skills, int(_stats.skill_points))
	
	if not can_unlock:
		if _status_label != null:
			_status_label.text = "Requires prerequisite or 1 Skill Point!"
		return false
	
	if _stats.unlock_skill(skill_id):
		if _status_label != null:
			_status_label.text = "Unlocked " + skill_id + "!"
		skill_unlocked.emit(skill_id)
		refresh_ui()
		return true
		
	return false

func refresh_ui() -> void:
	if _stats == null:
		return
	
	if _header_label != null:
		_header_label.text = "LEVEL %d   |   XP %d / %d   |   SKILL POINTS: %d" % [
			int(_stats.level),
			int(_stats.xp),
			_stats.xp_to_next_level(),
			int(_stats.skill_points)
		]
	
	if _skills_box == null:
		return
		
	for c in _skills_box.get_children():
		c.queue_free()

	for sk: Dictionary in SkillTreeData.get_all_skills():
		var sid: String = String(sk["id"])
		var owned: bool = _stats.has_skill(sid)
		var unlockable: bool = SkillTreeData.can_unlock(sid, _stats.unlocked_skills, int(_stats.skill_points))
		
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		_skills_box.add_child(row)

		var info := Label.new()
		var req: String = String(sk["requires"])
		var req_txt: String = (" (Req: %s)" % req) if not req.is_empty() else ""
		info.text = "[%s]  %s — %s%s" % [String(sk["branch"]), String(sk["name"]), String(sk["description"]), req_txt]
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_font_size_override("font_size", 15)
		info.add_theme_color_override("font_color", Color(0.54, 0.96, 0.72, 1.0) if owned else Color(0.96, 0.92, 0.86, 1.0))
		row.add_child(info)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(150.0, 36.0)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.text = "UNLOCKED" if owned else ("UNLOCK (1 SP)" if unlockable else "LOCKED")
		btn.disabled = owned or not unlockable
		
		var bg: Color = Color(0.14, 0.28, 0.22, 0.95) if owned else (Color(0.16, 0.22, 0.36, 0.96) if unlockable else Color(0.10, 0.08, 0.12, 0.80))
		var bd: Color = Color(0.42, 0.92, 0.68, 1.0) if owned else (Color(0.46, 0.84, 1.0, 1.0) if unlockable else Color(0.36, 0.32, 0.42, 0.80))
		
		btn.add_theme_stylebox_override("normal", _make_style(bg, bd, 2, 12, 6, 6))
		btn.add_theme_stylebox_override("hover", _make_style(Color(0.22, 0.34, 0.54, 0.98), Color(0.68, 0.94, 1.0, 1.0), 2, 12, 6, 6))
		btn.add_theme_stylebox_override("disabled", _make_style(bg, bd, 1, 12, 6, 6))
		btn.pressed.connect(try_unlock_skill.bind(sid))
		row.add_child(btn)

func _unhandled_input(event: InputEvent) -> void:
	if _is_open and event.is_action_pressed("ui_cancel"):
		close_tree()
		get_viewport().set_input_as_handled()

func _make_style(bg: Color, border: Color, bw: int = 2, px: int = 16, py: int = 12, r: int = 8) -> StyleBoxFlat:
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
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.015, 0.05, 0.78)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(1280.0, 720.0)
	card.add_theme_stylebox_override("panel", _make_style(Color(0.07, 0.05, 0.11, 0.96), Color(0.46, 0.78, 0.96, 1.0), 2, 26, 22, 10))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	var top := HBoxContainer.new()
	v.add_child(top)

	var title := Label.new()
	title.text = "SKILL TREE & BEASTBORNE ARTS"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", Color(0.56, 0.90, 1.0, 1.0))
	top.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "CLOSE [ESC / T]"
	close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_btn.add_theme_stylebox_override("normal", _make_style(Color(0.18, 0.09, 0.14, 0.96), Color(0.88, 0.68, 0.28, 1.0), 2, 14, 6, 6))
	close_btn.pressed.connect(close_tree)
	top.add_child(close_btn)

	_header_label = Label.new()
	_header_label.add_theme_font_size_override("font_size", 16)
	_header_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.38, 1.0))
	v.add_child(_header_label)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 14)
	_status_label.add_theme_color_override("font_color", Color(0.86, 0.82, 0.78, 1.0))
	v.add_child(_status_label)

	_skills_box = VBoxContainer.new()
	_skills_box.add_theme_constant_override("separation", 10)
	v.add_child(_skills_box)
