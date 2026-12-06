class_name BeastmasterDialog
extends Control

## Dedicated Beastmaster Merchant, Crafting Forge, Hunting Quests & Habitat Tracker UI.
## Uses CreatureDatabase, GameManager economy/crafting, and SaveManager persistence.

signal closed
signal tracking_changed(species_id: String)

@onready var card: PanelContainer = $Center/Card
@onready var coin_label: Label = $Center/Card/Margin/VBox/Header/CoinsLabel
@onready var status_label: Label = $Center/Card/Margin/VBox/StatusLabel
@onready var tab_sell: Button = $Center/Card/Margin/VBox/Tabs/TabSell
@onready var tab_craft: Button = $Center/Card/Margin/VBox/Tabs/TabCraft
@onready var tab_quests: Button = $Center/Card/Margin/VBox/Tabs/TabQuests
@onready var btn_close: Button = $Center/Card/Margin/VBox/Header/BtnClose
@onready var sell_all_bar: HBoxContainer = $Center/Card/Margin/VBox/SellAllBar
@onready var btn_sell_all: Button = $Center/Card/Margin/VBox/SellAllBar/BtnSellAll
@onready var list_box: VBoxContainer = $Center/Card/Margin/VBox/Scroll/ListBox

var _active_tab: String = "sell"


func _ready() -> void:
	add_to_group("beastmaster_dialog")
	visible = false
	_apply_theme()
	if tab_sell != null:
		tab_sell.pressed.connect(func(): _switch_tab("sell"))
	if tab_craft != null:
		tab_craft.pressed.connect(func(): _switch_tab("craft"))
	if tab_quests != null:
		tab_quests.pressed.connect(func(): _switch_tab("quests"))
	if btn_close != null:
		btn_close.pressed.connect(close_dialog)
	if btn_sell_all != null:
		btn_sell_all.pressed.connect(_on_sell_all_pressed)


func _apply_theme() -> void:
	if card != null:
		card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_OBSIDIAN, UIThemeHelper.COL_GOLD, 2, 16, 18))
	if btn_close != null:
		UIThemeHelper.apply_button_theme(btn_close, "ghost")
		UIThemeHelper.attach_button_juice(btn_close)
	if btn_sell_all != null:
		UIThemeHelper.apply_button_theme(btn_sell_all, "primary")
		UIThemeHelper.attach_button_juice(btn_sell_all)
	for t in [tab_sell, tab_craft, tab_quests]:
		UIThemeHelper.attach_button_juice(t)


func open_dialog(initial_tab: String = "sell") -> void:
	visible = true
	if status_label != null:
		status_label.text = "Welcome, hunter! Trade pelts, forge beast gear, or accept bounties."
		status_label.modulate = UIThemeHelper.COL_SILVER
	_switch_tab(initial_tab)


func close_dialog() -> void:
	visible = false
	closed.emit()


func _switch_tab(tab_name: String) -> void:
	_active_tab = tab_name
	UIThemeHelper.apply_button_theme(tab_sell, "gold" if tab_name == "sell" else "secondary")
	UIThemeHelper.apply_button_theme(tab_craft, "gold" if tab_name == "craft" else "secondary")
	UIThemeHelper.apply_button_theme(tab_quests, "gold" if tab_name == "quests" else "secondary")
	if sell_all_bar != null:
		sell_all_bar.visible = (tab_name == "sell")
	refresh_view()


func refresh_view() -> void:
	if coin_label != null and SaveManager != null:
		coin_label.text = "%d Coins  •  Lv.%d" % [SaveManager.coins, SaveManager.level]

	if list_box == null:
		return
	for ch in list_box.get_children():
		ch.queue_free()

	match _active_tab:
		"sell":
			_populate_sell_tab()
		"craft":
			_populate_craft_tab()
		"quests":
			_populate_quests_tab()


