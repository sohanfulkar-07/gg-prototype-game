class_name GameUI
extends CanvasLayer

## Redesigned Dark-Fantasy HUD, Customizable Multi-Touch Controls, and Pause/Settings Menu.
## Preserves all existing signals and public API used by Town, Missions, Boss Arena, and GameManager.

signal attack_pressed
signal skill_pressed(index: int)
signal potion_pressed
signal interact_pressed
signal pause_toggled(is_paused: bool)

const BestiaryModalScene := preload("res://scenes/ui/bestiary_modal.tscn")

# Top HUD elements
@onready var hud_root: Control = $HUD
@onready var hud_top_left: PanelContainer = $HUD/TopLeft
@onready var hp_bar: ProgressBar = $HUD/TopLeft/Margin/VBox/HPBar
@onready var hp_label: Label = $HUD/TopLeft/Margin/VBox/HPBar/HPLabel
@onready var xp_bar: ProgressBar = $HUD/TopLeft/Margin/VBox/XPBar
@onready var level_badge: PanelContainer = $HUD/TopLeft/Margin/VBox/HeaderRow/LevelBadge
@onready var level_label: Label = $HUD/TopLeft/Margin/VBox/HeaderRow/LevelBadge/Margin/LevelLabel
@onready var weapon_icon: TextureRect = $HUD/TopLeft/Margin/VBox/HeaderRow/WeaponPill/Margin/HBox/WeaponIcon
@onready var weapon_label: Label = $HUD/TopLeft/Margin/VBox/HeaderRow/WeaponPill/Margin/HBox/WeaponLabel
@onready var coin_icon: TextureRect = $HUD/TopLeft/Margin/VBox/HeaderRow/CoinContainer/CoinIcon
@onready var coin_label: Label = $HUD/TopLeft/Margin/VBox/HeaderRow/CoinContainer/CoinLabel
@onready var top_center: VBoxContainer = $HUD/TopCenter
@onready var objective_panel: PanelContainer = $HUD/TopCenter/ObjectivePanel
@onready var objective_label: Label = $HUD/TopCenter/ObjectivePanel/Margin/ObjectiveLabel
@onready var boss_container: VBoxContainer = $HUD/TopCenter/BossContainer
@onready var boss_bar: ProgressBar = $HUD/TopCenter/BossContainer/BossBar
@onready var boss_label: Label = $HUD/TopCenter/BossContainer/BossLabel

# Customizable Touch Controls (direct children of HUD)
@onready var joystick_base: Panel = $HUD/JoystickBase
@onready var joystick_handle: Panel = $HUD/JoystickBase/Handle
@onready var btn_attack: Button = $HUD/BtnAttack
@onready var btn_jump: Button = $HUD/BtnJump
@onready var btn_skill_1: Button = $HUD/BtnSkill1
@onready var btn_skill_2: Button = $HUD/BtnSkill2
@onready var btn_skill_3: Button = $HUD/BtnSkill3
@onready var potion_button: Button = $HUD/PotionButton
@onready var btn_interact: Button = $HUD/BtnInteract
@onready var pause_button: Button = $HUD/PauseButton
@onready var combo_badge: PanelContainer = $HUD/ComboBadge
@onready var combo_label: Label = $HUD/ComboBadge/Margin/ComboLabel

# Pause Menu & Confirmation
@onready var pause_menu: ColorRect = $PauseMenu
@onready var pause_panel: PanelContainer = $PauseMenu/Panel
@onready var btn_resume: Button = $PauseMenu/Panel/Margin/VBox/BtnResume
@onready var btn_settings: Button = $PauseMenu/Panel/Margin/VBox/BtnSettings
@onready var btn_restart: Button = $PauseMenu/Panel/Margin/VBox/BtnRestart
@onready var btn_save: Button = $PauseMenu/Panel/Margin/VBox/BtnSave
@onready var btn_quit_menu: Button = $PauseMenu/Panel/Margin/VBox/BtnQuitMenu
@onready var pause_status: Label = $PauseMenu/Panel/Margin/VBox/StatusLabel

@onready var confirm_modal: Control = $PauseConfirmModal
@onready var confirm_panel: PanelContainer = $PauseConfirmModal/Panel
@onready var confirm_title: Label = $PauseConfirmModal/Panel/Margin/VBox/Title
@onready var confirm_desc: Label = $PauseConfirmModal/Panel/Margin/VBox/Desc
@onready var btn_confirm_yes: Button = $PauseConfirmModal/Panel/Margin/VBox/BtnRow/BtnYes
@onready var btn_confirm_no: Button = $PauseConfirmModal/Panel/Margin/VBox/BtnRow/BtnNo

@onready var settings_modal: SettingsModal = $SettingsModal

var _is_dragging_joystick: bool = false
var _joystick_touch_id: int = -1
const BASE_JOYSTICK_RADIUS: float = 58.0
const JOYSTICK_DEADZONE: float = 0.12

var _player: Player = null

@export_group("Mobile Camera")
@export var mobile_camera_sensitivity: float = 0.005

var _is_swiping_camera: bool = false
var _camera_touch_id: int = -1
var _combo_fade_tween: Tween = null
var _active_button_touches: Dictionary = {}
var _pending_confirm_action: String = ""
var _safe_margins: Dictionary = {"left": 20.0, "right": 20.0, "top": 14.0, "bottom": 16.0}


var _bestiary_modal: Control = null
var _btn_bestiary: Button = null
var _btn_dodge: Button = null
var _btn_pause_bestiary: Button = null
var _tracker_badge: PanelContainer = null
var _tracker_label: Label = null
var _reward_toast: PanelContainer = null
var _toast_title: Label = null
var _toast_sub: Label = null
var _toast_accent: ColorRect = null
var _toast_tween: Tween = null
var _bestiary_was_paused: bool = false


