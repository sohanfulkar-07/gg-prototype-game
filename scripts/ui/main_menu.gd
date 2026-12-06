class_name MainMenu
extends Control

## SwordStrike Cinematic AAA Game Hub.
## Combines the live 3D Hero showcase (MainMenuEnvironment), expandable 4-mode left selector,
## dynamic Center/Right featured mode showcase, top navigation bar (HOME/MISSIONS/CHARACTERS/INVENTORY/SETTINGS),
## 5-shot opening cinematic, overwrite confirmation, credits, and shared SettingsModal.

const MODE_CARD_SCENE := preload("res://scenes/ui/mode_selection_card.tscn")

@onready var env_3d: MainMenuEnvironment = $SubViewportContainer/SubViewport/MainMenuEnvironment
@onready var hud_layer: Control = $MenuHUD
@onready var vignette_rect: TextureRect = $MenuHUD/LeftVignette

# Top Navigation Bar
@onready var top_nav_bar: PanelContainer = $MenuHUD/TopNavBar
@onready var crest_icon: TextureRect = $MenuHUD/TopNavBar/Margin/HBox/BrandRow/CrestIcon
@onready var profile_badge: Label = $MenuHUD/TopNavBar/Margin/HBox/BrandRow/ProfileBadge
@onready var nav_home: Button = $MenuHUD/TopNavBar/Margin/HBox/NavTabs/NavHome
@onready var nav_missions: Button = $MenuHUD/TopNavBar/Margin/HBox/NavTabs/NavMissions
@onready var nav_characters: Button = $MenuHUD/TopNavBar/Margin/HBox/NavTabs/NavCharacters
@onready var nav_inventory: Button = $MenuHUD/TopNavBar/Margin/HBox/NavTabs/NavInventory
@onready var nav_settings: Button = $MenuHUD/TopNavBar/Margin/HBox/NavTabs/NavSettings
@onready var btn_credits: Button = $MenuHUD/TopNavBar/Margin/HBox/UtilityRow/BtnCredits
@onready var btn_exit: Button = $MenuHUD/TopNavBar/Margin/HBox/UtilityRow/BtnExit

# Left Game Mode Panel & Center Hero Nameplate
@onready var hub_content: Control = $MenuHUD/HubContent
@onready var left_mode_panel: PanelContainer = $MenuHUD/HubContent/LeftModePanel
@onready var mode_card_list: VBoxContainer = $MenuHUD/HubContent/LeftModePanel/Margin/VBox/ModeScroll/ModeCardList
@onready var hero_nameplate: PanelContainer = $MenuHUD/HubContent/HeroNameplate
@onready var footer_label: Label = $MenuHUD/HubContent/LeftModePanel/Margin/VBox/FooterLabel

# Right Featured Mode Showcase
@onready var right_showcase_card: PanelContainer = $MenuHUD/HubContent/RightShowcaseCard
@onready var featured_art_frame: PanelContainer = $MenuHUD/HubContent/RightShowcaseCard/Margin/VBox/FeaturedArtFrame
@onready var featured_art_rect: TextureRect = $MenuHUD/HubContent/RightShowcaseCard/Margin/VBox/FeaturedArtFrame/ArtClip/FeaturedArtRect
@onready var lock_dim_overlay: ColorRect = $MenuHUD/HubContent/RightShowcaseCard/Margin/VBox/FeaturedArtFrame/ArtClip/LockDimOverlay
@onready var featured_lock_icon: TextureRect = $MenuHUD/HubContent/RightShowcaseCard/Margin/VBox/FeaturedArtFrame/ArtClip/OverlayRow/FeaturedLockIcon
@onready var status_badge_label: Label = $MenuHUD/HubContent/RightShowcaseCard/Margin/VBox/FeaturedArtFrame/ArtClip/OverlayRow/StatusBadgeLabel
@onready var mode_title_label: Label = $MenuHUD/HubContent/RightShowcaseCard/Margin/VBox/ModeTitleLabel
@onready var mode_subtitle_label: Label = $MenuHUD/HubContent/RightShowcaseCard/Margin/VBox/ModeSubtitleLabel
@onready var mode_desc_label: Label = $MenuHUD/HubContent/RightShowcaseCard/Margin/VBox/ModeDescLabel
@onready var info_list: VBoxContainer = $MenuHUD/HubContent/RightShowcaseCard/Margin/VBox/InfoList
@onready var dynamic_summary_label: Label = $MenuHUD/HubContent/RightShowcaseCard/Margin/VBox/DynamicSummaryLabel
@onready var action_footer: VBoxContainer = $MenuHUD/HubContent/RightShowcaseCard/Margin/VBox/ActionFooter
@onready var btn_primary_enter: Button = $MenuHUD/HubContent/RightShowcaseCard/Margin/VBox/ActionFooter/BtnPrimaryEnter
@onready var adventure_sub_row: HBoxContainer = $MenuHUD/HubContent/RightShowcaseCard/Margin/VBox/ActionFooter/AdventureSubRow
@onready var btn_new_adventure: Button = $MenuHUD/HubContent/RightShowcaseCard/Margin/VBox/ActionFooter/AdventureSubRow/BtnNewAdventure
@onready var btn_missions_shortcut: Button = $MenuHUD/HubContent/RightShowcaseCard/Margin/VBox/ActionFooter/AdventureSubRow/BtnMissionsShortcut
@onready var locked_notice_box: PanelContainer = $MenuHUD/HubContent/RightShowcaseCard/Margin/VBox/LockedNoticeBox
@onready var lock_badge_icon: TextureRect = $MenuHUD/HubContent/RightShowcaseCard/Margin/VBox/LockedNoticeBox/Margin/HBox/LockBadgeIcon
@onready var lock_headline: Label = $MenuHUD/HubContent/RightShowcaseCard/Margin/VBox/LockedNoticeBox/Margin/HBox/Texts/LockHeadline
@onready var lock_subline: Label = $MenuHUD/HubContent/RightShowcaseCard/Margin/VBox/LockedNoticeBox/Margin/HBox/Texts/LockSubline

