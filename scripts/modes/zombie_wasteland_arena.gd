class_name ZombieWastelandArena
extends Node3D

## Last Hope Sniper 2-Inspired Wasteland Sniper & Outpost Defense Mode.
## Combines 4x precision sniping, explosive fuel barrels, slow-motion kill-shots,
## tactical support cards, and SwordStrike melee combat in a standalone survival loop.

const ZombieEnemyScript := preload("res://scripts/modes/zombie_wasteland_enemy.gd")

const RIFLE_STATS := {
	1: {"name": "Rustborn Carbine", "dmg": 55, "mag": 5, "reload": 1.05},
	2: {"name": "Desert Longbow DMR", "dmg": 85, "mag": 6, "reload": 0.90},
	3: {"name": "Ashbreaker Heavy .50", "dmg": 135, "mag": 8, "reload": 0.78}
}

const BARREL_SPOTS := [
	Vector3(-5.8, 0.0, -6.5),
	Vector3(6.2, 0.0, -10.5),
	Vector3(-2.4, 0.0, -18.0),
	Vector3(5.6, 0.0, -24.5),
	Vector3(-6.8, 0.0, -28.0),
	Vector3(0.4, 0.0, -33.0)
]

const ZOOM_FOVS := [36.0, 22.0, 13.5]
const ZOOM_LABELS := ["2x", "4x", "6x"]

@onready var player: Node3D = $Player
@onready var game_ui: CanvasLayer = $GameUI
@onready var scope_camera: Camera3D = $SniperScopeCamera

var _env_root: Node3D = null
var _enemies_root: Node3D = null
var _barrels_root: Node3D = null
var _vfx_root: Node3D = null

var _barricade_max_hp: int = 100
var _barricade_hp: int = 100
var _wave: int = 1
var _enemies_to_spawn: int = 0
var _spawn_queue: Array[String] = []
var _spawn_timer: float = 0.0
var _wave_pause_timer: float = 0.0
var _is_between_waves: bool = false
var _is_game_over: bool = false

var _score: int = 0
var _run_kills: int = 0
var _run_headshots: int = 0
var _run_gold: int = 0

var _rifle_tier: int = 1
var _rifle_dmg: int = 55
var _mag_size: int = 5
var _ammo: int = 5
var _reload_timer: float = 0.0
var _fire_cd: float = 0.0

var _is_scoped: bool = false
var _zoom_idx: int = 1
var _scope_yaw: float = 0.0
var _scope_pitch: float = -0.14
var _sway_t: float = 0.0
var _drag_touch_id: int = -1
var _slowmo_token: int = 0

# Tactical support card cooldowns
var _cd_shock: float = 0.0
var _cd_airstrike: float = 0.0
var _cd_medkit: float = 0.0

var _barrels: Array[Dictionary] = []
var _tracer_pool: Array[Dictionary] = []
var _tracer_cursor: int = 0
var _spark_pool: Array[Dictionary] = []
var _spark_cursor: int = 0
var _dirty_save: bool = false

# HUD References
var _hud_layer: CanvasLayer = null
var _scope_overlay: Control = null
var _range_label: Label = null
var _feedback_label: Label = null
var _wave_label: Label = null
var _barricade_bar: ProgressBar = null
var _barricade_val_label: Label = null
var _ammo_label: Label = null
var _score_label: Label = null
var _btn_scope: Button = null
var _btn_fire: Button = null
var _btn_reload: Button = null
var _btn_zoom: Button = null
var _btn_shock: Button = null
var _btn_airstrike: Button = null
var _btn_medkit: Button = null
var _end_modal: Control = null
var _end_summary: Label = null