func _ready() -> void:
	add_to_group("game_ui")
	if boss_container != null:
		boss_container.visible = false
	if pause_menu != null:
		pause_menu.visible = false
	if confirm_modal != null:
		confirm_modal.visible = false
	if btn_interact != null:
		btn_interact.visible = false
	if combo_badge != null:
		combo_badge.modulate.a = 0.0

	_apply_dark_fantasy_theme()
	_setup_ecosystem_hud_extensions()
	_connect_buttons()

	if GameManager != null:
		GameManager.coins_updated.connect(update_coins)
		GameManager.inventory_updated.connect(_update_inventory_display)

	if ControlLayoutManager != null:
		ControlLayoutManager.layout_changed.connect(_apply_custom_control_layout)

	if settings_modal != null:
		settings_modal.allow_replay_intro = false
		settings_modal.controls_layout_updated.connect(_apply_custom_control_layout)
		settings_modal.closed.connect(_on_settings_closed)

	_apply_safe_area()
	if get_viewport() != null:
		get_viewport().size_changed.connect(_apply_safe_area)

	_find_and_bind_player()
	_update_all_hud()
	_update_restart_visibility()
	call_deferred("_apply_custom_control_layout")


func _apply_dark_fantasy_theme() -> void:
	if hud_top_left != null:
		hud_top_left.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_OBSIDIAN, UIThemeHelper.COL_GOLD, 2, 12, 10))
	if level_badge != null:
		level_badge.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_CHARCOAL, UIThemeHelper.COL_GOLD, 1, 6, 0))
	if objective_panel != null:
		objective_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.055, 0.058, 0.075, 0.86), UIThemeHelper.COL_GOLD, 1, 10, 6))
	if combo_badge != null:
		combo_badge.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_OBSIDIAN, UIThemeHelper.COL_GOLD_BRIGHT, 1, 8, 6))
	if pause_panel != null:
		pause_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_OBSIDIAN, UIThemeHelper.COL_GOLD, 2, 16, 18))
	if confirm_panel != null:
		confirm_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_OBSIDIAN, UIThemeHelper.COL_CRIMSON_BRIGHT, 2, 14, 16))

	if coin_icon != null:
		coin_icon.texture = UIThemeHelper.get_icon("coin", UIThemeHelper.COL_GOLD_BRIGHT)
	if weapon_icon != null:
		weapon_icon.texture = UIThemeHelper.get_icon("sword", UIThemeHelper.COL_SILVER)

	# Circular action buttons with crisp vector icons
	if joystick_base != null:
		joystick_base.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.055, 0.06, 0.08, 0.56), Color(0.76, 0.79, 0.85, 0.55), 2, 74, 8))
	if joystick_handle != null:
		joystick_handle.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.22, 0.24, 0.30, 0.90), UIThemeHelper.COL_GOLD_BRIGHT, 2, 29, 6))

	_style_circle_action(btn_attack, "sword", Color(0.48, 0.11, 0.13, 0.94), UIThemeHelper.COL_GOLD, UIThemeHelper.COL_GOLD_BRIGHT)
	_style_circle_action(btn_jump, "jump", Color(0.11, 0.20, 0.18, 0.90), Color(0.45, 0.85, 0.65), Color(0.75, 1.0, 0.88))
	_style_circle_action(btn_skill_1, "fire", Color(0.12, 0.11, 0.15, 0.90), Color(0.95, 0.55, 0.25), Color(1.0, 0.82, 0.45))
	_style_circle_action(btn_skill_2, "dash", Color(0.10, 0.13, 0.17, 0.90), Color(0.40, 0.80, 0.95), Color(0.75, 0.95, 1.0))
	_style_circle_action(btn_skill_3, "power", Color(0.14, 0.10, 0.18, 0.90), Color(0.80, 0.52, 0.95), Color(0.95, 0.78, 1.0))

	if potion_button != null:
		potion_button.icon = UIThemeHelper.get_icon("potion", UIThemeHelper.COL_CRIMSON_BRIGHT)
		UIThemeHelper.apply_button_theme(potion_button, "danger")
	if pause_button != null:
		pause_button.icon = UIThemeHelper.get_icon("pause", UIThemeHelper.COL_SILVER)
		UIThemeHelper.apply_button_theme(pause_button, "secondary")
	if btn_interact != null:
		btn_interact.icon = UIThemeHelper.get_icon("interact", UIThemeHelper.COL_GOLD_BRIGHT)
		UIThemeHelper.apply_button_theme(btn_interact, "gold")

	# Pause & confirm buttons
	UIThemeHelper.apply_button_theme(btn_resume, "primary")
	UIThemeHelper.apply_button_theme(btn_settings, "gold")
	UIThemeHelper.apply_button_theme(btn_restart, "secondary")
	UIThemeHelper.apply_button_theme(btn_save, "secondary")
	UIThemeHelper.apply_button_theme(btn_quit_menu, "danger")
	UIThemeHelper.apply_button_theme(btn_confirm_yes, "danger")
	UIThemeHelper.apply_button_theme(btn_confirm_no, "secondary")