# Section Drawer (Missions / Characters / Inventory)
@onready var section_drawer: PanelContainer = $MenuHUD/SectionDrawer
@onready var section_title: Label = $MenuHUD/SectionDrawer/Margin/VBox/HeaderRow/SectionTitle
@onready var btn_back_home: Button = $MenuHUD/SectionDrawer/Margin/VBox/HeaderRow/BtnBackToHome
@onready var drawer_content: VBoxContainer = $MenuHUD/SectionDrawer/Margin/VBox/Scroll/DrawerContent

# Cinematic & Modals
@onready var cinematic_layer: Control = $CinematicOverlay
@onready var black_fade: ColorRect = $CinematicOverlay/BlackFade
@onready var btn_skip: Button = $CinematicOverlay/BtnSkip
@onready var cinematic_title: Control = $CinematicOverlay/CinematicTitle
@onready var cinematic_caption: Label = $CinematicOverlay/CaptionLabel

@onready var confirm_modal: Control = $Modals/ConfirmModal
@onready var confirm_panel: PanelContainer = $Modals/ConfirmModal/Panel
@onready var confirm_desc: Label = $Modals/ConfirmModal/Panel/Margin/VBox/DescLabel
@onready var btn_confirm_new_game: Button = $Modals/ConfirmModal/Panel/Margin/VBox/BtnRow/BtnConfirm
@onready var btn_cancel_new_game: Button = $Modals/ConfirmModal/Panel/Margin/VBox/BtnRow/BtnCancel

@onready var credits_modal: Control = $Modals/CreditsModal
@onready var credits_panel: PanelContainer = $Modals/CreditsModal/Panel
@onready var btn_replay_intro: Button = $Modals/CreditsModal/Panel/Margin/VBox/BtnRow/BtnReplayIntro
@onready var btn_close_credits: Button = $Modals/CreditsModal/Panel/Margin/VBox/BtnRow/BtnCloseCredits

@onready var settings_modal: SettingsModal = $SettingsModal

var _is_cinematic_running: bool = false
var _modes: Array[Dictionary] = []
var _mode_cards: Dictionary = {} # mode_id -> ModeSelectionCard
var _selected_mode_id: String = "adventure"
var _active_nav_tab: String = "home"
var _showcase_tween: Tween = null


func _ready() -> void:
	_apply_dark_fantasy_theme()
	_hide_all_modals()
	_setup_buttons()
	_build_mode_cards()
	_refresh_profile_badge()
	select_mode("adventure", false)
	_switch_nav_tab("home")

	if env_3d != null:
		env_3d.shot_changed.connect(_on_cinematic_shot_changed)
		env_3d.cinematic_completed.connect(_on_cinematic_completed)

	if settings_modal != null:
		settings_modal.allow_replay_intro = true
		settings_modal.replay_intro_requested.connect(play_cinematic_opening)
		settings_modal.closed.connect(func():
			if _active_nav_tab == "settings":
				_switch_nav_tab("home")
		)

	var should_play_intro := SaveManager != null and not SaveManager.has_watched_intro
	if should_play_intro:
		play_cinematic_opening()
	else:
		show_main_menu_immediate()


func _apply_dark_fantasy_theme() -> void:
	if vignette_rect != null:
		var grad := Gradient.new()
		grad.colors = PackedColorArray([
			Color(0.02, 0.024, 0.035, 0.72),
			Color(0.02, 0.024, 0.035, 0.14),
			Color(0.02, 0.024, 0.035, 0.72)
		])
		grad.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
		var g_tex := GradientTexture2D.new()
		g_tex.gradient = grad
		g_tex.width = 256
		g_tex.height = 16
		g_tex.fill_from = Vector2(0, 0.5)
		g_tex.fill_to = Vector2(1, 0.5)
		vignette_rect.texture = g_tex

	if top_nav_bar != null:
		top_nav_bar.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.04, 0.044, 0.06, 0.94), Color(0.84, 0.67, 0.29, 0.55), 1, 0, 10))
	if left_mode_panel != null:
		left_mode_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.045, 0.05, 0.07, 0.86), UIThemeHelper.COL_MUTED_BORDER, 2, 14, 14))
	if right_showcase_card != null:
		right_showcase_card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.048, 0.052, 0.072, 0.88), UIThemeHelper.COL_GOLD, 2, 14, 14))
	if hero_nameplate != null:
		hero_nameplate.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.04, 0.044, 0.06, 0.78), Color(0.84, 0.67, 0.29, 0.55), 1, 10, 6))
	if section_drawer != null:
		section_drawer.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_OBSIDIAN, UIThemeHelper.COL_GOLD, 2, 14, 18))
	if confirm_panel != null:
		confirm_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_OBSIDIAN, UIThemeHelper.COL_CRIMSON_BRIGHT, 2, 14, 18))
	if credits_panel != null:
		credits_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_OBSIDIAN, UIThemeHelper.COL_GOLD, 2, 14, 18))

	if crest_icon != null:
		crest_icon.texture = UIThemeHelper.get_icon("crest", UIThemeHelper.COL_GOLD_BRIGHT)
	if lock_badge_icon != null:
		lock_badge_icon.texture = UIThemeHelper.get_icon("lock", UIThemeHelper.COL_SILVER)
	if featured_lock_icon != null:
		featured_lock_icon.texture = UIThemeHelper.get_icon("lock", UIThemeHelper.COL_SILVER)

	if nav_home != null:
		nav_home.icon = UIThemeHelper.get_icon("home", UIThemeHelper.COL_GOLD_BRIGHT)
	if nav_missions != null:
		nav_missions.icon = UIThemeHelper.get_icon("map", UIThemeHelper.COL_SILVER)
	if nav_characters != null:
		nav_characters.icon = UIThemeHelper.get_icon("hero", UIThemeHelper.COL_SILVER)
	if nav_inventory != null:
		nav_inventory.icon = UIThemeHelper.get_icon("bag", UIThemeHelper.COL_SILVER)
	if nav_settings != null:
		nav_settings.icon = UIThemeHelper.get_icon("settings", UIThemeHelper.COL_SILVER)

	if btn_credits != null:
		btn_credits.icon = UIThemeHelper.get_icon("credits", UIThemeHelper.COL_SILVER)
		UIThemeHelper.apply_button_theme(btn_credits, "ghost")
	if btn_exit != null:
		btn_exit.icon = UIThemeHelper.get_icon("exit", UIThemeHelper.COL_CRIMSON_BRIGHT)
		UIThemeHelper.apply_button_theme(btn_exit, "ghost")

	if btn_new_adventure != null:
		btn_new_adventure.icon = UIThemeHelper.get_icon("sword", UIThemeHelper.COL_GOLD_BRIGHT)
		UIThemeHelper.apply_button_theme(btn_new_adventure, "gold")
	if btn_missions_shortcut != null:
		btn_missions_shortcut.icon = UIThemeHelper.get_icon("map", UIThemeHelper.COL_SILVER)
		UIThemeHelper.apply_button_theme(btn_missions_shortcut, "secondary")
	if btn_back_home != null:
		btn_back_home.icon = UIThemeHelper.get_icon("back", UIThemeHelper.COL_GOLD_BRIGHT)
		UIThemeHelper.apply_button_theme(btn_back_home, "secondary")

	UIThemeHelper.apply_button_theme(btn_skip, "ghost")
	UIThemeHelper.apply_button_theme(btn_confirm_new_game, "danger")
	UIThemeHelper.apply_button_theme(btn_cancel_new_game, "secondary")
	UIThemeHelper.apply_button_theme(btn_replay_intro, "gold")
	UIThemeHelper.apply_button_theme(btn_close_credits, "secondary")

	if footer_label != null and SaveManager != null:
		footer_label.text = "v%s • %s • Godot 4.7.2" % [SaveManager.GAME_VERSION, SaveManager.GAME_NAME]


