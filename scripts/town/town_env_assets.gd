class_name TownEnvAssets
extends RefCounted

## Stylized-realistic 3D environment asset & material builder for SwordStrike's Town
## and surrounding OpenWorldTerrain. Optimized for Godot 4.7 GL Compatibility (PC & Android).

const FOLIAGE_WIND_SHADER: Shader = preload("res://shaders/stylized_foliage_wind.gdshader")
const GRASS_SWAY_SHADER: Shader = preload("res://shaders/stylized_grass_sway.gdshader")

static var _cache: Dictionary = {}
static var _rock_meshes: Array[ArrayMesh] = []
static var _leaf_clump_meshes: Array[ArrayMesh] = []
static var _pine_skirt_mesh: ArrayMesh = null
static var _bush_mesh: ArrayMesh = null
static var _merged_prop_meshes: Dictionary = {}


static func _try_attach_cached_prop(root_node: Node3D, cache_key: String, allow_shadow: bool, vis_end: float) -> bool:
	if not _merged_prop_meshes.has(cache_key):
		return false
	var mi := MeshInstance3D.new()
	mi.name = "CombinedPropMesh"
	mi.mesh = _merged_prop_meshes[cache_key]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if allow_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vis_end > 0.0:
		mi.visibility_range_end = vis_end
	root_node.add_child(mi)
	return true


static func _bake_child_meshes(root_node: Node3D, cache_key: String, allow_shadow: bool = true, vis_end: float = 0.0) -> void:
	if _merged_prop_meshes.has(cache_key):
		for c in root_node.get_children():
			if c is MeshInstance3D:
				root_node.remove_child(c)
				c.queue_free()
		_try_attach_cached_prop(root_node, cache_key, allow_shadow, vis_end)
		return

	var groups: Dictionary = {} # mat_id -> {"mat": Material, "items": Array[Dictionary]}
	var to_remove: Array[MeshInstance3D] = []
	for c in root_node.get_children():
		if not (c is MeshInstance3D):
			continue
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		to_remove.append(mi)
		for s_idx in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.get_surface_override_material(s_idx)
			if mat == null:
				mat = mi.material_override
			if mat == null:
				mat = mi.mesh.surface_get_material(s_idx)
			var key_id: int = mat.get_instance_id() if mat != null else 0
			if not groups.has(key_id):
				groups[key_id] = {"mat": mat, "items": []}
			groups[key_id]["items"].append({"mesh": mi.mesh, "surf": s_idx, "xf": mi.transform})

	if groups.is_empty():
		return

	var baked := ArrayMesh.new()
	for g_key in groups:
		var g: Dictionary = groups[g_key]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for item in g["items"]:
			st.append_from(item["mesh"], item["surf"], item["xf"])
		if g["mat"] != null:
			st.set_material(g["mat"])
		st.commit(baked)

	_merged_prop_meshes[cache_key] = baked
	for old_mi in to_remove:
		root_node.remove_child(old_mi)
		old_mi.queue_free()

	_try_attach_cached_prop(root_node, cache_key, allow_shadow, vis_end)


## Initializes and returns cached PBR materials & procedural textures for Town and OpenWorld.
static func get_materials() -> Dictionary:
	if _cache.has("mats"):
		return _cache["mats"]

	var mats := {}

	# Natural bark materials (Oak furrowed bark, Pine warm redwood bark, Birch pale lenticel bark)
	mats["bark_oak"] = MissionEnvBuilder.make_textured_material(
		"town_bark_oak", Color(0.24, 0.16, 0.10), Color(0.37, 0.25, 0.15),
		0.92, 0.0, 0.14, 2.8, 0.68, 1.25, false, FastNoiseLite.TYPE_CELLULAR
	)
	mats["bark_pine"] = MissionEnvBuilder.make_textured_material(
		"town_bark_pine", Color(0.26, 0.14, 0.09), Color(0.40, 0.22, 0.13),
		0.90, 0.0, 0.15, 2.6, 0.62, 1.35, false, FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	)
	mats["bark_birch"] = _make_birch_bark_material()

	# Stylized-realistic foliage materials with subtle wind sway shader
	mats["leaf_oak_dark"] = _make_wind_foliage_mat(Color(0.11, 0.26, 0.11), Color(0.20, 0.39, 0.16), 0.042)
	mats["leaf_oak_mid"] = _make_wind_foliage_mat(Color(0.16, 0.34, 0.14), Color(0.29, 0.50, 0.19), 0.052)
	mats["leaf_oak_light"] = _make_wind_foliage_mat(Color(0.22, 0.42, 0.16), Color(0.39, 0.58, 0.22), 0.060)

	mats["leaf_pine_dark"] = _make_wind_foliage_mat(Color(0.08, 0.20, 0.12), Color(0.14, 0.31, 0.17), 0.036)
	mats["leaf_pine_mid"] = _make_wind_foliage_mat(Color(0.12, 0.26, 0.15), Color(0.20, 0.38, 0.20), 0.044)

	mats["leaf_birch_gold"] = _make_wind_foliage_mat(Color(0.54, 0.38, 0.08), Color(0.84, 0.66, 0.16), 0.062)
	mats["leaf_maple_red"] = _make_wind_foliage_mat(Color(0.42, 0.11, 0.09), Color(0.68, 0.22, 0.12), 0.055)

	mats["bush_dark"] = _make_wind_foliage_mat(Color(0.13, 0.28, 0.13), Color(0.22, 0.42, 0.18), 0.030)
	mats["bush_light"] = _make_wind_foliage_mat(Color(0.18, 0.38, 0.16), Color(0.32, 0.52, 0.22), 0.036)

	# Rocks, cobblestones, dirt trails, stone walls, aged timber (tuned albedo to stay rich under Town sunlight)
	mats["granite_moss"] = _make_mossy_granite_material()
	mats["granite_plain"] = MissionEnvBuilder.make_textured_material(
		"town_granite_plain", Color(0.32, 0.33, 0.34), Color(0.48, 0.47, 0.44),
		0.88, 0.04, 0.11, 2.5, 0.65, 0.55, false, FastNoiseLite.TYPE_CELLULAR
	)
	mats["cobble_plaza"] = _make_cobble_material("town_cobble_plaza", Color(0.22, 0.23, 0.26), Color(0.09, 0.10, 0.12), 0.52)
	mats["wall_ashlar"] = _make_cobble_material("town_wall_ashlar", Color(0.28, 0.28, 0.27), Color(0.14, 0.14, 0.15), 0.40)
	mats["wall_trim"] = MissionEnvBuilder.make_textured_material(
		"town_wall_trim", Color(0.18, 0.18, 0.20), Color(0.27, 0.27, 0.29),
		0.84, 0.05, 0.09, 2.0, 0.50, 0.50, false, FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	)
	mats["grass_ground"] = MissionEnvBuilder.make_textured_material(
		"town_grass_ground", Color(0.12, 0.25, 0.12), Color(0.19, 0.36, 0.16),
		0.92, 0.0, 0.07, 1.6, 0.42, 0.28, false, FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	)
	mats["dirt_road"] = MissionEnvBuilder.make_textured_material(
		"town_dirt_road", Color(0.20, 0.16, 0.12), Color(0.29, 0.23, 0.17),
		0.92, 0.0, 0.09, 2.0, 0.52, 0.45, false, FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	)
	mats["wood_oak"] = _make_woodgrain_material("town_wood_oak", Color(0.28, 0.18, 0.10), Color(0.42, 0.28, 0.16))
	mats["wood_pine"] = _make_woodgrain_material("town_wood_pine", Color(0.38, 0.26, 0.15), Color(0.52, 0.37, 0.22))
	mats["wood_fence"] = _make_woodgrain_material("town_wood_fence", Color(0.25, 0.17, 0.10), Color(0.37, 0.26, 0.15))
	mats["wood_charred"] = _make_woodgrain_material("town_wood_charred", Color(0.09, 0.07, 0.06), Color(0.16, 0.12, 0.09))
	mats["roof_slate"] = _make_cobble_material("town_roof_slate", Color(0.14, 0.16, 0.22), Color(0.07, 0.08, 0.12), 0.78)
	mats["shikkui_plaster"] = MissionEnvBuilder.make_textured_material(
		"town_shikkui", Color(0.68, 0.64, 0.58), Color(0.78, 0.74, 0.67),
		0.94, 0.0, 0.08, 1.4, 0.28, 0.4, false, FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	)
	mats["banner_crimson"] = MissionEnvBuilder.make_textured_material(
		"town_banner_red", Color(0.46, 0.09, 0.08), Color(0.62, 0.14, 0.11),
		0.90, 0.0, 0.14, 1.5, 0.25, 0.6, false, FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	)
	mats["vermilion_torii"] = _make_woodgrain_material("town_torii_red", Color(0.52, 0.10, 0.07), Color(0.70, 0.16, 0.11))
	mats["bamboo_stalk"] = _make_woodgrain_material("town_bamboo", Color(0.18, 0.38, 0.15), Color(0.30, 0.56, 0.22))
	mats["sakura_pink"] = _make_wind_foliage_mat(Color(0.74, 0.36, 0.46), Color(0.94, 0.68, 0.76), 0.056)
	mats["sakura_deep"] = _make_wind_foliage_mat(Color(0.60, 0.24, 0.36), Color(0.84, 0.48, 0.60), 0.050)
	var shoji := StandardMaterial3D.new()
	shoji.albedo_color = Color(0.95, 0.76, 0.46)
	shoji.roughness = 0.65
	shoji.emission_enabled = true
	shoji.emission = Color(0.95, 0.70, 0.35)
	shoji.emission_energy_multiplier = 0.28
	mats["shoji_glow"] = shoji
	mats["iron_dark"] = MissionEnvBuilder.make_textured_material(
		"town_iron_dark", Color(0.16, 0.18, 0.21), Color(0.25, 0.27, 0.31),
		0.42, 0.82, 0.12, 1.4, 0.35, 0.8, false, FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	)

	_cache["mats"] = mats
	return mats


static func _make_wind_foliage_mat(base_col: Color, high_col: Color, sway: float) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = FOLIAGE_WIND_SHADER
	sm.set_shader_parameter("albedo_color", base_col)
	sm.set_shader_parameter("highlight_color", high_col)
	sm.set_shader_parameter("wind_strength", sway)
	sm.set_shader_parameter("wind_speed", 1.6)
	sm.set_shader_parameter("roughness_val", 0.86)
	return sm


