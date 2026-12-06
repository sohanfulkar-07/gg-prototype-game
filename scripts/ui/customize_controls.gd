class_name CustomizeControls
extends CanvasLayer

## Interactive Mobile Control Layout Editor.
## Allows dragging and scaling all gameplay buttons & joystick,
## previews them cleanly against HUD safe zones, and saves to ControlLayoutManager.

signal layout_saved
signal closed

@onready var root_control: Control = $Root
@onready var grid_bg: Control = $Root/GridBackdrop
@onready var header_bar: PanelContainer = $Root/HeaderBar
@onready var selected_label: Label = $Root/HeaderBar/HBox/SelectedLabel
@onready var size_slider: HSlider = $Root/HeaderBar/HBox/SizeBox/SizeSlider
@onready var size_value_label: Label = $Root/HeaderBar/HBox/SizeBox/SizeValue
@onready var btn_reset: Button = $Root/HeaderBar/HBox/BtnReset
@onready var btn_cancel: Button = $Root/HeaderBar/HBox/BtnCancel
@onready var btn_save: Button = $Root/HeaderBar/HBox/BtnSave
@onready var toast_panel: PanelContainer = $Root/ToastPanel
@onready var toast_label: Label = $Root/ToastPanel/Margin/ToastLabel
@onready var canvas: Control = $Root/ControlsCanvas

var _working_layout: Dictionary = {}
var _control_nodes: Dictionary = {}
var _selected_id: String = "attack"
var _dragging_id: String = ""
var _drag_touch_id: int = -1
var _drag_offset: Vector2 = Vector2.ZERO
var _is_open: bool = false
var _toast_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	visible = false
	if toast_panel != null:
		toast_panel.modulate.a = 0.0

	_style_chrome()
	_build_preview_controls()

	if btn_reset != null:
		btn_reset.pressed.connect(_on_reset_pressed)
		UIThemeHelper.attach_button_juice(btn_reset)
	if btn_cancel != null:
		btn_cancel.pressed.connect(_on_cancel_pressed)
		UIThemeHelper.attach_button_juice(btn_cancel)
	if btn_save != null:
		btn_save.pressed.connect(_on_save_pressed)
		UIThemeHelper.attach_button_juice(btn_save)
	if size_slider != null:
		size_slider.value_changed.connect(_on_size_slider_changed)
	if grid_bg != null:
		grid_bg.draw.connect(_draw_tactical_grid)
	if get_viewport() != null:
		get_viewport().size_changed.connect(_refresh_all_positions)


func open_editor() -> void:
	_is_open = true
	visible = true
	if ControlLayoutManager != null:
		_working_layout = ControlLayoutManager.get_all_configs()
	else:
		_working_layout = {}

	_select_control("attack")
	_refresh_all_positions()
	if grid_bg != null:
		grid_bg.queue_redraw()

	if root_control != null:
		root_control.modulate.a = 0.0
		var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(root_control, "modulate:a", 1.0, 0.2)


func close_editor() -> void:
	_is_open = false
	_dragging_id = ""
	_drag_touch_id = -1
	visible = false
	closed.emit()


func _style_chrome() -> void:
	if header_bar != null:
		header_bar.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_OBSIDIAN, UIThemeHelper.COL_GOLD, 2, 12, 14))
	if toast_panel != null:
		toast_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_CHARCOAL, UIThemeHelper.COL_GOLD_BRIGHT, 1, 8, 6))
	UIThemeHelper.apply_button_theme(btn_reset, "secondary")
	UIThemeHelper.apply_button_theme(btn_cancel, "danger")
	UIThemeHelper.apply_button_theme(btn_save, "primary")