func _setup_buttons() -> void:
	if nav_home != null:
		nav_home.pressed.connect(func(): _switch_nav_tab("home"))
	if nav_missions != null:
		nav_missions.pressed.connect(func(): _switch_nav_tab("missions"))
	if nav_characters != null:
		nav_characters.pressed.connect(func(): _switch_nav_tab("characters"))
	if nav_inventory != null:
		nav_inventory.pressed.connect(func(): _switch_nav_tab("inventory"))
	if nav_settings != null:
		nav_settings.pressed.connect(_on_settings_pressed)

	if btn_primary_enter != null:
		btn_primary_enter.pressed.connect(_on_primary_enter_pressed)
	if btn_new_adventure != null:
		btn_new_adventure.pressed.connect(_on_new_game_pressed)
	if btn_missions_shortcut != null:
		btn_missions_shortcut.pressed.connect(func(): _switch_nav_tab("missions"))
	if btn_back_home != null:
		btn_back_home.pressed.connect(func(): _switch_nav_tab("home"))

	if btn_credits != null:
		btn_credits.pressed.connect(_on_credits_pressed)
	if btn_exit != null:
		btn_exit.pressed.connect(_on_exit_pressed)
	if btn_skip != null:
		btn_skip.pressed.connect(skip_cinematic)
	if btn_confirm_new_game != null:
		btn_confirm_new_game.pressed.connect(_execute_new_game)
	if btn_cancel_new_game != null:
		btn_cancel_new_game.pressed.connect(_hide_all_modals)
	if btn_close_credits != null:
		btn_close_credits.pressed.connect(_hide_all_modals)
	if btn_replay_intro != null:
		btn_replay_intro.pressed.connect(func():
			_hide_all_modals()
			play_cinematic_opening()
		)

	for b in [
		nav_home, nav_missions, nav_characters, nav_inventory, nav_settings,
		btn_credits, btn_exit, btn_primary_enter, btn_new_adventure, btn_missions_shortcut,
		btn_back_home, btn_skip, btn_confirm_new_game, btn_cancel_new_game, btn_replay_intro, btn_close_credits
	]:
		UIThemeHelper.attach_button_juice(b)


# ==========================================
# Expandable Left Mode Panel & Center/Right Showcase
# ==========================================

func _build_mode_cards() -> void:
	if mode_card_list == null:
		return
	for child in mode_card_list.get_children():
		child.queue_free()
	_mode_cards.clear()

	_modes = GameModeConfig.get_registered_modes()
	for mode_data in _modes:
		var card := MODE_CARD_SCENE.instantiate() as ModeSelectionCard
		mode_card_list.add_child(card)
		card.configure(mode_data)
		card.selected.connect(_on_mode_card_selected)
		card.activated.connect(_on_mode_card_activated)
		_mode_cards[str(mode_data.get("id", ""))] = card


func _on_mode_card_selected(mode_id: String) -> void:
	select_mode(mode_id, true)


func _on_mode_card_activated(mode_id: String) -> void:
	select_mode(mode_id, true)
	var mode_data := GameModeConfig.get_mode_by_id(mode_id)
	if mode_data.is_empty() or bool(mode_data.get("is_locked", false)):
		return
	_launch_mode(mode_data)