static func _make_birch_bark_material() -> StandardMaterial3D:
	var key := "town_bark_birch_tex"
	if not _cache.has(key):
		var sz := 96
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var noise := FastNoiseLite.new()
		noise.seed = 4421
		noise.frequency = 0.16
		var h_img := noise.get_seamless_image(sz, sz, false, false)

		for y in range(sz):
			for x in range(sz):
				var n := h_img.get_pixel(x, y).r
				var band := sin(float(y) * 0.65 + n * 4.5)
				var spot := clampf((n - 0.56) * 4.0, 0.0, 1.0) * clampf(band, 0.0, 1.0)
				var col := Color(0.80, 0.78, 0.72).lerp(Color(0.20, 0.18, 0.16), spot * 0.88)
				col = col.darkened(n * 0.08)
				img.set_pixel(x, y, col)

		img.generate_mipmaps()
		var n_copy := h_img.duplicate()
		n_copy.bump_map_to_normal_map(1.8)
		n_copy.generate_mipmaps()
		_cache[key] = {
			"albedo": ImageTexture.create_from_image(img),
			"normal": ImageTexture.create_from_image(n_copy)
		}

	var t: Dictionary = _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = t["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = t["normal"]
	mat.normal_scale = 0.45
	mat.roughness = 0.82
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(0.9, 0.9, 0.9)
	return mat


static func _make_mossy_granite_material() -> StandardMaterial3D:
	var textures := MissionEnvBuilder.get_noise_textures(
		"town_granite_moss_tex", FastNoiseLite.TYPE_CELLULAR, 0.11,
		Color(0.32, 0.34, 0.32), Color(0.52, 0.51, 0.47), 2.8, 3
	)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.albedo_texture = textures["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = textures["normal"]
	mat.normal_scale = 0.75
	mat.roughness = 0.88
	mat.metallic_specular = 0.22
	mat.vertex_color_use_as_albedo = true
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(0.65, 0.65, 0.65)
	return mat


static func _make_cobble_material(key: String, stone_col: Color, mortar_col: Color, tri_scale: float) -> StandardMaterial3D:
	if not _cache.has(key):
		var sz := 128
		var height_img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var albedo_img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var noise := FastNoiseLite.new()
		noise.seed = key.hash()
		noise.noise_type = FastNoiseLite.TYPE_CELLULAR
		noise.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
		noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		noise.frequency = 0.055
		var cell_img := noise.get_seamless_image(sz, sz, false, false)

		var grain := FastNoiseLite.new()
		grain.seed = key.hash() + 99
		grain.frequency = 0.14
		var grain_img := grain.get_seamless_image(sz, sz, false, false)

		for y in range(sz):
			for x in range(sz):
				var edge := cell_img.get_pixel(x, y).r
				var g := grain_img.get_pixel(x, y).r
				var stone_mask := smoothstep(0.06, 0.20, edge)
				var bevel := clampf(edge * 2.2, 0.0, 1.0)
				var h := lerpf(0.15, 0.75 + g * 0.25, bevel)
				height_img.set_pixel(x, y, Color(h, h, h, 1.0))

				var varied_stone := stone_col.lerp(stone_col.lightened(0.14), g)
				var col := mortar_col.lerp(varied_stone, stone_mask)
				albedo_img.set_pixel(x, y, col)

		albedo_img.generate_mipmaps()
		height_img.bump_map_to_normal_map(2.6)
		height_img.generate_mipmaps()
		_cache[key] = {
			"albedo": ImageTexture.create_from_image(albedo_img),
			"normal": ImageTexture.create_from_image(height_img)
		}

	var t: Dictionary = _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = t["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = t["normal"]
	mat.normal_scale = 0.65
	mat.roughness = 0.86
	mat.metallic_specular = 0.22
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(tri_scale, tri_scale, tri_scale)
	return mat


static func _make_woodgrain_material(key: String, col_dark: Color, col_light: Color) -> StandardMaterial3D:
	if not _cache.has(key):
		var sz := 96
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var h_img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var noise := FastNoiseLite.new()
		noise.seed = key.hash()
		noise.frequency = 0.09
		var n_img := noise.get_seamless_image(sz, sz, false, false)

		for y in range(sz):
			for x in range(sz):
				var n := n_img.get_pixel(x, y).r
				var ring := sin(float(x) * 0.42 + n * 5.0) * 0.5 + 0.5
				var plank_seam := 1.0
				if x % 32 == 0:
					plank_seam = 0.35
				var t := clampf(lerpf(n, ring, 0.55) * plank_seam, 0.0, 1.0)
				img.set_pixel(x, y, col_dark.lerp(col_light, t))
				h_img.set_pixel(x, y, Color(t, t, t, 1.0))

		img.generate_mipmaps()
		h_img.bump_map_to_normal_map(1.8)
		h_img.generate_mipmaps()
		_cache[key] = {
			"albedo": ImageTexture.create_from_image(img),
			"normal": ImageTexture.create_from_image(h_img)
		}

	var d: Dictionary = _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = d["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = d["normal"]
	mat.normal_scale = 0.48
	mat.roughness = 0.82
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(1.1, 1.1, 1.1)
	return mat


# ==========================================
# Procedural 3D Mesh Builders (Cached)
# ==========================================

## Returns 1 of 4 cached irregular bumpy sculpted leaf-clump ArrayMeshes (never smooth spheres).
static func get_leaf_clump_mesh(variant_idx: int) -> ArrayMesh:
	if _leaf_clump_meshes.is_empty():
		for v in range(4):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)

			var noise := FastNoiseLite.new()
			noise.seed = 4201 + v * 131
			noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			noise.frequency = 1.45

			var sph := SphereMesh.new()
			sph.radial_segments = 11
			sph.rings = 6
			sph.radius = 1.0
			sph.height = 1.50
			var arr := sph.get_mesh_arrays()
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]

			var displaced := PackedVector3Array()
			var shades := PackedColorArray()
			for vert in verts:
				var p: Vector3 = vert
				var n: float = noise.get_noise_3d(p.x * 1.9, p.y * 1.9, p.z * 1.9)
				var ruffle: float = sin(p.x * 5.0 + v) * cos(p.z * 5.0 - v) * 0.14
				var f: float = clampf(1.0 + n * 0.44 + ruffle, 0.62, 1.38)
				p *= f
				if p.y < -0.2:
					p.y *= 0.72
				displaced.append(p)
				var light_v := clampf(0.76 + p.y * 0.26 + n * 0.18, 0.66, 1.12)
				shades.append(Color(light_v, light_v, light_v, 1.0))

			for k in range(0, idx.size(), 3):
				var a := displaced[idx[k]]
				var b := displaced[idx[k + 1]]
				var c := displaced[idx[k + 2]]
				var fn := (c - a).cross(b - a).normalized()
				# Blend flat facet normal with soft outward radial normal for rich stylized foliage shading
				for vi in [idx[k], idx[k + 1], idx[k + 2]]:
					var smooth_n := displaced[vi].normalized()
					st.set_normal(fn.lerp(smooth_n, 0.42).normalized())
					st.set_color(shades[vi])
					st.add_vertex(displaced[vi])

			_leaf_clump_meshes.append(st.commit())

	return _leaf_clump_meshes[abs(variant_idx) % _leaf_clump_meshes.size()]


## Returns 1 of 4 cached irregular fractured granite rock ArrayMeshes with mossy top slopes.
static func get_rock_mesh(variant_idx: int) -> ArrayMesh:
	if _rock_meshes.is_empty():
		var mats := get_materials()
		var rock_mat: Material = mats["granite_moss"]
		for v in range(4):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)

			var noise := FastNoiseLite.new()
			noise.seed = 9001 + v * 73
			noise.noise_type = FastNoiseLite.TYPE_CELLULAR
			noise.frequency = 0.9

			var sph := SphereMesh.new()
			sph.radial_segments = 9
			sph.rings = 5
			sph.radius = 0.85
			sph.height = 1.25
			var arrays := sph.get_mesh_arrays()
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]

			var displaced := PackedVector3Array()
			var cols := PackedColorArray()
			for vert in verts:
				var p: Vector3 = vert
				var n: float = noise.get_noise_3d(p.x * 2.2, p.y * 2.2, p.z * 2.2)
				var ledge: float = sin(p.y * 4.5 + p.x * 2.0) * 0.10
				var factor: float = clampf(1.0 + n * 0.42 + ledge, 0.58, 1.38)
				p.x *= factor * (1.12 if v % 2 == 0 else 0.94)
				p.z *= factor * (0.95 if v % 2 == 0 else 1.15)
				p.y = maxf(-0.18, p.y * factor * 0.82 + 0.34)
				displaced.append(p)

				var up_w := clampf((p.y - 0.38) * 1.4, 0.0, 1.0)
				var base_tint := Color(0.74, 0.74, 0.72).lerp(Color(0.55, 0.72, 0.38), up_w * 0.58)
				if p.y < 0.12:
					base_tint = base_tint.darkened(0.24)
				cols.append(base_tint)

			for t_i in range(0, idx.size(), 3):
				var a := displaced[idx[t_i]]
				var b := displaced[idx[t_i + 1]]
				var c := displaced[idx[t_i + 2]]
				var face_n := (c - a).cross(b - a).normalized()
				st.set_normal(face_n)
				st.set_color(cols[idx[t_i]])
				st.add_vertex(a)
				st.set_color(cols[idx[t_i + 1]])
				st.add_vertex(b)
				st.set_color(cols[idx[t_i + 2]])
				st.add_vertex(c)

			var mesh := st.commit()
			mesh.surface_set_material(0, rock_mat)
			_rock_meshes.append(mesh)

	return _rock_meshes[abs(variant_idx) % _rock_meshes.size()]


