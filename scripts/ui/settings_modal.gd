class_name SettingsModal
extends CanvasLayer

## Shared Tabbed Dark-Fantasy Settings Modal (Audio, Graphics, Gameplay, Controls).
## Reusable across MainMenu and in-game GameUI Pause Menu, with integrated CustomizeControls.

signal closed
signal replay_intro_requested
signal controls_layout_updated

@export var allow_replay_intro: bool = false

@onready var root_control: Control = $Root
@onready var card: PanelContainer = $Root/Card
@onready var header_icon: TextureRect = $Root/Card/Margin/VBox/Header/TitleBox/Icon
@onready var btn_close_x: Button = $Root/Card/Margin/VBox/Header/BtnCloseX

@onready var tab_audio: Button = $Root/Card/Margin/VBox/Tabs/TabAudio
@onready var tab_graphics: Button = $Root/Card/Margin/VBox/Tabs/TabGraphics
@onready var tab_gameplay: Button = $Root/Card/Margin/VBox/Tabs/TabGameplay
@onready var tab_controls: Button = $Root/Card/Margin/VBox/Tabs/TabControls

@onready var page_audio: VBoxContainer = $Root/Card/Margin/VBox/Pages/PageAudio
@onready var page_graphics: VBoxContainer = $Root/Card/Margin/VBox/Pages/PageGraphics
@onready var page_gameplay: VBoxContainer = $Root/Card/Margin/VBox/Pages/PageGameplay
@onready var page_controls: VBoxContainer = $Root/Card/Margin/VBox/Pages/PageControls

@onready var slider_master: HSlider = $Root/Card/Margin/VBox/Pages/PageAudio/MasterRow/Slider
@onready var val_master: Label = $Root/Card/Margin/VBox/Pages/PageAudio/MasterRow/Value
@onready var slider_sfx: HSlider = $Root/Card/Margin/VBox/Pages/PageAudio/SfxRow/Slider
@onready var val_sfx: Label = $Root/Card/Margin/VBox/Pages/PageAudio/SfxRow/Value
@onready var slider_music: HSlider = $Root/Card/Margin/VBox/Pages/PageAudio/MusicRow/Slider
@onready var val_music: Label = $Root/Card/Margin/VBox/Pages/PageAudio/MusicRow/Value

@onready var btn_fps: Button = $Root/Card/Margin/VBox/Pages/PageGraphics/FpsRow/BtnFps
@onready var btn_shadows: Button = $Root/Card/Margin/VBox/Pages/PageGraphics/ShadowsRow/BtnShadows

@onready var slider_cam_sens: HSlider = $Root/Card/Margin/VBox/Pages/PageGameplay/CamSensRow/Slider
@onready var val_cam_sens: Label = $Root/Card/Margin/VBox/Pages/PageGameplay/CamSensRow/Value
@onready var replay_row: HBoxContainer = $Root/Card/Margin/VBox/Pages/PageGameplay/ReplayRow
@onready var btn_replay_intro: Button = $Root/Card/Margin/VBox/Pages/PageGameplay/ReplayRow/BtnReplayIntro

@onready var slider_touch_sens: HSlider = $Root/Card/Margin/VBox/Pages/PageControls/TouchSensRow/Slider
@onready var val_touch_sens: Label = $Root/Card/Margin/VBox/Pages/PageControls/TouchSensRow/Value
@onready var btn_customize_controls: Button = $Root/Card/Margin/VBox/Pages/PageControls/CustomizeRow/BtnCustomizeControls

@onready var btn_save_close: Button = $Root/Card/Margin/VBox/Footer/BtnSaveClose
@onready var status_label: Label = $Root/Card/Margin/VBox/Footer/StatusLabel

var _customize_editor: CustomizeControls = null
var _active_tab: String = "audio"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	visible = false

	_apply_theme()
	_connect_signals()
	_populate_values()
	_switch_tab("audio")


func open_settings(initial_tab: String = "audio") -> void:
	visible = true
	if root_control != null:
		root_control.visible = true
	if replay_row != null:
		replay_row.visible = allow_replay_intro
	_populate_values()
	_switch_tab(initial_tab)

	if card != null:
		card.modulate.a = 0.0
		card.scale = Vector2(0.94, 0.94)
		card.pivot_offset = card.size * 0.5
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "modulate:a", 1.0, 0.22)
		tw.tween_property(card, "scale", Vector2.ONE, 0.22)


