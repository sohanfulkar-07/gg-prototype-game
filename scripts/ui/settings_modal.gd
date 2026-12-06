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

# Extended Mobile Graphics & Battery Controls
var _gfx_scroll: ScrollContainer = null
var _gfx_list: VBoxContainer = null
var _preset_btns: Dictionary = {}
var _slider_res_scale: HSlider = null
var _val_res_scale: Label = null
var _slider_shadow_dist: HSlider = null
var _val_shadow_dist: Label = null
var _slider_view_dist: HSlider = null
var _val_view_dist: Label = null
var _btn_effects_q: Button = null
var _btn_foliage_q: Button = null
var _btn_particles_q: Button = null
var _btn_aa_mode: Button = null
var _btn_tex_q: Button = null
var _btn_ao: Button = null
var _btn_adaptive: Button = null
var _lbl_perf_telemetry: Label = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	visible = false

	_build_extended_graphics_ui()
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
	var cur := SaveManager.settings_target_fps
	SaveManager.settings_target_fps = 45 if cur == 30 else (60 if cur == 45 else 30)
	if PerformanceManager != null:
		PerformanceManager.mark_custom_and_apply()
	else:
		Engine.max_fps = SaveManager.settings_target_fps
	_refresh_graphics_labels()


func _toggle_shadows() -> void:
	if SaveManager == null:
		return
	SaveManager.settings_shadow_quality = (SaveManager.settings_shadow_quality + 1) % 4
	SaveManager.settings_shadows_enabled = SaveManager.settings_shadow_quality > 0
	if PerformanceManager != null:
		PerformanceManager.mark_custom_and_apply()
	else:
		_apply_shadows_to_active_tree(get_tree().root, SaveManager.settings_shadows_enabled)
	_refresh_graphics_labels()