## Returns a cached multi-bough drooping pine needle whorl ArrayMesh (10 distinct projecting branches).
static func get_pine_skirt_mesh() -> ArrayMesh:
	if _pine_skirt_mesh != null:
		return _pine_skirt_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var branches := 10
	var center_top := Vector3(0.0, 0.56, 0.0)
	var center_low := Vector3(0.0, 0.24, 0.0)

	for i in range(branches):
		var a := (float(i) / float(branches)) * TAU
		var a_next := (float(i) + 0.42) * (TAU / float(branches))
		var a_prev := (float(i) - 0.42) * (TAU / float(branches))

		var dir := Vector3(cos(a), 0.0, sin(a))
		var left_v := Vector3(cos(a_prev) * 0.54, 0.14, sin(a_prev) * 0.54)
		var right_v := Vector3(cos(a_next) * 0.54, 0.14, sin(a_next) * 0.54)
		var len_mult := 1.08 if (i % 2 == 0) else 0.88
		var tip := dir * (1.12 * len_mult) + Vector3(0.0, -0.22, 0.0)
		var mid_ridge := dir * (0.58 * len_mult) + Vector3(0.0, 0.26, 0.0)

		# Upper two ridged needle planes per branchlet
		st.set_color(Color(1.05, 1.05, 1.05))
		st.add_vertex(center_top)
		st.set_color(Color(0.88, 0.88, 0.88))
		st.add_vertex(right_v)
		st.set_color(Color(1.08, 1.08, 1.08))
		st.add_vertex(mid_ridge)

		st.set_color(Color(1.05, 1.05, 1.05))
		st.add_vertex(center_top)
		st.add_vertex(mid_ridge)
		st.set_color(Color(0.88, 0.88, 0.88))
		st.add_vertex(left_v)

		st.set_color(Color(1.08, 1.08, 1.08))
		st.add_vertex(mid_ridge)
		st.set_color(Color(0.88, 0.88, 0.88))
		st.add_vertex(right_v)
		st.set_color(Color(1.12, 1.12, 1.12))
		st.add_vertex(tip)

		st.set_color(Color(1.08, 1.08, 1.08))
		st.add_vertex(mid_ridge)
		st.set_color(Color(1.12, 1.12, 1.12))
		st.add_vertex(tip)
		st.set_color(Color(0.88, 0.88, 0.88))
		st.add_vertex(left_v)

		# Underside dark shadow face so looking upward shows branch underside cleanly
		st.set_color(Color(0.68, 0.68, 0.68))
		st.add_vertex(center_low)
		st.add_vertex(left_v)
		st.add_vertex(tip)

		st.add_vertex(center_low)
		st.add_vertex(tip)
		st.add_vertex(right_v)

	st.generate_normals()
	_pine_skirt_mesh = st.commit()
	return _pine_skirt_mesh


## Returns a cached multi-lobe bumpy organic shrub ArrayMesh (zero smooth balloons).
static func get_bush_mesh() -> ArrayMesh:
	if _bush_mesh != null:
		return _bush_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var clump_a := get_leaf_clump_mesh(0)
	var clump_b := get_leaf_clump_mesh(2)
	var lobes := [
		{"pos": Vector3(0.0, 0.34, 0.0), "s": Vector3(0.48, 0.38, 0.46), "col": Color(0.76, 0.76, 0.76), "m": clump_a},
		{"pos": Vector3(0.32, 0.26, 0.16), "s": Vector3(0.35, 0.28, 0.34), "col": Color(0.95, 0.95, 0.95), "m": clump_b},
		{"pos": Vector3(-0.30, 0.28, -0.14), "s": Vector3(0.36, 0.30, 0.35), "col": Color(0.92, 0.92, 0.92), "m": clump_b},
		{"pos": Vector3(0.08, 0.52, -0.06), "s": Vector3(0.32, 0.26, 0.30), "col": Color(1.06, 1.06, 1.06), "m": clump_a},
		{"pos": Vector3(-0.12, 0.22, 0.28), "s": Vector3(0.28, 0.24, 0.28), "col": Color(0.90, 0.90, 0.90), "m": clump_b}
	]
	for l in lobes:
		var m: ArrayMesh = l["m"]
		var arr := m.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var off: Vector3 = l["pos"]
		var scl: Vector3 = l["s"]
		var col: Color = l["col"]
		for k in range(v.size()):
			st.set_normal(n[k])
			st.set_color(col)
			st.add_vertex(v[k] * scl + off)

	_bush_mesh = st.commit()
	return _bush_mesh


# ==========================================
# Zero-Black-Backface MultiMesh Grass & Flowers
# ==========================================

static func build_stylized_grass_multimesh(parent: Node3D, node_name: String, transforms: Array[Transform3D],
		base_color: Color, tip_color: Color, blade_width: float = 0.30, blade_height: float = 0.44) -> MultiMeshInstance3D:
	if transforms.is_empty():
		return null

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 3-blade star clump (60 deg apart) for natural volume from every camera angle
	for angle_deg in [15.0, 75.0, 135.0]:
		var rad := deg_to_rad(angle_deg)
		var dir := Vector3(cos(rad), 0.0, sin(rad)) * (blade_width * 0.55)
		var tilt := Vector3(-sin(rad), 0.0, cos(rad)) * (blade_width * 0.38)
		var h_var := blade_height * (1.05 if angle_deg == 75.0 else 0.92)
		var p_bl := -dir
		var p_br := dir
		var p_top := tilt + Vector3(0.0, h_var, 0.0)

		st.set_normal(Vector3.UP)
		st.set_color(base_color)
		st.add_vertex(p_bl)
		st.set_color(base_color)
		st.add_vertex(p_br)
		st.set_color(tip_color)
		st.add_vertex(p_top)

	var blade_mesh := st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = GRASS_SWAY_SHADER
	mat.set_shader_parameter("wind_strength", 0.055)
	mat.set_shader_parameter("wind_speed", 1.85)
	blade_mesh.surface_set_material(0, mat)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = blade_mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	return mmi


static func build_flower_multimesh(parent: Node3D, node_name: String, transforms: Array[Transform3D],
		colors: Array[Color]) -> MultiMeshInstance3D:
	if transforms.is_empty():
		return null

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for ang_deg in [20.0, 140.0, 260.0]:
		var a := deg_to_rad(ang_deg)
		var dir := Vector3(cos(a), 0.0, sin(a))
		var side := Vector3(-sin(a), 0.0, cos(a)) * 0.09
		st.set_normal(Vector3.UP)
		st.set_color(Color(0.18, 0.44, 0.18))
		st.add_vertex(-side)
		st.add_vertex(side)
		st.set_color(Color(0.30, 0.56, 0.22))
		st.add_vertex(dir * 0.26 + Vector3(0.0, 0.16, 0.0))

		var head_c := dir * 0.11 + Vector3(0.0, 0.28, 0.0)
		var p_n := head_c + Vector3(0.0, 0.08, 0.0)
		var r := 0.075
		st.set_color(Color(1.0, 1.0, 1.0))
		for k in range(4):
			var ka := float(k) * (TAU / 4.0)
			var kna := float((k + 1) % 4) * (TAU / 4.0)
			var v1 := head_c + Vector3(cos(ka) * r, 0.0, sin(ka) * r)
			var v2 := head_c + Vector3(cos(kna) * r, 0.0, sin(kna) * r)
			st.set_normal(Vector3.UP)
			st.add_vertex(p_n)
			st.add_vertex(v2)
			st.add_vertex(v1)

	var mesh := st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = GRASS_SWAY_SHADER
	mat.set_shader_parameter("wind_strength", 0.035)
	mat.set_shader_parameter("wind_speed", 1.7)
	mesh.surface_set_material(0, mat)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		var fc: Color = colors[i] if i < colors.size() else Color(0.95, 0.85, 0.25)
		mm.set_instance_color(i, fc)

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	return mmi


# ==========================================
# Detailed 3D Tree & Rock Builders (Uniform Root Scale = Jolt Safe)
# ==========================================

