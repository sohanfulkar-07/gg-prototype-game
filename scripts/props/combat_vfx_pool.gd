class_name CombatVFXPool
extends Node

## High-performance pooled Combat VFX Engine for SwordStrike (GL Compatibility / Android ready).
## Provides:
## - Real-time Catmull-Rom sword-following ribbon trail + blade glow sheath + blade motion sparks
## - Multi-layer tapered directional slash crescents (light, vertical, spin, heavy, power strike)
## - Valid-hit-only enemy impact bursts (billboarded star flash, shockwave ring, directional needle sparks)
## - Ground impact shockwave & low-profile radial dust puffs for heavy finishers & Power Strike

const SLASH_ARC_SHADER: Shader = preload("res://shaders/sword_slash_arc.gdshader")
const TRAIL_RIBBON_SHADER: Shader = preload("res://shaders/sword_trail_ribbon.gdshader")

const SLASH_POOL_SIZE := 4
const IMPACT_POOL_SIZE := 5
const GROUND_POOL_SIZE := 3
const MAX_TRAIL_SAMPLES := 28

var _player: Node3D = null
var _visuals: Node3D = null
var _sword_node: Node3D = null

# Shared procedural meshes & textures (built once)
var _crescent_short_mesh: ArrayMesh = null
var _crescent_wide_mesh: ArrayMesh = null
var _outer_streak_mesh: ArrayMesh = null
var _ring_mesh: ArrayMesh = null
var _star_tex: ImageTexture = null
var _dust_tex: ImageTexture = null
var _spark_mesh: CylinderMesh = null

# Real-time sword trail
var _trail_inst: MeshInstance3D = null
var _trail_imm: ImmediateMesh = null
var _trail_mat: ShaderMaterial = null
var _trail_samples: Array = []
var _trail_emitting: bool = false
var _trail_scroll: float = 0.0
var _trail_width_boost: float = 0.0
var _trail_sample_life: float = 0.14

# Blade glow & motion sparks
var _blade_glow: MeshInstance3D = null
var _blade_glow_mat: StandardMaterial3D = null
var _blade_glow_alpha: float = 0.0
var _motion_sparks: CPUParticles3D = null
var _motion_sparks_mat: StandardMaterial3D = null

# Pooled effect slots
var _slash_slots: Array = []
var _slash_cursor: int = 0
var _impact_slots: Array = []
var _impact_cursor: int = 0
var _ground_slots: Array = []
var _ground_cursor: int = 0

var _is_initialized: bool = false


func setup(player_node: Node3D, visuals_node: Node3D, sword_node: Node3D) -> void:
	_player = player_node
	_visuals = visuals_node
	_sword_node = sword_node
	if _is_initialized:
		return
	_is_initialized = true

	_build_shared_assets()
	_init_sword_trail_and_glow()
	_init_slash_pool()
	_init_impact_pool()
	_init_ground_pool()


func _build_shared_assets() -> void:
	_crescent_short_mesh = _create_tapered_crescent_mesh(0.72, 1.48, deg_to_rad(205.0), 32, 0.25)
	_crescent_wide_mesh = _create_tapered_crescent_mesh(0.88, 1.82, deg_to_rad(320.0), 44, 0.30)
	_outer_streak_mesh = _create_tapered_crescent_mesh(1.38, 1.62, deg_to_rad(235.0), 32, 0.10)
	_ring_mesh = _create_flat_ring_mesh(0.72, 1.0, 32)
	_star_tex = _create_star_flare_texture(64)
	_dust_tex = _create_soft_puff_texture(48)

	_spark_mesh = CylinderMesh.new()
	_spark_mesh.top_radius = 0.0
	_spark_mesh.bottom_radius = 0.022
	_spark_mesh.height = 0.28
	_spark_mesh.radial_segments = 4
	_spark_mesh.rings = 1