func _build_extended_graphics_ui() -> void:
	if page_graphics == null:
		return
	var fps_row := page_graphics.get_node_or_null("FpsRow")
	var sh_row := page_graphics.get_node_or_null("ShadowsRow")

	_gfx_scroll = ScrollContainer.new()
	_gfx_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_gfx_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page_graphics.add_child(_gfx_scroll)

	_gfx_list = VBoxContainer.new()
	_gfx_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gfx_list.add_theme_constant_override("separation", 10)
	_gfx_scroll.add_child(_gfx_list)

	# 1. Mobile Preset Bar (Battery Saver / Balanced / Performance)
	var p_hdr := Label.new()
	p_hdr.text = "Graphics & Battery Preset"
	p_hdr.add_theme_font_size_override("font_size", 14)
	p_hdr.add_theme_color_override("font_color", Color(0.97, 0.84, 0.45))
	_gfx_list.add_child(p_hdr)

	var p_row := HBoxContainer.new()
	p_row.add_theme_constant_override("separation", 8)
	_gfx_list.add_child(p_row)
	for p_info in [
		{"id": "battery_saver", "label": "BATTERY SAVER"},
		{"id": "balanced", "label": "BALANCED"},
		{"id": "performance", "label": "PERFORMANCE"}
	]:
		var pb := Button.new()
		pb.text = p_info["label"]
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.custom_minimum_size = Vector2(0, 38)
		pb.focus_mode = Control.FOCUS_NONE
		pb.add_theme_font_size_override("font_size", 12)
		var pid: String = p_info["id"]
		pb.pressed.connect(func():
			if PerformanceManager != null:
				PerformanceManager.apply_preset(pid, false)
			_populate_values()
		)
		UIThemeHelper.attach_button_juice(pb)
		p_row.add_child(pb)
		_preset_btns[pid] = pb

	# Re-parent existing FpsRow & ShadowsRow cleanly inside ScrollContainer
	if fps_row != null:
		page_graphics.remove_child(fps_row)
		_gfx_list.add_child(fps_row)
	if sh_row != null:
		page_graphics.remove_child(sh_row)
		_gfx_list.add_child(sh_row)

	# 2. Sliders (Resolution Scale, Shadow Distance, View Distance)
	var res_pair := _add_gfx_slider_row("Resolution Scale", 65.0, 100.0, 5.0, func(v: float):
		if SaveManager != null:
			SaveManager.settings_render_scale = v / 100.0
		if PerformanceManager != null:
			PerformanceManager.mark_custom_and_apply()
		_refresh_graphics_labels()
	)
	_slider_res_scale = res_pair["slider"]
	_val_res_scale = res_pair["val"]

	var sd_pair := _add_gfx_slider_row("Shadow Distance", 45.0, 160.0, 5.0, func(v: float):
		if SaveManager != null:
			SaveManager.settings_shadow_distance = v
		if PerformanceManager != null:
			PerformanceManager.mark_custom_and_apply()
		_refresh_graphics_labels()
	)
	_slider_shadow_dist = sd_pair["slider"]
	_val_shadow_dist = sd_pair["val"]

	var vd_pair := _add_gfx_slider_row("View Distance", 110.0, 260.0, 10.0, func(v: float):
		if SaveManager != null:
			SaveManager.settings_view_distance = v
		if PerformanceManager != null:
			PerformanceManager.mark_custom_and_apply()
		_refresh_graphics_labels()
	)
	_slider_view_dist = vd_pair["slider"]
	_val_view_dist = vd_pair["val"]

	# 3. Toggle Buttons (Effects, Foliage, Particles, Anti-Aliasing, Texture Quality, AO, Adaptive)
	_btn_effects_q = _add_gfx_toggle_row("Effects & Post-Processing", func():
		if SaveManager != null:
			SaveManager.settings_effects_quality = (SaveManager.settings_effects_quality + 1) % 3
			if PerformanceManager != null:
				PerformanceManager.mark_custom_and_apply()
			_refresh_graphics_labels()
	)
	_btn_foliage_q = _add_gfx_toggle_row("Foliage & Grass Density", func():
		if SaveManager != null:
			SaveManager.settings_foliage_density = (SaveManager.settings_foliage_density + 1) % 3
			if PerformanceManager != null:
				PerformanceManager.mark_custom_and_apply()
			_refresh_graphics_labels()
	)
	_btn_particles_q = _add_gfx_toggle_row("Particle Quality", func():
		if SaveManager != null:
			SaveManager.settings_particle_quality = (SaveManager.settings_particle_quality + 1) % 3
			if PerformanceManager != null:
				PerformanceManager.mark_custom_and_apply()
			_refresh_graphics_labels()
	)
	_btn_aa_mode = _add_gfx_toggle_row("Anti-Aliasing (MSAA)", func():
		if SaveManager != null:
			SaveManager.settings_aa_mode = 1 if SaveManager.settings_aa_mode == 0 else 0
			if PerformanceManager != null:
				PerformanceManager.mark_custom_and_apply()
			_refresh_graphics_labels()
	)
	_btn_tex_q = _add_gfx_toggle_row("Texture Quality", func():
		if SaveManager != null:
			SaveManager.settings_texture_quality = (SaveManager.settings_texture_quality + 1) % 3
			if PerformanceManager != null:
				PerformanceManager.mark_custom_and_apply()
			_refresh_graphics_labels()
	)
	_btn_ao = _add_gfx_toggle_row("Ambient Occlusion (SSAO)", func():
		if SaveManager != null:
			SaveManager.settings_ao_enabled = not SaveManager.settings_ao_enabled
			if PerformanceManager != null:
				PerformanceManager.mark_custom_and_apply()
			_refresh_graphics_labels()
	)
	_btn_adaptive = _add_gfx_toggle_row("Adaptive Performance Scaling", func():
		if SaveManager != null:
			SaveManager.settings_adaptive_perf = not SaveManager.settings_adaptive_perf
			if PerformanceManager != null:
				PerformanceManager.apply_all_settings()
			_refresh_graphics_labels()
	)

	_lbl_perf_telemetry = Label.new()
	_lbl_perf_telemetry.add_theme_font_size_override("font_size", 12)
	_lbl_perf_telemetry.add_theme_color_override("font_color", Color(0.65, 0.85, 0.72))
	_gfx_list.add_child(_lbl_perf_telemetry)