static func add_town_oak(parent: Node3D, pos: Vector3, scale_f: float, rng: RandomNumberGenerator,
		with_collision: bool = true, leaf_override: Material = null, allow_shadow: bool = true, vis_end: float = 0.0) -> Node3D:
	var mats := get_materials()
	var bark_mat: Material = mats["bark_oak"]
	var leaf_dark: Material = leaf_override if leaf_override != null else mats["leaf_oak_dark"]
	var leaf_mid: Material = leaf_override if leaf_override != null else mats["leaf_oak_mid"]
	var leaf_light: Material = leaf_override if leaf_override != null else mats["leaf_oak_light"]

	var root_node: Node3D = StaticBody3D.new() if with_collision else Node3D.new()
	root_node.position = pos
	root_node.rotation.y = rng.randf_range(0.0, TAU)
	root_node.scale = Vector3.ONE * scale_f # Uniform scale keeps Jolt Physics happy

	var cache_key := "oak_" + str(leaf_mid.get_instance_id())
	if not _try_attach_cached_prop(root_node, cache_key, allow_shadow, vis_end):
		# 5 Flared organic surface roots gripping the soil
		for r_i in range(5):
			var a := float(r_i) * (TAU / 5.0) + rng.randf_range(-0.22, 0.22)
			var rm := MeshInstance3D.new()
			var r_cyl := CylinderMesh.new()
			r_cyl.top_radius = 0.08
			r_cyl.bottom_radius = 0.21
			r_cyl.height = 0.90
			r_cyl.radial_segments = 6
			r_cyl.material = bark_mat
			rm.mesh = r_cyl
			rm.position = Vector3(cos(a) * 0.35, 0.16, sin(a) * 0.35)
			rm.rotation = Vector3(sin(a) * 0.95, 0.0, -cos(a) * 0.95)
			root_node.add_child(rm)

		# Curved lower & upper trunk
		var trunk_lo := MeshInstance3D.new()
		var t_lo := CylinderMesh.new()
		t_lo.top_radius = 0.28
		t_lo.bottom_radius = 0.44
		t_lo.height = 1.95
		t_lo.radial_segments = 8
		t_lo.material = bark_mat
		trunk_lo.mesh = t_lo
		trunk_lo.position = Vector3(0.0, 0.94, 0.0)
		root_node.add_child(trunk_lo)

		var trunk_hi := MeshInstance3D.new()
		var t_hi := CylinderMesh.new()
		t_hi.top_radius = 0.16
		t_hi.bottom_radius = 0.29
		t_hi.height = 1.65
		t_hi.radial_segments = 8
		t_hi.material = bark_mat
		trunk_hi.mesh = t_hi
		trunk_hi.position = Vector3(0.08, 2.55, -0.04)
		trunk_hi.rotation = Vector3(-0.06, 0.0, -0.09)
		root_node.add_child(trunk_hi)

		# 4 Primary spreading limbs + 4 secondary twigs leaving airy branches visible below foliage
		var boughs := [
			{"pos": Vector3(-0.68, 2.75, 0.25), "rot": Vector3(0.20, 0.0, 0.72), "len": 1.80, "fol": Vector3(-1.42, 3.35, 0.48), "s": 0.96, "mat": leaf_mid},
			{"pos": Vector3(0.72, 2.88, -0.20), "rot": Vector3(-0.18, 0.0, -0.68), "len": 1.85, "fol": Vector3(1.48, 3.52, -0.40), "s": 1.02, "mat": leaf_mid},
			{"pos": Vector3(0.14, 2.95, 0.68), "rot": Vector3(0.65, 0.0, -0.10), "len": 1.65, "fol": Vector3(0.24, 3.55, 1.34), "s": 0.92, "mat": leaf_mid},
			{"pos": Vector3(-0.18, 3.08, -0.64), "rot": Vector3(-0.62, 0.0, 0.12), "len": 1.60, "fol": Vector3(-0.30, 3.68, -1.24), "s": 0.88, "mat": leaf_dark}
		]
		for i in range(boughs.size()):
			var b: Dictionary = boughs[i]
			var br := MeshInstance3D.new()
			var bm := CylinderMesh.new()
			bm.top_radius = 0.065
			bm.bottom_radius = 0.16
			bm.height = b["len"]
			bm.radial_segments = 6
			bm.material = bark_mat
			br.mesh = bm
			br.position = b["pos"]
			br.rotation = b["rot"]
			root_node.add_child(br)

			# Sculpted bumpy leaf clump at outer branch tip (no spherical balloons!)
			var fol := _make_sculpted_clump(Vector3(b["s"], b["s"] * 0.72, b["s"] * 0.92), b["mat"], i)
			fol.position = b["fol"]
			fol.rotation = Vector3(rng.randf_range(-0.14, 0.14), rng.randf_range(0.0, TAU), rng.randf_range(-0.14, 0.14))
			root_node.add_child(fol)

			# Companion side leaf clump branching off the bough
			var side_fol := _make_sculpted_clump(Vector3(b["s"] * 0.72, b["s"] * 0.56, b["s"] * 0.70), leaf_light if i % 2 == 0 else leaf_dark, i + 1)
			side_fol.position = b["fol"] + Vector3(rng.randf_range(-0.5, 0.5), 0.42, rng.randf_range(-0.5, 0.5))
			side_fol.rotation.y = rng.randf_range(0.0, TAU)
			root_node.add_child(side_fol)

		# Asymmetric upper canopy crown clumps (varied scales + rotations)
		var upper_puffs := [
			{"pos": Vector3(0.0, 4.05, 0.0), "s": Vector3(1.22, 0.85, 1.15), "mat": leaf_dark, "v": 0},
			{"pos": Vector3(-0.68, 4.48, 0.36), "s": Vector3(0.95, 0.74, 0.90), "mat": leaf_light, "v": 1},
			{"pos": Vector3(0.65, 4.58, -0.28), "s": Vector3(0.98, 0.72, 0.92), "mat": leaf_light, "v": 2},
			{"pos": Vector3(0.10, 5.02, 0.08), "s": Vector3(0.84, 0.68, 0.82), "mat": leaf_light, "v": 3},
			{"pos": Vector3(0.28, 3.68, -0.82), "s": Vector3(0.80, 0.62, 0.78), "mat": leaf_mid, "v": 1},
			{"pos": Vector3(-0.82, 3.95, -0.48), "s": Vector3(0.84, 0.65, 0.80), "mat": leaf_mid, "v": 2}
		]
		for up in upper_puffs:
			var um := _make_sculpted_clump(up["s"], up["mat"], up["v"])
			um.position = up["pos"]
			um.rotation.y = rng.randf_range(0.0, TAU)
			root_node.add_child(um)

		_bake_child_meshes(root_node, cache_key, allow_shadow, vis_end)

	if with_collision:
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.45
		shape.height = 3.2
		col.shape = shape
		col.position = Vector3(0.0, 1.6, 0.0)
		root_node.add_child(col)

	parent.add_child(root_node)
	return root_node


static func add_town_pine(parent: Node3D, pos: Vector3, scale_f: float, rng: RandomNumberGenerator,
		with_collision: bool = true, allow_shadow: bool = true, vis_end: float = 0.0) -> Node3D:
	var mats := get_materials()
	var bark_mat: Material = mats["bark_pine"]
	var needle_dark: Material = mats["leaf_pine_dark"]
	var needle_mid: Material = mats["leaf_pine_mid"]
	var skirt := get_pine_skirt_mesh()

	var root_node: Node3D = StaticBody3D.new() if with_collision else Node3D.new()
	root_node.position = pos
	root_node.rotation.y = rng.randf_range(0.0, TAU)
	root_node.scale = Vector3.ONE * scale_f # Uniform scale

	if not _try_attach_cached_prop(root_node, "pine", allow_shadow, vis_end):
		var height_var := 1.05

		# Root flares
		for r_i in range(4):
			var a := float(r_i) * (TAU / 4.0)
			var rm := MeshInstance3D.new()
			var r_cyl := CylinderMesh.new()
			r_cyl.top_radius = 0.06
			r_cyl.bottom_radius = 0.18
			r_cyl.height = 0.72
			r_cyl.radial_segments = 5
			r_cyl.material = bark_mat
			rm.mesh = r_cyl
			rm.position = Vector3(cos(a) * 0.25, 0.14, sin(a) * 0.25)
			rm.rotation = Vector3(sin(a) * 0.9, 0.0, -cos(a) * 0.9)
			root_node.add_child(rm)

		# Tall tapered bark trunk visible between boughs
		var trunk := MeshInstance3D.new()
		var t_cyl := CylinderMesh.new()
		t_cyl.top_radius = 0.08
		t_cyl.bottom_radius = 0.34
		t_cyl.height = 6.2 * height_var
		t_cyl.radial_segments = 8
		t_cyl.material = bark_mat
		trunk.mesh = t_cyl
		trunk.position = Vector3(0.0, 3.1 * height_var, 0.0)
		root_node.add_child(trunk)

		# 7 Layered jagged evergreen bough whorls with airy spacing
		for tier in range(7):
			var bough := MeshInstance3D.new()
			bough.mesh = skirt
			bough.material_override = needle_dark if (tier % 2 == 0) else needle_mid
			var r_scale := 1.88 - float(tier) * 0.22
			var h_scale := (1.42 - float(tier) * 0.09) * height_var
			bough.scale = Vector3(r_scale, h_scale, r_scale)
			bough.position = Vector3(0.0, (1.85 + float(tier) * 0.68) * height_var, 0.0)
			bough.rotation.y = float(tier) * 0.52
			root_node.add_child(bough)

		_bake_child_meshes(root_node, "pine", allow_shadow, vis_end)

	if with_collision:
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.35
		shape.height = 4.2
		col.shape = shape
		col.position = Vector3(0.0, 2.1, 0.0)
		root_node.add_child(col)

	parent.add_child(root_node)
	return root_node


static func add_town_birch_or_maple(parent: Node3D, pos: Vector3, scale_f: float, is_maple: bool,
		rng: RandomNumberGenerator, with_collision: bool = true, allow_shadow: bool = true, vis_end: float = 0.0) -> Node3D:
	var mats := get_materials()
	var bark_mat: Material = mats["bark_oak"] if is_maple else mats["bark_birch"]
	var leaf_mat: Material = mats["leaf_maple_red"] if is_maple else mats["leaf_birch_gold"]
	var leaf_accent: Material = mats["leaf_oak_light"] if not is_maple else leaf_mat

	var root_node: Node3D = StaticBody3D.new() if with_collision else Node3D.new()
	root_node.position = pos
	root_node.rotation.y = rng.randf_range(0.0, TAU)
	root_node.scale = Vector3.ONE * scale_f

	var bm_key := "maple" if is_maple else "birch"
	if not _try_attach_cached_prop(root_node, bm_key, allow_shadow, vis_end):
		var trunk := MeshInstance3D.new()
		var t_cyl := CylinderMesh.new()
		t_cyl.top_radius = 0.12
		t_cyl.bottom_radius = 0.24
		t_cyl.height = 3.1
		t_cyl.radial_segments = 7
		t_cyl.material = bark_mat
		trunk.mesh = t_cyl
		trunk.position = Vector3(0.0, 1.55, 0.0)
		trunk.rotation = Vector3(0.04, 0.0, -0.04)
		root_node.add_child(trunk)

		var sub_branches := [
			{"pos": Vector3(0.36, 2.55, 0.18), "rot": Vector3(0.24, 0.0, -0.52), "len": 1.65},
			{"pos": Vector3(-0.34, 2.75, -0.16), "rot": Vector3(-0.22, 0.0, 0.48), "len": 1.50},
			{"pos": Vector3(-0.08, 2.95, 0.34), "rot": Vector3(0.45, 0.0, 0.12), "len": 1.35}
		]
		for sb in sub_branches:
			var br := MeshInstance3D.new()
			var bm := CylinderMesh.new()
			bm.top_radius = 0.05
			bm.bottom_radius = 0.11
			bm.height = sb["len"]
			bm.radial_segments = 6
			bm.material = bark_mat
			br.mesh = bm
			br.position = sb["pos"]
			br.rotation = sb["rot"]
			root_node.add_child(br)

		var puffs := [
			{"pos": Vector3(0.0, 3.45, 0.0), "s": Vector3(0.95, 0.78, 0.90), "mat": leaf_mat, "v": 0},
			{"pos": Vector3(0.75, 3.68, 0.38), "s": Vector3(0.82, 0.68, 0.78), "mat": leaf_mat, "v": 1},
			{"pos": Vector3(-0.66, 3.60, -0.32), "s": Vector3(0.78, 0.66, 0.74), "mat": leaf_accent, "v": 2},
			{"pos": Vector3(0.14, 4.35, -0.05), "s": Vector3(0.76, 0.72, 0.75), "mat": leaf_mat, "v": 3},
			{"pos": Vector3(-0.22, 3.15, 0.62), "s": Vector3(0.70, 0.58, 0.68), "mat": leaf_mat, "v": 1},
			{"pos": Vector3(0.32, 4.05, -0.52), "s": Vector3(0.68, 0.56, 0.66), "mat": leaf_accent, "v": 2}
		]
		for pf in puffs:
			var m := _make_sculpted_clump(pf["s"], pf["mat"], pf["v"])
			m.position = pf["pos"]
			m.rotation.y = rng.randf_range(0.0, TAU)
			root_node.add_child(m)

		_bake_child_meshes(root_node, bm_key, allow_shadow, vis_end)

	if with_collision:
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.28
		shape.height = 3.2
		col.shape = shape
		col.position = Vector3(0.0, 1.6, 0.0)
		root_node.add_child(col)

	parent.add_child(root_node)
	return root_node


