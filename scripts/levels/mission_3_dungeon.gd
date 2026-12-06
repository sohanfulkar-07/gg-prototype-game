class_name Mission3Dungeon
extends Node3D

signal mission_completed
signal objective_updated(remaining: int, total: int)

@export var total_enemies: int = 7
var remaining_enemies: int = 7
var is_completed: bool = false

@onready var enemies_container: Node3D = get_node_or_null("Enemies")
@onready var exit_area: Area3D = get_node_or_null("ExitArea")
@onready var game_ui: GameUI = get_node_or_null("GameUI")


func _ready() -> void:
	set_meta("preserve_mission_lighting", true)
	if GameManager != null:
		GameManager.current_mission_id = 3

	_build_dungeon_environment()
	_setup_enemy_tracking()

	if exit_area != null:
		exit_area.body_entered.connect(_on_exit_area_entered)

	_update_ui_status()


func _setup_enemy_tracking() -> void:
	if enemies_container == null:
		return

	var enemies = enemies_container.get_children()
	total_enemies = enemies.size()
	remaining_enemies = total_enemies

	for enemy in enemies:
		if enemy.has_signal("enemy_died"):
			enemy.connect("enemy_died", Callable(self, "_on_enemy_died").bind(enemy))


func _on_enemy_died(_enemy_node: Node) -> void:
	remaining_enemies = max(0, remaining_enemies - 1)
	objective_updated.emit(remaining_enemies, total_enemies)
	_update_ui_status()
	_check_completion()


func _check_completion() -> void:
	if remaining_enemies <= 0 and not is_completed:
		is_completed = true
		mission_completed.emit()
		if SoundManager != null:
			SoundManager.play_level_up()
		_update_ui_status()


func _update_ui_status() -> void:
	if game_ui == null:
		return

	if not is_completed:
		var text = "MISSION 3: DEEP DUNGEON — Slay the dungeon horde & Elite (%d / %d remaining)" % [remaining_enemies, total_enemies]
		game_ui.set_objective(text, Color(1.0, 0.4, 0.4))
	else:
		var text = "MISSION 3 COMPLETE! Return to Town to forge the Advanced Sword!"
		game_ui.set_objective(text, Color(0.3, 1.0, 0.4))


func _on_exit_area_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if is_completed:
			if game_ui != null:
				game_ui.set_objective("RETURNING TO TOWN (+12 COINS — ADVANCED SWORD UNLOCKED!)...", Color(0.2, 1.0, 0.8))
			print("MISSION 3 COMPLETE — RETURNING TO TOWN...")
			GameManager.complete_mission(3)
			GameManager.change_scene_safely("res://scenes/town/town.tscn")
		else:
			if game_ui != null:
				game_ui.set_objective("PORTAL SEALED! Slay all dungeon beasts (%d left)" % remaining_enemies, Color(1.0, 0.3, 0.3))
				get_tree().create_timer(2.0).timeout.connect(_update_ui_status)


# ==========================================
# Procedural Deep Dungeon Citadel Overhaul
# ==========================================

func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _get_chasm_height(x: float, z: float) -> float:
	var out_x := maxf(absf(x) - 19.0, 0.0)
	var out_z := maxf(absf(z) - 35.0, 0.0)
	var out_d := sqrt(out_x * out_x + out_z * out_z)
	if out_d <= 0.0:
		return -0.5

	# Deep abyssal drop around the citadel platform rising into jagged outer cavern walls
	var drop := -14.0 * _smoothstep(0.0, 16.0, out_d)
	var rise := _smoothstep(24.0, 56.0, out_d) * (24.0 + 6.0 * sin(x * 0.07) * cos(z * 0.06))
	return drop + rise


func _get_chasm_color(_x: float, _z: float, y: float) -> Color:
	var col_abyss := Color(0.08, 0.07, 0.14, 1.0)
	var col_basalt := Color(0.16, 0.15, 0.22, 1.0)
	var col_rim := Color(0.24, 0.21, 0.32, 1.0)
	if y < -6.0:
		return col_abyss.lerp(col_basalt, _smoothstep(-14.0, -6.0, y))
	return col_basalt.lerp(col_rim, _smoothstep(-6.0, 12.0, y))