func select_mode(mode_id: String, animate: bool = true) -> void:
	var mode_data := GameModeConfig.get_mode_by_id(mode_id)
	if mode_data.is_empty():
		return
	_selected_mode_id = mode_id

	for id_key in _mode_cards:
		var card: ModeSelectionCard = _mode_cards[id_key]
		if card != null:
			card.set_selected(id_key == mode_id, animate)

	_update_showcase_panel(mode_data, animate)
	if env_3d != null:
		env_3d.set_mode_atmosphere(mode_id)


func _update_showcase_panel(mode_data: Dictionary, animate: bool) -> void:
	var is_locked := bool(mode_data.get("is_locked", false))
	var accent: Color = mode_data.get("accent_color", UIThemeHelper.COL_GOLD)

	if right_showcase_card != null:
		right_showcase_card.add_theme_stylebox_override(
			"panel",
			UIThemeHelper.make_panel_style(Color(0.048, 0.052, 0.072, 0.88), accent if not is_locked else UIThemeHelper.COL_MUTED_BORDER, 2, 14, 14)
		)
	if featured_art_frame != null:
		featured_art_frame.add_theme_stylebox_override(
			"panel",
			UIThemeHelper.make_panel_style(Color(0.02, 0.025, 0.035, 1.0), accent if not is_locked else UIThemeHelper.COL_MUTED_BORDER, 2, 10, 8)
		)

	if featured_art_rect != null:
		featured_art_rect.texture = ModeArtworkGenerator.get_artwork(str(mode_data.get("artwork_key", "adventure")))
		featured_art_rect.modulate = Color(0.65, 0.65, 0.72, 1.0) if is_locked else Color.WHITE

	if lock_dim_overlay != null:
		lock_dim_overlay.visible = is_locked
	if featured_lock_icon != null:
		featured_lock_icon.visible = is_locked

	if status_badge_label != null:
		status_badge_label.text = str(mode_data.get("status_label", ""))
		status_badge_label.add_theme_color_override("font_color", accent if not is_locked else UIThemeHelper.COL_SILVER)

	if mode_title_label != null:
		mode_title_label.text = str(mode_data.get("title", "MODE"))
	if mode_subtitle_label != null:
		mode_subtitle_label.text = str(mode_data.get("subtitle", ""))
		mode_subtitle_label.add_theme_color_override("font_color", accent)
	if mode_desc_label != null:
		mode_desc_label.text = str(mode_data.get("long_description", mode_data.get("description", "")))

	# Mode highlight bullets
	if info_list != null:
		for child in info_list.get_children():
			child.queue_free()
		var highlights: Array = mode_data.get("highlights", [])
		for line in highlights:
			var lbl := Label.new()
			lbl.text = "• " + str(line)
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.add_theme_font_size_override("font_size", 12)
			lbl.add_theme_color_override("font_color", Color(0.82, 0.84, 0.88, 0.92) if not is_locked else Color(0.62, 0.64, 0.72, 0.9))
			info_list.add_child(lbl)

	# Contextual save / status line & buttons
	var mode_id := str(mode_data.get("id", ""))
	if is_locked:
		if action_footer != null:
			action_footer.visible = false
		if locked_notice_box != null:
			locked_notice_box.visible = true
			locked_notice_box.add_theme_stylebox_override(
				"panel",
				UIThemeHelper.make_panel_style(Color(0.06, 0.065, 0.09, 0.92), Color(0.45, 0.48, 0.56, 0.75), 1, 10, 6)
			)
		if lock_headline != null:
			lock_headline.text = "COMING SOON • LOCKED"
		if lock_subline != null:
			lock_subline.text = "%s — Gameplay entry is sealed until future release." % str(mode_data.get("description", "NEW GAME MODE IN DEVELOPMENT"))
		if dynamic_summary_label != null:
			dynamic_summary_label.text = "Status: LOCKED • Can be activated cleanly in GameModeConfig"
			dynamic_summary_label.add_theme_color_override("font_color", Color(0.68, 0.70, 0.78, 0.92))
	else:
		if locked_notice_box != null:
			locked_notice_box.visible = false
		if action_footer != null:
			action_footer.visible = true
		if btn_primary_enter != null:
			btn_primary_enter.visible = true
			btn_primary_enter.disabled = false
			btn_primary_enter.text = "  " + str(mode_data.get("cta_label", "PLAY"))
			if mode_id == "zombie":
				btn_primary_enter.icon = UIThemeHelper.get_icon("skull", Color(0.85, 1.0, 0.88))
				btn_primary_enter.add_theme_stylebox_override("normal", UIThemeHelper.make_button_style(Color(0.10, 0.34, 0.20, 0.96), Color(0.32, 0.88, 0.50), 2, 10))
				btn_primary_enter.add_theme_stylebox_override("hover", UIThemeHelper.make_button_style(Color(0.14, 0.46, 0.28, 1.0), Color(0.48, 0.98, 0.65), 2, 10))
				btn_primary_enter.add_theme_stylebox_override("pressed", UIThemeHelper.make_button_style(Color(0.07, 0.24, 0.14, 1.0), Color(0.32, 0.88, 0.50), 2, 10))
				btn_primary_enter.add_theme_color_override("font_color", Color(0.92, 1.0, 0.94))
			else:
				btn_primary_enter.icon = UIThemeHelper.get_icon("play", UIThemeHelper.COL_GOLD_BRIGHT)
				UIThemeHelper.apply_button_theme(btn_primary_enter, "primary")

		if mode_id == "adventure":
			var has_save := SaveManager != null and SaveManager.has_save_file()
			var lv: int = SaveManager.level if SaveManager != null else 1
			var coins: int = SaveManager.coins if SaveManager != null else 10
			var cleared: int = SaveManager.completed_missions.size() if SaveManager != null else 0
			if dynamic_summary_label != null:
				if has_save:
					dynamic_summary_label.text = "Active Save: Lv.%d Champion • %d Gold • Missions Cleared: %d/4" % [lv, coins, cleared]
				else:
					dynamic_summary_label.text = "New Campaign Ready • Explore Town, Equip Blades & Conquer Valenor"
				dynamic_summary_label.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD_BRIGHT)
			if adventure_sub_row != null:
				adventure_sub_row.visible = true
			if btn_new_adventure != null:
				btn_new_adventure.visible = has_save
		else:
			if dynamic_summary_label != null:
				dynamic_summary_label.text = "Standalone Landing Preview Active • Separate from Adventure Progression"
				dynamic_summary_label.add_theme_color_override("font_color", Color(0.45, 0.94, 0.62, 1.0))
			if adventure_sub_row != null:
				adventure_sub_row.visible = false

	if animate and is_inside_tree() and featured_art_rect != null:
		if _showcase_tween != null:
			_showcase_tween.kill()
		featured_art_rect.modulate.a = 0.25
		_showcase_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_showcase_tween.tween_property(featured_art_rect, "modulate:a", 1.0, 0.22)


