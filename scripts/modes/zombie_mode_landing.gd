class_name ZombieModeLanding
extends Control

## Wasteland Sniper & Outpost Defense Camp Staging Screen (Zombie Mode).
## Preserves Adventure Mode separation while tracking standalone Zombie stats & rifle upgrades.

const RIFLE_TIERS := {
	1: {"name": "Rustborn Carbine", "dmg": 55, "mag": 5, "cost": 0},
	2: {"name": "Desert Longbow DMR", "dmg": 85, "mag": 6, "cost": 35},
	3: {"name": "Ashbreaker Heavy .50", "dmg": 135, "mag": 8, "cost": 75}
}

@onready var bg_artwork: TextureRect = $BackdropArtwork
@onready var main_card: PanelContainer = $CenterContainer/LandingCard
@onready var status_pill: PanelContainer = $CenterContainer/LandingCard/Margin/VBox/HeaderRow/StatusPill
@onready var skull_icon: TextureRect = $CenterContainer/LandingCard/Margin/VBox/HeaderRow/TitleGroup/SkullIcon
@onready var road_card: PanelContainer = $CenterContainer/LandingCard/Margin/VBox/Columns/RoadmapCard
@onready var arch_card: PanelContainer = $CenterContainer/LandingCard/Margin/VBox/Columns/OverviewCard
@onready var overview_details: RichTextLabel = $CenterContainer/LandingCard/Margin/VBox/Columns/OverviewCard/Margin/VBox/Details
@onready var btn_upgrade_rifle: Button = $CenterContainer/LandingCard/Margin/VBox/Columns/OverviewCard/Margin/VBox/BtnUpgradeRifle
@onready var btn_back: Button = $CenterContainer/LandingCard/Margin/VBox/FooterRow/BtnBackHub
@onready var btn_adventure_shortcut: Button = $CenterContainer/LandingCard/Margin/VBox/FooterRow/BtnPlayAdventure
@onready var btn_deploy_zombie: Button = $CenterContainer/LandingCard/Margin/VBox/FooterRow/BtnDeployZombie


func _ready() -> void:
	_apply_survival_theme()
	_refresh_camp_intel()
	if btn_back != null:
		btn_back.pressed.connect(_return_to_hub)
		UIThemeHelper.attach_button_juice(btn_back)
	if btn_adventure_shortcut != null:
		btn_adventure_shortcut.pressed.connect(_go_to_adventure)
		UIThemeHelper.attach_button_juice(btn_adventure_shortcut)
	if btn_deploy_zombie != null:
		btn_deploy_zombie.pressed.connect(_deploy_to_wasteland)
		UIThemeHelper.attach_button_juice(btn_deploy_zombie)
		btn_deploy_zombie.grab_focus()
	if btn_upgrade_rifle != null:
		btn_upgrade_rifle.pressed.connect(_on_upgrade_rifle_pressed)
		UIThemeHelper.attach_button_juice(btn_upgrade_rifle)

	modulate.a = 0.0
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.35)


func _apply_survival_theme() -> void:
	if bg_artwork != null:
		bg_artwork.texture = ModeArtworkGenerator.get_artwork("zombie")

	var wasteland_amber := Color(0.92, 0.58, 0.22, 1.0)
	var toxic_green := Color(0.32, 0.88, 0.48, 1.0)
	if main_card != null:
		main_card.add_theme_stylebox_override(
			"panel",
			UIThemeHelper.make_panel_style(Color(0.055, 0.048, 0.042, 0.93), wasteland_amber, 2, 16, 20)
		)
	if status_pill != null:
		status_pill.add_theme_stylebox_override(
			"panel",
			UIThemeHelper.make_panel_style(Color(0.08, 0.20, 0.12, 0.95), toxic_green, 1, 8, 0)
		)
	if arch_card != null:
		arch_card.add_theme_stylebox_override(
			"panel",
			UIThemeHelper.make_panel_style(Color(0.075, 0.062, 0.052, 0.88), Color(0.68, 0.46, 0.22, 0.85), 1, 12, 4)
		)
	if road_card != null:
		road_card.add_theme_stylebox_override(
			"panel",
			UIThemeHelper.make_panel_style(Color(0.05, 0.075, 0.06, 0.88), Color(0.28, 0.58, 0.38, 0.85), 1, 12, 4)
		)
	if skull_icon != null:
		skull_icon.texture = UIThemeHelper.get_icon("skull", wasteland_amber)

	if btn_back != null:
		btn_back.icon = UIThemeHelper.get_icon("back", UIThemeHelper.COL_GOLD_BRIGHT)
		UIThemeHelper.apply_button_theme(btn_back, "gold")
	if btn_adventure_shortcut != null:
		btn_adventure_shortcut.icon = UIThemeHelper.get_icon("sword", UIThemeHelper.COL_TEXT_LIGHT)
		UIThemeHelper.apply_button_theme(btn_adventure_shortcut, "secondary")
	if btn_deploy_zombie != null:
		btn_deploy_zombie.icon = UIThemeHelper.get_icon("play", Color.WHITE)
		UIThemeHelper.apply_button_theme(btn_deploy_zombie, "primary")
	if btn_upgrade_rifle != null:
		btn_upgrade_rifle.icon = UIThemeHelper.get_icon("shield", UIThemeHelper.COL_GOLD_BRIGHT)
		UIThemeHelper.apply_button_theme(btn_upgrade_rifle, "gold")