func _create_tapered_crescent_mesh(inner_r: float, outer_r: float, sweep_rad: float, segments: int, thickness_drop: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	var half_sweep := sweep_rad * 0.5
	for i in range(segments + 1):
		var t: float = float(i) / float(segments)
		# Arc centers around -Z forward (angle 0 = -Z)
		var ang: float = lerpf(-half_sweep, half_sweep, t)
		var dir := Vector3(sin(ang), 0.0, -cos(ang))

		# Taper thickness gracefully near head & tail so crescent forms sharp horns
		var bell: float = sin(t * PI)
		var width_factor: float = clampf(0.18 + 0.82 * pow(bell, 0.65), 0.12, 1.0)
		var cur_outer: float = outer_r * lerpf(1.0 - thickness_drop, 1.0, width_factor)
		var cur_inner: float = lerpf(cur_outer - 0.06, inner_r, width_factor)
		# Slight dish curvature in Y for depth
		var lift: float = (1.0 - bell) * 0.04

		verts.append(dir * cur_inner + Vector3(0.0, -lift, 0.0))
		uvs.append(Vector2(t, 0.0))
		verts.append(dir * cur_outer + Vector3(0.0, lift, 0.0))
		uvs.append(Vector2(t, 1.0))

	for i in range(segments):
		var a := i * 2
		var b := a + 1
		var c := a + 2
		var d := a + 3
		indices.append_array([a, b, c, b, d, c])

	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


func _create_flat_ring_mesh(inner_r: float, outer_r: float, segments: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	for i in range(segments + 1):
		var t: float = float(i) / float(segments)
		var ang: float = t * TAU
		var dir := Vector3(sin(ang), 0.0, cos(ang))
		verts.append(dir * inner_r)
		uvs.append(Vector2(t, 0.0))
		verts.append(dir * outer_r)
		uvs.append(Vector2(t, 1.0))

	for i in range(segments):
		var a := i * 2
		var b := a + 1
		var c := a + 2
		var d := a + 3
		indices.append_array([a, b, c, b, d, c])

	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


func _create_star_flare_texture(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var nx := absf((float(x) - half) / half)
			var ny := absf((float(y) - half) / half)
			var dist := sqrt(nx * nx + ny * ny)
			var core := exp(-dist * dist * 10.0)
			var spike_h := exp(-ny * 13.0) * clampf(1.0 - nx * 0.92, 0.0, 1.0)
			var spike_v := exp(-nx * 13.0) * clampf(1.0 - ny * 0.92, 0.0, 1.0)
			var val := clampf(core * 1.15 + (spike_h + spike_v) * 0.85, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, val))
	return ImageTexture.create_from_image(img)


func _create_soft_puff_texture(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var nx := (float(x) - half) / half
			var ny := (float(y) - half) / half
			var dist := clampf(sqrt(nx * nx + ny * ny), 0.0, 1.0)
			var alpha := pow(1.0 - dist, 1.8) * 0.68
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	return ImageTexture.create_from_image(img)


func _init_sword_trail_and_glow() -> void:
	# Continuous dynamic sword ribbon mesh in world space
	_trail_imm = ImmediateMesh.new()
	_trail_mat = ShaderMaterial.new()
	_trail_mat.shader = TRAIL_RIBBON_SHADER

	_trail_inst = MeshInstance3D.new()
	_trail_inst.name = "SwordTrailRibbon"
	_trail_inst.top_level = true
	_trail_inst.mesh = _trail_imm
	_trail_inst.material_override = _trail_mat
	_trail_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail_inst.visible = false
	add_child(_trail_inst)

	# Blade glow sheath attached to sword node
	if _sword_node != null:
		_blade_glow_mat = StandardMaterial3D.new()
		_blade_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_blade_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_blade_glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_blade_glow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_blade_glow_mat.no_depth_test = false
		_blade_glow_mat.albedo_color = Color(0.4, 0.88, 1.0, 0.0)

		var glow_box := BoxMesh.new()
		glow_box.size = Vector3(0.115, 0.82, 0.055)
		_blade_glow = MeshInstance3D.new()
		_blade_glow.name = "SwordBladeAura"
		_blade_glow.position = Vector3(0.0, 0.49, 0.0)
		_blade_glow.mesh = glow_box
		_blade_glow.material_override = _blade_glow_mat
		_blade_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_blade_glow.visible = false
		_sword_node.add_child(_blade_glow)

	# Pooled blade motion sparks following tip in world space
	_motion_sparks_mat = StandardMaterial3D.new()
	_motion_sparks_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_motion_sparks_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_motion_sparks_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_motion_sparks_mat.albedo_color = Color(0.8, 0.95, 1.0, 0.9)

	var tiny_streak := CylinderMesh.new()
	tiny_streak.top_radius = 0.0
	tiny_streak.bottom_radius = 0.016
	tiny_streak.height = 0.22
	tiny_streak.radial_segments = 4
	tiny_streak.rings = 1
	tiny_streak.material = _motion_sparks_mat

	_motion_sparks = CPUParticles3D.new()
	_motion_sparks.name = "SwordMotionSparks"
	_motion_sparks.top_level = true
	_motion_sparks.emitting = false
	_motion_sparks.amount = 14
	_motion_sparks.lifetime = 0.22
	_motion_sparks.mesh = tiny_streak
	_motion_sparks.particle_flag_align_y = true
	_motion_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINT
	_motion_sparks.direction = Vector3(0, 0.3, 1)
	_motion_sparks.spread = 55.0
	_motion_sparks.gravity = Vector3(0, -2.5, 0)
	_motion_sparks.initial_velocity_min = 1.6
	_motion_sparks.initial_velocity_max = 4.2
	_motion_sparks.damping_min = 2.0
	_motion_sparks.damping_max = 4.0
	_motion_sparks.color_ramp = _create_fade_gradient()
	_motion_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motion_sparks)


func _create_fade_gradient() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	g.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	return g


func _init_slash_pool() -> void:
	for i in range(SLASH_POOL_SIZE):
		var root := Node3D.new()
		root.name = "PooledSlash_%d" % i
		root.top_level = true
		root.visible = false
		add_child(root)

		var main_mat := ShaderMaterial.new()
		main_mat.shader = SLASH_ARC_SHADER
		var main_inst := MeshInstance3D.new()
		main_inst.mesh = _crescent_short_mesh
		main_inst.material_override = main_mat
		main_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(main_inst)

		var outer_mat := ShaderMaterial.new()
		outer_mat.shader = SLASH_ARC_SHADER
		var outer_inst := MeshInstance3D.new()
		outer_inst.mesh = _outer_streak_mesh
		outer_inst.material_override = outer_mat
		outer_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(outer_inst)

		_slash_slots.append({
			"root": root,
			"main_inst": main_inst,
			"main_mat": main_mat,
			"outer_inst": outer_inst,
			"outer_mat": outer_mat,
			"active": false,
			"elapsed": 0.0,
			"duration": 0.2,
			"start_scale": Vector3.ONE,
			"end_scale": Vector3.ONE,
			"drift_vel": Vector3.ZERO,
			"spin_rate": 0.0,
			"follow_node": null,
			"follow_offset": Vector3.ZERO
		})


func _init_impact_pool() -> void:
	for i in range(IMPACT_POOL_SIZE):
		var root := Node3D.new()
		root.name = "PooledImpact_%d" % i
		root.top_level = true
		root.visible = false
		add_child(root)

		# Billboarded star flare (depth-tested so it flashes on enemy, not through player torso)
		var star_mat := StandardMaterial3D.new()
		star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		star_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		star_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		star_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		star_mat.no_depth_test = false
		star_mat.albedo_texture = _star_tex
		star_mat.albedo_color = Color(1.0, 0.95, 0.8, 1.0)

		var star_quad := QuadMesh.new()
		star_quad.size = Vector2(1.1, 1.1)
		var star_inst := MeshInstance3D.new()
		star_inst.mesh = star_quad
		star_inst.material_override = star_mat
		star_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(star_inst)

		# Crisp expanding impact ring
		var ring_mat := StandardMaterial3D.new()
		ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		ring_mat.albedo_color = Color(0.5, 0.9, 1.0, 0.85)
		var ring_inst := MeshInstance3D.new()
		ring_inst.mesh = _ring_mesh
		ring_inst.material_override = ring_mat
		ring_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ring_inst)

		# Directional needle sparks
		var sp_mat := StandardMaterial3D.new()
		sp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sp_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		sp_mat.albedo_color = Color(1.0, 0.92, 0.6, 1.0)
		var sp_mesh_copy := _spark_mesh.duplicate() as CylinderMesh
		sp_mesh_copy.material = sp_mat

		var sparks := CPUParticles3D.new()
		sparks.emitting = false
		sparks.amount = 18
		sparks.lifetime = 0.28
		sparks.one_shot = true
		sparks.explosiveness = 0.95
		sparks.mesh = sp_mesh_copy
		sparks.particle_flag_align_y = true
		sparks.direction = Vector3(0, 0.4, -1)
		sparks.spread = 85.0
		sparks.gravity = Vector3(0, -8.5, 0)
		sparks.initial_velocity_min = 3.2
		sparks.initial_velocity_max = 7.4
		sparks.damping_min = 3.0
		sparks.damping_max = 5.0
		sparks.color_ramp = _create_fade_gradient()
		sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(sparks)

		_impact_slots.append({
			"root": root,
			"star_inst": star_inst,
			"star_mat": star_mat,
			"ring_inst": ring_inst,
			"ring_mat": ring_mat,
			"sparks": sparks,
			"sparks_mat": sp_mat,
			"active": false,
			"elapsed": 0.0,
			"duration": 0.34,
			"max_star_scale": 1.0,
			"max_ring_scale": 1.15
		})


func _init_ground_pool() -> void:
	for i in range(GROUND_POOL_SIZE):
		var root := Node3D.new()
		root.name = "PooledGroundShockwave_%d" % i
		root.top_level = true
		root.visible = false
		add_child(root)

		var ring_mat := StandardMaterial3D.new()
		ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		ring_mat.albedo_color = Color(1.0, 0.72, 0.25, 0.9)

		var ring_inst := MeshInstance3D.new()
		ring_inst.mesh = _ring_mesh
		ring_inst.material_override = ring_mat
		ring_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ring_inst)

		var inner_ring_mat := StandardMaterial3D.new()
		inner_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		inner_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		inner_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		inner_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		inner_ring_mat.albedo_color = Color(1.0, 0.95, 0.78, 0.85)
		var inner_ring := MeshInstance3D.new()
		inner_ring.mesh = _ring_mesh
		inner_ring.material_override = inner_ring_mat
		inner_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(inner_ring)

		var dust_mat := StandardMaterial3D.new()
		dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dust_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		dust_mat.albedo_texture = _dust_tex
		dust_mat.albedo_color = Color(0.84, 0.76, 0.62, 0.72)
		var dust_quad := QuadMesh.new()
		dust_quad.size = Vector2(0.72, 0.72)
		dust_quad.material = dust_mat

		var dust := CPUParticles3D.new()
		dust.emitting = false
		dust.amount = 10
		dust.lifetime = 0.38
		dust.one_shot = true
		dust.explosiveness = 0.96
		dust.mesh = dust_quad
		dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		dust.emission_ring_radius = 0.45
		dust.emission_ring_inner_radius = 0.15
		dust.emission_ring_height = 0.05
		dust.direction = Vector3(0, 0.18, 0)
		dust.spread = 180.0
		dust.flatness = 0.75
		dust.gravity = Vector3(0, -1.2, 0)
		dust.initial_velocity_min = 2.4
		dust.initial_velocity_max = 4.5
		dust.damping_min = 3.5
		dust.damping_max = 5.0
		dust.scale_amount_min = 0.7
		dust.scale_amount_max = 1.45
		dust.color_ramp = _create_fade_gradient()
		dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(dust)

		_ground_slots.append({
			"root": root,
			"ring_inst": ring_inst,
			"ring_mat": ring_mat,
			"inner_ring": inner_ring,
			"inner_ring_mat": inner_ring_mat,
			"dust": dust,
			"active": false,
			"elapsed": 0.0,
			"duration": 0.42,
			"max_radius": 2.4
		})


