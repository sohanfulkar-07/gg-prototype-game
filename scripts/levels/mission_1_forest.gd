class_name Mission1Forest
extends Node3D

signal mission_completed
signal objective_updated(remaining: int, total: int)

@export var total_enemies: int = 5
var remaining_enemies: int = 5
var is_completed: bool = false

# Node References
@onready var enemies_container: Node3D = get_node_or_null("Enemies")
@onready var exit_area: Area3D = get_node_or_null("ExitArea")
@onready var game_ui: GameUI = get_node_or_null("GameUI")
@onready var portal_mesh: MeshInstance3D = get_node_or_null("ExitArea/PortalMesh")


func _ready() -> void:
	set_meta("preserve_mission_lighting", true)
	if GameManager != null:
		GameManager.current_mission_id = 1

	_build_forest_environment()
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
		var text = "MISSION 1: FOREST — Defeat all enemies (%d / %d remaining)" % [remaining_enemies, total_enemies]
		game_ui.set_objective(text, Color(1.0, 0.9, 0.4))
	else:
		var text = "MISSION 1 COMPLETE! Enter northern portal to return to Town"
		game_ui.set_objective(text, Color(0.3, 1.0, 0.4))


func _on_exit_area_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if is_completed:
			if game_ui != null:
				game_ui.set_objective("RETURNING TO TOWN (+5 COIN REWARD)...", Color(0.2, 1.0, 0.8))
			print("MISSION 1 COMPLETE — RETURNING TO TOWN...")
			GameManager.complete_mission(1)
			GameManager.change_scene_safely("res://scenes/town/town.tscn")
		else:
			if game_ui != null:
				game_ui.set_objective("PORTAL LOCKED! Defeat remaining enemies (%d left)" % remaining_enemies, Color(1.0, 0.3, 0.3))
				get_tree().create_timer(2.0).timeout.connect(_update_ui_status)


# ==========================================
# Procedural Forest Environment Overhaul
# ==========================================

func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _get_trail_center_x(z: float) -> float:
	# Keep spawn (z=25) and portal (z=-28) centered, gently curve in mid-forest
	var end_fade := 1.0 - _smoothstep(18.0, 27.0, absf(z))
	return 1.35 * sin(z * 0.09) * end_fade


func _get_stream_center_x(z: float) -> float:
	return 15.8 + 1.8 * sin(z * 0.08 + 0.5)


func _get_forest_height(x: float, z: float) -> float:
	# Exact elevation bands preserving player, enemy, shrine, and portal positions:
	# z >= 9: y = 0.0 | z in [-11, 3]: y = 0.3 | z <= -16: y = 0.1
	var base_y := 0.0
	if z > 3.0:
		base_y = lerpf(0.3, 0.0, _smoothstep(3.0, 9.0, z))
	elif z > -11.0:
		base_y = 0.3
	else:
		base_y = lerpf(0.3, 0.1, _smoothstep(-11.0, -16.0, z))

	# Gentle outer border undulation inside playable clearing (keeps combat lanes flat)
	var dist_center := maxf(absf(x) - 10.0, 0.0)
	var clearing_undulate := 0.0
	if dist_center > 0.0 and absf(x) < 22.0 and absf(z) < 35.0:
		clearing_undulate = clampf(dist_center / 10.0, 0.0, 1.0) * (0.45 * sin(x * 0.25) * cos(z * 0.2))

	# Carve shallow woodland stream bed on eastern flank (x ~ 15.8)
	var stream_d := absf(x - _get_stream_center_x(z))
	var stream_carve := 0.0
	if stream_d < 3.8 and absf(z) < 36.0:
		var st := 1.0 - (stream_d / 3.8)
		stream_carve = -0.85 * st * st

	# Outer forest hills rising naturally beyond playable boundaries
	var out_x := maxf(absf(x) - 21.5, 0.0)
	var out_z := maxf(absf(z) - 34.5, 0.0)
	var out_dist := sqrt(out_x * out_x + out_z * out_z)
	var hill_y := 0.0
	if out_dist > 0.0:
		var ramp := _smoothstep(0.0, 26.0, out_dist)
		hill_y = ramp * (5.5 + 3.2 * sin(x * 0.055 + 0.4) * cos(z * 0.05) + 2.2 * sin(x * 0.11 - z * 0.08))
		if out_dist > 36.0:
			var rim := clampf((out_dist - 36.0) / 45.0, 0.0, 1.0)
			hill_y += rim * rim * 18.0

	return base_y + clearing_undulate + stream_carve + hill_y


