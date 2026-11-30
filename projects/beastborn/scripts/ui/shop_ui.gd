extends CanvasLayer

## Dark-fantasy Blacksmith & Apothecary Shop Modal for buying/equipping
## all 6 Weapon Tiers, 5 Armor Tiers, and Consumables (Apples / Draughts / Elixirs).

const EquipmentCatalogRef := preload("res://scripts/data/equipment_catalog.gd")

signal shop_closed()
signal item_purchased(category: String, item_id: String)
signal gear_equipped(category: String, item_id: String)

var is_open: bool = false
var _stats: RefCounted = null
var _title_label: Label
var _gold_label: Label
var _stats_label: Label
var _status_label: Label
var _weapons_box: VBoxContainer
var _armors_box: VBoxContainer
var _items_box: VBoxContainer


func _ready() -> void:
	layer = 30
	visible = false
	_build_ui()


func open_shop(stats: RefCounted, shop_title: String = "BORIN'S BLACKSMITH FORGE") -> void:
	_stats = stats
	is_open = true
	visible = true
	if _title_label != null:
		_title_label.text = shop_title
	if _status_label != null:
		_status_label.text = "Select blades, armor, or supplies to forge and equip."
	refresh_ui()


func close_shop() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	shop_closed.emit()


func is_shop_open() -> bool:
	return is_open


func buy_or_equip(category: String, item_id: String) -> bool:
	if _stats == null:
		return false
	match category:
		"weapon":
			if item_id in _stats.owned_weapons:
				_stats.equip_weapon(item_id)
				var w: Dictionary = EquipmentCatalogRef.get_weapon(item_id)
				_set_status("Equipped %s!" % String(w["name"]), Color(0.56, 0.96, 0.62, 1.0))
				gear_equipped.emit("weapon", item_id)
				refresh_ui()
				return true
			if _stats.buy_weapon(item_id):
				var w: Dictionary = EquipmentCatalogRef.get_weapon(item_id)
				_set_status("Forged & equipped %s!" % String(w["name"]), Color(1.0, 0.86, 0.38, 1.0))
				item_purchased.emit("weapon", item_id)
				gear_equipped.emit("weapon", item_id)
				refresh_ui()
				return true
			_set_status("Not enough Gold!", Color(1.0, 0.44, 0.40, 1.0))
			return false
		"armor":
			if item_id in _stats.owned_armors:
				_stats.equip_armor(item_id)
				var a: Dictionary = EquipmentCatalogRef.get_armor(item_id)
				_set_status("Equipped %s!" % String(a["name"]), Color(0.56, 0.96, 0.62, 1.0))
				gear_equipped.emit("armor", item_id)
				refresh_ui()
				return true
			if _stats.buy_armor(item_id):
				var a: Dictionary = EquipmentCatalogRef.get_armor(item_id)
				_set_status("Forged & equipped %s!" % String(a["name"]), Color(1.0, 0.86, 0.38, 1.0))
				item_purchased.emit("armor", item_id)
				gear_equipped.emit("armor", item_id)
				refresh_ui()
				return true
			_set_status("Not enough Gold!", Color(1.0, 0.44, 0.40, 1.0))
			return false
		"consumable":
			if _stats.buy_consumable(item_id):
				var c: Dictionary = EquipmentCatalogRef.get_consumable(item_id)
				_set_status("Bought %s! (Owned: %d)" % [String(c["name"]), _stats.get_consumable_count(item_id)], Color(0.46, 0.90, 1.0, 1.0))
				item_purchased.emit("consumable", item_id)
				refresh_ui()
				return true
			_set_status("Not enough Gold!", Color(1.0, 0.44, 0.40, 1.0))
			return false
	return false


func refresh_ui() -> void:
	if _stats == null:
		return
	if _gold_label != null:
		_gold_label.text = "GOLD: %d" % int(_stats.gold)
	if _stats_label != null:
		_stats_label.text = "ATK +%d   |   DEF %d   |   MAX HP %d   |   ORBS %d/%d" % [
			_stats.get_weapon_damage_bonus(),
			_stats.get_defense(),
			_stats.get_max_hp(),
			int(_stats.magic_orbs),
			int(_stats.max_magic_orbs),
		]

	_clear_box(_weapons_box)
	for w: Dictionary in EquipmentCatalogRef.get_weapons_sorted():
		var wid: String = String(w["id"])
		var owned: bool = wid in _stats.owned_weapons
		var equipped: bool = (_stats.equipped_weapon == wid)
		var tag := "EQUIPPED" if equipped else ("EQUIP" if owned else ("%dG" % int(w["cost"])))
		var label_txt := "%s (+%d ATK)  [%s]" % [String(w["name"]), int(w["damage_bonus"]), tag]
		_add_item_button(_weapons_box, label_txt, equipped, owned or int(_stats.gold) >= int(w["cost"]), buy_or_equip.bind("weapon", wid))

	_clear_box(_armors_box)
	for a: Dictionary in EquipmentCatalogRef.get_armors_sorted():
		var aid: String = String(a["id"])
		var owned: bool = aid in _stats.owned_armors
		var equipped: bool = (_stats.equipped_armor == aid)
		var tag := "EQUIPPED" if equipped else ("EQUIP" if owned else ("%dG" % int(a["cost"])))
		var label_txt := "%s (+%d HP, %d DEF)  [%s]" % [String(a["name"]), int(a["max_hp_bonus"]), int(a["defense"]), tag]
		_add_item_button(_armors_box, label_txt, equipped, owned or int(_stats.gold) >= int(a["cost"]), buy_or_equip.bind("armor", aid))

	_clear_box(_items_box)
	for cid: String in ["roasted_apple", "healing_draught", "arcane_elixir"]:
		var item: Dictionary = EquipmentCatalogRef.get_consumable(cid)
		if item.is_empty():
			continue
		var count: int = _stats.get_consumable_count(cid)
		var eff := "+%d HP" % int(item["heal_amount"])
		if int(item["magic_amount"]) > 0:
			eff += " +%d Orbs" % int(item["magic_amount"])
		var label_txt := "%s (%s) x%d  [%dG]" % [String(item["name"]), eff, count, int(item["cost"])]
		_add_item_button(_items_box, label_txt, false, int(_stats.gold) >= int(item["cost"]), buy_or_equip.bind("consumable", cid))


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed("ui_cancel"):
		close_shop()
		get_viewport().set_input_as_handled()