# ==========================================
# Public Combat VFX Triggers
# ==========================================

func play_sword_attack_vfx(attack_type: String, combo_idx: int, duration: float, is_royal_blade: bool = false) -> void:
	if not _is_initialized or _visuals == null:
		return

	var palette := _get_attack_palette(combo_idx, is_royal_blade)

	# 1. Start real-time sword ribbon trail + blade glow + blade tip sparks
	_trail_samples.clear()
	_trail_emitting = true
	_trail_scroll = 0.0
	_trail_sample_life = 0.13 if combo_idx < 2 else (0.17 if combo_idx == 2 else 0.19)
	_trail_width_boost = 0.16 if combo_idx < 2 else (0.28 if combo_idx == 2 else 0.36)
	if _trail_mat != null:
		_trail_mat.set_shader_parameter("tip_core_color", palette["core"])
		_trail_mat.set_shader_parameter("trail_mid_color", palette["mid"])
		_trail_mat.set_shader_parameter("trail_tail_color", palette["outer"])
		_trail_mat.set_shader_parameter("alpha_mult", 1.15 if combo_idx >= 2 else 0.95)

	_blade_glow_alpha = 0.65 if combo_idx < 2 else (0.85 if combo_idx == 2 else 1.0)
	if _blade_glow != null and _blade_glow_mat != null:
		_blade_glow.visible = true
		_blade_glow_mat.albedo_color = Color(palette["mid"].r, palette["mid"].g, palette["mid"].b, _blade_glow_alpha)

	if _motion_sparks != null and _motion_sparks_mat != null:
		_motion_sparks_mat.albedo_color = Color(palette["core"].r, palette["core"].g, palette["core"].b, 0.95)
		_motion_sparks.emitting = true

	# 2. Spawn coordinated directional multi-layer slash crescent
	var forward_dir := -_visuals.global_transform.basis.z
	var origin := _visuals.global_position + Vector3(0.0, 0.92, 0.0) + forward_dir * 0.72
	var rot_y := _visuals.global_rotation.y

	match attack_type:
		"horizontal_slash":
			_spawn_slash_crescent(
				origin, Vector3(deg_to_rad(-8.0), rot_y, deg_to_rad(-16.0)),
				1.06, 1.24, 0.22, palette, false, true,
				forward_dir * 0.9, 0.0, _visuals, Vector3(0, 0.92, 0) + forward_dir * 0.72
			)
		"vertical_slash":
			_spawn_slash_crescent(
				origin + Vector3(0.0, 0.06, 0.0), Vector3(deg_to_rad(14.0), rot_y, deg_to_rad(46.0)),
				1.10, 1.32, 0.22, palette, false, true,
				forward_dir * 1.1, 0.0, _visuals, Vector3(0, 0.98, 0) + forward_dir * 0.68
			)
		"spin_slash":
			# Dual whirlwind vortex crescent following the spin
			var spin_origin := _visuals.global_position + Vector3(0.0, 0.88, 0.0)
			_spawn_slash_crescent(
				spin_origin, Vector3(deg_to_rad(8.0), rot_y, deg_to_rad(14.0)),
				1.10, 1.44, duration + 0.05, palette, true, false,
				forward_dir * 1.2, TAU * 1.35, _visuals, Vector3(0, 0.88, 0)
			)
		"heavy_strike":
			# Blazing diagonal finisher cleave timed with the downswing + ground slam shockwave & dust
			var slam_delay := maxf(0.14, duration * 0.45)
			get_tree().create_timer(slam_delay).timeout.connect(func():
				if not is_inside_tree() or _player == null or _visuals == null:
					return
				var f_dir := -_visuals.global_transform.basis.z
				var ry := _visuals.global_rotation.y
				var slash_pos := _visuals.global_position + Vector3(0.0, 0.98, 0.0) + f_dir * 0.75
				_spawn_slash_crescent(
					slash_pos, Vector3(deg_to_rad(10.0), ry, deg_to_rad(56.0)),
					1.26, 1.70, 0.26, palette, false, true,
					f_dir * 2.4, 0.0, _visuals, Vector3(0, 0.98, 0) + f_dir * 0.75
				)
				var ground_pos := _player.global_position + f_dir * 1.25
				ground_pos.y = _player.global_position.y + 0.05
				spawn_ground_shockwave(ground_pos, 2.55, Color(1.0, 0.62, 0.16, 0.95), Color(1.0, 0.94, 0.68, 0.92))
			)