func _get_forest_color(x: float, z: float, y: float) -> Color:
	var col_meadow := Color(0.16, 0.29, 0.14, 1.0)
	var col_moss := Color(0.11, 0.22, 0.12, 1.0)
	var col_path := Color(0.36, 0.26, 0.17, 1.0)
	var col_path_edge := Color(0.24, 0.24, 0.15, 1.0)
	var col_riverbed := Color(0.22, 0.24, 0.22, 1.0)
	var col_hill := Color(0.15, 0.26, 0.14, 1.0)
	var col_rock := Color(0.32, 0.33, 0.31, 1.0)

	var c := col_meadow.lerp(col_moss, 0.5 + 0.5 * sin(x * 0.18 + z * 0.14))

	# Dirt trail coloring
	if absf(z) < 33.0:
		var d_trail := absf(x - _get_trail_center_x(z))
		if d_trail < 2.4:
			c = col_path
		elif d_trail < 3.6:
			c = col_path.lerp(col_path_edge, _smoothstep(2.4, 3.6, d_trail))
			c = c.lerp(col_meadow, _smoothstep(2.8, 3.6, d_trail))

	# Stream pebble/mud bank coloring
	var d_stream := absf(x - _get_stream_center_x(z))
	if d_stream < 3.8 and absf(z) < 36.0:
		c = col_riverbed.lerp(col_moss, _smoothstep(1.2, 3.8, d_stream))

	# Outer hills & rocky ridges
	if y > 6.5:
		c = col_hill.lerp(col_rock, _smoothstep(6.5, 16.0, y))
	elif y > 1.8:
		c = c.lerp(col_hill, _smoothstep(1.8, 6.5, y))

	return c


