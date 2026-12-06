class_name FinalBossArena
extends Node3D

@onready var boss: CharacterBody3D = get_node_or_null("FinalBoss")
@onready var player: Player = get_node_or_null("Player")
@onready var game_ui: GameUI = get_node_or_null("GameUI")
@onready var dialogue_box: DialogueBox = get_node_or_null("DialogueBox")


func _ready() -> void:
	set_meta("preserve_mission_lighting", true)
	if GameManager != null:
		GameManager.current_mission_id = 4

	_build_boss_arena_environment()

	if game_ui != null and boss != null:
		game_ui.show_boss_bar("Masked Warrior", boss.current_hp, boss.max_hp)
		game_ui.set_objective("FINAL BATTLE — Defeat the Masked Warrior!", Color(1.0, 0.3, 0.3))

	if boss != null:
		boss.boss_damaged.connect(_on_boss_damaged)
		boss.boss_defeated_cinematic_started.connect(_on_boss_defeat_cinematic)

	if dialogue_box != null:
		dialogue_box.dialogue_finished.connect(_on_reveal_dialogue_finished)


func _on_boss_damaged(current: int, _max_val: int) -> void:
	if game_ui != null:
		game_ui.update_boss_hp(current)


func _on_boss_defeat_cinematic() -> void:
	if game_ui != null:
		game_ui.hide_boss_bar()
		game_ui.set_objective("The Mask Falls...", Color(1.0, 0.85, 0.3))

	if player != null:
		player.can_move = false
		player.velocity = Vector3.ZERO

	if SoundManager != null:
		SoundManager.play_level_up()

	# Start brother reveal dialogue
	if dialogue_box != null:
		var reveal_lines := [
			{"speaker": "Adventurer", "text": "That mask... it fell to the ground..."},
			{"speaker": "Adventurer", "text": "No... it can't be..."},
			{"speaker": "Adventurer", "text": "BROTHER?!"},
			{"speaker": "Brother", "text": "Ugh... my head... The dark sorcery in this arena... it held me captive for years."},
			{"speaker": "Brother", "text": "You fought bravely, little brother... Your blade shattered the curse that bound me."},
			{"speaker": "Brother", "text": "Thank you for freeing me. Let's return to the village together... We are finally going home!"}
		]
		get_tree().create_timer(0.8).timeout.connect(func():
			dialogue_box.show_dialogue(reveal_lines)
		)


func _on_reveal_dialogue_finished() -> void:
	if game_ui != null:
		game_ui.set_objective("RETURNING TO TOWN FOR THE ROYAL CELEBRATION...", Color(0.2, 1.0, 0.8))

	GameManager.complete_mission(4)
	GameManager.change_scene_safely("res://scenes/levels/town_ending.tscn")


# ==========================================
# Procedural Eclipse Abyss & Arena Surroundings
# ==========================================