func stop_sword_trail() -> void:
	_trail_emitting = false
	if _motion_sparks != null:
		_motion_sparks.emitting = false


func play_power_strike_vfx() -> void:
	if not _is_initialized or _player == null or _visuals == null:
		return
	var palette := {
		"core": Color(1.0, 0.98, 0.90, 1.0),
		"mid": Color(0.45, 0.86, 1.0, 1.0),
		"outer": Color(0.68, 0.34, 1.0, 1.0)
	}
	var center := _player.global_position + Vector3(0.0, 0.78, 0.0)
	var rot_y := _visuals.global_rotation.y
	_spawn_slash_crescent(
		center, Vector3(0.0, rot_y, deg_to_rad(6.0)),
		1.25, 1.85, 0.34, palette, true, false,
		Vector3.ZERO, TAU * 1.8, _player, Vector3(0.0, 0.78, 0.0)
	)
	_spawn_slash_crescent(
		center + Vector3(0.0, 0.22, 0.0), Vector3(deg_to_rad(14.0), rot_y + 1.6, deg_to_rad(-16.0)),
		1.05, 1.55, 0.30, _get_attack_palette(3, true), true, true,
		Vector3.ZERO, -TAU * 1.4, _player, Vector3(0.0, 0.95, 0.0)
	)
	get_tree().create_timer(0.18).timeout.connect(func():
		if not is_inside_tree() or _player == null:
			return
		var gpos := _player.global_position + Vector3(0.0, 0.05, 0.0)
		spawn_ground_shockwave(gpos, 3.2, Color(0.45, 0.88, 1.0, 0.95), Color(1.0, 0.85, 0.45, 0.95))
	)