static func _make_sculpted_clump(scale_vec: Vector3, mat: Material, variant_idx: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = get_leaf_clump_mesh(variant_idx)
	mi.material_override = mat
	mi.scale = scale_vec
	return mi


## Adds a natural irregular granite rock cluster (uniform collision body scale for Jolt safety).
static func add_natural_rock_outcrop(parent: Node3D, pos: Vector3, scale_f: float, rng: RandomNumberGenerator,
		with_collision: bool = true, allow_shadow: bool = false, vis_end: float = 0.0) -> Node3D:
	var root_node: Node3D = StaticBody3D.new() if with_collision else Node3D.new()
	root_node.position = pos
	root_node.rotation.y = rng.randf_range(0.0, TAU)
	root_node.scale = Vector3.ONE * scale_f

	var main_mi := MeshInstance3D.new()
	main_mi.mesh = get_rock_mesh(rng.randi_range(0, 3))
	main_mi.scale = Vector3(1.0, rng.randf_range(0.75, 1.15), rng.randf_range(0.85, 1.15))
	main_mi.rotation = Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(0.0, TAU), rng.randf_range(-0.15, 0.15))
	main_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if allow_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vis_end > 0.0:
		main_mi.visibility_range_end = vis_end
	root_node.add_child(main_mi)

	if scale_f >= 0.72:
		var sub_mi := MeshInstance3D.new()
		sub_mi.mesh = get_rock_mesh(rng.randi_range(0, 3))
		var s2 := rng.randf_range(0.42, 0.64)
		sub_mi.scale = Vector3(s2, s2 * 0.8, s2)
		sub_mi.position = Vector3(0.58, -0.04, 0.35)
		sub_mi.rotation.y = rng.randf_range(0.0, TAU)
		sub_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if vis_end > 0.0:
			sub_mi.visibility_range_end = vis_end
		root_node.add_child(sub_mi)

	if with_collision:
		var col := CollisionShape3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 0.72
		col.shape = sph
		col.position = Vector3(0.0, 0.42, 0.0)
		root_node.add_child(col)

	parent.add_child(root_node)
	return root_node