func _add_gfx_slider_row(title: String, min_v: float, max_v: float, step_v: float, on_change: Callable) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var lbl := Label.new()
	lbl.text = title
	lbl.custom_minimum_size = Vector2(180, 0)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.92, 0.91, 0.88))
	row.add_child(lbl)

	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.value_changed.connect(on_change)
	row.add_child(sl)

	var val := Label.new()
	val.custom_minimum_size = Vector2(64, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.add_theme_font_size_override("font_size", 13)
	val.add_theme_color_override("font_color", Color(0.97, 0.84, 0.45))
	row.add_child(val)
	_gfx_list.add_child(row)
	return {"slider": sl, "val": val}


func _add_gfx_toggle_row(title: String, on_press: Callable) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var lbl := Label.new()
	lbl.text = title
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.92, 0.91, 0.88))
	row.add_child(lbl)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(160, 38)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 13)
	UIThemeHelper.apply_button_theme(btn, "secondary")
	UIThemeHelper.attach_button_juice(btn)
	btn.pressed.connect(on_press)
	row.add_child(btn)
	_gfx_list.add_child(row)
	return btn


func _apply_shadows_to_active_tree(node: Node, enabled: bool) -> void:
	if node is DirectionalLight3D:
		(node as DirectionalLight3D).shadow_enabled = enabled
	for child in node.get_children():
		_apply_shadows_to_active_tree(child, enabled)


func _refresh_graphics_labels() -> void:
	if SaveManager == null:
		return
	var tier_names := ["LOW", "MEDIUM", "HIGH"]
	var sh_names := ["OFF", "LOW", "MEDIUM", "HIGH"]
	for pid in _preset_btns:
		var pb: Button = _preset_btns[pid]
		UIThemeHelper.apply_button_theme(pb, "gold" if SaveManager.settings_graphics_preset == pid else "secondary")
	if btn_fps != null:
		btn_fps.text = "%d FPS" % SaveManager.settings_target_fps
	if btn_shadows != null:
		btn_shadows.text = sh_names[clampi(SaveManager.settings_shadow_quality, 0, 3)]
	if _slider_res_scale != null:
		_slider_res_scale.set_value_no_signal(round(SaveManager.settings_render_scale * 100.0))
	if _val_res_scale != null:
		_val_res_scale.text = "%d%%" % int(round(SaveManager.settings_render_scale * 100.0))
	if _slider_shadow_dist != null:
		_slider_shadow_dist.set_value_no_signal(SaveManager.settings_shadow_distance)
	if _val_shadow_dist != null:
		_val_shadow_dist.text = "%dm" % int(round(SaveManager.settings_shadow_distance))
	if _slider_view_dist != null:
		_slider_view_dist.set_value_no_signal(SaveManager.settings_view_distance)
	if _val_view_dist != null:
		_val_view_dist.text = "%dm" % int(round(SaveManager.settings_view_distance))
	if _btn_effects_q != null:
		_btn_effects_q.text = tier_names[clampi(SaveManager.settings_effects_quality, 0, 2)]
	if _btn_foliage_q != null:
		_btn_foliage_q.text = tier_names[clampi(SaveManager.settings_foliage_density, 0, 2)]
	if _btn_particles_q != null:
		_btn_particles_q.text = tier_names[clampi(SaveManager.settings_particle_quality, 0, 2)]
	if _btn_aa_mode != null:
		_btn_aa_mode.text = "2x MSAA" if SaveManager.settings_aa_mode >= 1 else "OFF"
	if _btn_tex_q != null:
		_btn_tex_q.text = tier_names[clampi(SaveManager.settings_texture_quality, 0, 2)]
	if _btn_ao != null:
		_btn_ao.text = "ON" if SaveManager.settings_ao_enabled else "OFF"
	if _btn_adaptive != null:
		_btn_adaptive.text = "ON" if SaveManager.settings_adaptive_perf else "OFF"
	if _lbl_perf_telemetry != null and PerformanceManager != null:
		var st: Dictionary = PerformanceManager.get_runtime_stats()
		_lbl_perf_telemetry.text = "Mode: %s  |  Live: %d FPS (%.1fms)  |  Mem: %.1f MB  |  Adaptive Trim: %d" % [
			str(st["preset"]).to_upper(), int(st["fps"]), float(st["frame_ms"]), float(st["static_mem_mb"]), int(st["adaptive_tier"])
		]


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