func _populate_sell_tab() -> void:
	if SaveManager == null or SaveManager.materials.is_empty():
		var empty := Label.new()
		empty.text = "No creature materials collected yet.\nExplore outside Town gates, defeat wildlife, and pick up ground drops!"
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_DIM)
		empty.add_theme_font_size_override("font_size", 14)
		list_box.add_child(empty)
		if btn_sell_all != null:
			btn_sell_all.disabled = true
			btn_sell_all.text = "SELL ALL (0G)"
		return

	var total_val := 0
	var any_items := false
	for mat_id in SaveManager.materials.keys():
		var qty := int(SaveManager.materials.get(mat_id, 0))
		if qty <= 0 or not CreatureDatabase.MATERIALS.has(mat_id):
			continue
		any_items = true
		var info := CreatureDatabase.get_material(mat_id)
		var price := int(info.get("price", 1))
		total_val += qty * price
		var rar := str(info.get("rarity", "Common"))
		var rar_col: Color = CreatureDatabase.RARITY_COLORS.get(rar, Color.WHITE)

		var row := _make_row_card(rar_col)
		var hbox := row.get_child(0).get_child(0) as HBoxContainer

		var txt_col := VBoxContainer.new()
		txt_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title := Label.new()
		title.text = "%s ×%d  [%s]" % [str(info["name"]), qty, rar]
		title.add_theme_font_size_override("font_size", 15)
		title.add_theme_color_override("font_color", rar_col)
		var sub := Label.new()
		sub.text = "%s  •  Value: %dG each (%dG stack)" % [str(info["desc"]), price, price * qty]
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub.add_theme_font_size_override("font_size", 12)
		sub.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_DIM)
		txt_col.add_child(title)
		txt_col.add_child(sub)
		hbox.add_child(txt_col)

		var b1 := Button.new()
		b1.custom_minimum_size = Vector2(92, 40)
		b1.text = "Sell 1 (%dG)" % price
		UIThemeHelper.apply_button_theme(b1, "secondary")
		UIThemeHelper.attach_button_juice(b1)
		b1.pressed.connect(func():
			var res := GameManager.sell_material(mat_id, 1)
			_set_status("Sold 1x %s for +%d Coins!" % [str(info["name"]), int(res["earned"])], UIThemeHelper.COL_GOLD_BRIGHT)
			refresh_view()
		)
		hbox.add_child(b1)

		var b_all := Button.new()
		b_all.custom_minimum_size = Vector2(104, 40)
		b_all.text = "Sell All"
		UIThemeHelper.apply_button_theme(b_all, "gold")
		UIThemeHelper.attach_button_juice(b_all)
		b_all.pressed.connect(func():
			var res := GameManager.sell_material(mat_id, qty)
			_set_status("Sold %dx %s for +%d Coins!" % [int(res["sold"]), str(info["name"]), int(res["earned"])], UIThemeHelper.COL_GOLD_BRIGHT)
			refresh_view()
		)
		hbox.add_child(b_all)
		list_box.add_child(row)

	if btn_sell_all != null:
		btn_sell_all.disabled = not any_items
		btn_sell_all.text = "SELL ALL ELIGIBLE (+%dG)" % total_val


func _on_sell_all_pressed() -> void:
	if GameManager == null:
		return
	var res := GameManager.sell_all_materials()
	if res.get("ok", false):
		_set_status("Sold %d materials for +%d Coins!" % [int(res["sold"]), int(res["earned"])], UIThemeHelper.COL_GOLD_BRIGHT)
	else:
		_set_status("No materials available to sell.", Color(0.95, 0.45, 0.45))
	refresh_view()


func _populate_craft_tab() -> void:
	if SaveManager == null:
		return
	for recipe in CreatureDatabase.CRAFT_RECIPES:
		var r_id := str(recipe["id"])
		var owned: bool = r_id in SaveManager.crafted_items
		var equipped: bool = r_id in [SaveManager.equipped_armor, SaveManager.equipped_boots, SaveManager.equipped_accessory]
		var min_lv := int(recipe.get("min_level", 1))
		var cost := int(recipe.get("coin_cost", 0))
		var ingredients: Dictionary = recipe.get("ingredients", {})

		var can_craft := (not owned) and (SaveManager.level >= min_lv) and (SaveManager.coins >= cost)
		var ing_parts: Array[String] = []
		for mat_id in ingredients:
			var req_q := int(ingredients[mat_id])
			var has_q := SaveManager.get_material_count(str(mat_id))
			if has_q < req_q:
				can_craft = false
			var m_name := str(CreatureDatabase.get_material(str(mat_id)).get("name", mat_id))
			ing_parts.append("%s (%d/%d)" % [m_name, has_q, req_q])

		var row := _make_row_card(UIThemeHelper.COL_GOLD if (equipped or can_craft) else UIThemeHelper.COL_MUTED_BORDER)
		var hbox := row.get_child(0).get_child(0) as HBoxContainer

		var txt := VBoxContainer.new()
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var t_lbl := Label.new()
		t_lbl.text = "%s [%s]  •  Lv.%d+" % [str(recipe["name"]), str(recipe["slot"]).to_upper(), min_lv]
		t_lbl.add_theme_font_size_override("font_size", 15)
		t_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD_BRIGHT if (owned or can_craft) else UIThemeHelper.COL_TEXT_LIGHT)

		var d_lbl := Label.new()
		d_lbl.text = "%s\nRequires: %s  •  Cost: %dG" % [str(recipe["desc"]), ", ".join(ing_parts), cost]
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.add_theme_font_size_override("font_size", 12)
		d_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_DIM)
		txt.add_child(t_lbl)
		txt.add_child(d_lbl)
		hbox.add_child(txt)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(120, 44)
		if equipped:
			btn.text = "EQUIPPED"
			btn.disabled = true
			UIThemeHelper.apply_button_theme(btn, "gold")
		elif owned:
			btn.text = "EQUIP"
			UIThemeHelper.apply_button_theme(btn, "secondary")
			UIThemeHelper.attach_button_juice(btn)
			btn.pressed.connect(func():
				GameManager.equip_crafted_item(r_id)
				SaveManager.save_game()
				GameManager.inventory_updated.emit()
				_set_status("Equipped %s!" % str(recipe["name"]), Color(0.45, 0.95, 0.55))
				refresh_view()
			)
		else:
			btn.text = "CRAFT"
			btn.disabled = not can_craft
			UIThemeHelper.apply_button_theme(btn, "primary" if can_craft else "secondary")
			UIThemeHelper.attach_button_juice(btn)
			btn.pressed.connect(func():
				var res := GameManager.craft_recipe(r_id)
				if res == "SUCCESS":
					_set_status("Crafted & Equipped %s!" % str(recipe["name"]), Color(0.45, 0.95, 0.55))
				else:
					_set_status("Cannot craft yet (%s)." % res, Color(0.95, 0.45, 0.45))
				refresh_view()
			)
		hbox.add_child(btn)
		list_box.add_child(row)