func _build_dungeon_environment() -> void:
	var env_root := Node3D.new()
	env_root.name = "DungeonEnvironmentArt"
	add_child(env_root)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261203

	# Textured charcoal-basalt & dark citadel masonry materials
	var floor_mat := MissionEnvBuilder.make_textured_material(
		"dungeon_basalt_floor", Color(0.13, 0.13, 0.17), Color(0.19, 0.19, 0.24),
		0.66, 0.10, 0.11, 2.2, 0.55, 0.42, false, FastNoiseLite.TYPE_CELLULAR
	)
	var stone_mat := MissionEnvBuilder.make_textured_material(
		"dungeon_citadel_wall", Color(0.14, 0.14, 0.19), Color(0.21, 0.20, 0.27),
		0.78, 0.12, 0.09, 2.4, 0.62, 0.55, false, FastNoiseLite.TYPE_CELLULAR
	)
	var trim_mat := MissionEnvBuilder.make_textured_material(
		"dungeon_dark_trim", Color(0.10, 0.10, 0.14), Color(0.16, 0.16, 0.21),
		0.72, 0.20, 0.12, 2.0, 0.50, 0.6
	)
	var chasm_mat := MissionEnvBuilder.make_textured_material(
		"dungeon_chasm", Color(0.62, 0.60, 0.68), Color(0.85, 0.82, 0.90),
		0.90, 0.04, 0.07, 2.0, 0.50, 0.28, true
	)
	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.14, 0.15, 0.19)
	iron_mat.metallic = 0.88
	iron_mat.roughness = 0.32

	var violet_crystal_mat := StandardMaterial3D.new()
	violet_crystal_mat.albedo_color = Color(0.65, 0.32, 1.0)
	violet_crystal_mat.roughness = 0.15
	violet_crystal_mat.emission_enabled = true
	violet_crystal_mat.emission = Color(0.62, 0.26, 0.96)
	violet_crystal_mat.emission_energy_multiplier = 2.0

	var cyan_rune_mat := StandardMaterial3D.new()
	cyan_rune_mat.albedo_color = Color(0.62, 0.14, 0.12)
	cyan_rune_mat.roughness = 0.30
	cyan_rune_mat.emission_enabled = true
	cyan_rune_mat.emission = Color(0.68, 0.18, 0.12)
	cyan_rune_mat.emission_energy_multiplier = 0.65

	var fire_mat := StandardMaterial3D.new()
	fire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire_mat.albedo_color = Color(1.0, 0.65, 0.2)
	fire_mat.emission_enabled = true
	fire_mat.emission = Color(1.0, 0.55, 0.15)
	fire_mat.emission_energy_multiplier = 2.8

	# 1. Surrounding Subterranean Chasm & Distant Cavern Skyline
	MissionEnvBuilder.build_terrain_mesh(
		env_root, "SubterraneanChasm", 230.0, 230.0, 48, 48,
		Callable(self, "_get_chasm_height"), Callable(self, "_get_chasm_color"),
		chasm_mat, false, Vector3.ZERO
	)
	MissionEnvBuilder.build_mountain_ring(
		env_root, Color(0.08, 0.08, 0.13), Color(0.16, 0.14, 0.24),
		84.0, 165.0, 28.0, 64.0, -14.0, 9933, 28
	)

	# Apply textured stone material to existing DungeonProps Wall1..4
	var d_props := get_node_or_null("DungeonProps")
	if d_props != null:
		for child in d_props.get_children():
			if child.name.begins_with("Wall"):
				for sub in child.get_children():
					if sub is MeshInstance3D:
						(sub as MeshInstance3D).material_override = stone_mat if sub.name == "WallMesh" else trim_mat

	# 2. Textured Basalt Citadel Floor + Central Aether-Runic Stone Runner
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(38.0, 0.4, 70.0)
	floor_mesh.material = floor_mat
	var floor_inst := MeshInstance3D.new()
	floor_inst.name = "TexturedBasaltFloor"
	floor_inst.mesh = floor_mesh
	floor_inst.position = Vector3(0, -0.195, 0)
	env_root.add_child(floor_inst)

	# Central carved stone runner flagstones (y = 0.01) leading to Elite & Portal
	for iz in range(-14, 15):
		var z_p := float(iz) * 2.0
		var runner := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(5.2, 0.025, 1.8)
		rm.material = trim_mat
		runner.mesh = rm
		runner.position = Vector3(0, 0.012, z_p)
		env_root.add_child(runner)

	var t_mats := TownEnvAssets.get_materials()
	for side in [-2.65, 2.65]:
		var curb := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.32, 0.08, 56.0)
		sm.material = trim_mat
		curb.mesh = sm
		curb.position = Vector3(side, 0.04, -1.0)
		env_root.add_child(curb)
	for lz in [19.0, 7.0, -5.0, -17.0, -27.0]:
		for sx in [-3.4, 3.4]:
			TownEnvAssets.add_ishi_doro_lantern(env_root, Vector3(sx, 0, lz), t_mats)
	# Feudal crimson fortress crest banners beside colonnade piers
	for bz in [14.0, -2.0, -18.0]:
		for bx in [-15.0, 15.0]:
			var bnr := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.06, 2.6, 0.95)
			bm.material = t_mats["banner_crimson"]
			bnr.mesh = bm
			bnr.position = Vector3(bx, 3.6, bz)
			env_root.add_child(bnr)

	# 3. Perimeter Citadel Colonnade Walls (enclosing the hall cleanly outside playable floor)
	for side in [-18.4, 18.4]:
		for iz in range(-3, 4):
			var wall_seg := MeshInstance3D.new()
			var wm := BoxMesh.new()
			wm.size = Vector3(1.4, 6.2, 9.6)
			wm.material = stone_mat
			wall_seg.mesh = wm
			wall_seg.position = Vector3(side, 3.1, float(iz) * 10.0)
			env_root.add_child(wall_seg)

			var cap := MeshInstance3D.new()
			var cm := BoxMesh.new()
			cm.size = Vector3(1.8, 0.5, 9.8)
			cm.material = trim_mat
			cap.mesh = cm
			cap.position = Vector3(side, 6.3, float(iz) * 10.0)
			env_root.add_child(cap)
	_apply_fortress_rain_atmosphere(env_root)

	# 4. Towering Overhead Stone Rib-Arches + Anchored Hanging Chains (nothing floating!)
	for az in [20.0, 6.0, -7.0, -21.0]:
		_build_overhead_dungeon_arch(env_root, az, stone_mat, trim_mat, iron_mat, cyan_rune_mat)

	# 5. Grand Portcullis Gate Piers flanking the iron gate at z = -13 (keeping center path clear!)
	for gx in [-4.0, 4.0]:
		MissionEnvBuilder.add_ruined_pillar(env_root, Vector3(gx, 0, -13.0), 4.2, false, stone_mat, null, cyan_rune_mat, true)

	# 6. Extra North Hall Braziers & Sparks on all braziers
	for bx in [-4.2, 4.2]:
		MissionEnvBuilder.add_brazier(env_root, Vector3(bx, 0, -24.0), iron_mat, fire_mat, true, Color(1.0, 0.62, 0.25), 2.1, 12.0, true)

	# Add sparks to original Brazier2/3/4 positions too
	for sp in [Vector3(3.8, 1.5, 9), Vector3(-3.8, 1.5, -3), Vector3(3.8, 1.5, -15)]:
		MissionEnvBuilder.add_ambient_particles(
			env_root, "BrazierSparks", sp, Vector3(0.15, 0.1, 0.15),
			Color(1.0, 0.72, 0.28, 0.85), 10, 0.9, Vector3(0, 1.6, 0), 0.04, 0.08
		)

	# 7. Arcane Crystal Clusters in Dungeon Alcoves (Violet + Cyan)
	var crystal_spots := [
		{"pos": Vector3(-14.2, 0, 21.0), "mat": violet_crystal_mat, "col": Color(0.65, 0.3, 1.0), "light": true},
		{"pos": Vector3(14.2, 0, 13.0), "mat": cyan_rune_mat, "col": Color(0.25, 0.85, 1.0), "light": true},
		{"pos": Vector3(-14.2, 0, -1.0), "mat": cyan_rune_mat, "col": Color(0.25, 0.85, 1.0), "light": false},
		{"pos": Vector3(14.2, 0, -11.0), "mat": violet_crystal_mat, "col": Color(0.65, 0.3, 1.0), "light": true},
		{"pos": Vector3(14.0, 0, -25.0), "mat": violet_crystal_mat, "col": Color(0.65, 0.3, 1.0), "light": false}
	]
	for cs in crystal_spots:
		MissionEnvBuilder.add_crystal_cluster(env_root, cs["pos"], rng.randf_range(1.05, 1.4), cs["mat"], trim_mat, rng, cs["light"], cs["col"], 1.9, 9.0)

	# 8. Basalt Rubble Clusters & Cracked Sarcophagi/Pedestals
	var rubble_spots := [
		Vector3(-12.5, 0, 24.0), Vector3(12.5, 0, 22.0),
		Vector3(-13.0, 0, 7.0), Vector3(13.0, 0, -2.0),
		Vector3(-12.5, 0, -16.0), Vector3(12.5, 0, -22.0)
	]
	for rp in rubble_spots:
		MissionEnvBuilder.add_rock_cluster(env_root, rp, rng.randf_range(1.0, 1.45), stone_mat, null, rng, true)

	# 9. Floating Arcane Spores & Subterranean Embers
	MissionEnvBuilder.add_ambient_particles(
		env_root, "DungeonArcaneSpores", Vector3(0, 2.2, 0), Vector3(14.0, 1.8, 28.0),
		Color(0.55, 0.45, 1.0, 0.65), 34, 4.2, Vector3(0.04, 0.14, 0.04), 0.04, 0.09
	)