func _set_status(msg: String, col: Color) -> void:
	if _status_label != null:
		_status_label.text = msg
		_status_label.add_theme_color_override("font_color", col)


func _clear_box(box: VBoxContainer) -> void:
	if box == null:
		return
	for c in box.get_children():
		c.queue_free()


func _add_item_button(parent: VBoxContainer, text: String, is_equipped: bool, affordable: bool, cb: Callable) -> void:
	var btn := Button.new()
	btn.text = text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 13)
	var bg := Color(0.24, 0.16, 0.08, 0.96) if is_equipped else (Color(0.14, 0.09, 0.14, 0.94) if affordable else Color(0.09, 0.07, 0.10, 0.72))
	var bd := Color(1.0, 0.84, 0.34, 1.0) if is_equipped else (Color(0.76, 0.60, 0.30, 0.92) if affordable else Color(0.32, 0.28, 0.36, 0.70))
	var st := _make_style(bg, bd, 2, 10, 8, 5)
	var st_h := _make_style(Color(0.28, 0.15, 0.16, 0.98), Color(1.0, 0.86, 0.42, 1.0), 2, 10, 8, 5)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st_h)
	btn.add_theme_stylebox_override("pressed", st_h)
	btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62, 1.0) if is_equipped else (Color(0.96, 0.92, 0.85, 1.0) if affordable else Color(0.58, 0.54, 0.60, 1.0)))
	btn.pressed.connect(cb)
	parent.add_child(btn)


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
	dim.color = Color(0.02, 0.015, 0.04, 0.78)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(1080.0, 560.0)
	card.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.05, 0.08, 0.97), Color(0.88, 0.68, 0.28, 1.0), 2, 24, 20, 10))
	center.add_child(card)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	card.add_child(root_v)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	root_v.add_child(header)

	_title_label = Label.new()
	_title_label.text = "BORIN'S BLACKSMITH FORGE"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_size_override("font_size", 24)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.38, 1.0))
	header.add_child(_title_label)

	_gold_label = Label.new()
	_gold_label.text = "GOLD: 0"
	_gold_label.add_theme_font_size_override("font_size", 20)
	_gold_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34, 1.0))
	header.add_child(_gold_label)

	var close_btn := Button.new()
	close_btn.text = "Leave Shop  [ESC]"
	close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_btn.add_theme_stylebox_override("normal", _make_style(Color(0.22, 0.09, 0.11, 0.96), Color(0.88, 0.68, 0.28, 1.0), 2, 14, 6, 6))
	close_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72, 1.0))
	close_btn.pressed.connect(close_shop)
	header.add_child(close_btn)

	_stats_label = Label.new()
	_stats_label.text = ""
	_stats_label.add_theme_font_size_override("font_size", 14)
	_stats_label.add_theme_color_override("font_color", Color(0.84, 0.80, 0.74, 1.0))
	root_v.add_child(_stats_label)

	_status_label = Label.new()
	_status_label.text = ""
	_status_label.add_theme_font_size_override("font_size", 15)
	_status_label.add_theme_color_override("font_color", Color(0.98, 0.86, 0.54, 1.0))
	root_v.add_child(_status_label)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(cols)

	_weapons_box = _make_column(cols, "WEAPONS (6 TIERS)")
	_armors_box = _make_column(cols, "ARMOR (5 TIERS)")
	_items_box = _make_column(cols, "SUPPLIES & POTIONS")


func _make_column(parent: HBoxContainer, heading: String) -> VBoxContainer:
	var wrap := PanelContainer.new()
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wrap.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.04, 0.08, 0.82), Color(0.50, 0.38, 0.22, 0.85), 1, 12, 10, 6))
	parent.add_child(wrap)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	wrap.add_child(v)

	var lbl := Label.new()
	lbl.text = heading
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color(0.98, 0.80, 0.38, 1.0))
	v.add_child(lbl)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 7)
	v.add_child(list)
	return list