func _populate_quests_tab() -> void:
	if SaveManager == null or GameManager == null:
		return
	for q in CreatureDatabase.HUNT_QUESTS:
		var qid := str(q["id"])
		var completed := qid in SaveManager.completed_hunt_quests
		var cur := GameManager.get_hunt_quest_progress(q)
		var req := int(q["required"])
		var ready := (not completed) and (cur >= req)

		var row := _make_row_card(Color(0.32, 0.88, 0.48) if completed else (UIThemeHelper.COL_GOLD if ready else UIThemeHelper.COL_MUTED_BORDER))
		var hbox := row.get_child(0).get_child(0) as HBoxContainer

		var txt := VBoxContainer.new()
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title := Label.new()
		title.text = "%s  (%d / %d)%s" % [str(q["title"]), cur, req, "  [COMPLETED]" if completed else ""]
		title.add_theme_font_size_override("font_size", 15)
		title.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD_BRIGHT if not completed else Color(0.42, 0.92, 0.55))

		var r_mat_name := str(CreatureDatabase.get_material(str(q["reward_mat"])).get("name", "Bonus"))
		var desc := Label.new()
		desc.text = "%s\nReward: %dG + %d XP + %dx %s" % [str(q["desc"]), int(q["reward_coins"]), int(q["reward_xp"]), int(q["reward_qty"]), r_mat_name]
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 12)
		desc.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_DIM)
		txt.add_child(title)
		txt.add_child(desc)
		hbox.add_child(txt)

		if q["type"] == "kill" and not completed:
			var track_id := str(q["target_id"])
			var is_tracking := SaveManager.tracked_species_id == track_id
			var tr_btn := Button.new()
			tr_btn.custom_minimum_size = Vector2(98, 42)
			tr_btn.text = "TRACKING" if is_tracking else "TRACK"
			UIThemeHelper.apply_button_theme(tr_btn, "gold" if is_tracking else "secondary")
			UIThemeHelper.attach_button_juice(tr_btn)
			tr_btn.pressed.connect(func():
				SaveManager.tracked_species_id = "" if is_tracking else track_id
				SaveManager.save_game()
				tracking_changed.emit(SaveManager.tracked_species_id)
				_set_status("Tracking %s habitat!" % str(CreatureDatabase.get_species(track_id).get("name", "target")) if SaveManager.tracked_species_id != "" else "Cleared creature tracking.", UIThemeHelper.COL_GOLD_BRIGHT)
				refresh_view()
			)
			hbox.add_child(tr_btn)

		var act_btn := Button.new()
		act_btn.custom_minimum_size = Vector2(114, 42)
		if completed:
			act_btn.text = "CLAIMED"
			act_btn.disabled = true
			UIThemeHelper.apply_button_theme(act_btn, "secondary")
		elif ready:
			act_btn.text = "CLAIM"
			UIThemeHelper.apply_button_theme(act_btn, "primary")
			UIThemeHelper.attach_button_juice(act_btn)
			act_btn.pressed.connect(func():
				var res := GameManager.claim_hunt_quest(qid)
				if res.get("ok", false):
					_set_status("Quest Claimed! +%dG & +%d XP!" % [int(res["coins"]), int(res["xp"])], Color(0.45, 0.96, 0.55))
				refresh_view()
			)
		else:
			act_btn.text = "IN PROGRESS"
			act_btn.disabled = true
			UIThemeHelper.apply_button_theme(act_btn, "secondary")
		hbox.add_child(act_btn)
		list_box.add_child(row)


func _make_row_card(border_col: Color) -> PanelContainer:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_CHARCOAL, border_col, 1, 10, 4))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	m.add_child(hb)
	row.add_child(m)
	return row


func _set_status(msg: String, col: Color) -> void:
	if status_label != null:
		status_label.text = msg
		status_label.modulate = col