func _build_forest_environment() -> void:
	var env_root := Node3D.new()
	env_root.name = "ForestEnvironmentArt"
	add_child(env_root)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261201

	# Procedural PBR Materials (cached & triplanar)
	var terrain_mat := MissionEnvBuilder.make_textured_material(
		"forest_terrain", Color(0.84, 0.88, 0.82), Color(1.0, 1.0, 1.0),
		0.90, 0.0, 0.08, 1.6, 0.45, 0.32, true
	)
	var bark_mat := MissionEnvBuilder.make_textured_material(
		"forest_bark", Color(0.24, 0.16, 0.10), Color(0.36, 0.24, 0.15),
		0.92, 0.0, 0.12, 2.2, 0.65, 0.8
	)
	var leaf_dark := MissionEnvBuilder.make_textured_material(
		"forest_leaf_dark", Color(0.11, 0.26, 0.14), Color(0.18, 0.36, 0.18), 0.85, 0.0, 0.10, 1.2, 0.35, 0.7
	)
	var leaf_mid := MissionEnvBuilder.make_textured_material(
		"forest_leaf_mid", Color(0.18, 0.38, 0.19), Color(0.28, 0.50, 0.24), 0.82, 0.0, 0.10, 1.2, 0.35, 0.7
	)
	var leaf_light := MissionEnvBuilder.make_textured_material(
		"forest_leaf_light", Color(0.28, 0.52, 0.23), Color(0.42, 0.64, 0.28), 0.78, 0.0, 0.10, 1.2, 0.35, 0.7
	)
	var pine_dark := MissionEnvBuilder.make_textured_material(
		"forest_pine_dark", Color(0.09, 0.22, 0.14), Color(0.14, 0.30, 0.18), 0.84, 0.0, 0.11, 1.4, 0.4, 0.75
	)
	var pine_mid := MissionEnvBuilder.make_textured_material(
		"forest_pine_mid", Color(0.14, 0.30, 0.19), Color(0.20, 0.40, 0.23), 0.82, 0.0, 0.11, 1.4, 0.4, 0.75
	)
	var rock_mat := MissionEnvBuilder.make_textured_material(
		"forest_granite", Color(0.34, 0.36, 0.38), Color(0.48, 0.50, 0.49),
		0.88, 0.0, 0.09, 2.4, 0.65, 0.5, false, FastNoiseLite.TYPE_CELLULAR
	)
	var moss_mat := MissionEnvBuilder.make_textured_material(
		"forest_moss", Color(0.18, 0.35, 0.18), Color(0.28, 0.46, 0.24), 0.92, 0.0, 0.12, 1.5, 0.4, 0.8
	)
	var shrine_stone := MissionEnvBuilder.make_textured_material(
		"forest_shrine_stone", Color(0.32, 0.35, 0.34), Color(0.44, 0.46, 0.44),
		0.84, 0.0, 0.08, 2.0, 0.55, 0.6, false, FastNoiseLite.TYPE_CELLULAR
	)
	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.18, 0.20, 0.24)
	iron_mat.metallic = 0.85
	iron_mat.roughness = 0.35

	var lantern_glow := StandardMaterial3D.new()
	lantern_glow.albedo_color = Color(1.0, 0.88, 0.55)
	lantern_glow.emission_enabled = true
	lantern_glow.emission = Color(1.0, 0.78, 0.38)
	lantern_glow.emission_energy_multiplier = 2.4

	var mushroom_mat := StandardMaterial3D.new()
	mushroom_mat.albedo_color = Color(0.88, 0.78, 0.52)
	mushroom_mat.emission_enabled = true
	mushroom_mat.emission = Color(0.45, 0.92, 0.75)
	mushroom_mat.emission_energy_multiplier = 0.85

	# 1. Playable high-resolution terrain + seamless surrounding forest hills
	MissionEnvBuilder.build_terrain_mesh(
		env_root, "PlayableForestTerrain", 64.0, 82.0, 56, 72,
		Callable(self, "_get_forest_height"), Callable(self, "_get_forest_color"),
		terrain_mat, true, Vector3.ZERO
	)
	MissionEnvBuilder.build_terrain_mesh(
		env_root, "OuterWildernessTerrain", 240.0, 240.0, 48, 48,
		func(x: float, z: float) -> float:
			if absf(x) < 28.0 and absf(z) < 38.0:
				return _get_forest_height(x, z) - 0.6
			return _get_forest_height(x, z),
		Callable(self, "_get_forest_color"),
		terrain_mat, false, Vector3.ZERO
	)

	# 2. Distant misty mountain skyline (soft atmospheric slate-teal peaks)
	MissionEnvBuilder.build_mountain_ring(
		env_root, Color(0.16, 0.28, 0.28), Color(0.34, 0.48, 0.50),
		98.0, 180.0, 22.0, 52.0, -4.0, 7711, 28
	)

	# 3. Woodland stream & mini waterfall on eastern flank
	_build_forest_stream_and_waterfall(env_root, rock_mat, moss_mat)

	# 4. Upgrade Ancient Forest Shrine at (-7.5, 0.3, -4.0)
	_build_forest_shrine(env_root, Vector3(-7.5, 0.3, -4.0), shrine_stone, moss_mat)

	# 5. Feudal Stone Lanterns & Sanctuary Torii Gate framing the woodland path
	var t_mats := TownEnvAssets.get_materials()
	TownEnvAssets.add_feudal_torii_arch(env_root, Vector3(0.0, _get_forest_height(0.0, -23.5), -23.5), 0.0, t_mats, 1.05)
	var lantern_coords := [
		Vector3(3.4, 0.0, 19.0),
		Vector3(-3.6, 0.0, 6.0),
		Vector3(3.8, 0.0, -9.0),
		Vector3(-3.5, 0.0, -21.0)
	]
	for idx in range(lantern_coords.size()):
		var lp: Vector3 = lantern_coords[idx]
		lp.y = _get_forest_height(lp.x, lp.z)
		TownEnvAssets.add_ishi_doro_lantern(env_root, lp, t_mats)

	# 6. Feudal Woodland Mix: Sakura Cherry Blossoms, Bamboo Groves, Autumn Maples & Pines
	var inner_tree_spots := [
		Vector2(-9.5, 22.0), Vector2(10.0, 20.0), Vector2(-14.5, 11.0), Vector2(11.5, 8.0),
		Vector2(-15.5, -1.0), Vector2(11.5, -5.0), Vector2(-12.5, -13.0), Vector2(11.0, -15.0),
		Vector2(-13.5, -24.0), Vector2(10.5, -26.0), Vector2(-17.0, 24.0), Vector2(18.5, 14.0),
		Vector2(-17.5, -18.0), Vector2(18.5, -21.0), Vector2(-7.5, 29.0), Vector2(7.5, 29.0)
	]
	for i in range(inner_tree_spots.size()):
		var sp: Vector2 = inner_tree_spots[i]
		var py := _get_forest_height(sp.x, sp.y)
		var sc := rng.randf_range(0.95, 1.28)
		match i % 4:
			0:
				TownEnvAssets.add_town_pine(env_root, Vector3(sp.x, py, sp.y), sc, rng, true)
			1:
				TownEnvAssets.add_sakura_tree(env_root, Vector3(sp.x, py, sp.y), sc, rng, true)
			2:
				TownEnvAssets.add_town_birch_or_maple(env_root, Vector3(sp.x, py, sp.y), sc, true, rng, true)
			_:
				TownEnvAssets.add_bamboo_clump(env_root, Vector3(sp.x, py, sp.y), sc, rng, true)

	# Outer forest ring (no collision needed beyond boundaries)
	for i in range(56):
		var ang := rng.randf_range(0.0, TAU)
		var rx := rng.randf_range(24.0, 62.0)
		var rz := rng.randf_range(36.0, 74.0)
		var px := cos(ang) * rx
		var pz := sin(ang) * rz
		if absf(px) < 22.5 and absf(pz) < 35.5:
			continue
		var py := _get_forest_height(px, pz)
		var sc := rng.randf_range(1.08, 1.65)
		if i % 3 == 0:
			TownEnvAssets.add_town_pine(env_root, Vector3(px, py, pz), sc, rng, false)
		elif i % 3 == 1:
			TownEnvAssets.add_sakura_tree(env_root, Vector3(px, py, pz), sc * 0.92, rng, false)
		else:
			TownEnvAssets.add_town_oak(env_root, Vector3(px, py, pz), sc * 0.95, rng, false)

	MissionEnvBuilder.add_ambient_particles(
		env_root, "ForestSakuraPetals", Vector3(0.0, 4.5, 0.0), Vector3(18.0, 2.0, 26.0),
		Color(0.96, 0.72, 0.80, 0.82), 32, 6.0, Vector3(0.45, -0.55, 0.20), 0.06, 0.11
	)

	# 7. Mossy boulders, fallen logs & mushrooms
	var boulder_spots := [
		Vector2(-5.4, 16.0), Vector2(6.5, 12.0), Vector2(-9.5, 6.0), Vector2(9.2, 2.0),
		Vector2(-10.5, -9.5), Vector2(9.5, -11.5), Vector2(-8.8, -21.0), Vector2(8.5, -23.0),
		Vector2(12.8, 17.5), Vector2(12.6, -2.5), Vector2(12.8, -19.0), Vector2(-15.0, 17.0)
	]
	for sp in boulder_spots:
		var py := _get_forest_height(sp.x, sp.y)
		MissionEnvBuilder.add_rock_cluster(env_root, Vector3(sp.x, py, sp.y), rng.randf_range(0.85, 1.45), rock_mat, moss_mat, rng, true)

	MissionEnvBuilder.add_fallen_log(env_root, Vector3(7.2, _get_forest_height(7.2, 16.5), 16.5), 0.45, 3.2, bark_mat, moss_mat, mushroom_mat, true)
	MissionEnvBuilder.add_fallen_log(env_root, Vector3(-11.2, _get_forest_height(-11.2, 1.5), 1.5), -0.35, 3.6, bark_mat, moss_mat, mushroom_mat, true)
	MissionEnvBuilder.add_fallen_log(env_root, Vector3(7.8, _get_forest_height(7.8, -14.0), -14.0), 0.7, 2.9, bark_mat, moss_mat, mushroom_mat, true)

	# 8. Organic Multi-Sphere Shrubs + Batched Grass Field
	var bush_spots := [
		Vector2(-4.6, 12.5), Vector2(4.9, 4.2), Vector2(-5.6, -8.2),
		Vector2(5.4, -22.0), Vector2(-6.5, 21.0), Vector2(7.4, -5.0),
		Vector2(-10.2, 16.0), Vector2(9.2, -13.5), Vector2(-8.0, -19.5)
	]
	for bp in bush_spots:
		var by := _get_forest_height(bp.x, bp.y)
		MissionEnvBuilder.add_organic_bush(env_root, Vector3(bp.x, by, bp.y), rng.randf_range(0.9, 1.3), leaf_dark, leaf_mid, rng, true)

	var grass_transforms: Array[Transform3D] = []
	for _i in range(720):
		var gx := rng.randf_range(-20.5, 20.5)
		var gz := rng.randf_range(-33.5, 32.0)
		if absf(gx - _get_trail_center_x(gz)) < 2.9:
			continue
		if absf(gx - _get_stream_center_x(gz)) < 2.4:
			continue
		if Vector2(gx, gz).distance_to(Vector2(-7.5, -4.0)) < 3.8:
			continue
		var gy := _get_forest_height(gx, gz)
		var sc := rng.randf_range(0.7, 1.2)
		var t := Transform3D(Basis.from_euler(Vector3(0, rng.randf_range(0, TAU), 0)).scaled(Vector3(sc, sc, sc)), Vector3(gx, gy, gz))
		grass_transforms.append(t)
		if grass_transforms.size() >= 540:
			break
	MissionEnvBuilder.build_grass_multimesh(env_root, grass_transforms, Color(0.20, 0.38, 0.19), Color(0.36, 0.58, 0.26), 0.36, 0.30)

	# 9. Ambient Forest Fireflies & Falling Leaves
	MissionEnvBuilder.add_ambient_particles(
		env_root, "ForestFireflies", Vector3(0, 1.8, 0), Vector3(16.0, 1.4, 28.0),
		Color(0.75, 1.0, 0.55, 0.75), 32, 4.5, Vector3(0.05, 0.12, 0.03), 0.05, 0.10
	)
	MissionEnvBuilder.add_ambient_particles(
		env_root, "FallingLeaves", Vector3(0, 6.0, 0), Vector3(18.0, 1.0, 28.0),
		Color(0.42, 0.72, 0.30, 0.8), 24, 5.5, Vector3(0.18, -0.75, 0.12), 0.06, 0.11
	)
	_build_feudal_grove_accents(env_root)