func _build_overhead_dungeon_arch(parent: Node3D, z_pos: float, stone_mat: Material,
		trim_mat: Material, iron_mat: Material, rune_mat: Material) -> void:
	var arch := Node3D.new()
	arch.position = Vector3(0, 0, z_pos)

	for side in [-16.2, 16.2]:
		var pier := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(2.2, 7.4, 1.8)
		pm.material = stone_mat
		pier.mesh = pm
		pier.position = Vector3(side, 3.7, 0)
		arch.add_child(pier)

	var span_beam := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(34.6, 1.1, 1.6)
	sm.material = trim_mat
	span_beam.mesh = sm
	span_beam.position = Vector3(0, 7.4, 0)
	arch.add_child(span_beam)

	var keystone := MeshInstance3D.new()
	var km := BoxMesh.new()
	km.size = Vector3(1.8, 0.85, 1.75)
	km.material = iron_mat
	keystone.mesh = km
	keystone.position = Vector3(0, 7.4, 0)
	arch.add_child(keystone)

	# Hanging iron chains anchored cleanly to the overhead stone beam
	for cx in [-8.5, 8.5]:
		var chain := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.14, 2.4, 0.14)
		cm.material = iron_mat
		chain.mesh = cm
		chain.position = Vector3(cx, 5.7, 0)
		arch.add_child(chain)

	parent.add_child(arch)


