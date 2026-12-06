class_name Mission2Ruins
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
		GameManager.current_mission_id = 2

	_build_ruins_environment()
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
		var text = "MISSION 2: RUINS — Defeat all ancient monsters (%d / %d remaining)" % [remaining_enemies, total_enemies]
		game_ui.set_objective(text, Color(1.0, 0.85, 0.4))
	else:
		var text = "MISSION 2 COMPLETE! Enter northern portal to return to Town"
		game_ui.set_objective(text, Color(0.3, 1.0, 0.4))


func _on_exit_area_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if is_completed:
			if game_ui != null:
				game_ui.set_objective("RETURNING TO TOWN (+8 COIN REWARD)...", Color(0.2, 1.0, 0.8))
			print("MISSION 2 COMPLETE — RETURNING TO TOWN...")
			GameManager.complete_mission(2)
			GameManager.change_scene_safely("res://scenes/town/town.tscn")
		else:
			if game_ui != null:
				game_ui.set_objective("PORTAL LOCKED! Defeat remaining monsters (%d left)" % remaining_enemies, Color(1.0, 0.3, 0.3))
				get_tree().create_timer(2.0).timeout.connect(_update_ui_status)


# ==========================================
# Procedural Ancient Ruins Environment Overhaul
# ==========================================

func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _get_canyon_height(x: float, z: float) -> float:
	# Playable temple courtyard stays strictly at y = 0.0 inside [-21.5, 21.5] x [-33.5, 33.5]
	var out_x := maxf(absf(x) - 21.5, 0.0)
	var out_z := maxf(absf(z) - 33.5, 0.0)
	var out_d := sqrt(out_x * out_x + out_z * out_z)
	if out_d <= 0.0:
		return 0.0

	# Dramatic sunken canyon moat dipping then rising into steep red-gold sandstone cliffs
	var dip := -2.6 * sin(clampf(out_d / 14.0, 0.0, 1.0) * PI)
	var cliff := _smoothstep(8.0, 34.0, out_d) * (10.5 + 4.5 * sin(x * 0.06) * cos(z * 0.05) + 2.5 * cos(x * 0.12 + z * 0.09))
	if out_d > 42.0:
		var rim := clampf((out_d - 42.0) / 45.0, 0.0, 1.0)
		cliff += rim * rim * 20.0
	return dip + cliff


func _get_canyon_color(x: float, z: float, y: float) -> Color:
	var col_sand := Color(0.29, 0.27, 0.24, 1.0)
	var col_terracotta := Color(0.23, 0.21, 0.19, 1.0)
	var col_slate := Color(0.32, 0.28, 0.26, 1.0)
	var col_moss_sand := Color(0.35, 0.34, 0.23, 1.0)

	var out_x := maxf(absf(x) - 21.5, 0.0)
	var out_z := maxf(absf(z) - 33.5, 0.0)
	if out_x <= 0.0 and out_z <= 0.0:
		if absf(x) < 3.4 and absf(z) < 28.5:
			return Color(0.38, 0.33, 0.28, 1.0) # Flagstone causeway tone
		var edge_t := clampf(maxf(absf(x) / 21.5, absf(z) / 33.5), 0.0, 1.0)
		return col_sand.lerp(col_moss_sand, edge_t * 0.45)

	if y < -0.6:
		return col_slate.lerp(col_terracotta, 0.4)
	if y > 6.0:
		return col_terracotta.lerp(col_sand, _smoothstep(6.0, 18.0, y))
	return col_terracotta