func _style_circle_action(btn: Button, icon_name: String, bg: Color, border: Color, icon_col: Color) -> void:
	if btn == null:
		return
	var r := int(btn.custom_minimum_size.x * 0.5)
	btn.icon = UIThemeHelper.get_icon(icon_name, icon_col)
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	btn.add_theme_stylebox_override("normal", UIThemeHelper.make_button_style(bg, border, 2, r, 6, 8))
	btn.add_theme_stylebox_override("hover", UIThemeHelper.make_button_style(bg.lightened(0.14), UIThemeHelper.COL_GOLD_BRIGHT, 2, r, 6, 8))
	btn.add_theme_stylebox_override("pressed", UIThemeHelper.make_button_style(bg.darkened(0.2), UIThemeHelper.COL_GOLD_BRIGHT, 3, r, 6, 8))
	btn.add_theme_stylebox_override("disabled", UIThemeHelper.make_button_style(Color(0.08, 0.085, 0.11, 0.75), Color(0.32, 0.34, 0.40, 0.65), 2, r, 6, 8))


func _connect_buttons() -> void:
	if btn_attack != null:
		btn_attack.pressed.connect(_on_attack_pressed)
	if btn_jump != null:
		btn_jump.pressed.connect(_on_jump_pressed)
	if btn_skill_1 != null:
		btn_skill_1.pressed.connect(func(): _on_skill_pressed(1))
	if btn_skill_2 != null:
		btn_skill_2.pressed.connect(func(): _on_skill_pressed(2))
	if btn_skill_3 != null:
		btn_skill_3.pressed.connect(func(): _on_skill_pressed(3))
	if potion_button != null:
		potion_button.pressed.connect(_on_potion_pressed)
	if pause_button != null:
		pause_button.pressed.connect(_toggle_pause)
	if btn_interact != null:
		btn_interact.pressed.connect(_on_interact_pressed)

	if btn_resume != null:
		btn_resume.pressed.connect(_toggle_pause)
	if btn_settings != null:
		btn_settings.pressed.connect(_on_pause_settings_pressed)
	if btn_restart != null:
		btn_restart.pressed.connect(_on_restart_pressed)
	if btn_save != null:
		btn_save.pressed.connect(_on_save_clicked)
	if btn_quit_menu != null:
		btn_quit_menu.pressed.connect(_on_quit_pressed)

	if btn_confirm_yes != null:
		btn_confirm_yes.pressed.connect(_execute_pending_confirm)
	if btn_confirm_no != null:
		btn_confirm_no.pressed.connect(func():
			if confirm_modal != null:
				confirm_modal.visible = false
		)

	for b in [btn_resume, btn_settings, btn_restart, btn_save, btn_quit_menu, btn_confirm_yes, btn_confirm_no, potion_button, pause_button, btn_interact]:
		UIThemeHelper.attach_button_juice(b)


func _find_and_bind_player() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	if _player != null:
		_player.health_changed.connect(update_health)
		_player.xp_gained.connect(update_xp)
		_player.leveled_up.connect(func(lvl: int): update_level(lvl))
		_player.coins_changed.connect(update_coins)
		if _player.has_signal("combo_step_changed"):
			_player.combo_step_changed.connect(update_combo)
		update_health(_player.current_hp, _player.max_hp)
		update_level(_player.level)
		update_xp(0, _player.current_xp, _player.xp_to_next_level)


func _process(_delta: float) -> void:
	_update_skill_buttons()
	_update_tracker_badge()


func _update_all_hud() -> void:
	if SaveManager != null:
		update_coins(SaveManager.coins)
		update_potions(SaveManager.potion_count)
		update_level(SaveManager.level)
		update_health(SaveManager.current_hp, SaveManager.max_hp)
		update_xp(0, SaveManager.current_xp, SaveManager.xp_to_next)
		_update_weapon_badge()
	_update_skill_buttons()


func _update_inventory_display() -> void:
	if SaveManager != null:
		update_potions(SaveManager.potion_count)
		_update_weapon_badge()
	_update_skill_buttons()


func _update_weapon_badge() -> void:
	if SaveManager == null or weapon_label == null:
		return
	match SaveManager.current_weapon:
		"advanced_sword":
			weapon_label.text = "Royal Blade"
			weapon_label.modulate = UIThemeHelper.COL_GOLD_BRIGHT
			if weapon_icon != null:
				weapon_icon.texture = UIThemeHelper.get_icon("sword", UIThemeHelper.COL_GOLD_BRIGHT)
		"basic_sword":
			weapon_label.text = "Steel Sword"
			weapon_label.modulate = UIThemeHelper.COL_SILVER
			if weapon_icon != null:
				weapon_icon.texture = UIThemeHelper.get_icon("sword", UIThemeHelper.COL_SILVER)
		_:
			weapon_label.text = "Unarmed"
			weapon_label.modulate = UIThemeHelper.COL_TEXT_DIM
			if weapon_icon != null:
				weapon_icon.texture = UIThemeHelper.get_icon("sword", UIThemeHelper.COL_TEXT_DIM)


func _update_restart_visibility() -> void:
	if btn_restart == null:
		return
	var mission_id := GameManager.current_mission_id if GameManager != null else 0
	var cur_path := ""
	if get_tree().current_scene != null:
		cur_path = get_tree().current_scene.scene_file_path
	elif get_parent() != null:
		cur_path = get_parent().scene_file_path
	var is_mission := (mission_id in [1, 2, 3, 4]) or ("mission_" in cur_path) or ("final_boss_arena" in cur_path)
	btn_restart.visible = is_mission


func update_health(current: int, max_val: int) -> void:
	if hp_bar != null:
		hp_bar.max_value = max_val
		hp_bar.value = current
	if hp_label != null:
		hp_label.text = "%d / %d" % [current, max_val]


func update_xp(_gained: int, current: int, needed: int) -> void:
	if xp_bar != null:
		xp_bar.max_value = needed
		xp_bar.value = current


func update_level(lvl: int) -> void:
	if level_label != null:
		level_label.text = "LV.%d" % lvl


func update_coins(amount: int) -> void:
	if coin_label != null:
		coin_label.text = "%d" % amount