## Adds an organic multi-lobe bumpy bush using cached merged bush mesh (uniform root scale).
static func add_natural_bush(parent: Node3D, pos: Vector3, scale_f: float, rng: RandomNumberGenerator,
		with_collision: bool = true, allow_shadow: bool = false, vis_end: float = 0.0) -> Node3D:
	var mats := get_materials()
	var root_node: Node3D = StaticBody3D.new() if with_collision else Node3D.new()
	root_node.position = pos
	root_node.rotation.y = rng.randf_range(0.0, TAU)
	root_node.scale = Vector3.ONE * scale_f

	var mi := MeshInstance3D.new()
	mi.mesh = get_bush_mesh()
	mi.material_override = mats["bush_dark"] if rng.randf() < 0.45 else mats["bush_light"]
	mi.scale = Vector3(1.0, rng.randf_range(0.85, 1.12), 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if allow_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vis_end > 0.0:
		mi.visibility_range_end = vis_end
	root_node.add_child(mi)

	if with_collision:
		var col := CollisionShape3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 0.52
		col.shape = sph
		col.position = Vector3(0.0, 0.35, 0.0)
		root_node.add_child(col)

	parent.add_child(root_node)
	return root_node


# ==========================================
# Full Starter Town Asset Upgrade
# ==========================================

static func enhance_town_scene(town: Node3D) -> void:
	if town == null or town.has_node("TownNatureUpgrade"):
		return

	var mats := get_materials()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261205

	_apply_town_surface_materials(town, mats)
	_upgrade_feudal_buildings(town, mats)
	_upgrade_marketplace_props(town, mats, rng)

	var detail_root := Node3D.new()
	detail_root.name = "TownNatureUpgrade"
	town.add_child(detail_root)

	# Framing inner courtyard trees in perimeter lawn quadrants (Sakura, Pine, Autumn Maple, Bamboo Groves)
	var extra_trees := [
		{"pos": Vector3(-18.2, 0.0, -5.2), "type": "sakura", "s": 0.98},
		{"pos": Vector3(18.2,  0.0, -5.2), "type": "pine",   "s": 0.94},
		{"pos": Vector3(-18.2, 0.0,  5.6), "type": "maple",  "s": 0.92},
		{"pos": Vector3(18.2,  0.0,  5.6), "type": "sakura", "s": 0.96},
		{"pos": Vector3(-6.2,  0.0, -18.2), "type": "maple", "s": 0.90},
		{"pos": Vector3(6.2,   0.0, -18.2), "type": "sakura", "s": 0.92},
		{"pos": Vector3(-6.2,  0.0,  18.2), "type": "oak",   "s": 0.86},
		{"pos": Vector3(6.2,   0.0,  18.2), "type": "sakura", "s": 0.90}
	]
	for et in extra_trees:
		match et["type"]:
			"pine":
				add_town_pine(detail_root, et["pos"], et["s"], rng, true)
			"birch":
				add_town_birch_or_maple(detail_root, et["pos"], et["s"], false, rng, true)
			"maple":
				add_town_birch_or_maple(detail_root, et["pos"], et["s"], true, rng, true)
			"sakura":
				add_sakura_tree(detail_root, et["pos"], et["s"], rng, true)
			_:
				add_town_oak(detail_root, et["pos"], et["s"], rng, true)

	# Feudal Bamboo Clusters & Stone Lanterns framing gates and plaza corners
	for b_pos in [Vector3(-19.5, 0.0, -13.0), Vector3(19.5, 0.0, -13.0), Vector3(-19.5, 0.0, 13.0), Vector3(19.5, 0.0, 13.0)]:
		add_bamboo_clump(detail_root, b_pos, 1.0, rng, false)
	for l_pos in [Vector3(-4.0, 0.0, -10.5), Vector3(4.0, 0.0, -10.5), Vector3(-4.0, 0.0, 10.5), Vector3(4.0, 0.0, 10.5)]:
		add_ishi_doro_lantern(detail_root, l_pos, mats)
	add_feudal_torii_arch(detail_root, Vector3(0.0, 0.0, 21.8), 0.0, mats, 0.95)
	_add_sakura_petal_particles(detail_root)

	# Natural mossy rock outcrops tucked along outer wall corners & tree bases
	var rock_spots := [
		{"pos": Vector3(-19.2, 0.0, -19.0), "s": 1.15},
		{"pos": Vector3(19.0,  0.0, -19.2), "s": 1.05},
		{"pos": Vector3(-19.2, 0.0,  19.0), "s": 1.10},
		{"pos": Vector3(19.0,  0.0,  19.2), "s": 1.20},
		{"pos": Vector3(-14.6, 0.0, -17.6), "s": 0.72},
		{"pos": Vector3(14.8,  0.0, -17.4), "s": 0.68},
		{"pos": Vector3(-17.8, 0.0, -14.2), "s": 0.64},
		{"pos": Vector3(17.6,  0.0,  14.2), "s": 0.75},
		{"pos": Vector3(-14.8, 0.0,  17.6), "s": 0.66},
		{"pos": Vector3(-9.6,  0.0, -19.5), "s": 0.58},
		{"pos": Vector3(9.8,   0.0,  19.5), "s": 0.62}
	]
	for rs in rock_spots:
		add_natural_rock_outcrop(detail_root, rs["pos"], rs["s"], rng, true)

	_add_roadside_edging_stones(detail_root, mats, rng)
	_add_rustic_town_fences(detail_root, mats["wood_fence"])

	var shrub_spots := [
		Vector3(-9.8, 0.0, -3.5), Vector3(9.8, 0.0, -3.5),
		Vector3(-9.8, 0.0, 3.5),  Vector3(9.8, 0.0, 3.5),
		Vector3(-19.6, 0.0, -8.5), Vector3(19.6, 0.0, -8.5),
		Vector3(-19.6, 0.0, 8.8),  Vector3(19.6, 0.0, 8.8),
		Vector3(-8.5, 0.0, -19.4), Vector3(8.5, 0.0, -19.4),
		Vector3(-8.5, 0.0, 19.4),  Vector3(8.5, 0.0, 19.4)
	]
	for sp in shrub_spots:
		add_natural_bush(detail_root, sp, rng.randf_range(0.78, 1.08), rng, false)

	_populate_town_grass_and_flowers(detail_root, rng)


static func _apply_town_surface_materials(town: Node3D, mats: Dictionary) -> void:
	var g_mesh := town.get_node_or_null("Terrain/TownGround/MeshInstance3D") as MeshInstance3D
	if g_mesh != null:
		g_mesh.material_override = mats["grass_ground"]

	var plaza := town.get_node_or_null("Terrain/MarketPlaza") as MeshInstance3D
	if plaza != null:
		plaza.material_override = mats["cobble_plaza"]

	for s_name in ["Terrain/StreetNS", "Terrain/StreetEW"]:
		var st_mesh := town.get_node_or_null(s_name) as MeshInstance3D
		if st_mesh != null:
			st_mesh.material_override = mats["dirt_road"]

	for k_name in ["Terrain/KerbW", "Terrain/KerbE"]:
		var k_mesh := town.get_node_or_null(k_name) as MeshInstance3D
		if k_mesh != null:
			k_mesh.material_override = mats["wall_trim"]

	var fountain := town.get_node_or_null("Terrain/PlazaFountain")
	if fountain != null:
		for fn in ["Basin", "Pedestal", "UpperBowl"]:
			var fm := fountain.get_node_or_null(fn) as MeshInstance3D
			if fm != null:
				fm.material_override = mats["wall_trim"] if fn != "Pedestal" else mats["wall_ashlar"]

	for wall_group_path in ["Terrain/SpawnPlazaWalls", "Boundaries"]:
		var grp := town.get_node_or_null(wall_group_path)
		if grp == null:
			continue
		for child in grp.get_children():
			if child is MeshInstance3D:
				var cname := child.name
				if "Banner" in cname:
					child.material_override = mats["banner_crimson"]
					continue
				if "Fire" in cname or "Ember" in cname:
					continue
				if "Cap" in cname:
					child.material_override = mats["roof_slate"]
				elif "Lintel" in cname:
					child.material_override = mats["wood_charred"]
				elif "Pillar" in cname or "Buttress" in cname or "Parapet" in cname or "Post" in cname:
					child.material_override = mats["wall_trim"]
				elif not ("Roof" in cname):
					child.material_override = mats["wall_ashlar"]
			elif child is StaticBody3D:
				for sub in child.get_children():
					if sub is MeshInstance3D and not ("Fire" in sub.name or "Roof" in sub.name):
						sub.material_override = mats["wall_trim"] if ("Parapet" in sub.name or "Base" in sub.name or "Bowl" in sub.name) else mats["wall_ashlar"]

	# Upgrade Town perimeter corner towers into double-tiered Feudal Yagura Castle Watchtowers
	var boundaries := town.get_node_or_null("Boundaries")
	if boundaries != null and not boundaries.has_node("FeudalRampartsFlag"):
		var rf := Node.new()
		rf.name = "FeudalRampartsFlag"
		boundaries.add_child(rf)
		for tname in ["TowerNW", "TowerNE", "TowerSW", "TowerSE"]:
			var tnode := boundaries.get_node_or_null(tname) as Node3D
			if tnode == null:
				continue
			var tbody := tnode.get_node_or_null("Body") as MeshInstance3D
			if tbody != null:
				tbody.material_override = mats["wall_ashlar"]
			var tparapet := tnode.get_node_or_null("Parapet") as MeshInstance3D
			if tparapet != null:
				tparapet.material_override = mats["shikkui_plaster"]
			var troof := tnode.get_node_or_null("Roof") as MeshInstance3D
			if troof != null:
				troof.visible = false
			for tier_i in range(2):
				var y_base := 6.75 + float(tier_i) * 1.45
				var w := 4.4 - float(tier_i) * 1.35
				var eave := MeshInstance3D.new()
				var em := BoxMesh.new()
				em.size = Vector3(w, 0.24, w)
				em.material = mats["roof_slate"]
				eave.mesh = em
				eave.position.y = y_base
				tnode.add_child(eave)
				var spire := MeshInstance3D.new()
				var sm := CylinderMesh.new()
				sm.top_radius = 0.08 if tier_i == 1 else w * 0.34
				sm.bottom_radius = w * 0.44
				sm.height = 1.25
				sm.radial_segments = 4
				sm.material = mats["roof_slate"]
				spire.mesh = sm
				spire.rotation.y = PI * 0.25
				spire.position.y = y_base + 0.68
				tnode.add_child(spire)
			var finial := MeshInstance3D.new()
			var fm := CylinderMesh.new()
			fm.top_radius = 0.03
			fm.bottom_radius = 0.14
			fm.height = 0.85
			fm.material = mats["vermilion_torii"]
			finial.mesh = fm
			finial.position.y = 9.8
			tnode.add_child(finial)
		# Add dark slate gable caps above all 4 gatehouse lintels
		for g_info in [
			{"pos": Vector3(0, 5.75, -22.0), "size": Vector3(7.4, 0.34, 2.1)},
			{"pos": Vector3(0, 5.75, 22.0),  "size": Vector3(7.4, 0.34, 2.1)},
			{"pos": Vector3(22.0, 5.75, 0),  "size": Vector3(2.1, 0.34, 7.4)},
			{"pos": Vector3(-22.0, 5.75, 0), "size": Vector3(2.1, 0.34, 7.4)}
		]:
			var g_cap := MeshInstance3D.new()
			var gcm := BoxMesh.new()
			gcm.size = g_info["size"]
			gcm.material = mats["roof_slate"]
			g_cap.mesh = gcm
			g_cap.position = g_info["pos"]
			boundaries.add_child(g_cap)


static func _upgrade_marketplace_props(town: Node3D, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	var mp := town.get_node_or_null("MarketplaceProps")
	if mp != null:
		var corner_specs := [
			{"name": "Tree1", "type": "sakura", "s": 1.12},
			{"name": "Tree2", "type": "maple", "s": 1.05},
			{"name": "Tree3", "type": "sakura", "s": 1.08},
			{"name": "Tree4", "type": "oak", "s": 1.04}
		]
		for cs in corner_specs:
			var old_t := mp.get_node_or_null(cs["name"]) as Node3D
			if old_t != null:
				var p := old_t.position
				old_t.queue_free()
				if cs["type"] == "sakura":
					add_sakura_tree(mp, p, cs["s"], rng, true)
				elif cs["type"] == "maple":
					add_town_birch_or_maple(mp, p, cs["s"], true, rng, true)
				elif cs["type"] == "birch":
					add_town_birch_or_maple(mp, p, cs["s"], false, rng, true)
				else:
					add_town_oak(mp, p, cs["s"], rng, true)

		# Replace plaza Bush1/Bush2 visuals with sculpted bumpy shrub + stone planter trim
		for bname in ["Bush1", "Bush2"]:
			var bnode := mp.get_node_or_null(bname) as Node3D
			if bnode != null:
				for sub in bnode.get_children():
					if sub is MeshInstance3D:
						sub.visible = false
				var sm := MeshInstance3D.new()
				sm.name = "SculptedShrub"
				sm.mesh = get_bush_mesh()
				sm.material_override = mats["bush_light"]
				sm.scale = Vector3.ONE * 1.15
				bnode.add_child(sm)

				var ring := MeshInstance3D.new()
				var cyl := CylinderMesh.new()
				cyl.top_radius = 0.72
				cyl.bottom_radius = 0.76
				cyl.height = 0.14
				cyl.radial_segments = 10
				cyl.material = mats["wall_trim"]
				ring.mesh = cyl
				ring.position = Vector3(0.0, 0.07, 0.0)
				bnode.add_child(ring)

		for child in mp.get_children():
			var cname := child.name
			if cname.begins_with("Barrel"):
				for sub in child.get_children():
					if sub is MeshInstance3D:
						sub.material_override = mats["iron_dark"] if "Hoop" in sub.name else mats["wood_oak"]
			elif cname.begins_with("Crate"):
				for sub in child.get_children():
					if sub is MeshInstance3D:
						sub.material_override = mats["iron_dark"] if ("Band" in sub.name or "Bracket" in sub.name) else mats["wood_pine"]
			elif cname.begins_with("Lantern"):
				var post := child.get_node_or_null("Post") as MeshInstance3D
				if post != null:
					post.material_override = mats["wood_charred"]
				var bracket := child.get_node_or_null("Bracket") as MeshInstance3D
				if bracket != null:
					bracket.material_override = mats["iron_dark"]
				# Restrain harsh emissive globe + add warm pagoda roof cap over chochin lantern
				var lamp := child.get_node_or_null("Lamp") as MeshInstance3D
				if lamp != null:
					lamp.material_override = mats["shoji_glow"]
					var wl := lamp.get_node_or_null("WarmLight") as OmniLight3D
					if wl != null:
						wl.light_color = Color(1.0, 0.72, 0.36)
						wl.light_energy = 0.45
				for sub in child.get_children():
					if sub is MeshInstance3D and ("Glass" in sub.name or "Globe" in sub.name or "Bulb" in sub.name or "Lamp" in sub.name):
						sub.material_override = mats["shoji_glow"]
					elif sub is OmniLight3D:
						(sub as OmniLight3D).light_color = Color(1.0, 0.72, 0.36)
						(sub as OmniLight3D).light_energy = 0.45
				if not child.has_node("ChochinCap"):
					var cap := MeshInstance3D.new()
					cap.name = "ChochinCap"
					var cm := CylinderMesh.new()
					cm.top_radius = 0.08
					cm.bottom_radius = 0.34
					cm.height = 0.16
					cm.radial_segments = 6
					cm.material = mats["roof_slate"]
					cap.mesh = cm
					cap.position = Vector3(0.0, 2.75, 0.25)
					child.add_child(cap)

	var shops := town.get_node_or_null("Shops")
	if shops != null:
		for shop in shops.get_children():
			var stall := shop.get_node_or_null("Stall")
			if stall != null:
				for sub in stall.get_children():
					if sub is MeshInstance3D:
						if sub.name == "Counter" or sub.name.begins_with("Post"):
							sub.material_override = mats["wood_charred"]
						elif sub.name.begins_with("DisplayWares"):
							sub.material_override = mats["wood_pine"]
						elif "Roof" in sub.name or "Awning" in sub.name or "Canopy" in sub.name:
							sub.material_override = mats["roof_slate"]
				if not stall.has_node("NorenCurtain"):
					for ni in range(3):
						var noren := MeshInstance3D.new()
						noren.name = "NorenCurtain" if ni == 0 else "NorenCurtain%d" % ni
						var nm := BoxMesh.new()
						nm.size = Vector3(0.55, 0.42, 0.03)
						nm.material = mats["banner_crimson"]
						noren.mesh = nm
						noren.position = Vector3((float(ni) - 1.0) * 0.62, 1.85, 0.65)
						stall.add_child(noren)


static func _add_roadside_edging_stones(parent: Node3D, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	var stone_mat: Material = mats["granite_plain"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge_coords := [10.4, 12.2, 14.0, 15.8, 17.6, 19.4]
	for d in edge_coords:
		for sign_d in [-1.0, 1.0]:
			for side_s in [-2.28, 2.28]:
				var box_ns := BoxMesh.new()
				box_ns.size = Vector3(rng.randf_range(0.28, 0.42), 0.09, rng.randf_range(0.45, 0.72))
				var xf_ns := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.18, 0.18)), Vector3(side_s + rng.randf_range(-0.06, 0.06), 0.03, sign_d * d))
				st.append_from(box_ns, 0, xf_ns)

				var box_ew := BoxMesh.new()
				box_ew.size = Vector3(rng.randf_range(0.45, 0.72), 0.09, rng.randf_range(0.28, 0.42))
				var xf_ew := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.18, 0.18)), Vector3(sign_d * d, 0.03, side_s + rng.randf_range(-0.06, 0.06)))
				st.append_from(box_ew, 0, xf_ew)
	st.set_material(stone_mat)
	var merged := MeshInstance3D.new()
	merged.name = "RoadsideEdgingStones"
	merged.mesh = st.commit()
	merged.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(merged)