func _ready() -> void:
	set_meta("preserve_mission_lighting", true)
	if GameManager != null:
		GameManager.current_mission_id = 0

	_rifle_tier = clampi(SaveManager.zombie_rifle_tier if SaveManager != null else 1, 1, 3)
	var r_info: Dictionary = RIFLE_STATS[_rifle_tier]
	_rifle_dmg = int(r_info["dmg"])
	_mag_size = int(r_info["mag"])
	_ammo = _mag_size

	_env_root = Node3D.new()
	_env_root.name = "WastelandEnvironment"
	add_child(_env_root)

	_enemies_root = Node3D.new()
	_enemies_root.name = "ZombieHorde"
	add_child(_enemies_root)

	_barrels_root = Node3D.new()
	_barrels_root.name = "ExplosiveBarrels"
	add_child(_barrels_root)

	_vfx_root = Node3D.new()
	_vfx_root.name = "BallisticVFX"
	add_child(_vfx_root)

	_build_wasteland_environment()
	_spawn_explosive_barrels()
	_init_ballistic_vfx_pools()
	_build_sniper_hud()

	if player != null:
		if player.has_signal("died"):
			player.died.connect(_on_player_died)
		if player.has_method("set_mobile_move"):
			player.set_mobile_move(Vector2.ZERO)
		var visuals := player.get_node_or_null("Visuals") as Node3D
		if visuals != null:
			visuals.rotation.y = PI

	if game_ui != null:
		# Hide Adventure objective banner & Bestiary shortcut so Zombie Defense HUD sits cleanly
		var obj_panel := game_ui.get_node_or_null("HUD/TopCenter/ObjectivePanel")
		if obj_panel is Control:
			obj_panel.visible = false
		var best_btn := game_ui.get_node_or_null("HUD/BtnBestiary")
		if best_btn is Control:
			best_btn.visible = false

	_start_wave(1)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _build_wasteland_environment() -> void:
	var sand_mat := MissionEnvBuilder.make_textured_material(
		"wasteland_sand", Color(0.56, 0.41, 0.25), Color(0.68, 0.51, 0.31),
		0.94, 0.0, 0.14, 2.2, 0.6, 0.8, true
	)
	var rock_mat := MissionEnvBuilder.make_textured_material(
		"wasteland_mesa", Color(0.36, 0.24, 0.16), Color(0.49, 0.33, 0.21),
		0.92, 0.0, 0.16, 1.8, 0.5, 0.9, false
	)
	var wood_mat := MissionEnvBuilder.make_textured_material(
		"wasteland_timber", Color(0.30, 0.20, 0.12), Color(0.40, 0.27, 0.17),
		0.88, 0.0, 0.12, 1.5, 0.4, 0.7, false
	)
	var rust_mat := MissionEnvBuilder.make_textured_material(
		"wasteland_rust", Color(0.34, 0.18, 0.13), Color(0.24, 0.22, 0.21),
		0.72, 0.32, 0.14, 1.4, 0.5, 0.8, false
	)
	var road_mat := MissionEnvBuilder.make_textured_material(
		"wasteland_road", Color(0.38, 0.29, 0.20), Color(0.46, 0.35, 0.24),
		0.95, 0.0, 0.10, 1.8, 0.4, 0.6, false
	)

	# 1. Ground Floor Collider + Desert Canyon Floor
	var floor_body := StaticBody3D.new()
	floor_body.name = "WastelandGround"
	floor_body.collision_layer = 1
	var f_col := CollisionShape3D.new()
	var f_shape := BoxShape3D.new()
	f_shape.size = Vector3(140.0, 1.0, 140.0)
	f_col.shape = f_shape
	f_col.position = Vector3(0, -0.5, -15.0)
	floor_body.add_child(f_col)
	var f_mesh := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(140.0, 1.0, 140.0)
	fm.material = sand_mat
	f_mesh.mesh = fm
	f_mesh.position = Vector3(0, -0.5, -15.0)
	floor_body.add_child(f_mesh)
	_env_root.add_child(floor_body)

	# Craggy desert canyon mountains
	MissionEnvBuilder.build_mountain_ring(
		_env_root, Color(0.34, 0.22, 0.14), Color(0.64, 0.43, 0.28),
		78.0, 155.0, 22.0, 52.0, -4.0, 4411, 24
	)

	# Central dusty canyon track
	var road := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(11.5, 0.04, 68.0)
	rm.material = road_mat
	road.mesh = rm
	road.position = Vector3(0, 0.02, -20.0)
	_env_root.add_child(road)

	# Flanking Canyon Mesa Cliff Bluffs (guides zombies cleanly into sniper kill zone)
	for side in [-1.0, 1.0]:
		for i in range(4):
			var z_pos := 4.0 - float(i) * 14.0
			var cliff := StaticBody3D.new()
			var cw := 9.0 + fmod(float(i * 3), 3.0)
			var ch := 6.5 + float(i % 2) * 2.5
			var cd := 12.5
			var cc := CollisionShape3D.new()
			var cs := BoxShape3D.new()
			cs.size = Vector3(cw, ch, cd)
			cc.shape = cs
			cliff.add_child(cc)
			var cm_i := MeshInstance3D.new()
			var cmesh := BoxMesh.new()
			cmesh.size = Vector3(cw, ch, cd)
			cmesh.material = rock_mat
			cm_i.mesh = cmesh
			cliff.add_child(cm_i)
			cliff.position = Vector3(side * (16.5 + cw * 0.5), ch * 0.5 - 0.3, z_pos)
			_env_root.add_child(cliff)

	# 2. Survivor Camp Barricade at z = 10.6
	var bar_group := StaticBody3D.new()
	bar_group.name = "CampBarricade"
	var b_col := CollisionShape3D.new()
	var b_shape := BoxShape3D.new()
	b_shape.size = Vector3(24.0, 1.5, 1.2)
	b_col.shape = b_shape
	b_col.position = Vector3(0, 0.75, 10.6)
	bar_group.add_child(b_col)

	for ix in range(-5, 6):
		var bx := float(ix) * 2.1
		var panel := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(2.0, 1.35, 0.45)
		pm.material = rust_mat if ix % 2 == 0 else wood_mat
		panel.mesh = pm
		panel.position = Vector3(bx, 0.68, 10.6)
		bar_group.add_child(panel)

		# Angled wooden defense spikes
		var spike := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.04
		sm.bottom_radius = 0.11
		sm.height = 1.9
		sm.radial_segments = 6
		sm.material = wood_mat
		spike.mesh = sm
		spike.position = Vector3(bx, 0.75, 9.85)
		spike.rotation.x = deg_to_rad(38.0)
		bar_group.add_child(spike)
	_env_root.add_child(bar_group)

	# 3. Elevated Wooden Sniper Watchtower Overlook (walkable + ramp down to courtyard)
	var deck := StaticBody3D.new()
	deck.name = "SniperOverlookDeck"
	var d_col := CollisionShape3D.new()
	var d_shape := BoxShape3D.new()
	d_shape.size = Vector3(11.0, 0.5, 6.4)
	d_col.shape = d_shape
	d_col.position = Vector3(0, 2.55, 15.4)
	deck.add_child(d_col)
	var d_mesh := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(11.0, 0.5, 6.4)
	dm.material = wood_mat
	d_mesh.mesh = dm
	d_mesh.position = Vector3(0, 2.55, 15.4)
	deck.add_child(d_mesh)

	# Four heavy support stilts & chest-high sandbag railing
	for px in [-5.0, 5.0]:
		for pz in [12.5, 18.2]:
			var post := MeshInstance3D.new()
			var pom := BoxMesh.new()
			pom.size = Vector3(0.45, 2.8, 0.45)
			pom.material = wood_mat
			post.mesh = pom
			post.position = Vector3(px, 1.4, pz)
			deck.add_child(post)

	var rail := MeshInstance3D.new()
	var rlm := BoxMesh.new()
	rlm.size = Vector3(11.0, 0.72, 0.35)
	rlm.material = rust_mat
	rail.mesh = rlm
	rail.position = Vector3(0, 3.16, 12.35)
	deck.add_child(rail)

	# Walkable Timber Ramp connecting Ground (z = 8.4) to Overlook Deck (z = 13.8)
	var ramp_col := CollisionShape3D.new()
	var r_shape := BoxShape3D.new()
	r_shape.size = Vector3(2.8, 0.35, 6.4)
	ramp_col.shape = r_shape
	ramp_col.position = Vector3(6.8, 1.35, 12.2)
	ramp_col.rotation.x = deg_to_rad(-25.5)
	deck.add_child(ramp_col)
	var ramp_mi := MeshInstance3D.new()
	var rmi := BoxMesh.new()
	rmi.size = Vector3(2.8, 0.35, 6.4)
	rmi.material = wood_mat
	ramp_mi.mesh = rmi
	ramp_mi.position = Vector3(6.8, 1.35, 12.2)
	ramp_mi.rotation.x = deg_to_rad(-25.5)
	deck.add_child(ramp_mi)
	_env_root.add_child(deck)

	# 4. Scattered Wasteland Props (crates, dry boulders & desert dust motes)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for _i in range(18):
		var rx := rng.randf_range(-14.5, 14.5)
		var rz := rng.randf_range(-40.0, 6.0)
		if absf(rx) < 4.5:
			rx += 5.5 if rx >= 0.0 else -5.5
		MissionEnvBuilder.add_rock_cluster(_env_root, Vector3(rx, 0.0, rz), rng.randf_range(0.7, 1.3), rock_mat, sand_mat, rng, false)

	MissionEnvBuilder.add_ambient_particles(
		_env_root, "DesertWindDust", Vector3(0, 2.2, -14.0), Vector3(22.0, 2.0, 32.0),
		Color(0.95, 0.78, 0.55, 0.45), 36, 4.5, Vector3(0.45, 0.05, 0.12), 0.05, 0.12
	)