func _on_primary_enter_pressed() -> void:
	var mode_data := GameModeConfig.get_mode_by_id(_selected_mode_id)
	if mode_data.is_empty() or bool(mode_data.get("is_locked", false)):
		if SoundManager != null:
			SoundManager.play_ui_cancel()
		return
	_launch_mode(mode_data)


func _launch_mode(mode_data: Dictionary) -> void:
	if bool(mode_data.get("is_locked", false)):
		return
	var action_type := str(mode_data.get("action_type", ""))
	if action_type == "adventure":
		if SaveManager != null and SaveManager.has_save_file():
			_on_continue_pressed()
		else:
			_execute_new_game()
	elif action_type == "scene":
		var dest := str(mode_data.get("scene_destination", ""))
		if dest != "" and ResourceLoader.exists(dest):
			if SoundManager != null:
				SoundManager.play_ui_confirm()
				SoundManager.stop_cinematic_music()
			_fade_screen_out_and_execute(func():
				GameManager.change_scene_safely(dest)
			)


# ==========================================
# Top Navigation Bar (HOME / MISSIONS / CHARACTERS / INVENTORY / SETTINGS)
# ==========================================

func _switch_nav_tab(tab_name: String) -> void:
	_active_nav_tab = tab_name
	if SoundManager != null and is_inside_tree():
		SoundManager.play_ui_click()

	var nav_map := {
		"home": nav_home,
		"missions": nav_missions,
		"characters": nav_characters,
		"inventory": nav_inventory,
		"settings": nav_settings
	}
	for k in nav_map:
		var btn: Button = nav_map[k]
		if btn != null:
			UIThemeHelper.apply_button_theme(btn, "gold" if k == tab_name else "ghost")

	if env_3d != null:
		env_3d.set_hub_focus(tab_name)
	if hero_nameplate != null:
		hero_nameplate.visible = (tab_name == "home")

	if tab_name == "home":
		if section_drawer != null:
			section_drawer.visible = false
		if left_mode_panel != null:
			left_mode_panel.visible = true
		if right_showcase_card != null:
			right_showcase_card.visible = true
		return

	if tab_name == "missions":
		_populate_missions_drawer()
	elif tab_name == "characters":
		_populate_characters_drawer()
	elif tab_name == "inventory":
		_populate_inventory_drawer()


func _populate_missions_drawer() -> void:
	if left_mode_panel != null:
		left_mode_panel.visible = false
	if right_showcase_card != null:
		right_showcase_card.visible = true
	if section_drawer != null:
		section_drawer.visible = true
	if section_title != null:
		section_title.text = "ADVENTURE MISSIONS"
	_clear_drawer_content()

	var missions := [
		{"id": 1, "name": "Mission 1: Corrupted Forest", "scene": "res://scenes/levels/mission_1_forest.tscn", "reward": 12, "desc": "Track dark corruption through the timber trails."},
		{"id": 2, "name": "Mission 2: Ancient Ruins", "scene": "res://scenes/levels/mission_2_ruins.tscn", "reward": 25, "desc": "Brave weathered stone arches and elite wardens."},
		{"id": 3, "name": "Mission 3: Deep Dungeon", "scene": "res://scenes/levels/mission_3_dungeon.tscn", "reward": 45, "desc": "Descend beneath Valenor toward the Dark Lord's seat."},
		{"id": 4, "name": "Mission 4: Final Boss Arena", "scene": "res://scenes/bosses/final_boss_arena.tscn", "reward": 75, "desc": "Confront the Dark Champion and save your brother."}
	]

	for m in missions:
		var m_id: int = m["id"]
		var unlocked: bool = GameManager != null and GameManager.is_mission_unlocked(m_id)
		var completed: bool = SaveManager != null and (m_id in SaveManager.completed_missions)

		var row_card := PanelContainer.new()
		var border := UIThemeHelper.COL_GOLD if unlocked else UIThemeHelper.COL_MUTED_BORDER
		row_card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_CHARCOAL, border, 1, 10, 4))

		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 14)
		margin.add_theme_constant_override("margin_right", 14)
		margin.add_theme_constant_override("margin_top", 10)
		margin.add_theme_constant_override("margin_bottom", 10)
		row_card.add_child(margin)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		margin.add_child(hbox)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(info)

		var title := Label.new()
		title.text = m["name"] + ("  [CLEARED]" if completed else "")
		title.add_theme_font_size_override("font_size", 15)
		title.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD_BRIGHT if unlocked else Color(0.58, 0.6, 0.66))
		info.add_child(title)

		var sub := Label.new()
		sub.text = "%s • Reward: %dG" % [m["desc"], m["reward"]]
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub.add_theme_font_size_override("font_size", 12)
		sub.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_DIM)
		info.add_child(sub)

		var act_btn := Button.new()
		act_btn.custom_minimum_size = Vector2(118, 42)
		if unlocked:
			act_btn.text = "DEPLOY"
			act_btn.icon = UIThemeHelper.get_icon("play", UIThemeHelper.COL_GOLD_BRIGHT)
			UIThemeHelper.apply_button_theme(act_btn, "primary")
			UIThemeHelper.attach_button_juice(act_btn)
			var dest_scene: String = m["scene"]
			act_btn.pressed.connect(func():
				if SoundManager != null:
					SoundManager.play_ui_confirm()
					SoundManager.stop_cinematic_music()
				_fade_screen_out_and_execute(func():
					GameManager.current_mission_id = m_id
					GameManager.change_scene_safely(dest_scene)
				)
			)
		else:
			act_btn.text = "LOCKED"
			act_btn.icon = UIThemeHelper.get_icon("lock", UIThemeHelper.COL_SILVER)
			act_btn.disabled = true
			UIThemeHelper.apply_button_theme(act_btn, "secondary")
		hbox.add_child(act_btn)

		drawer_content.add_child(row_card)