func _build_feudal_grove_accents(parent: Node3D) -> void:
	var t_mats := TownEnvAssets.get_materials()
	# Mossy bamboo shrine posts along the sacred forest trail
	for pz in [22.0, 11.0, -1.0, -14.0]:
		var cx := _get_trail_center_x(pz)
		for side in [-2.8, 2.8]:
			var px: float = cx + side
			var py := _get_forest_height(px, pz)
			var post := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.09
			pm.bottom_radius = 0.11
			pm.height = 1.65
			pm.radial_segments = 6
			pm.material = t_mats["wood_charred"]
			post.mesh = pm
			post.position = Vector3(px, py + 0.82, pz)
			parent.add_child(post)

			var cap := MeshInstance3D.new()
			var cm := BoxMesh.new()
			cm.size = Vector3(0.28, 0.10, 0.28)
			cm.material = t_mats["roof_slate"]
			cap.mesh = cm
			cap.position = Vector3(px, py + 1.68, pz)
			parent.add_child(cap)

	# Soft diagonal forest sunbeams over shrine & stream clearing
	var ray_mat := StandardMaterial3D.new()
	ray_mat.albedo_color = Color(1.0, 0.92, 0.70, 0.042)
	ray_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ray_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ray_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ray_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	for rp in [Vector3(-6.5, 11.2, -4.0), Vector3(2.5, 11.5, 6.0), Vector3(5.0, 11.8, -16.0)]:
		var ray := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.75
		rm.bottom_radius = 2.8
		rm.height = 24.0
		rm.radial_segments = 8
		rm.material = ray_mat
		ray.mesh = rm
		ray.position = rp
		ray.rotation = Vector3(0.18, 0.0, -0.32)
		parent.add_child(ray)