func _spawn_explosive_barrels() -> void:
	for c in _barrels_root.get_children():
		c.queue_free()
	_barrels.clear()

	var red_mat := StandardMaterial3D.new()
	red_mat.albedo_color = Color(0.84, 0.16, 0.12)
	red_mat.roughness = 0.45
	red_mat.metallic = 0.25

	var band_mat := StandardMaterial3D.new()
	band_mat.albedo_color = Color(0.95, 0.72, 0.18)
	band_mat.emission_enabled = true
	band_mat.emission = Color(0.95, 0.55, 0.10)
	band_mat.emission_energy_multiplier = 0.65

	for idx in range(BARREL_SPOTS.size()):
		var b_node := Node3D.new()
		b_node.name = "FuelBarrel_%d" % idx
		b_node.position = BARREL_SPOTS[idx]

		var drum := MeshInstance3D.new()
		var dm := CylinderMesh.new()
		dm.top_radius = 0.46
		dm.bottom_radius = 0.46
		dm.height = 1.25
		dm.radial_segments = 10
		dm.material = red_mat
		drum.mesh = dm
		drum.position.y = 0.625
		b_node.add_child(drum)

		var hazard_band := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.475
		bm.bottom_radius = 0.475
		bm.height = 0.22
		bm.radial_segments = 10
		bm.material = band_mat
		hazard_band.mesh = bm
		hazard_band.position.y = 0.64
		b_node.add_child(hazard_band)

		var area := Area3D.new()
		area.collision_layer = 2
		area.collision_mask = 0
		area.set_meta("barrel_idx", idx)
		var col := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.56
		cyl.height = 1.35
		col.shape = cyl
		col.position.y = 0.67
		area.add_child(col)
		b_node.add_child(area)

		_barrels_root.add_child(b_node)
		_barrels.append({"node": b_node, "pos": BARREL_SPOTS[idx], "exploded": false})


