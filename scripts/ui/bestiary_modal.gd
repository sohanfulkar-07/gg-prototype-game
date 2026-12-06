class_name BestiaryModal
extends Control

## SwordStrike Creature Bestiary & Material Inventory UI.
## Displays all 20 Open-World Species (unlocking entries upon encounter/kill),
## known drops, defeat counts, habitat tracking, and Player Gear/Material inventory.

signal closed
signal tracking_changed(species_id: String)

@onready var card: PanelContainer = $Center/Card
@onready var summary_label: Label = $Center/Card/Margin/VBox/Header/SummaryLabel
@onready var btn_close: Button = $Center/Card/Margin/VBox/Header/BtnClose
@onready var tab_bestiary: Button = $Center/Card/Margin/VBox/Tabs/TabBestiary
@onready var tab_materials: Button = $Center/Card/Margin/VBox/Tabs/TabMaterials
@onready var list_box: VBoxContainer = $Center/Card/Margin/VBox/Scroll/ListBox

var _active_tab: String = "bestiary"


func _ready() -> void:
	add_to_group("bestiary_modal")
	visible = false
	if card != null:
		card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_OBSIDIAN, UIThemeHelper.COL_GOLD, 2, 16, 18))
	if btn_close != null:
		UIThemeHelper.apply_button_theme(btn_close, "ghost")
		UIThemeHelper.attach_button_juice(btn_close)
		btn_close.pressed.connect(close_modal)
	if tab_bestiary != null:
		UIThemeHelper.attach_button_juice(tab_bestiary)
		tab_bestiary.pressed.connect(func(): _switch_tab("bestiary"))
	if tab_materials != null:
		UIThemeHelper.attach_button_juice(tab_materials)
		tab_materials.pressed.connect(func(): _switch_tab("materials"))


func open_modal(initial_tab: String = "bestiary") -> void:
	visible = true
	_switch_tab(initial_tab)


func close_modal() -> void:
	visible = false
	closed.emit()


func _switch_tab(tab_name: String) -> void:
	_active_tab = tab_name
	UIThemeHelper.apply_button_theme(tab_bestiary, "gold" if tab_name == "bestiary" else "secondary")
	UIThemeHelper.apply_button_theme(tab_materials, "gold" if tab_name == "materials" else "secondary")
	_refresh()


func _refresh() -> void:
	var disc_count := SaveManager.bestiary_discovered.size() if SaveManager != null else 0
	if summary_label != null:
		summary_label.text = "Discovered: %d / %d" % [disc_count, CreatureDatabase.SPECIES_ORDER.size()]

	if list_box == null:
		return
	for c in list_box.get_children():
		c.queue_free()

	if _active_tab == "bestiary":
		_populate_bestiary()
	else:
		_populate_materials_and_gear()


func _populate_bestiary() -> void:
	for sp_id in CreatureDatabase.SPECIES_ORDER:
		var sp := CreatureDatabase.get_species(sp_id)
		var discovered := SaveManager != null and bool(SaveManager.bestiary_discovered.get(sp_id, false))
		var kills := int(SaveManager.bestiary_kills.get(sp_id, 0)) if SaveManager != null else 0
		var rar := str(sp["rarity"])
		var rar_col: Color = CreatureDatabase.RARITY_COLORS.get(rar, Color.WHITE) if discovered else Color(0.45, 0.48, 0.56)

		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_CHARCOAL, rar_col if discovered else UIThemeHelper.COL_MUTED_BORDER, 1, 10, 4))
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 14)
		m.add_theme_constant_override("margin_right", 14)
		m.add_theme_constant_override("margin_top", 10)
		m.add_theme_constant_override("margin_bottom", 10)
		row.add_child(m)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		m.add_child(hb)

		var badge := TextureRect.new()
		badge.custom_minimum_size = Vector2(40, 40)
		badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		badge.texture = UIThemeHelper.get_icon("skull" if discovered else "lock", rar_col)
		hb.add_child(badge)

		var txt := VBoxContainer.new()
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title := Label.new()
		if discovered:
			title.text = "%s  •  Lv.%d [%s]  •  Defeated: %d" % [str(sp["name"]), int(sp["level"]), rar, kills]
		else:
			title.text = "??? (%s Creature)  •  Lv.%d" % [str(sp["habitat"]), int(sp["level"])]
		title.add_theme_font_size_override("font_size", 15)
		title.add_theme_color_override("font_color", rar_col)

		var desc := Label.new()
		if discovered:
			var drop_names: Array[String] = []
			for d in sp["drops"]:
				drop_names.append(str(CreatureDatabase.get_material(str(d["mat"])).get("name", d["mat"])))
			desc.text = "Habitat: %s  •  Behavior: %s\nCoins: %d–%dG  •  Drops: %s" % [
				str(sp["habitat"]), str(sp["behavior"]), int(sp["min_coins"]), int(sp["max_coins"]), ", ".join(drop_names)
			]
		else:
			desc.text = "Habitat Clue: %s — Encounter or hunt in the open world to unlock Bestiary details." % str(CreatureDatabase.HABITAT_ZONES.get(sp["habitat"], {}).get("hint", sp["habitat"]))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 12)
		desc.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_DIM)
		txt.add_child(title)
		txt.add_child(desc)
		hb.add_child(txt)

		var is_tr: bool = (SaveManager != null and SaveManager.tracked_species_id == sp_id)
		var t_btn := Button.new()
		t_btn.custom_minimum_size = Vector2(98, 40)
		t_btn.text = "TRACKING" if is_tr else "TRACK"
		UIThemeHelper.apply_button_theme(t_btn, "gold" if is_tr else "secondary")
		UIThemeHelper.attach_button_juice(t_btn)
		t_btn.pressed.connect(func():
			if SaveManager != null:
				SaveManager.tracked_species_id = "" if is_tr else sp_id
				SaveManager.save_game()
				tracking_changed.emit(SaveManager.tracked_species_id)
				_refresh()
		)
		hb.add_child(t_btn)
		list_box.add_child(row)