func _populate_characters_drawer() -> void:
	if left_mode_panel != null:
		left_mode_panel.visible = false
	if right_showcase_card != null:
		right_showcase_card.visible = false
	if section_drawer != null:
		section_drawer.visible = true
	if section_title != null:
		section_title.text = "HERO & REALM ROSTER"
	_clear_drawer_content()

	var lv: int = SaveManager.level if SaveManager != null else 1
	var hp: int = SaveManager.max_hp if SaveManager != null else 100
	var weapon_id: String = SaveManager.current_weapon if SaveManager != null else "none"
	var dmg: int = (GameManager.WEAPON_DAMAGE.get(weapon_id, 3) if GameManager != null else 15) + (lv - 1) * 2
	var skills_count: int = SaveManager.unlocked_skills.size() if SaveManager != null else 0

	var hero_card := PanelContainer.new()
	hero_card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_CHARCOAL, UIThemeHelper.COL_GOLD, 2, 12, 8))
	var rt := RichTextLabel.new()
	rt.fit_content = true
	rt.bbcode_enabled = true
	rt.text = "[color=#f7d673][b]VALENOR CHAMPION (PLAYER HERO)[/b][/color]\n[color=#e5e5ea]Level: %d   •   Max HP: %d   •   Attack Power: %d\nEquipped Weapon: %s\nMastered Combat Skills: %d / 3[/color]" % [
		lv, hp, dmg, weapon_id.replace("_", " ").capitalize(), skills_count
	]
	var hm := MarginContainer.new()
	hm.add_theme_constant_override("margin_left", 14)
	hm.add_theme_constant_override("margin_right", 14)
	hm.add_theme_constant_override("margin_top", 12)
	hm.add_theme_constant_override("margin_bottom", 12)
	hm.add_child(rt)
	hero_card.add_child(hm)
	drawer_content.add_child(hero_card)

	for ally in [
		{"name": "Town Elder", "role": "Valenor Lorekeeper & Arcane Mentor (Town Hub)"},
		{"name": "Town Guard", "role": "Sentinel Defender at the Northern Gate (Town Hub)"},
		{"name": "Villager", "role": "Merchant Townsfolk & Realm Citizen (Town Hub)"},
		{"name": "The Beastmaster", "role": "Open-World Hunter, Gear Crafter & Material Buyer (North Outpost)"},
		{"name": "King, Princess & Brother", "role": "Royal Court & Missing Older Brother (Campaign Story)"}
	]:
		var c := PanelContainer.new()
		c.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.07, 0.075, 0.10, 0.9), UIThemeHelper.COL_MUTED_BORDER, 1, 10, 2))
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 14)
		m.add_theme_constant_override("margin_right", 14)
		m.add_theme_constant_override("margin_top", 10)
		m.add_theme_constant_override("margin_bottom", 10)
		var l := Label.new()
		l.text = "%s\n%s" % [ally["name"], ally["role"]]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_LIGHT)
		m.add_child(l)
		c.add_child(m)
		drawer_content.add_child(c)