func close_settings() -> void:
	if _customize_editor != null and _customize_editor.visible:
		_customize_editor.close_editor()
	if SaveManager != null:
		SaveManager.save_game()
	visible = false
	closed.emit()


func _apply_theme() -> void:
	if card != null:
		card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_OBSIDIAN, UIThemeHelper.COL_GOLD, 2, 16, 18))
	if header_icon != null:
		header_icon.texture = UIThemeHelper.get_icon("settings", UIThemeHelper.COL_GOLD_BRIGHT)
	UIThemeHelper.apply_button_theme(btn_close_x, "ghost")
	UIThemeHelper.apply_button_theme(btn_fps, "secondary")
	UIThemeHelper.apply_button_theme(btn_shadows, "secondary")
	UIThemeHelper.apply_button_theme(btn_replay_intro, "secondary")
	UIThemeHelper.apply_button_theme(btn_customize_controls, "gold")
	UIThemeHelper.apply_button_theme(btn_save_close, "primary")

	for btn in [btn_close_x, btn_fps, btn_shadows, btn_replay_intro, btn_customize_controls, btn_save_close, tab_audio, tab_graphics, tab_gameplay, tab_controls]:
		UIThemeHelper.attach_button_juice(btn)


func _connect_signals() -> void:
	if btn_close_x != null:
		btn_close_x.pressed.connect(close_settings)
	if btn_save_close != null:
		btn_save_close.pressed.connect(close_settings)

	if tab_audio != null:
		tab_audio.pressed.connect(func(): _switch_tab("audio"))
	if tab_graphics != null:
		tab_graphics.pressed.connect(func(): _switch_tab("graphics"))
	if tab_gameplay != null:
		tab_gameplay.pressed.connect(func(): _switch_tab("gameplay"))
	if tab_controls != null:
		tab_controls.pressed.connect(func(): _switch_tab("controls"))

	if slider_master != null:
		slider_master.value_changed.connect(func(v: float):
			if SaveManager != null:
				SaveManager.settings_master_volume = v / 100.0
			if SoundManager != null:
				SoundManager.set_master_volume(v / 100.0)
			if val_master != null:
				val_master.text = "%d%%" % int(v)
		)
	if slider_sfx != null:
		slider_sfx.value_changed.connect(func(v: float):
			if SaveManager != null:
				SaveManager.settings_sfx_volume = v / 100.0
			if SoundManager != null:
				SoundManager.set_sfx_volume(v / 100.0)
			if val_sfx != null:
				val_sfx.text = "%d%%" % int(v)
		)
	if slider_music != null:
		slider_music.value_changed.connect(func(v: float):
			if SaveManager != null:
				SaveManager.settings_music_volume = v / 100.0
			if SoundManager != null:
				SoundManager.set_music_volume(v / 100.0)
			if val_music != null:
				val_music.text = "%d%%" % int(v)
		)
	if btn_fps != null:
		btn_fps.pressed.connect(_toggle_fps)
	if btn_shadows != null:
		btn_shadows.pressed.connect(_toggle_shadows)

	if slider_cam_sens != null:
		slider_cam_sens.value_changed.connect(func(v: float):
			var sens := v / 50.0
			if SaveManager != null:
				SaveManager.settings_camera_sensitivity = sens
			if val_cam_sens != null:
				val_cam_sens.text = "%.1fx" % sens
			if slider_touch_sens != null:
				slider_touch_sens.set_value_no_signal(v)
			if val_touch_sens != null:
				val_touch_sens.text = "%.1fx" % sens
		)
	if slider_touch_sens != null:
		slider_touch_sens.value_changed.connect(func(v: float):
			var sens := v / 50.0
			if SaveManager != null:
				SaveManager.settings_camera_sensitivity = sens
			if val_touch_sens != null:
				val_touch_sens.text = "%.1fx" % sens
			if slider_cam_sens != null:
				slider_cam_sens.set_value_no_signal(v)
			if val_cam_sens != null:
				val_cam_sens.text = "%.1fx" % sens
		)

	if btn_replay_intro != null:
		btn_replay_intro.pressed.connect(func():
			close_settings()
			replay_intro_requested.emit()
		)
	if btn_customize_controls != null:
		btn_customize_controls.pressed.connect(_open_customize_controls)