static func _add_rustic_town_fences(parent: Node3D, wood_mat: Material) -> void:
	var segments := [
		{"pos": Vector3(-5.8, 0.0, -14.5), "rot_y": 0.0},
		{"pos": Vector3(5.8,  0.0, -14.5), "rot_y": 0.0},
		{"pos": Vector3(-5.8, 0.0,  14.5), "rot_y": 0.0},
		{"pos": Vector3(5.8,  0.0,  14.5), "rot_y": 0.0}
	]
	for seg in segments:
		var fence := StaticBody3D.new()
		fence.position = seg["pos"]
		fence.rotation.y = seg["rot_y"]

		if not _try_attach_cached_prop(fence, "town_fence", false, 0.0):
			for px in [-1.5, 0.0, 1.5]:
				var post := MeshInstance3D.new()
				var pm := CylinderMesh.new()
				pm.top_radius = 0.065
				pm.bottom_radius = 0.08
				pm.height = 0.88
				pm.radial_segments = 6
				pm.material = wood_mat
				post.mesh = pm
				post.position = Vector3(px, 0.44, 0.0)
				fence.add_child(post)

			for ry in [0.32, 0.66]:
				var rail := MeshInstance3D.new()
				var rm := BoxMesh.new()
				rm.size = Vector3(3.15, 0.08, 0.05)
				rm.material = wood_mat
				rail.mesh = rm
				rail.position = Vector3(0.0, ry, 0.0)
				fence.add_child(rail)
			_bake_child_meshes(fence, "town_fence", false, 0.0)

		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(3.2, 0.9, 0.25)
		col.shape = shape
		col.position = Vector3(0.0, 0.45, 0.0)
		fence.add_child(col)

		parent.add_child(fence)


static func _populate_town_grass_and_flowers(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var grass_xforms: Array[Transform3D] = []
	var flower_xforms: Array[Transform3D] = []
	var flower_cols: Array[Color] = []

	var palette := [
		Color(0.95, 0.84, 0.24),
		Color(0.90, 0.30, 0.28),
		Color(0.38, 0.64, 0.96),
		Color(0.95, 0.95, 0.92)
	]

	var excluded_rects := [
		Rect2(-9.5, -9.5, 19.0, 19.0),
		Rect2(-2.6, -22.0, 5.2, 44.0),
		Rect2(-22.0, -2.6, 44.0, 5.2),
		Rect2(-15.5, -14.0, 6.0, 6.0),
		Rect2(9.5, -14.0, 6.0, 6.0),
		Rect2(-15.5, 8.5, 6.0, 6.0),
		Rect2(9.5, 8.5, 6.0, 6.0)
	]

	var attempts := 0
	while grass_xforms.size() < 980 and attempts < 4500:
		attempts += 1
		var px := rng.randf_range(-20.4, 20.4)
		var pz := rng.randf_range(-20.4, 20.4)

		var blocked := false
		for er in excluded_rects:
			if er.has_point(Vector2(px, pz)):
				blocked = true
				break
		if blocked:
			continue

		var s := rng.randf_range(0.82, 1.35)
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s * rng.randf_range(0.85, 1.25), s))
		grass_xforms.append(Transform3D(b, Vector3(px, 0.0, pz)))

		if rng.randf() < 0.14:
			var fs := rng.randf_range(0.85, 1.25)
			var fb := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * fs)
			flower_xforms.append(Transform3D(fb, Vector3(px + rng.randf_range(-0.18, 0.18), 0.0, pz + rng.randf_range(-0.18, 0.18))))
			flower_cols.append(palette[rng.randi_range(0, palette.size() - 1)])

	var tg := build_stylized_grass_multimesh(
		parent, "TownGrassField", grass_xforms, Color(0.16, 0.34, 0.13), Color(0.32, 0.54, 0.21), 0.34, 0.44
	)
	if tg != null:
		tg.visibility_range_end = 52.0
		tg.add_to_group("perf_foliage_grass")
	var tf := build_flower_multimesh(parent, "TownFlowers", flower_xforms, flower_cols)
	if tf != null:
		tf.visibility_range_end = 45.0
		tf.add_to_group("perf_foliage_grass")


# ==========================================
# Feudal Architecture, Sakura, Bamboo & Lantern Extensions
# ==========================================

static func _upgrade_feudal_buildings(town: Node3D, mats: Dictionary) -> void:
	var buildings := town.get_node_or_null("Buildings")
	if buildings != null:
		for b in buildings.get_children():
			if b.has_node("FeudalUpgradeFlag"):
				continue
			var flag := Node.new()
			flag.name = "FeudalUpgradeFlag"
			b.add_child(flag)

			var foundation := b.get_node_or_null("Foundation") as MeshInstance3D
			if foundation != null:
				foundation.material_override = mats["wall_ashlar"]
			var ground_fl := b.get_node_or_null("GroundFloor") as MeshInstance3D
			if ground_fl != null:
				ground_fl.material_override = mats["wall_ashlar"]
			var jetty := b.get_node_or_null("JettyBeam") as MeshInstance3D
			if jetty != null:
				jetty.material_override = mats["wood_charred"]
			var walls := b.get_node_or_null("WallCore") as MeshInstance3D
			if walls != null:
				walls.material_override = mats["shikkui_plaster"]
			var upper_fl := b.get_node_or_null("UpperFloor") as MeshInstance3D
			if upper_fl != null:
				upper_fl.material_override = mats["shikkui_plaster"]
			for f_grp in ["TimberFrames", "UpperTimberBeams"]:
				var frames := b.get_node_or_null(f_grp)
				if frames != null:
					for beam in frames.get_children():
						if beam is MeshInstance3D:
							beam.material_override = mats["wood_charred"]
			var shed := b.get_node_or_null("SideShed")
			if shed != null:
				for sub in shed.get_children():
					if sub is MeshInstance3D:
						sub.material_override = mats["roof_slate"] if "Roof" in sub.name else mats["wood_charred"]
			var roof_struct := b.get_node_or_null("RoofStructure")
			if roof_struct != null:
				var roof_main := roof_struct.get_node_or_null("RoofMain") as MeshInstance3D
				if roof_main != null:
					if roof_main.mesh is PrismMesh:
						var dup_pm := (roof_main.mesh as PrismMesh).duplicate() as PrismMesh
						dup_pm.left_to_right = 0.5
						roof_main.mesh = dup_pm
					roof_main.material_override = mats["roof_slate"]
					roof_main.scale = Vector3(1.10, 0.88, 1.14)
				var ridge := roof_struct.get_node_or_null("RidgeBeam") as MeshInstance3D
				if ridge != null:
					ridge.material_override = mats["wood_charred"]
					ridge.scale = Vector3.ONE
				var dormer := roof_struct.get_node_or_null("Dormer") as MeshInstance3D
				if dormer != null:
					dormer.material_override = mats["shikkui_plaster"]
					var droof := dormer.get_node_or_null("DormerRoof") as MeshInstance3D
					if droof != null:
						droof.material_override = mats["roof_slate"]
				# Subtle flush lower eave fascia matched to roof bounds (no floating finials)
				if roof_main != null and roof_main.mesh != null:
					var r_aabb := roof_main.mesh.get_aabb()
					var rw := r_aabb.size.x * roof_main.scale.x
					var rd := r_aabb.size.z * roof_main.scale.z
					for side_z: float in [-1.0, 1.0]:
						var eave := MeshInstance3D.new()
						var em := BoxMesh.new()
						em.size = Vector3(rw * 1.02, 0.12, 0.55)
						em.material = mats["roof_slate"]
						eave.mesh = em
						eave.position = Vector3(0.0, 0.04, side_z * (rd * 0.48))
						eave.rotation = Vector3(-side_z * 0.22, 0, 0)
						roof_struct.add_child(eave)

			# Shoji glowing amber lattice windows (handles both BuildingA Windows/ and BuildingB UpperWindow/)
			var win_nodes: Array[Node] = []
			var windows := b.get_node_or_null("Windows")
			if windows != null:
				win_nodes.append_array(windows.get_children())
			var uwin := b.get_node_or_null("UpperWindow")
			if uwin != null:
				win_nodes.append(uwin)
			for w in win_nodes:
				var wframe := w.get_node_or_null("Frame") as MeshInstance3D
				if wframe != null:
					wframe.material_override = mats["wood_charred"]
				var wglass := w.get_node_or_null("Glass") as MeshInstance3D
				if wglass != null:
					wglass.material_override = mats["shoji_glow"]
				var bar_h := MeshInstance3D.new()
				var bhm := BoxMesh.new()
				bhm.size = Vector3(0.86, 0.05, 0.12)
				bhm.material = mats["wood_charred"]
				bar_h.mesh = bhm
				bar_h.position = Vector3(0, 0, 0.04)
				w.add_child(bar_h)
				var bar_v := MeshInstance3D.new()
				var bvm := BoxMesh.new()
				bvm.size = Vector3(0.05, 0.96, 0.12)
				bvm.material = mats["wood_charred"]
				bar_v.mesh = bvm
				bar_v.position = Vector3(0, 0, 0.04)
				w.add_child(bar_v)

			# Vertical Crimson Crest Banner on each building facade
			var bnr := MeshInstance3D.new()
			var bnm := BoxMesh.new()
			bnm.size = Vector3(0.55, 1.55, 0.05)
			bnm.material = mats["banner_crimson"]
			bnr.mesh = bnm
			bnr.position = Vector3(0.0, 3.1, 2.76)
			b.add_child(bnr)

	# Restrain TeleportGate glare & crown with crimson/gold feudal shrine lintel
	var gate := town.get_node_or_null("TeleportGate")
	if gate != null and not gate.has_node("FeudalGateUpgrade"):
		var gf := Node.new()
		gf.name = "FeudalGateUpgrade"
		gate.add_child(gf)
		var portal_mat := StandardMaterial3D.new()
		portal_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		portal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		portal_mat.albedo_color = Color(0.18, 0.56, 0.82, 0.58)
		for sub in gate.get_children():
			if sub is OmniLight3D:
				(sub as OmniLight3D).light_energy = 0.65
				(sub as OmniLight3D).light_color = Color(0.38, 0.72, 0.92)
			elif sub is MeshInstance3D:
				var m := sub as MeshInstance3D
				if "Pillar" in m.name or "Lintel" in m.name or "Frame" in m.name or "Arch" in m.name:
					m.material_override = mats["vermilion_torii"]
					for ch in m.get_children():
						if ch is MeshInstance3D:
							(ch as MeshInstance3D).material_override = mats["wall_trim"]
				elif "Dais" in m.name:
					m.material_override = mats["wall_ashlar"]
				elif "Portal" in m.name or "Vortex" in m.name or "Glow" in m.name:
					m.material_override = portal_mat