func _populate_inventory_drawer() -> void:
	if left_mode_panel != null:
		left_mode_panel.visible = false
	if right_showcase_card != null:
		right_showcase_card.visible = true
	if section_drawer != null:
		section_drawer.visible = true
	if section_title != null:
		section_title.text = "HERO INVENTORY & ARMORY"
	_clear_drawer_content()

	if SaveManager == null:
		return

	# Weapons section
	var weapons := [
		{"id": "basic_sword", "name": "Steel Adventurer Sword", "dmg": 15},
		{"id": "advanced_sword", "name": "Golden Royal Blade", "dmg": 25}
	]
	for w in weapons:
		var w_id: String = w["id"]
		var owned: bool = w_id in SaveManager.owned_weapons
		var equipped: bool = SaveManager.current_weapon == w_id

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_CHARCOAL, UIThemeHelper.COL_GOLD if equipped else UIThemeHelper.COL_MUTED_BORDER, 2 if equipped else 1, 10, 4))
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 14)
		m.add_theme_constant_override("margin_right", 14)
		m.add_theme_constant_override("margin_top", 10)
		m.add_theme_constant_override("margin_bottom", 10)
		card.add_child(m)

		var row := HBoxContainer.new()
		m.add_child(row)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s (%d DMG)\nStatus: %s" % [w["name"], w["dmg"], "EQUIPPED" if equipped else ("OWNED" if owned else "AVAILABLE IN TOWN SHOP")]
		lbl.add_theme_font_size_override("font_size", 13)
		row.add_child(lbl)

		var eq_btn := Button.new()
		eq_btn.custom_minimum_size = Vector2(110, 38)
		if equipped:
			eq_btn.text = "EQUIPPED"
			eq_btn.disabled = true
			UIThemeHelper.apply_button_theme(eq_btn, "gold")
		elif owned:
			eq_btn.text = "EQUIP"
			UIThemeHelper.apply_button_theme(eq_btn, "primary")
			UIThemeHelper.attach_button_juice(eq_btn)
			eq_btn.pressed.connect(func():
				SaveManager.current_weapon = w_id
				SaveManager.save_game()
				if env_3d != null:
					env_3d.refresh_hero_weapon()
				_populate_inventory_drawer()
			)
		else:
			eq_btn.text = "LOCKED"
			eq_btn.disabled = true
			UIThemeHelper.apply_button_theme(eq_btn, "secondary")
		row.add_child(eq_btn)
		drawer_content.add_child(card)

	# Skills & Supplies Summary
	var skills_txt := ", ".join(SaveManager.unlocked_skills) if not SaveManager.unlocked_skills.is_empty() else "None unlocked yet (Visit Skill Scroll Shop in Town)"
	var sup := PanelContainer.new()
	sup.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.07, 0.08, 0.10, 0.92), UIThemeHelper.COL_MUTED_BORDER, 1, 10, 2))
	var sm := MarginContainer.new()
	sm.add_theme_constant_override("margin_left", 14)
	sm.add_theme_constant_override("margin_right", 14)
	sm.add_theme_constant_override("margin_top", 12)
	sm.add_theme_constant_override("margin_bottom", 12)
	var total_mats := 0
	for qty in SaveManager.materials.values():
		total_mats += int(qty)
	var sl := Label.new()
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sl.text = "Gold Balance: %d Coins\nHealing Potions: %d\nUnlocked Skills: %s\nEquipped Armor: %s   •   Boots: %s   •   Charm: %s\nHunting Materials: %d unique (%d total)" % [
		SaveManager.coins, SaveManager.potion_count, skills_txt,
		str(CreatureDatabase.get_recipe(SaveManager.equipped_armor).get("name", "None")),
		str(CreatureDatabase.get_recipe(SaveManager.equipped_boots).get("name", "None")),
		str(CreatureDatabase.get_recipe(SaveManager.equipped_accessory).get("name", "None")),
		SaveManager.materials.size(),
		total_mats
	]
	sl.add_theme_font_size_override("font_size", 13)
	sm.add_child(sl)
	sup.add_child(sm)
	drawer_content.add_child(sup)

	var best_btn := Button.new()
	best_btn.text = "OPEN CREATURE BESTIARY & MATERIAL BAG"
	best_btn.custom_minimum_size = Vector2(0, 44)
	UIThemeHelper.apply_button_theme(best_btn, "gold")
	UIThemeHelper.attach_button_juice(best_btn)
	best_btn.pressed.connect(func():
		var modal := get_node_or_null("HubBestiaryModal")
		if modal == null:
			var sc := load("res://scenes/ui/bestiary_modal.tscn") as PackedScene
			if sc != null:
				modal = sc.instantiate()
				modal.name = "HubBestiaryModal"
				add_child(modal)
		if modal != null and modal.has_method("open_modal"):
			modal.open_modal("bestiary")
	)
	drawer_content.add_child(best_btn)


func _clear_drawer_content() -> void:
	if drawer_content == null:
		return
	for child in drawer_content.get_children():
		child.queue_free()


func _refresh_profile_badge() -> void:
	if profile_badge != null and SaveManager != null:
		profile_badge.text = "Lv.%d • %dG" % [SaveManager.level, SaveManager.coins]


# ==========================================
# Cinematic Opening Sequence
# ==========================================

func play_cinematic_opening() -> void:
	_is_cinematic_running = true
	hud_layer.visible = false
	cinematic_layer.visible = true
	btn_skip.visible = true
	btn_skip.modulate.a = 0.0
	cinematic_title.visible = false
	cinematic_caption.text = ""
	black_fade.color = Color(0.0, 0.0, 0.0, 1.0)

	if SoundManager != null:
		SoundManager.start_cinematic_music()

	var skip_tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	skip_tween.tween_interval(1.0)
	skip_tween.tween_property(btn_skip, "modulate:a", 1.0, 0.8)

	if env_3d != null:
		env_3d.start_cinematic()


func _on_cinematic_shot_changed(shot_idx: int, _shot_name: String) -> void:
	if not _is_cinematic_running:
		return

	match shot_idx:
		1:
			black_fade.color = Color(0.0, 0.0, 0.0, 1.0)
			cinematic_caption.text = "In the age before the sundering..."
			_fade_caption()
		2:
			var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(black_fade, "color:a", 0.0, 1.4)
			cinematic_caption.text = "A realm waiting for a champion."
			_fade_caption()
			if SoundManager != null:
				SoundManager.play_wind_whoosh()
		3:
			cinematic_caption.text = "SwordStrike: The Realm of Valenor."
			_fade_caption()
		4:
			cinematic_caption.text = "Your destiny begins."
			_fade_caption()
		5:
			_reveal_cinematic_title()


func _fade_caption() -> void:
	if cinematic_caption == null:
		return
	cinematic_caption.modulate.a = 0.0
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(cinematic_caption, "modulate:a", 1.0, 0.5)
	tw.tween_interval(1.8)
	tw.tween_property(cinematic_caption, "modulate:a", 0.0, 0.6)


func _reveal_cinematic_title() -> void:
	cinematic_title.visible = true
	cinematic_title.modulate.a = 0.0
	cinematic_title.scale = Vector2(0.92, 0.92)
	cinematic_caption.text = ""
	if SoundManager != null:
		SoundManager.play_title_reveal()

	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(cinematic_title, "modulate:a", 1.0, 1.2)
	tw.tween_property(cinematic_title, "scale", Vector2(1.0, 1.0), 1.4)