func _build_sniper_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "SniperHUDLayer"
	_hud_layer.layer = 2
	add_child(_hud_layer)

	var root_ctrl := Control.new()
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(root_ctrl)

	# 1. Tactical Scope Overlay (visible only when Scoped)
	_scope_overlay = Control.new()
	_scope_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scope_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scope_overlay.visible = false
	root_ctrl.add_child(_scope_overlay)

	# Dark perimeter vignette & crisp crosshair lines with wide unobstructed aperture
	for rect_cfg in [
		{"a": [0.0, 0.0, 0.14, 1.0]},
		{"a": [0.86, 0.0, 1.0, 1.0]},
		{"a": [0.14, 0.0, 0.86, 0.10]},
		{"a": [0.14, 0.90, 0.86, 1.0]}
	]:
		var mask := ColorRect.new()
		mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mask.color = Color(0.02, 0.02, 0.02, 0.64)
		mask.anchor_left = rect_cfg["a"][0]
		mask.anchor_top = rect_cfg["a"][1]
		mask.anchor_right = rect_cfg["a"][2]
		mask.anchor_bottom = rect_cfg["a"][3]
		_scope_overlay.add_child(mask)

	var h_line := ColorRect.new()
	h_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h_line.color = Color(0.95, 0.28, 0.22, 0.85)
	h_line.anchor_left = 0.14
	h_line.anchor_right = 0.86
	h_line.anchor_top = 0.5
	h_line.anchor_bottom = 0.5
	h_line.offset_top = -1.0
	h_line.offset_bottom = 1.0
	_scope_overlay.add_child(h_line)

	var v_line := ColorRect.new()
	v_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v_line.color = Color(0.95, 0.28, 0.22, 0.85)
	v_line.anchor_left = 0.5
	v_line.anchor_right = 0.5
	v_line.anchor_top = 0.10
	v_line.anchor_bottom = 0.90
	v_line.offset_left = -1.0
	v_line.offset_right = 1.0
	_scope_overlay.add_child(v_line)

	_range_label = Label.new()
	_range_label.anchor_left = 0.5
	_range_label.anchor_right = 0.5
	_range_label.anchor_top = 0.56
	_range_label.anchor_bottom = 0.56
	_range_label.offset_left = -190
	_range_label.offset_right = 190
	_range_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_range_label.add_theme_font_size_override("font_size", 14)
	_range_label.add_theme_color_override("font_color", Color(0.98, 0.82, 0.36))
	_scope_overlay.add_child(_range_label)

	# 2. Top-Center Barricade HP & Wave Stats Panel
	var status_panel := PanelContainer.new()
	status_panel.anchor_left = 0.5
	status_panel.anchor_right = 0.5
	status_panel.offset_left = -210
	status_panel.offset_right = 210
	status_panel.offset_top = 12
	status_panel.offset_bottom = 72
	status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_OBSIDIAN, UIThemeHelper.COL_GOLD, 2, 10, 6))
	root_ctrl.add_child(status_panel)

	var sp_vbox := VBoxContainer.new()
	sp_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp_vbox.add_theme_constant_override("separation", 4)
	status_panel.add_child(sp_vbox)

	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp_vbox.add_child(top_row)

	_wave_label = Label.new()
	_wave_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wave_label.add_theme_font_size_override("font_size", 13)
	_wave_label.add_theme_color_override("font_color", Color(0.98, 0.84, 0.44))
	top_row.add_child(_wave_label)

	_score_label = Label.new()
	_score_label.add_theme_font_size_override("font_size", 13)
	_score_label.add_theme_color_override("font_color", Color(0.55, 0.96, 0.65))
	top_row.add_child(_score_label)

	var bar_row := HBoxContainer.new()
	bar_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_row.add_theme_constant_override("separation", 8)
	sp_vbox.add_child(bar_row)

	_barricade_val_label = Label.new()
	_barricade_val_label.text = "CAMP BARRICADE: 100/100"
	_barricade_val_label.add_theme_font_size_override("font_size", 12)
	bar_row.add_child(_barricade_val_label)

	_barricade_bar = ProgressBar.new()
	_barricade_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_barricade_bar.custom_minimum_size = Vector2(140, 14)
	_barricade_bar.max_value = 100
	_barricade_bar.value = 100
	_barricade_bar.show_percentage = false
	bar_row.add_child(_barricade_bar)

	# 3. Floating Hit / Kill-Shot Feedback Label
	_feedback_label = Label.new()
	_feedback_label.anchor_left = 0.5
	_feedback_label.anchor_right = 0.5
	_feedback_label.offset_left = -260
	_feedback_label.offset_right = 260
	_feedback_label.offset_top = 82
	_feedback_label.offset_bottom = 116
	_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_label.add_theme_font_size_override("font_size", 20)
	_feedback_label.add_theme_color_override("font_color", Color(1.0, 0.34, 0.25))
	_feedback_label.modulate.a = 0.0
	root_ctrl.add_child(_feedback_label)

	# 4. Left-Mid Tactical Support Cards + Rifle Ammo Pill
	var ammo_panel := PanelContainer.new()
	ammo_panel.offset_left = 20
	ammo_panel.offset_top = 128
	ammo_panel.offset_right = 270
	ammo_panel.offset_bottom = 172
	ammo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ammo_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_CHARCOAL, Color(0.92, 0.58, 0.22), 1, 8, 4))
	root_ctrl.add_child(ammo_panel)

	_ammo_label = Label.new()
	_ammo_label.add_theme_font_size_override("font_size", 13)
	_ammo_label.add_theme_color_override("font_color", Color(0.98, 0.90, 0.72))
	ammo_panel.add_child(_ammo_label)

	var card_box := VBoxContainer.new()
	card_box.offset_left = 20
	card_box.offset_top = 184
	card_box.offset_right = 196
	card_box.offset_bottom = 350
	card_box.add_theme_constant_override("separation", 8)
	root_ctrl.add_child(card_box)

	_btn_shock = _make_tactical_btn("[1] SHOCK BOLT", "gold")
	_btn_shock.pressed.connect(_trigger_shock_bolt)
	card_box.add_child(_btn_shock)

	_btn_airstrike = _make_tactical_btn("[2] AIRSTRIKE", "primary")
	_btn_airstrike.pressed.connect(_trigger_airstrike)
	card_box.add_child(_btn_airstrike)

	_btn_medkit = _make_tactical_btn("[3] MEDKIT", "secondary")
	_btn_medkit.pressed.connect(_trigger_medkit)
	card_box.add_child(_btn_medkit)

	# 5. Right-Side Sniper Action Cluster (SCOPE, FIRE, RELOAD, ZOOM)
	var sniper_btns := HBoxContainer.new()
	sniper_btns.anchor_left = 1.0
	sniper_btns.anchor_right = 1.0
	sniper_btns.anchor_top = 0.0
	sniper_btns.offset_left = -435
	sniper_btns.offset_right = -18
	sniper_btns.offset_top = 86
	sniper_btns.offset_bottom = 134
	sniper_btns.add_theme_constant_override("separation", 8)
	root_ctrl.add_child(sniper_btns)

	_btn_scope = _make_tactical_btn("SCOPE [F]", "gold")
	_btn_scope.pressed.connect(toggle_scope)
	sniper_btns.add_child(_btn_scope)

	_btn_zoom = _make_tactical_btn("ZOOM 4x", "secondary")
	_btn_zoom.pressed.connect(_cycle_zoom)
	sniper_btns.add_child(_btn_zoom)

	_btn_reload = _make_tactical_btn("RELOAD [R]", "secondary")
	_btn_reload.pressed.connect(start_reload)
	sniper_btns.add_child(_btn_reload)

	_btn_fire = _make_tactical_btn("SNIPE FIRE", "primary")
	_btn_fire.pressed.connect(fire_sniper)
	sniper_btns.add_child(_btn_fire)

	_build_end_modal(root_ctrl)
	_refresh_hud()