func _build_forest_stream_and_waterfall(parent: Node3D, rock_mat: Material, moss_mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var segments := 38
	var z_start := -35.0
	var z_end := 35.0
	var z_step := (z_end - z_start) / float(segments)
	var half_w := 2.2

	for i in range(segments):
		var za := z_start + i * z_step
		var zb := za + z_step
		var xa := _get_stream_center_x(za)
		var xb := _get_stream_center_x(zb)
		var ya := _get_forest_height(xa, za) + 0.34
		var yb := _get_forest_height(xb, zb) + 0.34

		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0, float(i) * 0.25))
		st.add_vertex(Vector3(xa - half_w, ya, za))
		st.set_uv(Vector2(1, float(i) * 0.25))
		st.add_vertex(Vector3(xa + half_w, ya, za))
		st.set_uv(Vector2(0, float(i + 1) * 0.25))
		st.add_vertex(Vector3(xb - half_w, yb, zb))

		st.set_uv(Vector2(1, float(i) * 0.25))
		st.add_vertex(Vector3(xa + half_w, ya, za))
		st.set_uv(Vector2(1, float(i + 1) * 0.25))
		st.add_vertex(Vector3(xb + half_w, yb, zb))
		st.set_uv(Vector2(0, float(i + 1) * 0.25))
		st.add_vertex(Vector3(xb - half_w, yb, zb))

	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.14, 0.56, 0.68, 0.78)
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.roughness = 0.08
	water_mat.metallic = 0.22
	water_mat.metallic_specular = 0.9

	var water := MeshInstance3D.new()
	water.name = "WoodlandStream"
	water.mesh = st.commit()
	water.material_override = water_mat
	parent.add_child(water)

	# Mossy slate river stepping stones at trail crossings
	for cross_z in [2.5, -11.5]:
		var scx := _get_stream_center_x(cross_z)
		for si in range(-2, 3):
			var sx: float = scx + float(si) * 0.85
			var sy := _get_forest_height(sx, cross_z) + 0.36
			var stone := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.36
			sm.bottom_radius = 0.44
			sm.height = 0.20
			sm.radial_segments = 7
			sm.material = rock_mat
			stone.mesh = sm
			stone.scale = Vector3(1.1, 1.0, 0.85)
			stone.position = Vector3(sx, sy, cross_z + sin(float(si)) * 0.16)
			parent.add_child(stone)

	# Cascading cliff waterfall at northern end of stream (x ~ 17, z ~ -34)
	var wf_pos := Vector3(_get_stream_center_x(-34.0), 2.2, -34.5)
	var wf_mesh := CylinderMesh.new()
	wf_mesh.top_radius = 1.05
	wf_mesh.bottom_radius = 1.35
	wf_mesh.height = 5.4
	wf_mesh.radial_segments = 8
	var wf_mat := StandardMaterial3D.new()
	wf_mat.albedo_color = Color(0.24, 0.64, 0.78, 0.72)
	wf_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wf_mat.emission_enabled = true
	wf_mat.emission = Color(0.18, 0.55, 0.72)
	wf_mat.emission_energy_multiplier = 0.25
	wf_mat.roughness = 0.08
	wf_mesh.material = wf_mat

	var wf := MeshInstance3D.new()
	wf.name = "Waterfall"
	wf.mesh = wf_mesh
	wf.scale = Vector3(1.0, 1.0, 0.35)
	wf.position = wf_pos
	wf.rotation.x = 0.14
	parent.add_child(wf)

	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	MissionEnvBuilder.add_rock_cluster(parent, wf_pos + Vector3(-1.8, -1.8, 0.2), 1.6, rock_mat, moss_mat, rng, false)
	MissionEnvBuilder.add_rock_cluster(parent, wf_pos + Vector3(1.8, -1.8, 0.2), 1.6, rock_mat, moss_mat, rng, false)
	MissionEnvBuilder.add_ambient_particles(
		parent, "WaterfallMist", wf_pos + Vector3(0, -2.1, 1.2), Vector3(1.4, 0.4, 1.0),
		Color(0.8, 0.95, 1.0, 0.55), 18, 1.4, Vector3(0, 0.8, 0.2), 0.12, 0.25
	)