func _build_preview_controls() -> void:
	if canvas == null:
		return

	var specs := [
		{"id": "joystick", "size": Vector2(148, 148), "icon": "joystick", "label": "MOVE", "round": true, "bg": Color(0.07, 0.08, 0.11, 0.72), "border": UIThemeHelper.COL_SILVER},
		{"id": "attack", "size": Vector2(104, 104), "icon": "sword", "label": "ATK", "round": true, "bg": Color(0.45, 0.11, 0.13, 0.85), "border": UIThemeHelper.COL_GOLD},
		{"id": "jump", "size": Vector2(68, 68), "icon": "jump", "label": "JUMP", "round": true, "bg": Color(0.11, 0.22, 0.19, 0.85), "border": Color(0.45, 0.85, 0.65)},
		{"id": "skill_1", "size": Vector2(62, 62), "icon": "fire", "label": "1", "round": true, "bg": Color(0.14, 0.12, 0.16, 0.85), "border": Color(0.95, 0.55, 0.25)},
		{"id": "skill_2", "size": Vector2(62, 62), "icon": "dash", "label": "2", "round": true, "bg": Color(0.11, 0.14, 0.19, 0.85), "border": Color(0.42, 0.80, 0.96)},
		{"id": "skill_3", "size": Vector2(62, 62), "icon": "power", "label": "3", "round": true, "bg": Color(0.16, 0.11, 0.19, 0.85), "border": Color(0.82, 0.55, 0.96)},
		{"id": "potion", "size": Vector2(118, 44), "icon": "potion", "label": "POTION", "round": false, "bg": Color(0.32, 0.10, 0.14, 0.85), "border": UIThemeHelper.COL_CRIMSON_BRIGHT},
		{"id": "interact", "size": Vector2(168, 44), "icon": "interact", "label": "INTERACT", "round": false, "bg": Color(0.12, 0.20, 0.15, 0.85), "border": Color(0.45, 0.88, 0.58)},
		{"id": "pause", "size": Vector2(46, 46), "icon": "pause", "label": "", "round": false, "bg": Color(0.10, 0.11, 0.14, 0.85), "border": UIThemeHelper.COL_SILVER}
	]

	for sp in specs:
		var id: String = sp["id"]
		var sz: Vector2 = sp["size"]
		var box := Panel.new()
		box.name = "Proxy_" + id
		box.custom_minimum_size = sz
		box.size = sz
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.modulate = Color(1.0, 1.0, 1.0, 0.86)
		box.set_meta("base_bg", sp["bg"])
		box.set_meta("base_border", sp["border"])
		box.set_meta("is_round", sp["round"])

		var radius := int(sz.x * 0.5) if sp["round"] else 12
		box.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(sp["bg"], sp["border"], 2, radius, 2))

		var is_wide_pill: bool = (not sp["round"]) and (sz.x > sz.y * 1.4)
		var content_box: BoxContainer
		if is_wide_pill:
			content_box = HBoxContainer.new()
			content_box.add_theme_constant_override("separation", 6)
		else:
			content_box = VBoxContainer.new()
			content_box.add_theme_constant_override("separation", 1)
		content_box.set_anchors_preset(Control.PRESET_FULL_RECT)
		content_box.alignment = BoxContainer.ALIGNMENT_CENTER
		content_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(content_box)

		var icon_rect := TextureRect.new()
		icon_rect.texture = UIThemeHelper.get_icon(sp["icon"], Color.WHITE)
		if is_wide_pill:
			icon_rect.custom_minimum_size = Vector2(20, 20)
			icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		elif sz.x >= 90.0:
			icon_rect.custom_minimum_size = Vector2(28, 28)
			icon_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		else:
			icon_rect.custom_minimum_size = Vector2(20, 20)
			icon_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content_box.add_child(icon_rect)

		if sp["label"] != "":
			var lbl := Label.new()
			lbl.text = sp["label"]
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl.add_theme_font_size_override("font_size", 10 if sz.x < 70.0 else 11)
			lbl.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_LIGHT)
			lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			content_box.add_child(lbl)

		canvas.add_child(box)
		_control_nodes[id] = box


func _draw_tactical_grid() -> void:
	if grid_bg == null:
		return
	var sz := grid_bg.size
	var line_col := Color(0.84, 0.67, 0.29, 0.08)
	var step := 64.0
	var x := step
	while x < sz.x:
		grid_bg.draw_line(Vector2(x, 0), Vector2(x, sz.y), line_col, 1.0)
		x += step
	var y := step
	while y < sz.y:
		grid_bg.draw_line(Vector2(0, y), Vector2(sz.x, y), line_col, 1.0)
		y += step

	# Draw faint guide outlines where Hero HP & Objective sit so players avoid overlapping them
	var guide_fill := Color(0.05, 0.06, 0.08, 0.45)
	var guide_border := Color(0.55, 0.58, 0.66, 0.35)
	var hud_rect := Rect2(20, 16, 260, 88)
	grid_bg.draw_rect(hud_rect, guide_fill, true)
	grid_bg.draw_rect(hud_rect, guide_border, false, 1.5)

	var obj_rect := Rect2(sz.x * 0.5 - 190, 16, 380, 36)
	grid_bg.draw_rect(obj_rect, guide_fill, true)
	grid_bg.draw_rect(obj_rect, guide_border, false, 1.5)


func _refresh_all_positions() -> void:
	if ControlLayoutManager == null or not is_inside_tree():
		return
	var vp := get_viewport().get_visible_rect().size
	for id in _control_nodes:
		var ctrl: Control = _control_nodes[id]
		ControlLayoutManager.apply_control_transform(ctrl, id, vp, 16.0, 16.0, 84.0, 14.0, _working_layout)