func _make_tactical_btn(caption: String, variant: String) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(96, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	UIThemeHelper.apply_button_theme(b, variant)
	return b


func _build_end_modal(parent: Control) -> void:
	_end_modal = ColorRect.new()
	_end_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_modal.color = Color(0.02, 0.02, 0.03, 0.80)
	_end_modal.visible = false
	parent.add_child(_end_modal)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_modal.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 310)
	panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_OBSIDIAN, UIThemeHelper.COL_CRIMSON_BRIGHT, 2, 14, 18))
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	margin.add_child(vb)

	var title := Label.new()
	title.text = "OUTPOST FALLEN — SURVIVAL REPORT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(1.0, 0.45, 0.32))
	vb.add_child(title)

	_end_summary = Label.new()
	_end_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_summary.add_theme_font_size_override("font_size", 15)
	_end_summary.autowrap_mode = TextServer.AUTOWRAP_WORD
	vb.add_child(_end_summary)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 16)
	vb.add_child(btns)

	var retry_btn := _make_tactical_btn("RETRY OUTPOST", "primary")
	retry_btn.custom_minimum_size = Vector2(190, 48)
	retry_btn.pressed.connect(func():
		Engine.time_scale = 1.0
		GameManager.change_scene_safely("res://scenes/modes/zombie_wasteland_arena.tscn")
	)
	btns.add_child(retry_btn)

	var camp_btn := _make_tactical_btn("BACK TO CAMP", "gold")
	camp_btn.custom_minimum_size = Vector2(190, 48)
	camp_btn.pressed.connect(func():
		Engine.time_scale = 1.0
		GameManager.change_scene_safely("res://scenes/modes/zombie_mode_landing.tscn")
	)
	btns.add_child(camp_btn)


func _start_wave(wave_num: int) -> void:
	_wave = wave_num
	_is_between_waves = false
	_spawn_queue.clear()

	var total := 5 + wave_num * 3
	var preset := SaveManager.settings_graphics_preset if SaveManager != null else "balanced"
	if preset == "battery_saver":
		total = mini(total, 11)
	elif preset == "balanced":
		total = mini(total, 15)
	for i in range(total):
		if wave_num >= 3 and i == total - 1 and wave_num % 2 == 1:
			_spawn_queue.append("colossus")
		elif wave_num >= 3 and i % 4 == 2:
			_spawn_queue.append("brute")
		elif wave_num >= 2 and i % 3 == 1:
			_spawn_queue.append("sprinter")
		else:
			_spawn_queue.append("shambler")

	_enemies_to_spawn = _spawn_queue.size()
	_spawn_timer = 0.6
	if wave_num > 1:
		_spawn_explosive_barrels()
		_ammo = _mag_size
		_reload_timer = 0.0
	if game_ui != null:
		game_ui.set_objective("WAVE %d: ELIMINATE THE UNDEAD HORDE" % _wave, Color(0.98, 0.76, 0.34))
	_show_feedback("WAVE %d INCOMING!" % _wave, Color(1.0, 0.78, 0.32))
	_refresh_hud()


func _process(delta: float) -> void:
	if _is_game_over or get_tree().paused:
		return

	if _fire_cd > 0.0:
		_fire_cd -= delta
	if _cd_shock > 0.0:
		_cd_shock = maxf(0.0, _cd_shock - delta)
	if _cd_airstrike > 0.0:
		_cd_airstrike = maxf(0.0, _cd_airstrike - delta)
	if _cd_medkit > 0.0:
		_cd_medkit = maxf(0.0, _cd_medkit - delta)

	if _reload_timer > 0.0:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			_ammo = _mag_size

	# Wave spawner & wave clear check
	if _is_between_waves:
		_wave_pause_timer -= delta
		if _wave_pause_timer <= 0.0:
			_start_wave(_wave + 1)
	elif not _spawn_queue.is_empty():
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_next_zombie()
			_spawn_timer = maxf(0.55, 1.85 - float(_wave) * 0.12)
	elif _enemies_root.get_child_count() == 0:
		_is_between_waves = true
		_wave_pause_timer = 2.6
		_show_feedback("WAVE %d CLEARED! RESUPPLYING..." % _wave, Color(0.42, 0.98, 0.56))
		if SaveManager != null:
			if _wave > SaveManager.zombie_best_wave:
				SaveManager.zombie_best_wave = _wave
			if _dirty_save:
				SaveManager.save_game()
				_dirty_save = false

	# Scope Camera Aim + Breath Sway + Rangefinder
	if _is_scoped and scope_camera != null:
		_sway_t += delta
		var sway_x := sin(_sway_t * 1.4) * 0.0022
		var sway_y := cos(_sway_t * 2.1) * 0.0016
		var origin := player.global_position + Vector3(0.0, 1.72, -0.35) if player != null else Vector3(0, 4.65, 13.8)
		scope_camera.global_position = origin
		scope_camera.rotation = Vector3(_scope_pitch + sway_y, _scope_yaw + sway_x, 0.0)
		_update_rangefinder()

	_refresh_hud()


func _spawn_next_zombie() -> void:
	if _spawn_queue.is_empty():
		return
	var kind: String = _spawn_queue.pop_front()
	var z := ZombieEnemyScript.new() as ZombieWastelandEnemy
	z.position = Vector3(randf_range(-10.5, 10.5), 0.15, randf_range(-44.0, -37.0))
	_enemies_root.add_child(z)
	z.setup(kind, _wave, player, 10.6)
	z.zombie_killed.connect(_on_zombie_killed)
	z.barricade_attacked.connect(_on_barricade_attacked)