func _build_ruins_environment() -> void:
	var env_root := Node3D.new()
	env_root.name = "RuinsEnvironmentArt"
	add_child(env_root)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261202

	# Cached procedural sandstone & weathered masonry materials
	var floor_mat := MissionEnvBuilder.make_textured_material(
		"ruins_sandstone_floor", Color(0.84, 0.80, 0.75), Color(1.0, 0.96, 0.90),
		0.88, 0.0, 0.09, 2.0, 0.50, 0.38, true
	)
	var stone_mat := MissionEnvBuilder.make_textured_material(
		"ruins_temple_stone", Color(0.40, 0.34, 0.27), Color(0.52, 0.44, 0.35),
		0.86, 0.0, 0.08, 2.2, 0.60, 0.55, false, FastNoiseLite.TYPE_CELLULAR
	)
	var trim_mat := MissionEnvBuilder.make_textured_material(
		"ruins_dark_trim", Color(0.25, 0.22, 0.20), Color(0.34, 0.29, 0.25),
		0.82, 0.08, 0.10, 2.0, 0.55, 0.6
	)
	var flagstone_mat := MissionEnvBuilder.make_textured_material(
		"ruins_flagstone", Color(0.32, 0.28, 0.25), Color(0.44, 0.38, 0.32),
		0.82, 0.05, 0.12, 2.4, 0.58, 0.7, false, FastNoiseLite.TYPE_CELLULAR
	)
	var moss_mat := MissionEnvBuilder.make_textured_material(
		"ruins_dry_moss", Color(0.24, 0.31, 0.17), Color(0.34, 0.40, 0.22), 0.92, 0.0, 0.12, 1.4, 0.35, 0.8
	)
	_build_feudal_war_banners(env_root)
	var bark_mat := MissionEnvBuilder.make_textured_material(
		"ruins_dry_bark", Color(0.26, 0.20, 0.15), Color(0.38, 0.30, 0.22), 0.92, 0.0, 0.14, 2.2, 0.6, 0.8
	)
	var olive_leaf := MissionEnvBuilder.make_textured_material(
		"ruins_olive_leaf", Color(0.24, 0.33, 0.18), Color(0.36, 0.44, 0.24), 0.84, 0.0, 0.10, 1.2, 0.35, 0.7
	)
	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.16, 0.15, 0.17)
	iron_mat.metallic = 0.85
	iron_mat.roughness = 0.36

	var fire_mat := StandardMaterial3D.new()
	fire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire_mat.albedo_color = Color(1.0, 0.62, 0.2)
	fire_mat.emission_enabled = true
	fire_mat.emission = Color(1.0, 0.52, 0.15)
	fire_mat.emission_energy_multiplier = 2.6

	var rune_mat := StandardMaterial3D.new()
	rune_mat.albedo_color = Color(0.25, 0.85, 0.88)
	rune_mat.emission_enabled = true
	rune_mat.emission = Color(0.22, 0.86, 0.92)
	rune_mat.emission_energy_multiplier = 2.0

	var banner_mat := StandardMaterial3D.new()
	banner_mat.albedo_color = Color(0.55, 0.15, 0.15)
	banner_mat.roughness = 0.85

	# 1. Outer Sandstone Canyon & Distant Mountain Skyline
	MissionEnvBuilder.build_terrain_mesh(
		env_root, "OuterCanyonTerrain", 240.0, 240.0, 54, 54,
		func(x: float, z: float) -> float:
			if absf(x) < 21.0 and absf(z) < 33.0:
				return -0.35
			return _get_canyon_height(x, z),
		Callable(self, "_get_canyon_color"),
		floor_mat, false, Vector3.ZERO
	)
	MissionEnvBuilder.build_mountain_ring(
		env_root, Color(0.15, 0.16, 0.20), Color(0.32, 0.28, 0.26),
		92.0, 178.0, 22.0, 56.0, -5.0, 8822, 26
	)

	# 2. Textured Courtyard Floor Overlay + Flagstone Causeway Pavers
	var courtyard_mesh := BoxMesh.new()
	courtyard_mesh.size = Vector3(44.0, 0.4, 68.0)
	courtyard_mesh.material = MissionEnvBuilder.make_textured_material(
		"ruins_courtyard_surface", Color(0.24, 0.25, 0.24), Color(0.35, 0.36, 0.33),
		0.90, 0.0, 0.08, 2.0, 0.55, 0.35, false
	)
	var courtyard := MeshInstance3D.new()
	courtyard.name = "TexturedCourtyard"
	courtyard.mesh = courtyard_mesh
	courtyard.position = Vector3(0, -0.195, 0)
	env_root.add_child(courtyard)

	# Stepped stone causeway slabs with border curbs along central path (y = 0.01)
	for iz in range(-13, 14):
		var z_pos := float(iz) * 2.1
		var slab := MeshInstance3D.new()
		var s_mesh := BoxMesh.new()
		s_mesh.size = Vector3(5.8 + rng.randf_range(-0.2, 0.2), 0.025, 1.85)
		s_mesh.material = flagstone_mat
		slab.mesh = s_mesh
		slab.position = Vector3(rng.randf_range(-0.08, 0.08), 0.012, z_pos)
		env_root.add_child(slab)

	# Low curb stones lining the causeway
	for side in [-3.15, 3.15]:
		for iz in range(-9, 10):
			if iz % 3 == 0:
				continue
			var curb := MeshInstance3D.new()
			var cm := BoxMesh.new()
			cm.size = Vector3(0.45, 0.09, 2.1)
			cm.material = trim_mat
			curb.mesh = cm
			curb.position = Vector3(side, 0.045, float(iz) * 2.8)
			env_root.add_child(curb)

	# 3. Grand Ruined Torii Sanctuary Archway & Grounded Canyon Cliffs (zero floating pillars!)
	var t_mats := TownEnvAssets.get_materials()
	MissionEnvBuilder.add_stone_archway(env_root, Vector3(0, 0, -8.5), 0.0, 11.2, 5.2, stone_mat, trim_mat, rune_mat, true)
	TownEnvAssets.add_feudal_torii_arch(env_root, Vector3(0, 0, -23.5), 0.0, t_mats, 1.15)
	for lx in [-3.8, 3.8]:
		for lz in [14.0, -14.0]:
			TownEnvAssets.add_ishi_doro_lantern(env_root, Vector3(lx, 0, lz), t_mats)

	# Distant canyon arches sunk cleanly into terrain slope
	for side_x in [-29.0, 29.0]:
		for az in [-18.0, 0.0, 18.0]:
			var gy := _get_canyon_height(side_x, az) - 1.35
			MissionEnvBuilder.add_stone_archway(env_root, Vector3(side_x, gy, az), PI * 0.5, 9.0, 7.6, stone_mat, trim_mat, null, false)

	# 4. Corner Colonnade Pillars & Obelisks
	var extra_pillars := [
		{"pos": Vector3(-8.2, 0, 20.0), "h": 4.2, "broken": false},
		{"pos": Vector3(8.2, 0, 20.0), "h": 3.4, "broken": true},
		{"pos": Vector3(-8.2, 0, -21.0), "h": 4.4, "broken": false},
		{"pos": Vector3(8.2, 0, -21.0), "h": 3.8, "broken": true},
		{"pos": Vector3(-15.0, 0, 4.0), "h": 3.2, "broken": true},
		{"pos": Vector3(15.0, 0, 4.0), "h": 3.6, "broken": false}
	]
	for p_data in extra_pillars:
		MissionEnvBuilder.add_ruined_pillar(env_root, p_data["pos"], p_data["h"], p_data["broken"], stone_mat, moss_mat, rune_mat, true)

	# 5. Stone Fire Braziers along the causeway (warm amber firelight + sparks)
	var brazier_spots := [
		Vector3(-3.8, 0, 19.0),
		Vector3(3.8, 0, 19.0),
		Vector3(-4.0, 0, -4.5),
		Vector3(4.0, 0, -4.5),
		Vector3(-4.2, 0, -23.0),
		Vector3(4.2, 0, -23.0)
	]
	for i in range(brazier_spots.size()):
		# Keep OmniLight count <= 4 for mobile performance; sparks on all!
		MissionEnvBuilder.add_brazier(env_root, brazier_spots[i], iron_mat, fire_mat, i < 4, Color(1.0, 0.65, 0.25), 1.9, 11.0, true)

	# 6. Tattered Crimson Banners beside main pillars
	for bx in [-5.8, 5.8]:
		var pole := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.05
		pm.bottom_radius = 0.06
		pm.height = 3.8
		pm.material = iron_mat
		pole.mesh = pm
		pole.position = Vector3(bx, 1.9, 2.7)
		env_root.add_child(pole)

		var cloth := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.75, 1.8, 0.04)
		cm.material = banner_mat
		cloth.mesh = cm
		cloth.position = Vector3(bx, 2.6, 2.75)
		env_root.add_child(cloth)

	# 7. Gnarled Desert Trees, Sandstone Boulders & Dry Scrub Tufts
	var tree_spots := [
		Vector3(-15.5, 0, 24.0), Vector3(16.0, 0, 22.0),
		Vector3(-16.5, 0, -14.0), Vector3(16.0, 0, -18.0),
		Vector3(-14.0, 0, -28.0), Vector3(14.5, 0, -27.0)
	]
	for tp in tree_spots:
		TownEnvAssets.add_town_birch_or_maple(env_root, tp, rng.randf_range(0.95, 1.25), true, rng, true)

	var boulder_spots := [
		Vector3(-12.5, 0, 26.0), Vector3(12.0, 0, 24.0),
		Vector3(-15.0, 0, 10.0), Vector3(15.5, 0, 9.0),
		Vector3(-14.5, 0, -18.0), Vector3(14.5, 0, -21.0),
		Vector3(-11.0, 0, -29.0), Vector3(11.0, 0, -29.0)
	]
	for bp in boulder_spots:
		MissionEnvBuilder.add_rock_cluster(env_root, bp, rng.randf_range(1.0, 1.6), stone_mat, moss_mat, rng, true)

	# Apply procedural sandstone texture to existing RuinsProps Wall1..4 meshes
	var ruins_props := get_node_or_null("RuinsProps")
	if ruins_props != null:
		for child in ruins_props.get_children():
			if child.name.begins_with("Wall"):
				for sub in child.get_children():
					if sub is MeshInstance3D and sub.name != "Moss":
						(sub as MeshInstance3D).material_override = stone_mat if sub.name != "Top" else trim_mat

	# Batched warm desert scrub tufts (1 draw call)
	var scrub_transforms: Array[Transform3D] = []
	for _i in range(420):
		var gx := rng.randf_range(-20.0, 20.0)
		var gz := rng.randf_range(-32.0, 32.0)
		if absf(gx) < 3.6:
			continue
		var sc := rng.randf_range(0.65, 1.1)
		scrub_transforms.append(Transform3D(Basis.from_euler(Vector3(0, rng.randf_range(0, TAU), 0)).scaled(Vector3(sc, sc, sc)), Vector3(gx, 0.0, gz)))
		if scrub_transforms.size() >= 260:
			break
	MissionEnvBuilder.build_grass_multimesh(env_root, scrub_transforms, Color(0.28, 0.29, 0.16), Color(0.56, 0.34, 0.16), 0.36, 0.28)

	# 8. Atmospheric autumn maple petals & ember motes
	MissionEnvBuilder.add_ambient_particles(
		env_root, "AutumnMapleLeaves", Vector3(0, 3.2, 0), Vector3(18.0, 2.0, 30.0),
		Color(0.88, 0.30, 0.16, 0.72), 34, 5.2, Vector3(0.24, -0.42, 0.10), 0.05, 0.10
	)


func _build_feudal_war_banners(parent: Node3D) -> void:
	var t_mats := TownEnvAssets.get_materials()
	# Feudal crimson nobori banners flanking the temple ruin courtyard
	var spots := [
		Vector3(-8.5, 0.0, 14.0), Vector3(8.5, 0.0, 14.0),
		Vector3(-9.5, 0.0, -4.0), Vector3(9.5, 0.0, -4.0),
		Vector3(-8.0, 0.0, -18.0), Vector3(8.0, 0.0, -18.0)
	]
	for sp in spots:
		var gy := _get_canyon_height(sp.x, sp.z)
		var pole := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.06
		pm.bottom_radius = 0.09
		pm.height = 4.6
		pm.radial_segments = 6
		pm.material = t_mats["wood_charred"]
		pole.mesh = pm
		pole.position = Vector3(sp.x, gy + 2.3, sp.z)
		parent.add_child(pole)

		var cloth := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.95, 2.75, 0.05)
		fm.material = t_mats["banner_crimson"]
		cloth.mesh = fm
		cloth.position = Vector3(sp.x + (-0.54 if sp.x < 0.0 else 0.54), gy + 2.85, sp.z)
		parent.add_child(cloth)