func spawn_hit_impact(world_pos: Vector3, knockback_dir: Vector3, combo_idx: int, is_heavy_or_crit: bool = false, is_royal_blade: bool = false) -> void:
	if not _is_initialized or _impact_slots.is_empty():
		return

	var slot: Dictionary = _impact_slots[_impact_cursor]
	_impact_cursor = (_impact_cursor + 1) % _impact_slots.size()

	var root: Node3D = slot["root"]
	var star_inst: MeshInstance3D = slot["star_inst"]
	var star_mat: StandardMaterial3D = slot["star_mat"]
	var ring_inst: MeshInstance3D = slot["ring_inst"]
	var ring_mat: StandardMaterial3D = slot["ring_mat"]
	var sparks: CPUParticles3D = slot["sparks"]
	var sparks_mat: StandardMaterial3D = slot["sparks_mat"]

	var pal := _get_attack_palette(combo_idx, is_royal_blade)
	root.global_position = world_pos
	root.visible = true

	var slash_dir := knockback_dir
	if slash_dir.length_squared() < 0.01 and _visuals != null:
		slash_dir = -_visuals.global_transform.basis.z
	slash_dir = slash_dir.normalized()

	# Align impact ring perpendicular-ish to hit direction for dynamic angle
	ring_inst.rotation = Vector3(
		deg_to_rad(randf_range(35.0, 75.0)),
		atan2(-slash_dir.x, -slash_dir.z),
		deg_to_rad(randf_range(-28.0, 28.0))
	)
	ring_inst.scale = Vector3.ONE * 0.2
	star_inst.scale = Vector3.ONE * 0.2

	if is_heavy_or_crit:
		star_mat.albedo_color = Color(1.0, 0.94, 0.72, 1.0)
		ring_mat.albedo_color = Color(1.0, 0.48, 0.22, 0.95)
		sparks_mat.albedo_color = Color(1.0, 0.78, 0.32, 1.0)
		slot["max_star_scale"] = 1.65
		slot["max_ring_scale"] = 1.65
		slot["duration"] = 0.34
		sparks.amount = 18
		sparks.initial_velocity_min = 4.5
		sparks.initial_velocity_max = 8.8
	elif combo_idx == 2:
		star_mat.albedo_color = Color(0.88, 0.96, 1.0, 1.0)
		ring_mat.albedo_color = Color(0.68, 0.46, 1.0, 0.9)
		sparks_mat.albedo_color = Color(0.62, 0.90, 1.0, 1.0)
		slot["max_star_scale"] = 1.25
		slot["max_ring_scale"] = 1.32
		slot["duration"] = 0.28
		sparks.amount = 14
		sparks.initial_velocity_min = 3.8
		sparks.initial_velocity_max = 7.2
	else:
		star_mat.albedo_color = pal["core"]
		ring_mat.albedo_color = pal["mid"]
		sparks_mat.albedo_color = pal["core"]
		slot["max_star_scale"] = 0.95
		slot["max_ring_scale"] = 1.05
		slot["duration"] = 0.24
		sparks.amount = 10
		sparks.initial_velocity_min = 3.2
		sparks.initial_velocity_max = 6.2

	sparks.direction = (slash_dir + Vector3(0.0, 0.35, 0.0)).normalized()
	sparks.restart()
	sparks.emitting = true

	slot["elapsed"] = 0.0
	slot["active"] = true