func _unhandled_input(event: InputEvent) -> void:
	if _is_game_over or get_tree().paused:
		return

	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_F:
				toggle_scope()
				get_viewport().set_input_as_handled()
				return
			KEY_R:
				start_reload()
				get_viewport().set_input_as_handled()
				return
			KEY_1:
				_trigger_shock_bolt()
				get_viewport().set_input_as_handled()
				return
			KEY_2:
				_trigger_airstrike()
				get_viewport().set_input_as_handled()
				return
			KEY_3:
				_trigger_medkit()
				get_viewport().set_input_as_handled()
				return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			toggle_scope()
			get_viewport().set_input_as_handled()
			return
		if _is_scoped:
			if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				fire_sniper()
				get_viewport().set_input_as_handled()
			elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
				_zoom_idx = mini(2, _zoom_idx + 1)
				_apply_zoom_fov()
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
				_zoom_idx = maxi(0, _zoom_idx - 1)
				_apply_zoom_fov()

	elif _is_scoped and event is InputEventMouseMotion:
		var sens := 0.0020 * (SaveManager.settings_camera_sensitivity if SaveManager != null else 1.0)
		_scope_yaw = clampf(_scope_yaw - event.relative.x * sens, deg_to_rad(-58.0), deg_to_rad(58.0))
		_scope_pitch = clampf(_scope_pitch - event.relative.y * sens, deg_to_rad(-34.0), deg_to_rad(14.0))

	elif _is_scoped and event is InputEventScreenTouch:
		if event.pressed and _drag_touch_id == -1:
			_drag_touch_id = event.index
		elif not event.pressed and event.index == _drag_touch_id:
			_drag_touch_id = -1

	elif _is_scoped and event is InputEventScreenDrag and event.index == _drag_touch_id:
		var sens := 0.0028 * (SaveManager.settings_camera_sensitivity if SaveManager != null else 1.0)
		_scope_yaw = clampf(_scope_yaw - event.relative.x * sens, deg_to_rad(-58.0), deg_to_rad(58.0))
		_scope_pitch = clampf(_scope_pitch - event.relative.y * sens, deg_to_rad(-34.0), deg_to_rad(14.0))


func toggle_scope() -> void:
	_is_scoped = not _is_scoped
	if _scope_overlay != null:
		_scope_overlay.visible = _is_scoped
	if player != null:
		player.set("can_move", not _is_scoped)
		if _is_scoped and player.has_method("set_mobile_move"):
			player.call("set_mobile_move", Vector2.ZERO)
		var visuals := player.get_node_or_null("Visuals") as Node3D
		if visuals != null:
			visuals.visible = not _is_scoped
		var p_cam := player.get("camera") as Camera3D
		if p_cam != null and not _is_scoped:
			p_cam.current = true
	if _is_scoped and scope_camera != null:
		_apply_zoom_fov()
		scope_camera.current = true


func _cycle_zoom() -> void:
	_zoom_idx = (_zoom_idx + 1) % ZOOM_FOVS.size()
	_apply_zoom_fov()


func _apply_zoom_fov() -> void:
	if scope_camera != null:
		scope_camera.fov = ZOOM_FOVS[_zoom_idx]


func start_reload() -> void:
	if _reload_timer > 0.0 or _ammo >= _mag_size:
		return
	_reload_timer = float(RIFLE_STATS[_rifle_tier]["reload"])
	if SoundManager != null and SoundManager.has_method("play_reload"):
		SoundManager.play_reload()


func fire_sniper() -> void:
	if _is_game_over or _fire_cd > 0.0 or _reload_timer > 0.0:
		return
	if _ammo <= 0:
		start_reload()
		return

	_ammo -= 1
	_fire_cd = 0.36
	if _ammo == 0:
		start_reload()

	if SoundManager != null and SoundManager.has_method("play_sniper_shot"):
		SoundManager.play_sniper_shot()

	var cam := scope_camera if (_is_scoped and scope_camera != null) else get_viewport().get_camera_3d()
	if cam == null:
		return
	var origin := cam.global_position
	var dir := -cam.global_transform.basis.z.normalized()
	var end_pos := origin + dir * 140.0

	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin, end_pos, 3)
	q.collide_with_areas = true
	q.collide_with_bodies = true
	if player != null and player is CollisionObject3D:
		q.exclude = [(player as CollisionObject3D).get_rid()]
	var res := space.intersect_ray(q)

	var hit_point := end_pos
	if not res.is_empty():
		hit_point = res["position"]
		var collider = res["collider"]
		_spawn_impact_spark(hit_point, Color(1.0, 0.72, 0.28))

		if collider is Node and collider.has_meta("barrel_idx"):
			_detonate_barrel(int(collider.get_meta("barrel_idx")))
		elif collider is Node and collider.has_meta("zombie_owner"):
			var z: ZombieWastelandEnemy = collider.get_meta("zombie_owner") as ZombieWastelandEnemy
			if z != null and not z.is_dead:
				var is_head := bool(collider.get_meta("is_headshot", false))
				var dmg := int(round(float(_rifle_dmg) * (2.5 if is_head else 1.0)))
				var dist := origin.distance_to(hit_point)
				var will_kill := z.current_hp <= dmg
				z.take_damage(dmg, dir, is_head)
				if is_head:
					if SoundManager != null and SoundManager.has_method("play_headshot_crit"):
						SoundManager.play_headshot_crit()
					_show_feedback("HEADSHOT CRIT! (%d DMG)" % dmg, Color(1.0, 0.32, 0.24))
					if will_kill and (dist >= 28.0 or z.archetype == "colossus"):
						_trigger_kill_shot_slowmo()
				elif will_kill and z.archetype == "colossus":
					_trigger_kill_shot_slowmo()

	_spawn_tracer(origin + Vector3(0.0, -0.15, 0.0) + dir * 1.1, hit_point)


func _detonate_barrel(idx: int) -> void:
	if idx < 0 or idx >= _barrels.size() or bool(_barrels[idx]["exploded"]):
		return
	_barrels[idx]["exploded"] = true
	var b_node: Node3D = _barrels[idx]["node"]
	var b_pos: Vector3 = _barrels[idx]["pos"]
	if b_node != null and is_instance_valid(b_node):
		b_node.visible = false
		for c in b_node.get_children():
			if c is Area3D:
				c.monitoring = false
				c.monitorable = false

	if SoundManager != null and SoundManager.has_method("play_explosion"):
		SoundManager.play_explosion()
	_spawn_explosion_fx(b_pos + Vector3(0, 0.7, 0))

	var kills := 0
	for z_node in _enemies_root.get_children():
		var z := z_node as ZombieWastelandEnemy
		if z != null and not z.is_dead:
			if z.global_position.distance_to(b_pos) <= 7.2:
				var pre_hp: int = z.current_hp
				var push: Vector3 = (z.global_position - b_pos).normalized()
				z.take_damage(165, push, false)
				if pre_hp <= 165:
					kills += 1

	if kills >= 2:
		_show_feedback("BARREL MULTI-KILL x%d!" % kills, Color(1.0, 0.62, 0.20))
		_trigger_kill_shot_slowmo()
	else:
		_show_feedback("FUEL BARREL DETONATED!", Color(1.0, 0.62, 0.20))