func update_potions(count: int) -> void:
	if potion_button != null:
		potion_button.text = " ×%d" % count
		potion_button.disabled = (count <= 0)
		potion_button.modulate = Color.WHITE if count > 0 else Color(0.85, 0.85, 0.88, 0.82)


func update_combo(step: int) -> void:
	if combo_badge == null or combo_label == null:
		return
	if btn_attack != null:
		combo_badge.position = btn_attack.position + Vector2(-18.0, -34.0)

	if step <= 0:
		if _combo_fade_tween != null and _combo_fade_tween.is_valid():
			_combo_fade_tween.kill()
		_combo_fade_tween = create_tween()
		_combo_fade_tween.tween_property(combo_badge, "modulate:a", 0.0, 0.30)
		return

	combo_badge.modulate.a = 1.0
	match step:
		1:
			combo_label.text = "COMBO I"
			combo_label.modulate = Color(0.95, 0.90, 0.72)
		2:
			combo_label.text = "COMBO II"
			combo_label.modulate = UIThemeHelper.COL_GOLD_BRIGHT
		3:
			combo_label.text = "COMBO III"
			combo_label.modulate = Color(1.0, 0.65, 0.25)
		4:
			combo_label.text = "FINISHER!"
			combo_label.modulate = UIThemeHelper.COL_CRIMSON_BRIGHT

	if _combo_fade_tween != null and _combo_fade_tween.is_valid():
		_combo_fade_tween.kill()
	_combo_fade_tween = create_tween()
	_combo_fade_tween.tween_interval(1.0)
	_combo_fade_tween.tween_property(combo_badge, "modulate:a", 0.0, 0.30)


func set_objective(text: String, color: Color = Color(0.97, 0.84, 0.45)) -> void:
	if objective_label != null:
		objective_label.text = text
		objective_label.modulate = color


func show_boss_bar(boss_name: String, current_hp: int, max_hp: int) -> void:
	if boss_container != null:
		boss_container.visible = true
	if boss_label != null:
		boss_label.text = boss_name.to_upper()
	if boss_bar != null:
		boss_bar.max_value = max_hp
		boss_bar.value = current_hp


func update_boss_hp(current_hp: int) -> void:
	if boss_bar != null:
		boss_bar.value = current_hp


func hide_boss_bar() -> void:
	if boss_container != null:
		boss_container.visible = false


func set_interact_prompt(text: String, is_visible: bool) -> void:
	if btn_interact != null:
		btn_interact.visible = is_visible
		if is_visible and text != "":
			btn_interact.text = " " + text


func _update_skill_buttons() -> void:
	if SaveManager == null or _player == null:
		return

	_update_single_skill(btn_skill_1, "fire_attack" in SaveManager.unlocked_skills, _player.skill_1_cooldown, "1", "fire", Color(0.95, 0.55, 0.25))
	_update_single_skill(btn_skill_2, "dash" in SaveManager.unlocked_skills, _player.skill_2_cooldown, "2", "dash", Color(0.40, 0.80, 0.95))
	_update_single_skill(btn_skill_3, "power_strike" in SaveManager.unlocked_skills, _player.skill_3_cooldown, "3", "power", Color(0.80, 0.52, 0.95))


func _update_single_skill(btn: Button, unlocked: bool, cd: float, slot: String, icon_name: String, tint: Color) -> void:
	if btn == null:
		return
	if not unlocked:
		btn.disabled = true
		btn.icon = UIThemeHelper.get_icon("lock", Color(0.65, 0.67, 0.72))
		btn.text = slot
		btn.modulate = Color(0.85, 0.85, 0.90, 0.78)
	elif cd > 0.0:
		btn.disabled = true
		btn.icon = UIThemeHelper.get_icon(icon_name, Color(0.55, 0.57, 0.62))
		btn.text = "%.1fs" % cd
		btn.modulate = Color(0.85, 0.85, 0.90, 0.88)
	else:
		btn.disabled = false
		btn.icon = UIThemeHelper.get_icon(icon_name, tint)
		btn.text = slot
		btn.modulate = Color.WHITE


func _on_attack_pressed() -> void:
	if _player != null:
		_player.perform_attack()
	attack_pressed.emit()


func _on_jump_pressed() -> void:
	if _player != null:
		_player.perform_jump()


func _on_skill_pressed(index: int) -> void:
	if _player != null:
		_player.use_skill(index)
	skill_pressed.emit(index)


func _on_potion_pressed() -> void:
	if _player != null:
		_player.use_potion()
	potion_pressed.emit()


func _on_interact_pressed() -> void:
	if _player != null:
		_player.trigger_interaction()
	interact_pressed.emit()


# ==========================================
# Safe Area & Customizable Control Layout
# ==========================================

func _apply_safe_area() -> void:
	var safe_rect := DisplayServer.get_display_safe_area()
	var vp_size := get_viewport().get_visible_rect().size
	var window_size := DisplayServer.window_get_size()

	var m_left := 20.0
	var m_right := 20.0
	var m_top := 14.0
	var m_bottom := 16.0

	if window_size.x > 0 and window_size.y > 0:
		var sx := vp_size.x / float(window_size.x)
		var sy := vp_size.y / float(window_size.y)
		m_left = maxf(m_left, safe_rect.position.x * sx)
		m_right = maxf(m_right, (window_size.x - (safe_rect.position.x + safe_rect.size.x)) * sx)
		m_top = maxf(m_top, safe_rect.position.y * sy)
		m_bottom = maxf(m_bottom, (window_size.y - (safe_rect.position.y + safe_rect.size.y)) * sy)

	_safe_margins = {"left": m_left, "right": m_right, "top": m_top, "bottom": m_bottom}

	if hud_top_left != null:
		hud_top_left.offset_left = m_left
		hud_top_left.offset_top = m_top
	if top_center != null:
		top_center.offset_top = m_top

	_apply_custom_control_layout()