func spawn_ground_shockwave(ground_pos: Vector3, max_radius: float, outer_col: Color, inner_col: Color) -> void:
	if not _is_initialized or _ground_slots.is_empty():
		return

	var slot: Dictionary = _ground_slots[_ground_cursor]
	_ground_cursor = (_ground_cursor + 1) % _ground_slots.size()

	var root: Node3D = slot["root"]
	var ring_inst: MeshInstance3D = slot["ring_inst"]
	var ring_mat: StandardMaterial3D = slot["ring_mat"]
	var inner_ring: MeshInstance3D = slot["inner_ring"]
	var inner_mat: StandardMaterial3D = slot["inner_ring_mat"]
	var dust: CPUParticles3D = slot["dust"]

	root.global_position = ground_pos
	root.visible = true
	ring_inst.scale = Vector3.ONE * 0.25
	inner_ring.scale = Vector3.ONE * 0.15
	ring_mat.albedo_color = outer_col
	inner_mat.albedo_color = inner_col

	dust.restart()
	dust.emitting = true

	slot["max_radius"] = max_radius
	slot["elapsed"] = 0.0
	slot["duration"] = 0.40
	slot["active"] = true


func _spawn_slash_crescent(
	world_pos: Vector3,
	world_euler: Vector3,
	start_s: float,
	end_s: float,
	duration: float,
	palette: Dictionary,
	wide_arc: bool,
	reverse_sweep: bool,
	drift_vel: Vector3,
	spin_rate: float,
	follow_node: Node3D,
	follow_offset: Vector3
) -> void:
	var slot: Dictionary = _slash_slots[_slash_cursor]
	_slash_cursor = (_slash_cursor + 1) % _slash_slots.size()

	var root: Node3D = slot["root"]
	var main_inst: MeshInstance3D = slot["main_inst"]
	var main_mat: ShaderMaterial = slot["main_mat"]
	var outer_inst: MeshInstance3D = slot["outer_inst"]
	var outer_mat: ShaderMaterial = slot["outer_mat"]

	root.global_position = world_pos
	root.global_rotation = world_euler
	root.scale = Vector3.ONE * start_s
	root.visible = true

	main_inst.mesh = _crescent_wide_mesh if wide_arc else _crescent_short_mesh
	main_inst.rotation = Vector3.ZERO
	outer_inst.rotation = Vector3(0.0, -0.18 if not reverse_sweep else 0.18, 0.0)
	outer_inst.scale = Vector3.ONE * 1.06

	main_mat.set_shader_parameter("progress", 0.0)
	main_mat.set_shader_parameter("alpha_mult", 1.15 if wide_arc else 1.0)
	main_mat.set_shader_parameter("arc_width", 0.65 if wide_arc else 0.52)
	main_mat.set_shader_parameter("sweep_reverse", 1.0 if reverse_sweep else 0.0)
	main_mat.set_shader_parameter("core_color", palette["core"])
	main_mat.set_shader_parameter("mid_color", palette["mid"])
	main_mat.set_shader_parameter("outer_color", palette["outer"])

	outer_mat.set_shader_parameter("progress", 0.0)
	outer_mat.set_shader_parameter("alpha_mult", 0.72)
	outer_mat.set_shader_parameter("arc_width", 0.42)
	outer_mat.set_shader_parameter("sweep_reverse", 1.0 if reverse_sweep else 0.0)
	outer_mat.set_shader_parameter("core_color", palette["core"])
	outer_mat.set_shader_parameter("mid_color", palette["outer"])
	outer_mat.set_shader_parameter("outer_color", palette["mid"])

	slot["active"] = true
	slot["elapsed"] = 0.0
	slot["duration"] = duration
	slot["start_scale"] = Vector3.ONE * start_s
	slot["end_scale"] = Vector3.ONE * end_s
	slot["drift_vel"] = drift_vel
	slot["spin_rate"] = spin_rate
	slot["follow_node"] = follow_node
	slot["follow_offset"] = follow_offset


func _get_attack_palette(combo_idx: int, is_royal_blade: bool) -> Dictionary:
	match combo_idx:
		0:
			# Light Horizontal: Ice Cyan -> Cobalt
			if is_royal_blade:
				return {
					"core": Color(1.0, 0.98, 0.88, 1.0),
					"mid": Color(0.45, 0.90, 1.0, 1.0),
					"outer": Color(0.85, 0.68, 0.25, 1.0)
				}
			return {
				"core": Color(0.95, 0.99, 1.0, 1.0),
				"mid": Color(0.24, 0.84, 1.0, 1.0),
				"outer": Color(0.18, 0.42, 0.98, 1.0)
			}
		1:
			# Combo Hit 2 Vertical: Azure -> Electric Violet
			return {
				"core": Color(0.96, 0.99, 1.0, 1.0),
				"mid": Color(0.32, 0.86, 1.0, 1.0),
				"outer": Color(0.55, 0.30, 0.98, 1.0)
			}
		2:
			# Combo Hit 3 Spin Slash: Cyan -> Violet + Arcane Gold Rim
			return {
				"core": Color(1.0, 0.98, 0.90, 1.0),
				"mid": Color(0.36, 0.86, 1.0, 1.0),
				"outer": Color(0.75, 0.34, 0.98, 1.0)
			}
		_:
			# Combo Finisher / Heavy Strike: White-Gold -> Solar Amber -> Crimson
			return {
				"core": Color(1.0, 0.98, 0.86, 1.0),
				"mid": Color(1.0, 0.72, 0.22, 1.0),
				"outer": Color(0.96, 0.22, 0.14, 1.0)
			}