func _trigger_kill_shot_slowmo() -> void:
	_slowmo_token += 1
	var tok := _slowmo_token
	Engine.time_scale = 0.28
	get_tree().create_timer(0.55, true, false, true).timeout.connect(func():
		if is_instance_valid(self) and tok == _slowmo_token:
			Engine.time_scale = 1.0
	)


func _trigger_shock_bolt() -> void:
	if _cd_shock > 0.0 or _is_game_over:
		return
	_cd_shock = 10.0
	if SoundManager != null and SoundManager.has_method("play_shock_bolt"):
		SoundManager.play_shock_bolt()

	var struck := 0
	for z_node in _enemies_root.get_children():
		if z_node is ZombieWastelandEnemy and not z_node.is_dead:
			z_node.apply_shock(3.5, 55)
			_spawn_impact_spark(z_node.global_position + Vector3(0, 1.1, 0), Color(0.32, 0.88, 1.0))
			struck += 1
			if struck >= 4:
				break
	_show_feedback("SHOCK BOLT STUNNED %d UNDEAD!" % struck, Color(0.36, 0.88, 1.0))


func _trigger_airstrike() -> void:
	if _cd_airstrike > 0.0 or _is_game_over:
		return
	_cd_airstrike = 16.0
	var center := Vector3(0.0, 0.0, -18.0)
	for z_node in _enemies_root.get_children():
		if z_node is ZombieWastelandEnemy and not z_node.is_dead:
			center = z_node.global_position
			break

	for i in range(3):
		var drop_pos := center + Vector3(float(i - 1) * 4.0, 0.0, randf_range(-2.5, 2.5))
		get_tree().create_timer(float(i) * 0.22).timeout.connect(func():
			if not is_instance_valid(self):
				return
			if SoundManager != null and SoundManager.has_method("play_explosion"):
				SoundManager.play_explosion()
			_spawn_explosion_fx(drop_pos + Vector3(0, 0.6, 0))
			for z_node in _enemies_root.get_children():
				if z_node is ZombieWastelandEnemy and not z_node.is_dead:
					if z_node.global_position.distance_to(drop_pos) <= 6.2:
						z_node.take_damage(130, (z_node.global_position - drop_pos).normalized(), false)
		)
	_show_feedback("AIRSTRIKE BARRAGE INBOUND!", Color(1.0, 0.56, 0.22))


func _trigger_medkit() -> void:
	if _cd_medkit > 0.0 or _is_game_over:
		return
	_cd_medkit = 14.0
	_barricade_hp = mini(_barricade_max_hp, _barricade_hp + 35)
	if player != null and "current_hp" in player and "max_hp" in player:
		player.current_hp = mini(player.max_hp, player.current_hp + 45)
		if player.has_signal("health_changed"):
			player.health_changed.emit(player.current_hp, player.max_hp)
	if SoundManager != null and SoundManager.has_method("play_potion"):
		SoundManager.play_potion()
	_show_feedback("MEDKIT APPLIED: HERO +45 HP | CAMP +35%", Color(0.42, 0.98, 0.58))


func _init_ballistic_vfx_pools() -> void:
	for _i in range(6):
		var beam := MeshInstance3D.new()
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bm := CylinderMesh.new()
		bm.top_radius = 0.035
		bm.bottom_radius = 0.035
		bm.height = 1.0
		bm.radial_segments = 6
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.88, 0.42, 0.95)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.material = mat
		beam.mesh = bm
		beam.visible = false
		_vfx_root.add_child(beam)
		_tracer_pool.append({"node": beam, "mat": mat, "tw": null})

	for _i in range(8):
		var orb := MeshInstance3D.new()
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sm := SphereMesh.new()
		sm.radius = 0.35
		sm.height = 0.7
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.72, 0.28, 0.95)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.material = mat
		orb.mesh = sm
		orb.visible = false
		_vfx_root.add_child(orb)
		_spark_pool.append({"node": orb, "mat": mat, "tw": null})


func _spawn_tracer(from_pos: Vector3, to_pos: Vector3) -> void:
	var dist := from_pos.distance_to(to_pos)
	if dist < 0.3 or _tracer_pool.is_empty():
		return
	var slot: Dictionary = _tracer_pool[_tracer_cursor]
	_tracer_cursor = (_tracer_cursor + 1) % _tracer_pool.size()
	var beam: MeshInstance3D = slot["node"]
	var mat: StandardMaterial3D = slot["mat"]
	if slot["tw"] is Tween and (slot["tw"] as Tween).is_valid():
		(slot["tw"] as Tween).kill()
	mat.albedo_color.a = 0.95
	beam.scale = Vector3(1.0, dist, 1.0)
	beam.global_position = from_pos.lerp(to_pos, 0.5)
	beam.look_at(to_pos, Vector3.UP)
	beam.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	beam.visible = true

	var tw := create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.16)
	tw.tween_callback(func(): beam.visible = false)
	slot["tw"] = tw


func _spawn_impact_spark(pos: Vector3, col: Color) -> void:
	if _spark_pool.is_empty():
		return
	var slot: Dictionary = _spark_pool[_spark_cursor]
	_spark_cursor = (_spark_cursor + 1) % _spark_pool.size()
	var orb: MeshInstance3D = slot["node"]
	var mat: StandardMaterial3D = slot["mat"]
	if slot["tw"] is Tween and (slot["tw"] as Tween).is_valid():
		(slot["tw"] as Tween).kill()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.95)
	orb.position = pos
	orb.scale = Vector3.ONE
	orb.visible = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(orb, "scale", Vector3.ONE * 2.1, 0.18)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.18)
	tw.chain().tween_callback(func(): orb.visible = false)
	slot["tw"] = tw