func _apply_custom_control_layout() -> void:
	if ControlLayoutManager == null or not is_inside_tree():
		return
	var vp_size := get_viewport().get_visible_rect().size
	var controls := {
		"joystick": joystick_base,
		"attack": btn_attack,
		"jump": btn_jump,
		"skill_1": btn_skill_1,
		"skill_2": btn_skill_2,
		"skill_3": btn_skill_3,
		"potion": potion_button,
		"interact": btn_interact,
		"pause": pause_button
	}
	for id in controls:
		var ctrl: Control = controls[id]
		if ctrl != null:
			ControlLayoutManager.apply_control_transform(
				ctrl, id, vp_size,
				_safe_margins["left"], _safe_margins["right"],
				_safe_margins["top"], _safe_margins["bottom"]
			)

	_reset_joystick_visual_only()
	if combo_badge != null and btn_attack != null:
		combo_badge.position = btn_attack.position + Vector2(-18.0, -34.0)
	if _btn_dodge != null and btn_jump != null:
		_btn_dodge.position = btn_jump.position + Vector2(-82.0, 14.0)
	if _btn_bestiary != null and pause_button != null:
		var left_edge := pause_button.position.x
		if potion_button != null and potion_button.position.y < 140.0:
			left_edge = minf(left_edge, potion_button.position.x)
		_btn_bestiary.position = Vector2(left_edge - _btn_bestiary.size.x - 10.0, pause_button.position.y + 4.0)
	if _tracker_badge != null and top_center != null:
		_tracker_badge.position = Vector2((vp_size.x - _tracker_badge.size.x) * 0.5, top_center.position.y + top_center.size.y + 6.0)
	if _reward_toast != null:
		_reward_toast.position = Vector2(vp_size.x - _reward_toast.size.x - _safe_margins["right"], _safe_margins["top"] + 98.0)


# ==========================================
# Multi-Touch Virtual Joystick & Camera Swipe
# ==========================================

func _is_modal_blocking_hud() -> bool:
	if pause_menu != null and pause_menu.visible:
		return true
	if settings_modal != null and settings_modal.visible:
		return true
	if confirm_modal != null and confirm_modal.visible:
		return true
	if _bestiary_modal != null and _bestiary_modal.visible:
		return true
	var tree := get_tree()
	if tree != null:
		for grp in ["beastmaster_dialog", "bestiary_modal", "shop_dialog", "dialogue_box"]:
			for n in tree.get_nodes_in_group(grp):
				if n is CanvasItem and n.visible:
					return true
	return false