# ==========================================
# Per-Frame Pooled Update
# ==========================================

func _process(delta: float) -> void:
	if not _is_initialized:
		return

	var dt := minf(delta, 0.045)
	_update_sword_trail(dt)
	_update_blade_glow(dt)
	_update_slash_pool(dt)
	_update_impact_pool(dt)
	_update_ground_pool(dt)


func _update_sword_trail(delta: float) -> void:
	# Age out existing samples
	for i in range(_trail_samples.size() - 1, -1, -1):
		_trail_samples[i]["age"] += delta
		if _trail_samples[i]["age"] >= _trail_samples[i]["max_age"]:
			_trail_samples.remove_at(i)

	# Sample live sword base & tip when swinging
	if _trail_emitting and _sword_node != null and is_instance_valid(_sword_node) and _sword_node.visible:
		var xform := _sword_node.global_transform
		var base_pos := xform * Vector3(0.0, 0.10, 0.0)
		var tip_pos := xform * Vector3(0.0, 0.94 + _trail_width_boost, 0.0)

		var should_add := true
		if not _trail_samples.is_empty():
			var prev_tip: Vector3 = _trail_samples[_trail_samples.size() - 1]["tip"]
			if prev_tip.distance_squared_to(tip_pos) < 0.0004:
				should_add = false

		if should_add:
			_trail_samples.append({
				"base": base_pos,
				"tip": tip_pos,
				"age": 0.0,
				"max_age": _trail_sample_life
			})
			while _trail_samples.size() > MAX_TRAIL_SAMPLES:
				_trail_samples.remove_at(0)

		if _motion_sparks != null:
			_motion_sparks.global_position = tip_pos

	if _trail_samples.size() < 2:
		if _trail_inst != null:
			_trail_inst.visible = false
		return

	_trail_scroll += delta
	_trail_mat.set_shader_parameter("streak_scroll", _trail_scroll)

	_trail_imm.clear_surfaces()
	_trail_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)

	var count := _trail_samples.size()
	for i in range(count):
		var s: Dictionary = _trail_samples[i]
		var u: float = float(i) / float(count - 1)
		var life: float = clampf(1.0 - (s["age"] / s["max_age"]), 0.0, 1.0)
		# Also taper older tail inward slightly for sharp ribbon look
		var b_pos: Vector3 = s["base"]
		var t_pos: Vector3 = s["tip"]
		if life < 0.45:
			b_pos = b_pos.lerp(t_pos, (1.0 - life / 0.45) * 0.35)

		_trail_imm.surface_set_color(Color(1.0, 1.0, 1.0, life * 0.72))
		_trail_imm.surface_set_uv(Vector2(u, 0.0))
		_trail_imm.surface_add_vertex(b_pos)

		_trail_imm.surface_set_color(Color(1.0, 1.0, 1.0, life))
		_trail_imm.surface_set_uv(Vector2(u, 1.0))
		_trail_imm.surface_add_vertex(t_pos)

		# Smooth Catmull-Rom mid-subdivision only when >= 4 samples prevent 2-point overshoot
		if count >= 4 and i < count - 1:
			var p0: Dictionary = _trail_samples[maxi(0, i - 1)]
			var p1: Dictionary = s
			var p2: Dictionary = _trail_samples[i + 1]
			var p3: Dictionary = _trail_samples[mini(count - 1, i + 2)]

			for sub in range(1, 3):
				var ft := float(sub) / 3.0
				var sb := _catmull_rom(p0["base"], p1["base"], p2["base"], p3["base"], ft)
				var st := _catmull_rom(p0["tip"], p1["tip"], p2["tip"], p3["tip"], ft)
				var slife := lerpf(life, clampf(1.0 - (p2["age"] / p2["max_age"]), 0.0, 1.0), ft)
				var su := lerpf(u, float(i + 1) / float(count - 1), ft)
				if slife < 0.45:
					sb = sb.lerp(st, (1.0 - slife / 0.45) * 0.35)

				_trail_imm.surface_set_color(Color(1.0, 1.0, 1.0, slife * 0.72))
				_trail_imm.surface_set_uv(Vector2(su, 0.0))
				_trail_imm.surface_add_vertex(sb)

				_trail_imm.surface_set_color(Color(1.0, 1.0, 1.0, slife))
				_trail_imm.surface_set_uv(Vector2(su, 1.0))
				_trail_imm.surface_add_vertex(st)

	_trail_imm.surface_end()
	_trail_inst.visible = true