func _on_cinematic_completed() -> void:
	if not _is_cinematic_running:
		return
	_is_cinematic_running = false
	if SaveManager != null:
		SaveManager.has_watched_intro = true
		SaveManager.save_game()

	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(cinematic_layer, "modulate:a", 0.0, 0.8)
	tw.tween_callback(func():
		cinematic_layer.visible = false
		cinematic_layer.modulate.a = 1.0
		_show_main_menu_animated()
	)


func skip_cinematic() -> void:
	if not _is_cinematic_running:
		return
	_is_cinematic_running = false
	if SoundManager != null:
		SoundManager.play_ui_click()
	if SaveManager != null:
		SaveManager.has_watched_intro = true
		SaveManager.save_game()
	if env_3d != null:
		env_3d.skip_to_menu()

	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(black_fade, "color:a", 1.0, 0.22)
	tw.tween_callback(func():
		cinematic_layer.visible = false
		cinematic_title.visible = false
		black_fade.color.a = 0.0
		_show_main_menu_animated()
	)


func show_main_menu_immediate() -> void:
	_is_cinematic_running = false
	cinematic_layer.visible = false
	if env_3d != null:
		env_3d.skip_to_menu()
	if SoundManager != null:
		SoundManager.start_cinematic_music()
	_show_main_menu_animated()


func _show_main_menu_animated() -> void:
	hud_layer.visible = true
	if left_mode_panel != null:
		left_mode_panel.modulate.a = 0.0
		left_mode_panel.position.x = -12.0
	if right_showcase_card != null:
		right_showcase_card.modulate.a = 0.0
	if top_nav_bar != null:
		top_nav_bar.modulate.a = 0.0

	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if top_nav_bar != null:
		tw.tween_property(top_nav_bar, "modulate:a", 1.0, 0.35)
	if left_mode_panel != null:
		tw.tween_property(left_mode_panel, "modulate:a", 1.0, 0.45)
		tw.tween_property(left_mode_panel, "position:x", 22.0, 0.45)
	if right_showcase_card != null:
		tw.tween_property(right_showcase_card, "modulate:a", 1.0, 0.48)


# ==========================================
# Main Menu Actions & Modals
# ==========================================

func _on_new_game_pressed() -> void:
	if SaveManager != null and SaveManager.has_save_file():
		if confirm_desc != null:
			confirm_desc.text = "Existing Adventure save detected:\nLevel %d Adventurer • %d Gold.\n\nStarting anew will overwrite this Adventure progress." % [SaveManager.level, SaveManager.coins]
		confirm_modal.visible = true
		_animate_modal_open(confirm_panel)
	else:
		_execute_new_game()


func _execute_new_game() -> void:
	_hide_all_modals()
	if SoundManager != null:
		SoundManager.play_ui_confirm()
		SoundManager.stop_cinematic_music()
	_fade_screen_out_and_execute(func():
		GameManager.start_new_game()
	)


func _on_continue_pressed() -> void:
	if SaveManager == null or not SaveManager.has_save_file():
		_execute_new_game()
		return
	if SoundManager != null:
		SoundManager.play_ui_confirm()
		SoundManager.stop_cinematic_music()
	_fade_screen_out_and_execute(func():
		GameManager.continue_game()
	)


func _fade_screen_out_and_execute(action: Callable) -> void:
	cinematic_layer.visible = true
	btn_skip.visible = false
	cinematic_title.visible = false
	black_fade.color = Color(0, 0, 0, 0)

	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(black_fade, "color:a", 1.0, 0.35)
	tw.tween_callback(action)


func _on_settings_pressed() -> void:
	_hide_all_modals()
	if settings_modal != null:
		settings_modal.open_settings("audio")


func _on_credits_pressed() -> void:
	_hide_all_modals()
	if credits_modal != null:
		credits_modal.visible = true
		_animate_modal_open(credits_panel)


func _on_exit_pressed() -> void:
	if SoundManager != null:
		SoundManager.play_ui_cancel()
	if SaveManager != null:
		SaveManager.save_game()
	get_tree().quit()


func _hide_all_modals() -> void:
	if confirm_modal != null:
		confirm_modal.visible = false
	if credits_modal != null:
		credits_modal.visible = false
	if settings_modal != null and settings_modal.visible:
		settings_modal.visible = false


func _animate_modal_open(panel: Control) -> void:
	if panel == null:
		return
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.94, 0.94)
	panel.pivot_offset = panel.size * 0.5
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.22)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.22)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		_handle_back_action()
		get_viewport().set_input_as_handled()
	elif _active_nav_tab == "home" and not _is_cinematic_running and not _any_modal_visible():
		if event.is_action_pressed("ui_down"):
			_cycle_mode(1)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_up"):
			_cycle_mode(-1)
			get_viewport().set_input_as_handled()


func _cycle_mode(step: int) -> void:
	if _modes.is_empty():
		return
	var cur_idx := 0
	for i in range(_modes.size()):
		if _modes[i].get("id", "") == _selected_mode_id:
			cur_idx = i
			break
	var next_idx := wrapi(cur_idx + step, 0, _modes.size())
	var next_id := str(_modes[next_idx].get("id", "adventure"))
	select_mode(next_id, true)
	if _mode_cards.has(next_id):
		(_mode_cards[next_id] as ModeSelectionCard).grab_card_focus()


func _any_modal_visible() -> bool:
	return (settings_modal != null and settings_modal.visible) or \
		(confirm_modal != null and confirm_modal.visible) or \
		(credits_modal != null and credits_modal.visible)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back_action()


func _handle_back_action() -> void:
	if settings_modal != null and settings_modal.visible:
		settings_modal.close_settings()
	elif confirm_modal != null and confirm_modal.visible:
		confirm_modal.visible = false
	elif credits_modal != null and credits_modal.visible:
		credits_modal.visible = false
	elif _active_nav_tab != "home":
		_switch_nav_tab("home")
	elif _is_cinematic_running:
		skip_cinematic()
	else:
		_on_exit_pressed()