func _animate_button_press(btn: Button, is_down: bool) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	var base_sc := _get_control_base_scale(btn)
	var target_sc := base_sc * (0.90 if is_down else 1.0)
	var tween := create_tween()
	if is_down:
		tween.tween_property(btn, "scale", target_sc, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		tween.tween_property(btn, "scale", target_sc, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _get_control_base_scale(ctrl: Control) -> Vector2:
	if ControlLayoutManager == null:
		return Vector2.ONE
	var map := {
		btn_attack: "attack",
		btn_jump: "jump",
		btn_skill_1: "skill_1",
		btn_skill_2: "skill_2",
		btn_skill_3: "skill_3",
		potion_button: "potion",
		btn_interact: "interact",
		pause_button: "pause"
	}
	if map.has(ctrl):
		var sc := float(ControlLayoutManager.get_control_config(map[ctrl]).get("scale", 1.0))
		return Vector2(sc, sc)
	return Vector2.ONE


func _is_touch_on_action_button(pos: Vector2) -> bool:
	var buttons := [btn_attack, btn_jump, _btn_dodge, btn_skill_1, btn_skill_2, btn_skill_3, btn_interact, potion_button, pause_button, _btn_bestiary]
	for btn in buttons:
		if btn != null and btn.is_visible_in_tree() and btn.get_global_rect().has_point(pos):
			return true
	if hud_top_left != null and hud_top_left.get_global_rect().has_point(pos):
		return true
	return false


func _dispatch_button_touch_down(pos: Vector2, touch_id: int) -> bool:
	if _is_modal_blocking_hud():
		return false

	var pairs := [
		[btn_attack, _on_attack_pressed],
		[btn_jump, _on_jump_pressed],
		[_btn_dodge, _on_dodge_pressed],
		[btn_skill_1, func(): _on_skill_pressed(1)],
		[btn_skill_2, func(): _on_skill_pressed(2)],
		[btn_skill_3, func(): _on_skill_pressed(3)],
		[btn_interact, _on_interact_pressed],
		[potion_button, _on_potion_pressed],
		[pause_button, _toggle_pause],
		[_btn_bestiary, func(): open_bestiary("bestiary")]
	]
	for pair in pairs:
		var btn: Button = pair[0]
		var cb: Callable = pair[1]
		if btn != null and btn.is_visible_in_tree() and btn.get_global_rect().has_point(pos):
			_active_button_touches[touch_id] = btn
			_animate_button_press(btn, true)
			cb.call()
			return true

	return false


func _dispatch_button_touch_up(touch_id: int) -> void:
	if touch_id in _active_button_touches:
		var btn: Button = _active_button_touches[touch_id]
		_animate_button_press(btn, false)
		_active_button_touches.erase(touch_id)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		if settings_modal != null and settings_modal.visible:
			return
		if _bestiary_modal != null and _bestiary_modal.visible and _bestiary_modal.has_method("close_modal"):
			_bestiary_modal.close_modal()
			get_viewport().set_input_as_handled()
			return
		var tree := get_tree()
		if tree != null:
			for bm in tree.get_nodes_in_group("beastmaster_dialog"):
				if bm is CanvasItem and bm.visible and bm.has_method("close_dialog"):
					bm.close_dialog()
					get_viewport().set_input_as_handled()
					return
		if confirm_modal != null and confirm_modal.visible:
			confirm_modal.visible = false
			get_viewport().set_input_as_handled()
			return
		_toggle_pause()
		get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_B:
		if _bestiary_modal != null:
			if _bestiary_modal.visible and _bestiary_modal.has_method("close_modal"):
				_bestiary_modal.close_modal()
			elif not _is_modal_blocking_hud():
				open_bestiary("bestiary")
			get_viewport().set_input_as_handled()
			return

	if _is_modal_blocking_hud():
		return

	var sens_mult := SaveManager.settings_camera_sensitivity if SaveManager != null else 1.0
	var cam_sens := mobile_camera_sensitivity * sens_mult

	if event is InputEventScreenTouch:
		if event.pressed:
			if _dispatch_button_touch_down(event.position, event.index):
				return

			var joystick_rect := joystick_base.get_global_rect().grow(42.0) if joystick_base != null else Rect2()
			if joystick_rect.has_point(event.position):
				_is_dragging_joystick = true
				_joystick_touch_id = event.index
				_update_joystick_pos(event.position)
				return
			elif event.position.x < get_viewport().get_visible_rect().size.x * 0.36 and not _is_dragging_joystick and not _is_touch_on_action_button(event.position):
				_is_dragging_joystick = true
				_joystick_touch_id = event.index
				_update_joystick_pos(event.position)
				return

			if not _is_touch_on_action_button(event.position):
				_is_swiping_camera = true
				_camera_touch_id = event.index
		else:
			if event.index == _joystick_touch_id:
				_reset_joystick()
			if event.index == _camera_touch_id:
				_is_swiping_camera = false
				_camera_touch_id = -1
			_dispatch_button_touch_up(event.index)

	elif event is InputEventScreenDrag:
		if event.index == _joystick_touch_id and _is_dragging_joystick:
			_update_joystick_pos(event.position)
		elif event.index == _camera_touch_id and _is_swiping_camera:
			if _player != null and _player.has_method("rotate_camera"):
				_player.rotate_camera(event.relative.x * cam_sens, event.relative.y * cam_sens)

	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _dispatch_button_touch_down(event.position, -99):
				return
			var joystick_rect := joystick_base.get_global_rect().grow(42.0) if joystick_base != null else Rect2()
			if joystick_rect.has_point(event.position):
				_is_dragging_joystick = true
				_joystick_touch_id = -99
				_update_joystick_pos(event.position)
			elif event.position.x > get_viewport().get_visible_rect().size.x * 0.38 and not _is_touch_on_action_button(event.position):
				_is_swiping_camera = true
				_camera_touch_id = -88
		else:
			if _joystick_touch_id == -99:
				_reset_joystick()
			if _camera_touch_id == -88:
				_is_swiping_camera = false
				_camera_touch_id = -1
			_dispatch_button_touch_up(-99)

	elif event is InputEventMouseMotion:
		if _is_dragging_joystick and _joystick_touch_id == -99:
			_update_joystick_pos(event.position)
		elif _is_swiping_camera and _camera_touch_id == -88:
			if _player != null and _player.has_method("rotate_camera"):
				_player.rotate_camera(event.relative.x * cam_sens, event.relative.y * cam_sens)


func _update_joystick_pos(touch_pos: Vector2) -> void:
	if joystick_base == null:
		return
	var base_rect := joystick_base.get_global_rect()
	var base_center := base_rect.get_center()
	var sc := joystick_base.scale.x
	var max_r := BASE_JOYSTICK_RADIUS * maxf(sc, 0.5)

	var offset := touch_pos - base_center
	var dist := offset.length()
	var dir := offset.normalized() if dist > 0.001 else Vector2.ZERO

	if dist > max_r:
		offset = dir * max_r
		dist = max_r

	if joystick_handle != null:
		var local_offset := offset / maxf(sc, 0.5)
		joystick_handle.position = (joystick_base.size * 0.5) + local_offset - (joystick_handle.size * 0.5)

	var normalized_dist := dist / max_r
	if normalized_dist < JOYSTICK_DEADZONE:
		if _player != null:
			_player.set_mobile_move(Vector2.ZERO)
	else:
		var adjusted_mag := (normalized_dist - JOYSTICK_DEADZONE) / (1.0 - JOYSTICK_DEADZONE)
		var move_vec := dir * clampf(adjusted_mag, 0.0, 1.0)
		if _player != null:
			_player.set_mobile_move(move_vec)


func _reset_joystick_visual_only() -> void:
	if joystick_handle != null and joystick_base != null:
		joystick_handle.position = (joystick_base.size * 0.5) - (joystick_handle.size * 0.5)


func _reset_joystick() -> void:
	_is_dragging_joystick = false
	_joystick_touch_id = -1
	_reset_joystick_visual_only()
	if _player != null:
		_player.set_mobile_move(Vector2.ZERO)


# ==========================================
# Pause Menu, Settings & Confirmations
# ==========================================

func _toggle_pause() -> void:
	if confirm_modal != null and confirm_modal.visible:
		confirm_modal.visible = false
	if settings_modal != null and settings_modal.visible:
		settings_modal.close_settings()

	var is_paused := not get_tree().paused
	get_tree().paused = is_paused
	if is_paused:
		_update_restart_visibility()
	if pause_menu != null:
		pause_menu.visible = is_paused
		if is_paused and pause_panel != null:
			pause_panel.modulate.a = 0.0
			pause_panel.scale = Vector2(0.94, 0.94)
			pause_panel.pivot_offset = pause_panel.size * 0.5
			var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(pause_panel, "modulate:a", 1.0, 0.2)
			tw.tween_property(pause_panel, "scale", Vector2.ONE, 0.2)
	if is_paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if pause_status != null:
			pause_status.text = ""
	pause_toggled.emit(is_paused)


func _on_pause_settings_pressed() -> void:
	if pause_menu != null:
		pause_menu.visible = false
	if settings_modal != null:
		settings_modal.open_settings("controls")


func _on_settings_closed() -> void:
	if get_tree().paused and pause_menu != null:
		pause_menu.visible = true
	_apply_custom_control_layout()


func _on_save_clicked() -> void:
	if SaveManager != null:
		SaveManager.save_game()
		if pause_status != null:
			pause_status.text = "Progress Saved"
			pause_status.modulate = Color(0.45, 0.92, 0.55)


func _on_restart_pressed() -> void:
	_pending_confirm_action = "restart"
	if confirm_title != null:
		confirm_title.text = "RESTART MISSION?"
	if confirm_desc != null:
		confirm_desc.text = "Restart the current mission from the beginning?"
	if confirm_modal != null:
		confirm_modal.visible = true


func _on_quit_pressed() -> void:
	_pending_confirm_action = "quit"
	if confirm_title != null:
		confirm_title.text = "RETURN TO TITLE?"
	if confirm_desc != null:
		confirm_desc.text = "Unsaved progress in the current area will be lost."
	if confirm_modal != null:
		confirm_modal.visible = true


func _execute_pending_confirm() -> void:
	if confirm_modal != null:
		confirm_modal.visible = false
	if _pending_confirm_action == "restart":
		_restart_current_mission()
	elif _pending_confirm_action == "quit":
		_on_quit_to_menu()
	_pending_confirm_action = ""


func _restart_current_mission() -> void:
	var scene_path := get_tree().current_scene.scene_file_path if get_tree().current_scene != null else ""
	if scene_path == "":
		return
	if SaveManager != null:
		SaveManager.current_hp = SaveManager.max_hp
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if GameManager != null:
		GameManager.change_scene_safely(scene_path)


func _on_quit_to_menu() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if GameManager != null:
		GameManager.change_scene_safely("res://scenes/ui/main_menu.tscn")


# ==========================================
# Ecosystem Bestiary, Tracker & Reward Toasts
# ==========================================

func _setup_ecosystem_hud_extensions() -> void:
	if BestiaryModalScene != null:
		_bestiary_modal = BestiaryModalScene.instantiate()
		add_child(_bestiary_modal)
		if _bestiary_modal.has_signal("closed"):
			_bestiary_modal.closed.connect(_on_bestiary_closed)
		if _bestiary_modal.has_signal("tracking_changed"):
			_bestiary_modal.tracking_changed.connect(func(_id: String): _update_tracker_badge())

	if hud_root != null:
		_btn_bestiary = Button.new()
		_btn_bestiary.name = "BtnBestiary"
		_btn_bestiary.text = "Bestiary [B]"
		_btn_bestiary.focus_mode = Control.FOCUS_NONE
		_btn_bestiary.custom_minimum_size = Vector2(118, 38)
		_btn_bestiary.size = Vector2(118, 38)
		_btn_bestiary.add_theme_font_size_override("font_size", 12)
		UIThemeHelper.apply_button_theme(_btn_bestiary, "gold")
		UIThemeHelper.attach_button_juice(_btn_bestiary)
		_btn_bestiary.pressed.connect(func(): open_bestiary("bestiary"))
		hud_root.add_child(_btn_bestiary)

		_btn_dodge = Button.new()
		_btn_dodge.name = "BtnDodge"
		_btn_dodge.text = "ROLL"
		_btn_dodge.expand_icon = true
		_btn_dodge.focus_mode = Control.FOCUS_NONE
		_btn_dodge.custom_minimum_size = Vector2(68, 68)
		_btn_dodge.size = Vector2(68, 68)
		_btn_dodge.add_theme_font_size_override("font_size", 11)
		_style_circle_action(_btn_dodge, "dash", Color(0.14, 0.14, 0.20, 0.90), Color(0.75, 0.78, 0.88), Color(0.95, 0.95, 1.0))
		UIThemeHelper.attach_button_juice(_btn_dodge)
		_btn_dodge.pressed.connect(_on_dodge_pressed)
		hud_root.add_child(_btn_dodge)

		_tracker_badge = PanelContainer.new()
		_tracker_badge.name = "TrackerBadge"
		_tracker_badge.visible = false
		_tracker_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tracker_badge.custom_minimum_size = Vector2(360, 26)
		_tracker_badge.size = Vector2(360, 26)
		_tracker_badge.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.06, 0.08, 0.07, 0.88), Color(0.35, 0.85, 0.58), 1, 8, 4))
		var tm := MarginContainer.new()
		tm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tm.add_theme_constant_override("margin_left", 10)
		tm.add_theme_constant_override("margin_right", 10)
		_tracker_badge.add_child(tm)
		_tracker_label = Label.new()
		_tracker_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tracker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tracker_label.add_theme_font_size_override("font_size", 11)
		_tracker_label.add_theme_color_override("font_color", Color(0.65, 0.96, 0.78))
		tm.add_child(_tracker_label)
		hud_root.add_child(_tracker_badge)

		_reward_toast = PanelContainer.new()
		_reward_toast.name = "RewardToast"
		_reward_toast.visible = false
		_reward_toast.modulate.a = 0.0
		_reward_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_reward_toast.custom_minimum_size = Vector2(280, 56)
		_reward_toast.size = Vector2(280, 56)
		_reward_toast.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_OBSIDIAN, UIThemeHelper.COL_GOLD_BRIGHT, 2, 10, 6))
		var hbox := HBoxContainer.new()
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_theme_constant_override("separation", 10)
		_reward_toast.add_child(hbox)
		_toast_accent = ColorRect.new()
		_toast_accent.custom_minimum_size = Vector2(5, 42)
		_toast_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_toast_accent.color = UIThemeHelper.COL_GOLD_BRIGHT
		hbox.add_child(_toast_accent)
		var tv := VBoxContainer.new()
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_theme_constant_override("separation", 1)
		hbox.add_child(tv)
		_toast_title = Label.new()
		_toast_title.add_theme_font_size_override("font_size", 14)
		_toast_title.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD_BRIGHT)
		tv.add_child(_toast_title)
		_toast_sub = Label.new()
		_toast_sub.add_theme_font_size_override("font_size", 11)
		_toast_sub.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_DIM)
		tv.add_child(_toast_sub)
		hud_root.add_child(_reward_toast)

	var pause_vbox := get_node_or_null("PauseMenu/Panel/Margin/VBox") as VBoxContainer
	if pause_vbox != null:
		_btn_pause_bestiary = Button.new()
		_btn_pause_bestiary.name = "BtnPauseBestiary"
		_btn_pause_bestiary.text = "Bestiary & Bag"
		_btn_pause_bestiary.custom_minimum_size = Vector2(0, 44)
		_btn_pause_bestiary.focus_mode = Control.FOCUS_NONE
		_btn_pause_bestiary.add_theme_font_size_override("font_size", 15)
		UIThemeHelper.apply_button_theme(_btn_pause_bestiary, "gold")
		UIThemeHelper.attach_button_juice(_btn_pause_bestiary)
		_btn_pause_bestiary.pressed.connect(func(): open_bestiary("bestiary"))
		pause_vbox.add_child(_btn_pause_bestiary)
		if btn_settings != null:
			pause_vbox.move_child(_btn_pause_bestiary, btn_settings.get_index() + 1)