static func add_sakura_tree(parent: Node3D, pos: Vector3, scale_f: float, rng: RandomNumberGenerator,
		with_collision: bool = true, allow_shadow: bool = true, vis_end: float = 0.0) -> Node3D:
	var mats := get_materials()
	var bark_mat: Material = mats["wood_charred"]
	var pink_main: Material = mats["sakura_pink"]
	var pink_deep: Material = mats["sakura_deep"]

	var root_node: Node3D = StaticBody3D.new() if with_collision else Node3D.new()
	root_node.position = pos
	root_node.rotation.y = rng.randf_range(0.0, TAU)
	root_node.scale = Vector3.ONE * scale_f

	if not _try_attach_cached_prop(root_node, "sakura", allow_shadow, vis_end):
		var trunk := MeshInstance3D.new()
		var t_cyl := CylinderMesh.new()
		t_cyl.top_radius = 0.19
		t_cyl.bottom_radius = 0.36
		t_cyl.height = 2.4
		t_cyl.radial_segments = 8
		t_cyl.material = bark_mat
		trunk.mesh = t_cyl
		trunk.position = Vector3(0.0, 1.15, 0.0)
		trunk.rotation = Vector3(0.06, 0.0, 0.10)
		root_node.add_child(trunk)

		var boughs := [
			{"pos": Vector3(-0.78, 2.35, 0.28), "rot": Vector3(0.22, 0.0, 0.76), "len": 1.95, "fol": Vector3(-1.55, 2.95, 0.52), "s": 1.15, "m": pink_main},
			{"pos": Vector3(0.76, 2.48, -0.24), "rot": Vector3(-0.20, 0.0, -0.72), "len": 1.90, "fol": Vector3(1.52, 3.12, -0.45), "s": 1.18, "m": pink_deep},
			{"pos": Vector3(0.12, 2.65, 0.72), "rot": Vector3(0.68, 0.0, -0.10), "len": 1.70, "fol": Vector3(0.22, 3.25, 1.42), "s": 1.06, "m": pink_main},
			{"pos": Vector3(-0.18, 2.75, -0.68), "rot": Vector3(-0.65, 0.0, 0.14), "len": 1.65, "fol": Vector3(-0.32, 3.35, -1.30), "s": 1.02, "m": pink_deep}
		]
		for i in range(boughs.size()):
			var b: Dictionary = boughs[i]
			var br := MeshInstance3D.new()
			var bm := CylinderMesh.new()
			bm.top_radius = 0.06
			bm.bottom_radius = 0.14
			bm.height = b["len"]
			bm.radial_segments = 6
			bm.material = bark_mat
			br.mesh = bm
			br.position = b["pos"]
			br.rotation = b["rot"]
			root_node.add_child(br)

			var fol := _make_sculpted_clump(Vector3(b["s"], b["s"] * 0.58, b["s"]), b["m"], i)
			fol.position = b["fol"]
			fol.rotation.y = rng.randf_range(0.0, TAU)
			root_node.add_child(fol)

		for cp in [
			{"pos": Vector3(0.0, 3.75, 0.0), "s": Vector3(1.45, 0.65, 1.35), "m": pink_main, "v": 0},
			{"pos": Vector3(-0.72, 4.10, 0.35), "s": Vector3(1.12, 0.56, 1.06), "m": pink_deep, "v": 1},
			{"pos": Vector3(0.68, 4.18, -0.30), "s": Vector3(1.15, 0.54, 1.08), "m": pink_main, "v": 2}
		]:
			var crown := _make_sculpted_clump(cp["s"], cp["m"], cp["v"])
			crown.position = cp["pos"]
			crown.rotation.y = rng.randf_range(0.0, TAU)
			root_node.add_child(crown)

		_bake_child_meshes(root_node, "sakura", allow_shadow, vis_end)

	if with_collision:
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.42
		shape.height = 3.0
		col.shape = shape
		col.position = Vector3(0.0, 1.5, 0.0)
		root_node.add_child(col)

	parent.add_child(root_node)
	return root_node


static func add_bamboo_clump(parent: Node3D, pos: Vector3, scale_f: float, rng: RandomNumberGenerator,
		with_collision: bool = false, allow_shadow: bool = false, vis_end: float = 0.0) -> Node3D:
	var mats := get_materials()
	var stalk_mat: Material = mats["bamboo_stalk"]
	var leaf_mat: Material = mats["leaf_oak_mid"]

	var root_node: Node3D = StaticBody3D.new() if with_collision else Node3D.new()
	root_node.position = pos
	root_node.scale = Vector3.ONE * scale_f

	if not _try_attach_cached_prop(root_node, "bamboo", allow_shadow, vis_end):
		for _i in range(7):
			var ox := rng.randf_range(-0.65, 0.65)
			var oz := rng.randf_range(-0.65, 0.65)
			var h := rng.randf_range(3.6, 5.4)
			var stalk := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.036
			sm.bottom_radius = 0.052
			sm.height = h
			sm.radial_segments = 6
			sm.material = stalk_mat
			stalk.mesh = sm
			stalk.position = Vector3(ox, h * 0.5, oz)
			stalk.rotation = Vector3(rng.randf_range(-0.07, 0.07), rng.randf_range(0, TAU), rng.randf_range(-0.07, 0.07))
			root_node.add_child(stalk)

			var tuft := _make_sculpted_clump(Vector3(0.55, 0.34, 0.55), leaf_mat, rng.randi_range(0, 3))
			tuft.position = Vector3(ox, h - 0.2, oz)
			root_node.add_child(tuft)
		_bake_child_meshes(root_node, "bamboo", allow_shadow, vis_end)

	if with_collision:
		var col := CollisionShape3D.new()
		var sph := CylinderShape3D.new()
		sph.radius = 0.65
		sph.height = 3.0
		col.shape = sph
		col.position = Vector3(0.0, 1.5, 0.0)
		root_node.add_child(col)

	parent.add_child(root_node)
	return root_node


static func add_ishi_doro_lantern(parent: Node3D, pos: Vector3, mats: Dictionary) -> void:
	var l_root := Node3D.new()
	l_root.name = "IshiDoro"
	l_root.position = pos

	if not _try_attach_cached_prop(l_root, "ishi_doro", false, 85.0):
		var post := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.14
		pm.bottom_radius = 0.22
		pm.height = 1.15
		pm.radial_segments = 6
		pm.material = mats["wall_trim"]
		post.mesh = pm
		post.position.y = 0.575
		l_root.add_child(post)

		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.38, 0.36, 0.38)
		bm.material = mats["shoji_glow"]
		box.mesh = bm
		box.position.y = 1.32
		l_root.add_child(box)

		var roof := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.06
		rm.bottom_radius = 0.44
		rm.height = 0.26
		rm.radial_segments = 6
		rm.material = mats["roof_slate"]
		roof.mesh = rm
		roof.position.y = 1.63
		l_root.add_child(roof)
		_bake_child_meshes(l_root, "ishi_doro", false, 85.0)

	parent.add_child(l_root)


static func add_feudal_torii_arch(parent: Node3D, pos: Vector3, rot_y: float, mats: Dictionary, scale_f: float = 1.0) -> void:
	var torii := Node3D.new()
	torii.name = "FeudalTorii"
	torii.position = pos
	torii.rotation.y = rot_y
	torii.scale = Vector3.ONE * scale_f

	for sx: float in [-2.25, 2.25]:
		var base := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.24
		bm.bottom_radius = 0.30
		bm.height = 0.55
		bm.radial_segments = 8
		bm.material = mats["wall_trim"]
		base.mesh = bm
		base.position = Vector3(sx, 0.275, 0)
		torii.add_child(base)

		var col := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.19
		cm.bottom_radius = 0.22
		cm.height = 4.2
		cm.radial_segments = 8
		cm.material = mats["vermilion_torii"]
		col.mesh = cm
		col.position = Vector3(sx, 2.3, 0)
		torii.add_child(col)

	var kasagi := MeshInstance3D.new()
	var km := BoxMesh.new()
	km.size = Vector3(6.2, 0.32, 0.46)
	km.material = mats["roof_slate"]
	kasagi.mesh = km
	kasagi.position.y = 4.45
	torii.add_child(kasagi)

	var nuki := MeshInstance3D.new()
	var nm := BoxMesh.new()
	nm.size = Vector3(5.4, 0.24, 0.32)
	nm.material = mats["vermilion_torii"]
	nuki.mesh = nm
	nuki.position.y = 3.75
	torii.add_child(nuki)

	parent.add_child(torii)


static func _add_sakura_petal_particles(parent: Node3D) -> void:
	var p := GPUParticles3D.new()
	p.name = "SakuraPetalDrift"
	p.add_to_group("perf_particle_emitter")
	p.position = Vector3(0.0, 5.5, 0.0)
	p.amount = 36
	p.lifetime = 6.0
	p.visibility_aabb = AABB(Vector3(-22, -6, -22), Vector3(44, 12, 44))

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(18.0, 1.0, 18.0)
	pm.direction = Vector3(0.45, -0.6, 0.25)
	pm.spread = 28.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(0.25, -0.55, 0.10)
	p.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.11, 0.07)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color(0.96, 0.70, 0.78, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.material = mat
	p.draw_pass_1 = qm
	parent.add_child(p)