func _apply_fortress_rain_atmosphere(env_root: Node3D) -> void:
	var t_mats := TownEnvAssets.get_materials()
	# Give fortress stone floor a rain-slick wet basalt sheen
	var floor_node := env_root.get_node_or_null("TexturedBasaltFloor")
	if floor_node == null:
		floor_node = get_node_or_null("Floor")
	if floor_node is MeshInstance3D:
		var mi := floor_node as MeshInstance3D
		var fm := mi.material_override if mi.material_override else (mi.mesh.surface_get_material(0) if mi.mesh else null)
		if fm is StandardMaterial3D:
			var sm := (fm as StandardMaterial3D).duplicate() as StandardMaterial3D
			sm.roughness = 0.26
			sm.metallic = 0.18
			mi.material_override = sm

	# Slated kawara castle eaves atop both perimeter colonnades + crimson clan banners
	for side in [-18.4, 18.4]:
		var eave := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(2.8, 0.28, 72.0)
		em.material = t_mats["roof_slate"]
		eave.mesh = em
		eave.position = Vector3(side + (0.6 if side < 0.0 else -0.6), 7.05, 0.0)
		eave.rotation.z = -0.32 if side < 0.0 else 0.32
		env_root.add_child(eave)

		for bz in [-20.0, 0.0, 20.0]:
			var banner := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.06, 3.1, 1.05)
			bm.material = t_mats["banner_crimson"]
			banner.mesh = bm
			banner.position = Vector3(side + (1.15 if side < 0.0 else -1.15), 4.6, bz)
			env_root.add_child(banner)

	# Lightweight mobile GPUParticles3D diagonal night rain streaks (<= 64 particles)
	var rain := GPUParticles3D.new()
	rain.name = "FortressNightRain"
	rain.amount = 64
	rain.lifetime = 0.85
	rain.preprocess = 0.6
	rain.position = Vector3(0.0, 11.5, 0.0)
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(17.5, 0.5, 28.0)
	pmat.direction = Vector3(-0.18, -1.0, 0.12).normalized()
	pmat.spread = 3.0
	pmat.initial_velocity_min = 14.0
	pmat.initial_velocity_max = 17.5
	pmat.gravity = Vector3.ZERO
	rain.process_material = pmat

	var drop := BoxMesh.new()
	drop.size = Vector3(0.025, 0.72, 0.025)
	var drop_mat := StandardMaterial3D.new()
	drop_mat.albedo_color = Color(0.68, 0.78, 0.92, 0.42)
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = drop_mat
	rain.draw_pass_1 = drop
	env_root.add_child(rain)