func _switch_tab(tab_name: String) -> void:
	_active_tab = tab_name
	var pages := {
		"audio": page_audio,
		"graphics": page_graphics,
		"gameplay": page_gameplay,
		"controls": page_controls
	}
	var tabs := {
		"audio": tab_audio,
		"graphics": tab_graphics,
		"gameplay": tab_gameplay,
		"controls": tab_controls
	}
	for k in pages:
		var p: Control = pages[k]
		if p != null:
			p.visible = (k == tab_name)
			if p.visible:
				p.modulate.a = 0.0
				var tw := create_tween()
				tw.tween_property(p, "modulate:a", 1.0, 0.16)
	for k in tabs:
		var t: Button = tabs[k]
		if t != null:
			UIThemeHelper.apply_button_theme(t, "gold" if k == tab_name else "secondary")


func _populate_values() -> void:
	if SaveManager == null:
		return
	if slider_master != null:
		slider_master.set_value_no_signal(SaveManager.settings_master_volume * 100.0)
		if val_master != null:
			val_master.text = "%d%%" % int(round(SaveManager.settings_master_volume * 100.0))
	if slider_sfx != null:
		slider_sfx.set_value_no_signal(SaveManager.settings_sfx_volume * 100.0)
		if val_sfx != null:
			val_sfx.text = "%d%%" % int(round(SaveManager.settings_sfx_volume * 100.0))
	if slider_music != null:
		slider_music.set_value_no_signal(SaveManager.settings_music_volume * 100.0)
		if val_music != null:
			val_music.text = "%d%%" % int(round(SaveManager.settings_music_volume * 100.0))

	var sens := SaveManager.settings_camera_sensitivity
	if slider_cam_sens != null:
		slider_cam_sens.set_value_no_signal(sens * 50.0)
		if val_cam_sens != null:
			val_cam_sens.text = "%.1fx" % sens
	if slider_touch_sens != null:
		slider_touch_sens.set_value_no_signal(sens * 50.0)
		if val_touch_sens != null:
			val_touch_sens.text = "%.1fx" % sens

	_refresh_graphics_labels()


func _toggle_fps() -> void:
	if SaveManager == null:
		return
	SaveManager.settings_target_fps = 30 if SaveManager.settings_target_fps == 60 else 60
	Engine.max_fps = SaveManager.settings_target_fps
	_refresh_graphics_labels()


func _toggle_shadows() -> void:
	if SaveManager == null:
		return
	SaveManager.settings_shadows_enabled = not SaveManager.settings_shadows_enabled
	_apply_shadows_to_active_tree(get_tree().root, SaveManager.settings_shadows_enabled)
	_refresh_graphics_labels()


func _apply_shadows_to_active_tree(node: Node, enabled: bool) -> void:
	if node is DirectionalLight3D:
		(node as DirectionalLight3D).shadow_enabled = enabled
	for child in node.get_children():
		_apply_shadows_to_active_tree(child, enabled)


func _refresh_graphics_labels() -> void:
	if SaveManager == null:
		return
	if btn_fps != null:
		btn_fps.text = "%d FPS" % SaveManager.settings_target_fps
	if btn_shadows != null:
		btn_shadows.text = "ON" if SaveManager.settings_shadows_enabled else "OFF"


func _open_customize_controls() -> void:
	if _customize_editor == null:
		var packed: PackedScene = load("res://scenes/ui/customize_controls.tscn")
		if packed != null:
			_customize_editor = packed.instantiate() as CustomizeControls
			add_child(_customize_editor)
			_customize_editor.layout_saved.connect(func():
				if status_label != null:
					status_label.text = "Control layout saved"
				controls_layout_updated.emit()
			)
			_customize_editor.closed.connect(func():
				if root_control != null:
					root_control.visible = true
			)
	if _customize_editor != null:
		if root_control != null:
			root_control.visible = false
		_customize_editor.open_editor()