func _populate_materials_and_gear() -> void:
	if SaveManager == null or GameManager == null:
		return

	var gear_card := PanelContainer.new()
	gear_card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_CHARCOAL, UIThemeHelper.COL_GOLD, 2, 10, 6))
	var gm := MarginContainer.new()
	gm.add_theme_constant_override("margin_left", 14)
	gm.add_theme_constant_override("margin_right", 14)
	gm.add_theme_constant_override("margin_top", 10)
	gm.add_theme_constant_override("margin_bottom", 10)
	var gl := Label.new()
	gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gl.text = "EQUIPPED HUNTING GEAR BONUSES\nArmor: %s  |  Boots: %s  |  Accessory: %s\nTotal Bonuses: +%d Max HP  •  +%d Defense  •  +%d Attack  •  +%.1f Speed" % [
		str(CreatureDatabase.get_recipe(SaveManager.equipped_armor).get("name", "None")),
		str(CreatureDatabase.get_recipe(SaveManager.equipped_boots).get("name", "None")),
		str(CreatureDatabase.get_recipe(SaveManager.equipped_accessory).get("name", "None")),
		GameManager.get_bonus_max_hp(), GameManager.get_bonus_defense(), GameManager.get_bonus_attack(), GameManager.get_bonus_speed()
	]
	gl.add_theme_font_size_override("font_size", 13)
	gl.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD_BRIGHT)
	gm.add_child(gl)
	gear_card.add_child(gm)
	list_box.add_child(gear_card)

	if SaveManager.materials.is_empty():
		var lbl := Label.new()
		lbl.text = "Material Bag is empty. Hunt creatures outside Town and collect their dropped hides, horns & fangs!"
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_DIM)
		list_box.add_child(lbl)
		return

	for mat_id in SaveManager.materials.keys():
		var qty := int(SaveManager.materials.get(mat_id, 0))
		if qty <= 0 or not CreatureDatabase.MATERIALS.has(mat_id):
			continue
		var info := CreatureDatabase.get_material(mat_id)
		var rar := str(info["rarity"])
		var rar_col: Color = CreatureDatabase.RARITY_COLORS.get(rar, Color.WHITE)
		var card_m := PanelContainer.new()
		card_m.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_CHARCOAL, rar_col, 1, 8, 2))
		var mm := MarginContainer.new()
		mm.add_theme_constant_override("margin_left", 14)
		mm.add_theme_constant_override("margin_right", 14)
		mm.add_theme_constant_override("margin_top", 8)
		mm.add_theme_constant_override("margin_bottom", 8)
		var ml := Label.new()
		ml.text = "%s ×%d  [%s]  —  Sell Value: %dG each (%s)" % [str(info["name"]), qty, rar, int(info["price"]), str(info["desc"])]
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ml.add_theme_font_size_override("font_size", 13)
		ml.add_theme_color_override("font_color", rar_col)
		mm.add_child(ml)
		card_m.add_child(mm)
		list_box.add_child(card_m)