func _build_forest_shrine(parent: Node3D, pos: Vector3, stone_mat: Material, moss_mat: Material) -> void:
	var shrine := Node3D.new()
	shrine.name = "AncientAetherShrine"
	shrine.position = pos

	var aether_mat := StandardMaterial3D.new()
	aether_mat.albedo_color = Color(0.28, 0.92, 0.88)
	aether_mat.emission_enabled = true
	aether_mat.emission = Color(0.22, 0.88, 0.85)
	aether_mat.emission_energy_multiplier = 2.6
	aether_mat.roughness = 0.18

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(0.88, 0.72, 0.28)
	gold_mat.metallic = 0.88
	gold_mat.roughness = 0.25

	# Mossy floor trim around shrine
	var moss_pad := MeshInstance3D.new()
	var mp_mesh := BoxMesh.new()
	mp_mesh.size = Vector3(5.6, 0.08, 5.6)
	mp_mesh.material = moss_mat
	moss_pad.mesh = mp_mesh
	moss_pad.position = Vector3(0, 0.42, 0)
	shrine.add_child(moss_pad)

	# Four corner carved pillars
	for cx in [-1.8, 1.8]:
		for cz in [-1.6, 1.6]:
			MissionEnvBuilder.add_ruined_pillar(shrine, Vector3(cx, 0.4, cz), 2.4, cx > 0.0 and cz > 0.0, stone_mat, moss_mat, aether_mat, false)

	# Glowing central Aether crystal floating above altar
	var altar := MeshInstance3D.new()
	var a_mesh := CylinderMesh.new()
	a_mesh.top_radius = 0.65
	a_mesh.bottom_radius = 0.85
	a_mesh.height = 0.9
	a_mesh.radial_segments = 8
	a_mesh.material = stone_mat
	altar.mesh = a_mesh
	altar.position = Vector3(0, 0.85, 0)
	shrine.add_child(altar)

	var ring := MeshInstance3D.new()
	var r_mesh := CylinderMesh.new()
	r_mesh.top_radius = 0.72
	r_mesh.bottom_radius = 0.72
	r_mesh.height = 0.1
	r_mesh.radial_segments = 8
	r_mesh.material = gold_mat
	ring.mesh = r_mesh
	ring.position = Vector3(0, 1.28, 0)
	shrine.add_child(ring)

	var crystal := MeshInstance3D.new()
	var c_mesh := PrismMesh.new()
	c_mesh.size = Vector3(0.5, 0.9, 0.5)
	c_mesh.material = aether_mat
	crystal.mesh = c_mesh
	crystal.position = Vector3(0, 2.0, 0)
	crystal.rotation.y = PI * 0.25
	shrine.add_child(crystal)

	var shrine_light := OmniLight3D.new()
	shrine_light.light_color = Color(0.35, 0.92, 0.85)
	shrine_light.light_energy = 1.8
	shrine_light.omni_range = 8.5
	shrine_light.shadow_enabled = false
	shrine_light.position = Vector3(0, 2.2, 0)
	shrine.add_child(shrine_light)

	parent.add_child(shrine)