func _spawn_explosion_fx(pos: Vector3) -> void:
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.6
	sm.height = 3.2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.48, 0.14, 0.92)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mat
	ball.mesh = sm
	ball.position = pos
	_vfx_root.add_child(ball)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ball, "scale", Vector3.ONE * 3.6, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tw.chain().tween_callback(ball.queue_free)


func _update_rangefinder() -> void:
	if _range_label == null or scope_camera == null:
		return
	var origin := scope_camera.global_position
	var end_pos := origin - scope_camera.global_transform.basis.z * 140.0
	var q := PhysicsRayQueryParameters3D.create(origin, end_pos, 3)
	q.collide_with_areas = true
	q.collide_with_bodies = true
	if player != null and player is CollisionObject3D:
		q.exclude = [(player as CollisionObject3D).get_rid()]
	var res := get_world_3d().direct_space_state.intersect_ray(q)
	if res.is_empty():
		_range_label.text = "%s OPTIC  •  CLEAR" % ZOOM_LABELS[_zoom_idx]
		return
	var d := origin.distance_to(res["position"])
	var col = res["collider"]
	if col is Node and col.has_meta("barrel_idx"):
		_range_label.text = "FUEL BARREL  •  %.1fm  [EXPLOSIVE]" % d
	elif col is Node and col.has_meta("zombie_owner"):
		var z: ZombieWastelandEnemy = col.get_meta("zombie_owner") as ZombieWastelandEnemy
		var tag := "HEADSHOT LOCK" if bool(col.get_meta("is_headshot", false)) else z.archetype.to_upper()
		_range_label.text = "%s  •  %.1fm  [%s]" % [z.archetype.to_upper(), d, tag]
	else:
		_range_label.text = "%s OPTIC  •  %.1fm" % [ZOOM_LABELS[_zoom_idx], d]


func _on_zombie_killed(_z: ZombieWastelandEnemy, was_headshot: bool, score_val: int, gold_val: int) -> void:
	_run_kills += 1
	if was_headshot:
		_run_headshots += 1
		score_val = int(round(float(score_val) * 1.5))
		gold_val += 2
	_score += score_val
	_run_gold += gold_val
	if SaveManager != null:
		SaveManager.coins += gold_val
		SaveManager.zombie_total_kills += 1
		if _score > SaveManager.zombie_high_score:
			SaveManager.zombie_high_score = _score
		if _wave > SaveManager.zombie_best_wave:
			SaveManager.zombie_best_wave = _wave
		_dirty_save = true
	if player != null and player.has_signal("coins_changed") and SaveManager != null:
		player.coins_changed.emit(SaveManager.coins)


func _on_barricade_attacked(dmg: int) -> void:
	if _is_game_over:
		return
	_barricade_hp = maxi(0, _barricade_hp - dmg)
	if _barricade_hp <= 0:
		_trigger_game_over("Camp Barricade Breached!")


func _on_player_died() -> void:
	if not _is_game_over:
		_trigger_game_over("Hero Defeated in Action!")


func _trigger_game_over(reason: String) -> void:
	_is_game_over = true
	Engine.time_scale = 1.0
	if _is_scoped:
		toggle_scope()
	if SaveManager != null:
		if _wave > SaveManager.zombie_best_wave:
			SaveManager.zombie_best_wave = _wave
		if _score > SaveManager.zombie_high_score:
			SaveManager.zombie_high_score = _score
		SaveManager.save_game()
	if _end_summary != null:
		_end_summary.text = "%s\n\nWave Reached: %d\nUndead Eliminated: %d  (Headshots: %d)\nFinal Score: %d  |  Gold Earned: +%d G" % [
			reason, _wave, _run_kills, _run_headshots, _score, _run_gold
		]
	if _end_modal != null:
		_end_modal.visible = true


func _show_feedback(msg: String, col: Color) -> void:
	if _feedback_label == null:
		return
	_feedback_label.text = msg
	_feedback_label.add_theme_color_override("font_color", col)
	_feedback_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.1)
	tw.tween_property(_feedback_label, "modulate:a", 0.0, 0.45)


func _refresh_hud() -> void:
	var rem := _spawn_queue.size() + (_enemies_root.get_child_count() if _enemies_root != null else 0)
	if _wave_label != null:
		_wave_label.text = "WAVE %d  •  UNDEAD: %d" % [_wave, rem]
	if _score_label != null:
		_score_label.text = "SCORE %d  •  HS %d" % [_score, _run_headshots]
	if _barricade_val_label != null:
		_barricade_val_label.text = "CAMP BARRICADE: %d/%d" % [_barricade_hp, _barricade_max_hp]
	if _barricade_bar != null:
		_barricade_bar.value = _barricade_hp
	if _ammo_label != null:
		var r_name: String = str(RIFLE_STATS[_rifle_tier]["name"])
		_ammo_label.text = " %s  |  %s" % [r_name, "RELOADING..." if _reload_timer > 0.0 else ("AMMO %d/%d" % [_ammo, _mag_size])]
	if _btn_scope != null:
		_btn_scope.text = "UNSCOPE [F]" if _is_scoped else "SCOPE [F]"
	if _btn_zoom != null:
		_btn_zoom.text = "ZOOM " + ZOOM_LABELS[_zoom_idx]
	if _btn_shock != null:
		_btn_shock.text = "[1] SHOCK %.0fs" % _cd_shock if _cd_shock > 0.0 else "[1] SHOCK BOLT"
		_btn_shock.disabled = _cd_shock > 0.0
	if _btn_airstrike != null:
		_btn_airstrike.text = "[2] STRIKE %.0fs" % _cd_airstrike if _cd_airstrike > 0.0 else "[2] AIRSTRIKE"
		_btn_airstrike.disabled = _cd_airstrike > 0.0
	if _btn_medkit != null:
		_btn_medkit.text = "[3] MED %.0fs" % _cd_medkit if _cd_medkit > 0.0 else "[3] MEDKIT"
		_btn_medkit.disabled = _cd_medkit > 0.0
