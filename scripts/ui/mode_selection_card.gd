class_name ModeSelectionCard
extends PanelContainer

## Reusable Left-Panel Game Mode Card for SwordStrike Game Hub.
## Driven dynamically by a GameModeConfig Dictionary entry. Supports mouse, Android touch,
## keyboard/controller focus navigation, locked state visuals, and smooth selection tweens.

signal selected(mode_id: String)
signal activated(mode_id: String)

@onready var artwork_rect: TextureRect = $ClipRoot/ArtworkRect
@onready var dark_overlay: TextureRect = $ClipRoot/DarkOverlay
@onready var lock_dim: ColorRect = $ClipRoot/LockDim
@onready var accent_bar: ColorRect = $ClipRoot/AccentBar
@onready var glow_overlay: ColorRect = $ClipRoot/GlowOverlay
@onready var title_label: Label = $ClipRoot/ContentMargin/ContentVBox/TopRow/TitleLabel
@onready var status_pill: PanelContainer = $ClipRoot/ContentMargin/ContentVBox/TopRow/StatusPill
@onready var status_label: Label = $ClipRoot/ContentMargin/ContentVBox/TopRow/StatusPill/Margin/StatusLabel
@onready var lock_icon: TextureRect = $ClipRoot/ContentMargin/ContentVBox/BottomRow/LockIcon
@onready var desc_label: Label = $ClipRoot/ContentMargin/ContentVBox/BottomRow/DescLabel
@onready var hit_button: Button = $HitButton

var mode_data: Dictionary = {}
var mode_id: String = ""
var is_locked: bool = false
var is_selected: bool = false

var _accent_col: Color = UIThemeHelper.COL_GOLD
var _glow_col: Color = Color(0.95, 0.35, 0.25, 0.4)
var _anim_tween: Tween = null


func _ready() -> void:
	_setup_gradients()
	if hit_button != null:
		hit_button.pressed.connect(_on_pressed)
		hit_button.mouse_entered.connect(_on_hover_enter)
		hit_button.mouse_exited.connect(_on_hover_exit)
		hit_button.focus_entered.connect(_on_focus_enter)
		hit_button.focus_exited.connect(_on_focus_exit)
		hit_button.gui_input.connect(_on_hit_gui_input)


func configure(data: Dictionary) -> void:
	mode_data = data
	mode_id = str(data.get("id", ""))
	is_locked = bool(data.get("is_locked", false))
	_accent_col = data.get("accent_color", UIThemeHelper.COL_GOLD)
	_glow_col = data.get("glow_color", Color(0.85, 0.4, 0.2, 0.45))

	if artwork_rect != null:
		artwork_rect.texture = ModeArtworkGenerator.get_artwork(str(data.get("artwork_key", "adventure")))
	if title_label != null:
		title_label.text = str(data.get("title", "MODE"))
	if desc_label != null:
		desc_label.text = str(data.get("description", ""))
	if status_label != null:
		status_label.text = str(data.get("badge", "COMING SOON" if is_locked else "AVAILABLE"))

	if lock_icon != null:
		lock_icon.visible = is_locked
		if is_locked:
			lock_icon.texture = UIThemeHelper.get_icon("lock", UIThemeHelper.COL_SILVER)

	if lock_dim != null:
		lock_dim.visible = is_locked

	_apply_visual_state(false)


func set_selected(selected_state: bool, animate: bool = true) -> void:
	is_selected = selected_state
	_apply_visual_state(animate)


func grab_card_focus() -> void:
	if hit_button != null:
		hit_button.grab_focus()


func _setup_gradients() -> void:
	if dark_overlay != null:
		var grad := Gradient.new()
		grad.colors = PackedColorArray([
			Color(0.03, 0.035, 0.05, 0.94),
			Color(0.03, 0.035, 0.05, 0.72),
			Color(0.03, 0.035, 0.05, 0.35)
		])
		grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		var g_tex := GradientTexture2D.new()
		g_tex.gradient = grad
		g_tex.width = 128
		g_tex.height = 16
		g_tex.fill_from = Vector2(0, 0.5)
		g_tex.fill_to = Vector2(1, 0.5)
		dark_overlay.texture = g_tex