func _catmull_rom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)


func _update_blade_glow(delta: float) -> void:
	if _blade_glow == null or _blade_glow_mat == null:
		return
	if _blade_glow_alpha > 0.005:
		var decay_speed := 1.8 if _trail_emitting else 5.0
		_blade_glow_alpha = maxf(0.0, _blade_glow_alpha - delta * decay_speed)
		var col := _blade_glow_mat.albedo_color
		col.a = _blade_glow_alpha
		_blade_glow_mat.albedo_color = col
		if _blade_glow_alpha <= 0.005:
			_blade_glow.visible = false


func _update_slash_pool(delta: float) -> void:
	for slot in _slash_slots:
		if not slot["active"]:
			continue
		slot["elapsed"] += delta
		var dur: float = maxf(0.01, slot["duration"])
		var t := clampf(slot["elapsed"] / dur, 0.0, 1.0)

		var root: Node3D = slot["root"]
		if t >= 1.0:
			slot["active"] = false
			root.visible = false
			continue

		var ease_out := 1.0 - pow(1.0 - t, 2.2)
		var follow: Node3D = slot["follow_node"]
		if follow != null and is_instance_valid(follow):
			root.global_position = follow.global_position + slot["follow_offset"]
		else:
			root.global_position += slot["drift_vel"] * delta

		root.scale = (slot["start_scale"] as Vector3).lerp(slot["end_scale"], ease_out)
		if absf(slot["spin_rate"]) > 0.01:
			(slot["main_inst"] as Node3D).rotate_y(slot["spin_rate"] * delta)
			(slot["outer_inst"] as Node3D).rotate_y(slot["spin_rate"] * delta * 1.1)

		(slot["main_mat"] as ShaderMaterial).set_shader_parameter("progress", ease_out)
		(slot["outer_mat"] as ShaderMaterial).set_shader_parameter("progress", clampf(ease_out * 1.06, 0.0, 1.0))


func _update_impact_pool(delta: float) -> void:
	for slot in _impact_slots:
		if not slot["active"]:
			continue
		slot["elapsed"] += delta
		var dur: float = maxf(0.01, slot["duration"])
		var t := clampf(slot["elapsed"] / dur, 0.0, 1.0)
		var root: Node3D = slot["root"]

		if t >= 1.0:
			slot["active"] = false
			root.visible = false
			continue

		# Star flare snaps open in first 20%, fades cleanly by 55%
		var star_t := clampf(t / 0.52, 0.0, 1.0)
		var star_inst: MeshInstance3D = slot["star_inst"]
		var star_mat: StandardMaterial3D = slot["star_mat"]
		if star_t < 1.0:
			star_inst.visible = true
			var pop := sin(star_t * PI)
			star_inst.scale = Vector3.ONE * lerpf(0.25, slot["max_star_scale"], pop)
			var sc := star_mat.albedo_color
			sc.a = 1.0 - pow(star_t, 1.5)
			star_mat.albedo_color = sc
		else:
			star_inst.visible = false

		# Shockwave ring expands smoothly by 65%
		var ring_t := clampf(t / 0.65, 0.0, 1.0)
		var ring_inst: MeshInstance3D = slot["ring_inst"]
		var ring_mat: StandardMaterial3D = slot["ring_mat"]
		if ring_t < 1.0:
			ring_inst.visible = true
			var r_ease := 1.0 - pow(1.0 - ring_t, 2.4)
			ring_inst.scale = Vector3.ONE * lerpf(0.2, slot["max_ring_scale"], r_ease)
			var rc := ring_mat.albedo_color
			rc.a = (1.0 - ring_t) * 0.9
			ring_mat.albedo_color = rc
		else:
			ring_inst.visible = false


func _update_ground_pool(delta: float) -> void:
	for slot in _ground_slots:
		if not slot["active"]:
			continue
		slot["elapsed"] += delta
		var dur: float = maxf(0.01, slot["duration"])
		var t := clampf(slot["elapsed"] / dur, 0.0, 1.0)
		var root: Node3D = slot["root"]

		if t >= 1.0:
			slot["active"] = false
			root.visible = false
			continue

		var ease_r := 1.0 - pow(1.0 - t, 2.5)
		var max_r: float = slot["max_radius"]
		(slot["ring_inst"] as Node3D).scale = Vector3.ONE * lerpf(0.28, max_r, ease_r)
		(slot["inner_ring"] as Node3D).scale = Vector3.ONE * lerpf(0.18, max_r * 0.72, ease_r)

		var o_col: Color = (slot["ring_mat"] as StandardMaterial3D).albedo_color
		o_col.a = (1.0 - t) * 0.92
		(slot["ring_mat"] as StandardMaterial3D).albedo_color = o_col

		var i_col: Color = (slot["inner_ring_mat"] as StandardMaterial3D).albedo_color
		i_col.a = pow(maxf(0.0, 1.0 - t * 1.2), 1.4) * 0.85
		(slot["inner_ring_mat"] as StandardMaterial3D).albedo_color = i_col