func _select_control(id: String) -> void:
	_selected_id = id
	for cid: String in _control_nodes:
		var box: Panel = _control_nodes[cid]
		var is_sel: bool = (cid == id)
		var base_bg: Color = box.get_meta("base_bg")
		var base_border: Color = box.get_meta("base_border")
		var is_round: bool = box.get_meta("is_round")
		var radius: int = int(box.custom_minimum_size.x * 0.5) if is_round else 12
		var border_col: Color = UIThemeHelper.COL_GOLD_BRIGHT if is_sel else base_border
		var border_w: int = 3 if is_sel else 2
		box.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(base_bg, border_col, border_w, radius, 10 if is_sel else 6))
		box.modulate.a = 0.98 if is_sel else 0.80

	if selected_label != null and ControlLayoutManager != null:
		selected_label.text = "Selected: %s" % ControlLayoutManager.CONTROL_LABELS.get(id, id.capitalize())

	var cfg: Dictionary = _working_layout.get(id, {"scale": 1.0})
	var sc := float(cfg.get("scale", 1.0))
	if size_slider != null:
		size_slider.set_value_no_signal(sc * 100.0)
	if size_value_label != null:
		size_value_label.text = "%d%%" % int(round(sc * 100.0))


func _on_size_slider_changed(val: float) -> void:
	if _selected_id == "" or not _working_layout.has(_selected_id):
		return
	var sc := clampf(val / 100.0, 0.75, 1.40)
	_working_layout[_selected_id]["scale"] = sc
	if size_value_label != null:
		size_value_label.text = "%d%%" % int(round(sc * 100.0))
	_refresh_all_positions()


func _hit_test_control(pos: Vector2) -> String:
	# Prefer currently selected or smallest overlapping control on top
	var ids := _control_nodes.keys()
	for i in range(ids.size() - 1, -1, -1):
		var cid: String = ids[i]
		var ctrl: Control = _control_nodes[cid]
		if ctrl.get_global_rect().has_point(pos):
			return cid
	return ""


func _begin_drag(pos: Vector2, touch_id: int) -> bool:
	if header_bar != null and header_bar.get_global_rect().has_point(pos):
		return false
	var hit_id := _hit_test_control(pos)
	if hit_id == "":
		return false
	_select_control(hit_id)
	_dragging_id = hit_id
	_drag_touch_id = touch_id
	var ctrl: Control = _control_nodes[hit_id]
	var center := ctrl.global_position + (ctrl.size * ctrl.scale) * 0.5
	_drag_offset = center - pos
	return true


func _move_drag(pos: Vector2) -> void:
	if _dragging_id == "" or not _control_nodes.has(_dragging_id):
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	var ctrl: Control = _control_nodes[_dragging_id]
	var sc := float(_working_layout[_dragging_id].get("scale", 1.0))
	var half := ctrl.custom_minimum_size * 0.5 * sc
	var new_center := pos + _drag_offset
	new_center.x = clampf(new_center.x, 16.0 + half.x, vp.x - 16.0 - half.x)
	new_center.y = clampf(new_center.y, 84.0 + half.y, vp.y - 14.0 - half.y)

	_working_layout[_dragging_id]["nx"] = new_center.x / vp.x
	_working_layout[_dragging_id]["ny"] = new_center.y / vp.y
	_refresh_all_positions()


func _end_drag() -> void:
	_dragging_id = ""
	_drag_touch_id = -1


func _input(event: InputEvent) -> void:
	if not _is_open or not visible:
		return

	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		_on_cancel_pressed()
		get_viewport().set_input_as_handled()
		return

	if event is InputEventScreenTouch:
		if event.pressed:
			if _begin_drag(event.position, event.index):
				get_viewport().set_input_as_handled()
		elif event.index == _drag_touch_id:
			_end_drag()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index == _drag_touch_id and _dragging_id != "":
			_move_drag(event.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _begin_drag(event.position, -99):
				get_viewport().set_input_as_handled()
		elif _drag_touch_id == -99:
			_end_drag()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		if _dragging_id != "" and _drag_touch_id == -99:
			_move_drag(event.position)
			get_viewport().set_input_as_handled()


func _show_toast(msg: String) -> void:
	if toast_panel == null or toast_label == null:
		return
	toast_label.text = msg
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	toast_panel.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.2)
	_toast_tween.tween_property(toast_panel, "modulate:a", 0.0, 0.35)


func _on_reset_pressed() -> void:
	if ControlLayoutManager != null:
		_working_layout = ControlLayoutManager.get_default_layout()
	_select_control(_selected_id if _selected_id != "" else "attack")
	_refresh_all_positions()
	_show_toast("Reset to Default Layout")


func _on_save_pressed() -> void:
	if ControlLayoutManager != null:
		for id in _working_layout:
			var item: Dictionary = _working_layout[id]
			ControlLayoutManager.set_control_config(id, float(item["nx"]), float(item["ny"]), float(item["scale"]))
		ControlLayoutManager.save_layout()
	if SoundManager != null:
		SoundManager.play_ui_confirm()
	layout_saved.emit()
	_show_toast("Control Layout Saved!")
	get_tree().create_timer(0.32, true, false, true).timeout.connect(close_editor)


func _on_cancel_pressed() -> void:
	if SoundManager != null:
		SoundManager.play_ui_cancel()
	close_editor()