func _build_boss_arena_environment() -> void:
	var env_root := Node3D.new()
	env_root.name = "ArenaBackdropArt"
	add_child(env_root)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261204

	var basalt_mat := MissionEnvBuilder.make_textured_material(
		"boss_basalt", Color(0.14, 0.13, 0.20), Color(0.22, 0.20, 0.30),
		0.72, 0.15, 0.10, 2.2, 0.55, 0.45
	)
	var monolith_mat := MissionEnvBuilder.make_textured_material(
		"boss_monolith", Color(0.12, 0.11, 0.18), Color(0.20, 0.18, 0.28),
		0.76, 0.20, 0.08, 2.4, 0.60, 0.5
	)
	var aether_mat := StandardMaterial3D.new()
	aether_mat.albedo_color = Color(0.68, 0.14, 0.12)
	aether_mat.emission_enabled = true
	aether_mat.emission = Color(0.75, 0.16, 0.12)
	aether_mat.emission_energy_multiplier = 0.85

	# 1. Textured Basalt Dais Surface & Radial Carved Stone Ribs
	var dais_surface := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 17.8
	dm.bottom_radius = 17.8
	dm.height = 0.02
	dm.radial_segments = 24
	dm.material = basalt_mat
	dais_surface.mesh = dm
	dais_surface.position = Vector3(0, 0.005, 0)
	env_root.add_child(dais_surface)

	for i in range(8):
		var a := float(i) * (TAU / 8.0)
		var rib := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(0.45, 0.03, 6.2)
		rm.material = monolith_mat
		rib.mesh = rm
		rib.position = Vector3(cos(a) * 14.2, 0.015, sin(a) * 14.2)
		rib.rotation.y = -a + PI * 0.5
		env_root.add_child(rib)

	# 2. Broken Outer Parapet Blocks Framing the Dais Rim
	for i in range(8):
		var a := float(i) * (TAU / 8.0) + PI * 0.125
		var parapet := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(2.8, 0.95 if i % 2 == 0 else 0.55, 0.65)
		pm.material = monolith_mat
		parapet.mesh = pm
		parapet.position = Vector3(cos(a) * 18.1, 0.45, sin(a) * 18.1)
		parapet.rotation.y = -a + PI * 0.5
		env_root.add_child(parapet)

	# 3. Shattered Approach Bridge Extending South Behind Player
	for bz in [22.0, 28.0, 35.0]:
		var seg := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(6.4, 0.7, 4.2)
		sm.material = monolith_mat
		seg.mesh = sm
		seg.position = Vector3(0, -0.35 - (bz - 22.0) * 0.06, bz)
		seg.rotation.z = rng.randf_range(-0.04, 0.04)
		env_root.add_child(seg)

	# 4. Floating Shattered Abyss Monoliths Ringing the Arena
	for i in range(12):
		var a := float(i) * (TAU / 12.0)
		var dist := rng.randf_range(28.0, 52.0)
		var mx := cos(a) * dist
		var mz := sin(a) * dist
		var my := rng.randf_range(-4.0, 8.5)
		var mono := Node3D.new()
		mono.position = Vector3(mx, my, mz)
		mono.rotation = Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(0, TAU), rng.randf_range(-0.12, 0.12))

		var col_m := MeshInstance3D.new()
		var cm := BoxMesh.new()
		var h := rng.randf_range(7.0, 16.0)
		var w := rng.randf_range(2.0, 3.8)
		cm.size = Vector3(w, h, w)
		cm.material = monolith_mat
		col_m.mesh = cm
		mono.add_child(col_m)

		var vein := MeshInstance3D.new()
		var vm := BoxMesh.new()
		vm.size = Vector3(w + 0.12, 0.35, w + 0.12)
		vm.material = aether_mat
		vein.mesh = vm
		vein.position.y = h * 0.15
		mono.add_child(vein)
		env_root.add_child(mono)

	# 5. Jagged Eclipse Mountain Silhouette Ring + Warlord Sanctuary Torii & Crimson Banners
	var t_mats := TownEnvAssets.get_materials()
	TownEnvAssets.add_feudal_torii_arch(env_root, Vector3(0, 0, -15.8), 0.0, t_mats, 1.25)
	for lx in [-6.5, 6.5]:
		for lz in [-8.5, 8.5]:
			TownEnvAssets.add_ishi_doro_lantern(env_root, Vector3(lx, 0, lz), t_mats)
	MissionEnvBuilder.build_mountain_ring(
		env_root, Color(0.08, 0.04, 0.06), Color(0.32, 0.10, 0.12),
		88.0, 175.0, 30.0, 72.0, -18.0, 6655, 28
	)
	_build_blood_moon_eclipse(env_root, t_mats)


func _build_blood_moon_eclipse(parent: Node3D, t_mats: Dictionary) -> void:
	# Dramatic crimson blood-moon eclipse behind the northern Torii Gate
	var moon_group := Node3D.new()
	moon_group.name = "BloodMoonEclipse"
	moon_group.position = Vector3(0.0, 28.0, -104.0)

	var corona := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 18.5
	cm.bottom_radius = 18.5
	cm.height = 0.4
	cm.radial_segments = 24
	var corona_mat := StandardMaterial3D.new()
	corona_mat.albedo_color = Color(0.95, 0.18, 0.14, 0.92)
	corona_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	corona_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.material = corona_mat
	corona.mesh = cm
	corona.rotation.x = PI * 0.5
	moon_group.add_child(corona)

	var core := MeshInstance3D.new()
	var km := CylinderMesh.new()
	km.top_radius = 15.8
	km.bottom_radius = 15.8
	km.height = 0.5
	km.radial_segments = 24
	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(0.06, 0.02, 0.03)
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	km.material = core_mat
	core.mesh = km
	core.rotation.x = PI * 0.5
	core.position = Vector3(0, 0, 0.4)
	moon_group.add_child(core)
	parent.add_child(moon_group)

	# Flanking warlord nobori banners beside the sanctuary approach
	for sx in [-8.2, 8.2]:
		var pole := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.08
		pm.bottom_radius = 0.11
		pm.height = 5.4
		pm.radial_segments = 6
		pm.material = t_mats["wood_charred"]
		pole.mesh = pm
		pole.position = Vector3(sx, 2.7, -14.8)
		parent.add_child(pole)

		var cloth := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(1.15, 3.3, 0.06)
		fm.material = t_mats["banner_crimson"]
		cloth.mesh = fm
		cloth.position = Vector3(sx + (-0.65 if sx < 0.0 else 0.65), 3.3, -14.8)
		parent.add_child(cloth)