func open_bestiary(initial_tab: String = "bestiary") -> void:
	if _bestiary_modal == null:
		return
	_bestiary_was_paused = get_tree().paused
	if pause_menu != null and pause_menu.visible:
		pause_menu.visible = false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _bestiary_modal.has_method("open_modal"):
		_bestiary_modal.open_modal(initial_tab)


func _on_bestiary_closed() -> void:
	if _bestiary_was_paused and pause_menu != null:
		pause_menu.visible = true
		get_tree().paused = true
	else:
		get_tree().paused = false
	_bestiary_was_paused = false


func _on_dodge_pressed() -> void:
	if _player != null and _player.has_method("perform_dodge"):
		_player.perform_dodge()


func show_reward_toast(title: String, subtitle: String = "", accent: Color = Color(0.97, 0.84, 0.45)) -> void:
	if _reward_toast == null or _toast_title == null:
		return
	_toast_title.text = title
	_toast_title.add_theme_color_override("font_color", accent)
	if _toast_sub != null:
		_toast_sub.text = subtitle
		_toast_sub.visible = (subtitle != "")
	if _toast_accent != null:
		_toast_accent.color = accent
	var vp := get_viewport()
	if vp != null:
		var vp_size := vp.get_visible_rect().size
		_reward_toast.position = Vector2(vp_size.x - _reward_toast.size.x - _safe_margins["right"], _safe_margins["top"] + 98.0)
	_reward_toast.visible = true
	_reward_toast.modulate.a = 0.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_reward_toast, "modulate:a", 1.0, 0.16)
	_toast_tween.tween_interval(2.4)
	_toast_tween.tween_property(_reward_toast, "modulate:a", 0.0, 0.32)
	_toast_tween.tween_callback(func():
		if _reward_toast != null:
			_reward_toast.visible = false
	)