func _refresh_camp_intel() -> void:
	var tier := SaveManager.zombie_rifle_tier if SaveManager != null else 1
	tier = clampi(tier, 1, 3)
	var info: Dictionary = RIFLE_TIERS.get(tier, RIFLE_TIERS[1])
	var best_wave := SaveManager.zombie_best_wave if SaveManager != null else 0
	var kills := SaveManager.zombie_total_kills if SaveManager != null else 0
	var score := SaveManager.zombie_high_score if SaveManager != null else 0
	var coins := SaveManager.coins if SaveManager != null else 0

	if overview_details != null:
		overview_details.text = (
			"[color=#f0e6d2]" +
			"• [b]Equipped Rifle (Tier %d):[/b] [color=#ffbe66]%s[/color]\n" +
			"• [b]Base Sniper Damage:[/b] %d (Headshot: %d)  |  Mag: %d\n" +
			"• [b]Best Wave Survived:[/b] Wave %d\n" +
			"• [b]Total Undead Eliminated:[/b] %d  |  High Score: %d\n" +
			"• [b]Shared Gold Reserve:[/b] [color=#ffd86b]%d G[/color]" +
			"[/color]"
		) % [tier, info["name"], info["dmg"], int(round(float(info["dmg"]) * 2.5)), info["mag"], best_wave, kills, score, coins]

	if btn_upgrade_rifle != null:
		if tier >= 3:
			btn_upgrade_rifle.text = "RIFLE MAXED (ASHBREAKER .50)"
			btn_upgrade_rifle.disabled = true
		else:
			var next_info: Dictionary = RIFLE_TIERS[tier + 1]
			var cost := int(next_info["cost"])
			btn_upgrade_rifle.text = "UPGRADE TO %s (%d G)" % [str(next_info["name"]).to_upper(), cost]
			btn_upgrade_rifle.disabled = coins < cost


func _on_upgrade_rifle_pressed() -> void:
	if SaveManager == null or SaveManager.zombie_rifle_tier >= 3:
		return
	var next_tier := SaveManager.zombie_rifle_tier + 1
	var cost := int(RIFLE_TIERS[next_tier]["cost"])
	if SaveManager.coins < cost:
		if SoundManager != null:
			SoundManager.play_ui_cancel()
		return
	SaveManager.coins -= cost
	SaveManager.zombie_rifle_tier = next_tier
	SaveManager.save_game()
	if SoundManager != null:
		SoundManager.play_purchase()
	_refresh_camp_intel()


func _deploy_to_wasteland() -> void:
	if SoundManager != null:
		SoundManager.play_ui_confirm()
	GameManager.change_scene_safely("res://scenes/modes/zombie_wasteland_arena.tscn")


func _return_to_hub() -> void:
	if SoundManager != null:
		SoundManager.play_ui_cancel()
	GameManager.change_scene_safely("res://scenes/ui/main_menu.tscn")


func _go_to_adventure() -> void:
	if SoundManager != null:
		SoundManager.play_ui_confirm()
	GameManager.continue_game()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		_return_to_hub()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_return_to_hub()