func _apply_visual_state(animate: bool) -> void:
	var border_col: Color
	var border_w: int
	var bg_col: Color
	var art_mod: Color
	var accent_alpha: float
	var target_scale := Vector2.ONE
	var glow_alpha := 0.0

	if is_selected:
		border_col = _accent_col if not is_locked else Color(_accent_col.r, _accent_col.g, _accent_col.b, 0.85)
		border_w = 3
		bg_col = Color(0.09, 0.10, 0.13, 0.96)
		art_mod = Color(1.0, 1.0, 1.0, 1.0) if not is_locked else Color(0.62, 0.62, 0.68, 1.0)
		accent_alpha = 1.0
		target_scale = Vector2(1.025, 1.025)
		glow_alpha = 0.22 if not is_locked else 0.10
	else:
		border_col = Color(0.28, 0.30, 0.36, 0.65) if not is_locked else Color(0.20, 0.21, 0.26, 0.45)
		border_w = 1
		bg_col = Color(0.045, 0.05, 0.065, 0.90)
		art_mod = Color(0.54, 0.56, 0.62, 0.92) if not is_locked else Color(0.36, 0.36, 0.42, 0.88)
		accent_alpha = 0.25 if not is_locked else 0.12
		target_scale = Vector2.ONE
		glow_alpha = 0.0

	add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(bg_col, border_col, border_w, 12, 10 if is_selected else 4))

	if status_pill != null:
		var pill_bg := Color(0.10, 0.12, 0.14, 0.9)
		var pill_border := _accent_col if not is_locked else Color(0.45, 0.46, 0.54, 0.7)
		if not is_locked:
			pill_bg = Color(_accent_col.r * 0.22, _accent_col.g * 0.22, _accent_col.b * 0.22, 0.92)
		status_pill.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(pill_bg, pill_border, 1, 6, 0))
	if status_label != null:
		status_label.add_theme_color_override("font_color", _accent_col if not is_locked else UIThemeHelper.COL_SILVER)

	if title_label != null:
		var title_col := Color.WHITE if is_selected and not is_locked else (UIThemeHelper.COL_TEXT_LIGHT if not is_locked else Color(0.68, 0.70, 0.78, 0.9))
		title_label.add_theme_color_override("font_color", title_col)
	if desc_label != null:
		desc_label.add_theme_color_override("font_color", Color(0.84, 0.86, 0.90, 0.95) if is_selected else Color(0.60, 0.62, 0.68, 0.85))

	if accent_bar != null:
		accent_bar.color = Color(_accent_col.r, _accent_col.g, _accent_col.b, accent_alpha)
	if glow_overlay != null:
		glow_overlay.color = Color(_glow_col.r, _glow_col.g, _glow_col.b, glow_alpha)

	pivot_offset = size * 0.5
	if animate and is_inside_tree():
		if _anim_tween != null:
			_anim_tween.kill()
		_anim_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_anim_tween.tween_property(self, "scale", target_scale, 0.14)
		if artwork_rect != null:
			_anim_tween.tween_property(artwork_rect, "modulate", art_mod, 0.16)
	else:
		scale = target_scale
		if artwork_rect != null:
			artwork_rect.modulate = art_mod


func _on_pressed() -> void:
	if SoundManager != null:
		SoundManager.play_ui_click()
	if is_selected and not is_locked:
		activated.emit(mode_id)
	else:
		selected.emit(mode_id)


func _on_hit_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.double_click and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not is_locked:
			activated.emit(mode_id)


func _on_hover_enter() -> void:
	if not is_selected:
		if SoundManager != null:
			SoundManager.play_ui_hover()
		pivot_offset = size * 0.5
		var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "scale", Vector2(1.015, 1.015), 0.10)


func _on_hover_exit() -> void:
	if not is_selected:
		pivot_offset = size * 0.5
		var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "scale", Vector2.ONE, 0.10)


func _on_focus_enter() -> void:
	if not is_selected:
		selected.emit(mode_id)


func _on_focus_exit() -> void:
	pass