func _update_tracker_badge() -> void:
	if _tracker_badge == null or _tracker_label == null:
		return
	if SaveManager == null or SaveManager.tracked_species_id == "":
		_tracker_badge.visible = false
		return
	var sid := SaveManager.tracked_species_id
	var sp := CreatureDatabase.get_species(sid)
	if sp.is_empty():
		_tracker_badge.visible = false
		return
	var hint := "Habitat: %s" % str(sp.get("habitat", "Wilderness"))
	if _player != null and is_inside_tree():
		var best_dist := INF
		var best_dir := Vector3.ZERO
		for node in get_tree().get_nodes_in_group("wildlife"):
			if node is CreatureEntity and not node.is_dead and node.species_id == sid:
				var d := _player.global_position.distance_to(node.global_position)
				if d < best_dist:
					best_dist = d
					best_dir = node.global_position - _player.global_position
		if best_dist < INF:
			var cardinal := _vector_to_compass(best_dir)
			hint = "%s — %.0fm %s (%s)" % [str(sp.get("name", sid)), best_dist, cardinal, str(sp.get("habitat", ""))]
		else:
			hint = "%s — Search %s" % [str(sp.get("name", sid)), str(sp.get("habitat", ""))]
	_tracker_label.text = "TRACKING: " + hint
	_tracker_badge.visible = true


func _vector_to_compass(delta: Vector3) -> String:
	var deg := rad_to_deg(atan2(delta.x, -delta.z))
	var dirs := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	var idx := int(round(deg / 45.0)) % 8
	if idx < 0:
		idx += 8
	return dirs[idx]
