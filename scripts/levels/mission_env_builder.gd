class_name MissionEnvBuilder
extends RefCounted

## Shared procedural environment art, texture, terrain, foliage, and prop builder
## for SwordStrike mission levels. Designed for Godot 4.7 GL Compatibility (PC & Android).

static var _texture_cache: Dictionary = {}


## Creates a cached seamless procedural albedo + normal texture pair using FastNoiseLite.
static func get_noise_textures(key: String, noise_type: FastNoiseLite.NoiseType, freq: float,
		color_a: Color, color_b: Color, bump_strength: float = 2.0, octaves: int = 3) -> Dictionary:
	if _texture_cache.has(key):
		return _texture_cache[key]

	var noise := FastNoiseLite.new()
	noise.seed = key.hash()
	noise.noise_type = noise_type
	noise.frequency = freq
	noise.fractal_octaves = octaves

	var size := 128
	var height_img := noise.get_seamless_image(size, size, false, false)
	var albedo_img := Image.create(size, size, false, Image.FORMAT_RGBA8)

	for y in range(size):
		for x in range(size):
			var v := height_img.get_pixel(x, y).r
			var t := clampf((v - 0.25) / 0.5, 0.0, 1.0)
			albedo_img.set_pixel(x, y, color_a.lerp(color_b, t))

	albedo_img.generate_mipmaps()
	var albedo_tex := ImageTexture.create_from_image(albedo_img)

	var normal_img := height_img.duplicate()
	normal_img.bump_map_to_normal_map(bump_strength)
	normal_img.generate_mipmaps()
	var normal_tex := ImageTexture.create_from_image(normal_img)

	var result := {"albedo": albedo_tex, "normal": normal_tex}
	_texture_cache[key] = result
	return result


## Builds a StandardMaterial3D with cached procedural detail textures and triplanar projection.
static func make_textured_material(key: String, color_a: Color, color_b: Color,
		roughness: float = 0.88, metallic: float = 0.0,
		freq: float = 0.06, bump: float = 1.8, normal_scale: float = 0.45,
		triplanar_scale: float = 0.35, use_vertex_color: bool = false,
		noise_type: FastNoiseLite.NoiseType = FastNoiseLite.TYPE_SIMPLEX_SMOOTH) -> StandardMaterial3D:
	var textures := get_noise_textures(key, noise_type, freq, color_a, color_b, bump)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.albedo_texture = textures["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = textures["normal"]
	mat.normal_scale = normal_scale
	mat.roughness = roughness
	mat.metallic = metallic
	mat.metallic_specular = 0.35 if metallic < 0.3 else 0.85
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(triplanar_scale, triplanar_scale, triplanar_scale)
	mat.vertex_color_use_as_albedo = use_vertex_color
	return mat


## Builds a sculpted terrain mesh (and optional trimesh collision) from height/color callables.
static func build_terrain_mesh(parent: Node3D, node_name: String, size_x: float, size_z: float,
		res_x: int, res_z: int, height_fn: Callable, color_fn: Callable,
		material: Material, with_collision: bool = true, center_offset: Vector3 = Vector3.ZERO) -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var step_x := size_x / float(res_x)
	var step_z := size_z / float(res_z)
	var half_x := size_x * 0.5
	var half_z := size_z * 0.5

	for iz in range(res_z):
		var z0 := -half_z + iz * step_z + center_offset.z
		var z1 := z0 + step_z
		var v0 := float(iz) / float(res_z)
		var v1 := float(iz + 1) / float(res_z)

		for ix in range(res_x):
			var x0 := -half_x + ix * step_x + center_offset.x
			var x1 := x0 + step_x
			var u0 := float(ix) / float(res_x)
			var u1 := float(ix + 1) / float(res_x)

			var y00: float = height_fn.call(x0, z0)
			var y10: float = height_fn.call(x1, z0)
			var y01: float = height_fn.call(x0, z1)
			var y11: float = height_fn.call(x1, z1)

			var p00 := Vector3(x0, y00, z0)
			var p10 := Vector3(x1, y10, z0)
			var p01 := Vector3(x0, y01, z1)
			var p11 := Vector3(x1, y11, z1)

			var c00: Color = color_fn.call(x0, z0, y00)
			var c10: Color = color_fn.call(x1, z0, y10)
			var c01: Color = color_fn.call(x0, z1, y01)
			var c11: Color = color_fn.call(x1, z1, y11)

			st.set_color(c00)
			st.set_uv(Vector2(u0 * 12.0, v0 * 12.0))
			st.add_vertex(p00)

			st.set_color(c10)
			st.set_uv(Vector2(u1 * 12.0, v0 * 12.0))
			st.add_vertex(p10)

			st.set_color(c01)
			st.set_uv(Vector2(u0 * 12.0, v1 * 12.0))
			st.add_vertex(p01)

			st.set_color(c10)
			st.set_uv(Vector2(u1 * 12.0, v0 * 12.0))
			st.add_vertex(p10)

			st.set_color(c11)
			st.set_uv(Vector2(u1 * 12.0, v1 * 12.0))
			st.add_vertex(p11)

			st.set_color(c01)
			st.set_uv(Vector2(u0 * 12.0, v1 * 12.0))
			st.add_vertex(p01)

	st.generate_normals()
	var mesh := st.commit()

	if with_collision:
		var body := StaticBody3D.new()
		body.name = node_name
		var mesh_inst := MeshInstance3D.new()
		mesh_inst.name = "Mesh"
		mesh_inst.mesh = mesh
		mesh_inst.material_override = material
		body.add_child(mesh_inst)

		var col := CollisionShape3D.new()
		col.name = "Collision"
		col.shape = mesh.create_trimesh_shape()
		body.add_child(col)
		parent.add_child(body)
		return body
	else:
		var mesh_inst := MeshInstance3D.new()
		mesh_inst.name = node_name
		mesh_inst.mesh = mesh
		mesh_inst.material_override = material
		parent.add_child(mesh_inst)
		return mesh_inst


## Builds an organic, craggy 360-degree layered mountain silhouette ring (zero sharp pyramids).
static func build_mountain_ring(parent: Node3D, base_color: Color, peak_color: Color,
		inner_radius: float = 75.0, outer_radius: float = 190.0,
		min_height: float = 18.0, max_height: float = 54.0,
		base_y: float = -6.0, seed_val: int = 1337, peak_count: int = 28) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Build two overlapping ridge rings (near foothills + far jagged alpine massif)
	for ring_idx in range(2):
		var count := peak_count + (ring_idx * 10)
		var r_lo := inner_radius if ring_idx == 0 else lerpf(inner_radius, outer_radius, 0.45)
		var r_hi := lerpf(inner_radius, outer_radius, 0.60) if ring_idx == 0 else outer_radius * 1.18
		var h_scale := 0.72 if ring_idx == 0 else 1.12

		for i in range(count):
			var ang := (float(i) / float(count)) * TAU + rng.randf_range(-0.06, 0.06)
			var dist := rng.randf_range(r_lo, r_hi)
			var cx := cos(ang) * dist
			var cz := sin(ang) * dist
			var h := rng.randf_range(min_height, max_height) * h_scale
			var w := rng.randf_range(38.0, 68.0)

			var radial := Vector3(cos(ang), 0.0, sin(ang))
			var tangent := Vector3(-sin(ang), 0.0, cos(ang))

			# Craggy asymmetric ridge crest + two shoulder spurs instead of a single cone point
			var crest := Vector3(cx, base_y + h, cz) + tangent * rng.randf_range(-6.0, 6.0)
			var sh_l := crest - tangent * (w * 0.44) - Vector3(0.0, h * rng.randf_range(0.24, 0.42), 0.0) + radial * rng.randf_range(-5.0, 5.0)
			var sh_r := crest + tangent * (w * 0.46) - Vector3(0.0, h * rng.randf_range(0.22, 0.40), 0.0) + radial * rng.randf_range(-5.0, 5.0)

			var b0 := Vector3(cx, base_y, cz) - tangent * (w * 1.05) - radial * (w * 0.42)
			var b1 := Vector3(cx, base_y, cz) + tangent * (w * 1.05) - radial * (w * 0.42)
			var b_front := Vector3(cx, base_y, cz) - radial * (w * 0.72)
			var b_back := Vector3(cx, base_y, cz) + radial * (w * 0.85)
			var mid_col := base_color.lerp(peak_color, 0.62)

			var tris := [
				[b0, b_front, sh_l, base_color, base_color, mid_col],
				[b_front, crest, sh_l, base_color, peak_color, mid_col],
				[b_front, sh_r, crest, base_color, mid_col, peak_color],
				[b_front, b1, sh_r, base_color, base_color, mid_col],
				[b0, sh_l, b_back, base_color, mid_col, base_color],
				[sh_l, crest, b_back, mid_col, peak_color, base_color],
				[crest, sh_r, b_back, peak_color, mid_col, base_color],
				[sh_r, b1, b_back, mid_col, base_color, base_color]
			]
			for t in tris:
				st.set_color(t[3])
				st.add_vertex(t[0])
				st.set_color(t[4])
				st.add_vertex(t[1])
				st.set_color(t[5])
				st.add_vertex(t[2])

	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.96
	mat.metallic_specular = 0.05

	var mi := MeshInstance3D.new()
	mi.name = "DistantMountains"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Organic multi-sphere leafy shrub replacing boxy placeholder bushes.
static func add_organic_bush(parent: Node3D, pos: Vector3, scale_f: float,
		leaf_dark: Material, leaf_mid: Material, rng: RandomNumberGenerator, has_collision: bool = true) -> Node3D:
	var root_node: Node3D = StaticBody3D.new() if has_collision else Node3D.new()
	root_node.position = pos
	root_node.rotation.y = rng.randf_range(0.0, TAU)
	root_node.scale = Vector3.ONE * scale_f

	var puffs := [
		{"pos": Vector3(0.0, 0.35, 0.0), "r": 0.56, "mat": leaf_dark},
		{"pos": Vector3(0.36, 0.28, 0.18), "r": 0.42, "mat": leaf_mid},
		{"pos": Vector3(-0.34, 0.30, -0.15), "r": 0.44, "mat": leaf_mid},
		{"pos": Vector3(0.05, 0.56, -0.08), "r": 0.38, "mat": leaf_mid}
	]
	for pf in puffs:
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = pf["r"]
		sm.height = pf["r"] * 1.55
		sm.radial_segments = 8
		sm.rings = 4
		sm.material = pf["mat"]
		m.mesh = sm
		m.position = pf["pos"]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = 75.0
		root_node.add_child(m)
	root_node.add_to_group("perf_foliage_bush")

	if has_collision:
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.65
		shape.height = 0.85
		col.shape = shape
		col.position = Vector3(0, 0.42, 0)
		root_node.add_child(col)

	parent.add_child(root_node)
	return root_node


## Renders hundreds of grass blades in a single MultiMeshInstance3D draw call (mobile-friendly).
static func build_grass_multimesh(parent: Node3D, transforms: Array[Transform3D],
		base_color: Color, tip_color: Color, blade_width: float = 0.28, blade_height: float = 0.45) -> MultiMeshInstance3D:
	if transforms.is_empty():
		return null

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Soft splayed grass clump (2 crossed blades tilted outward so they don't read as dark spikes)
	for angle_deg in [0.0, 90.0]:
		var rad := deg_to_rad(angle_deg)
		var dir := Vector3(cos(rad), 0.0, sin(rad)) * (blade_width * 0.65)
		var tilt := Vector3(-sin(rad), 0.0, cos(rad)) * (blade_width * 0.35)
		var p_bl := -dir
		var p_br := dir
		var p_top := tilt + Vector3(0.0, blade_height, 0.0)

		st.set_normal(Vector3(0, 1.0, 0.0))
		st.set_color(base_color)
		st.add_vertex(p_bl)
		st.set_color(base_color)
		st.add_vertex(p_br)
		st.set_color(tip_color)
		st.add_vertex(p_top)

	var blade_mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.92
	mat.metallic_specular = 0.05
	blade_mesh.surface_set_material(0, mat)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = blade_mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "GrassField"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 56.0
	mmi.add_to_group("perf_foliage_grass")
	parent.add_child(mmi)
	return mmi


## Detailed Ancient Oak with root flares, branches, and layered organic canopy clusters.
static func add_detailed_oak_tree(parent: Node3D, pos: Vector3, scale_f: float,
		bark_mat: Material, leaf_dark: Material, leaf_mid: Material, leaf_light: Material,
		rng: RandomNumberGenerator, has_collision: bool = true) -> Node3D:
	var root_node: Node3D = StaticBody3D.new() if has_collision else Node3D.new()
	root_node.position = pos
	root_node.rotation.y = rng.randf_range(0.0, TAU)
	root_node.scale = Vector3.ONE * scale_f

	# Flared roots
	for r_i in range(4):
		var a := float(r_i) * (TAU / 4.0) + rng.randf_range(-0.2, 0.2)
		var root_m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.32, 0.55, 0.75)
		box.material = bark_mat
		root_m.mesh = box
		root_m.position = Vector3(cos(a) * 0.35, 0.22, sin(a) * 0.35)
		root_m.rotation = Vector3(0.25, -a, 0.0)
		root_node.add_child(root_m)

	# Tapered trunk
	var trunk := MeshInstance3D.new()
	var t_mesh := CylinderMesh.new()
	t_mesh.top_radius = 0.28
	t_mesh.bottom_radius = 0.45
	t_mesh.height = 3.2
	t_mesh.radial_segments = 8
	t_mesh.material = bark_mat
	trunk.mesh = t_mesh
	trunk.position = Vector3(0, 1.6, 0)
	root_node.add_child(trunk)

	# Angled boughs
	var branch_offsets := [Vector3(-0.7, 2.7, 0.2), Vector3(0.75, 2.9, -0.2), Vector3(0.1, 2.8, 0.7)]
	var branch_rots := [Vector3(0.0, 0.0, 0.55), Vector3(0.0, 0.0, -0.52), Vector3(0.5, 0.0, 0.0)]
	for b_i in range(branch_offsets.size()):
		var br := MeshInstance3D.new()
		var br_mesh := CylinderMesh.new()
		br_mesh.top_radius = 0.1
		br_mesh.bottom_radius = 0.18
		br_mesh.height = 1.6
		br_mesh.radial_segments = 6
		br_mesh.material = bark_mat
		br.mesh = br_mesh
		br.position = branch_offsets[b_i]
		br.rotation = branch_rots[b_i]
		root_node.add_child(br)

	# Layered organic foliage domes (spheres with varied squash for soft anime-fantasy canopy)
	var clusters := [
		{"pos": Vector3(0, 4.1, 0), "rad": 1.85, "sy": 0.72, "mat": leaf_dark},
		{"pos": Vector3(-1.15, 3.6, 0.35), "rad": 1.35, "sy": 0.75, "mat": leaf_mid},
		{"pos": Vector3(1.15, 3.8, -0.3), "rad": 1.4, "sy": 0.74, "mat": leaf_mid},
		{"pos": Vector3(0.2, 3.7, 1.05), "rad": 1.25, "sy": 0.72, "mat": leaf_mid},
		{"pos": Vector3(-0.2, 4.95, -0.2), "rad": 1.3, "sy": 0.78, "mat": leaf_light}
	]
	for cl in clusters:
		var fol := MeshInstance3D.new()
		var s_mesh := SphereMesh.new()
		s_mesh.radius = cl["rad"]
		s_mesh.height = cl["rad"] * 2.0 * cl["sy"]
		s_mesh.radial_segments = 10
		s_mesh.rings = 6
		s_mesh.material = cl["mat"]
		fol.mesh = s_mesh
		fol.position = cl["pos"]
		root_node.add_child(fol)

	root_node.add_to_group("perf_foliage_tree")
	TownEnvAssets._bake_child_meshes(root_node, "m_oak_" + str(bark_mat.get_instance_id()) + "_" + str(leaf_mid.get_instance_id()), false, 145.0)
	if has_collision:
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.48
		shape.height = 3.2
		col.shape = shape
		col.position = Vector3(0, 1.6, 0)
		root_node.add_child(col)

	parent.add_child(root_node)
	return root_node


## Detailed Alpine Pine with multi-tiered evergreen cones.
static func add_detailed_pine_tree(parent: Node3D, pos: Vector3, scale_f: float,
		bark_mat: Material, needle_dark: Material, needle_mid: Material,
		rng: RandomNumberGenerator, has_collision: bool = true) -> Node3D:
	var root_node: Node3D = StaticBody3D.new() if has_collision else Node3D.new()
	root_node.position = pos
	root_node.rotation.y = rng.randf_range(0.0, TAU)
	root_node.scale = Vector3.ONE * scale_f

	var trunk := MeshInstance3D.new()
	var t_mesh := CylinderMesh.new()
	t_mesh.top_radius = 0.14
	t_mesh.bottom_radius = 0.34
	t_mesh.height = 4.6
	t_mesh.radial_segments = 7
	t_mesh.material = bark_mat
	trunk.mesh = t_mesh
	trunk.position = Vector3(0, 2.3, 0)
	root_node.add_child(trunk)

	for tier in range(5):
		var cone := MeshInstance3D.new()
		var c_mesh := CylinderMesh.new()
		c_mesh.top_radius = 0.04
		c_mesh.bottom_radius = 2.15 - tier * 0.36
		c_mesh.height = 1.55 - tier * 0.1
		c_mesh.radial_segments = 8
		c_mesh.material = needle_dark if tier % 2 == 0 else needle_mid
		cone.mesh = c_mesh
		cone.position = Vector3(0, 2.2 + tier * 0.92, 0)
		cone.rotation.y = tier * 0.55
		root_node.add_child(cone)

	root_node.add_to_group("perf_foliage_tree")
	TownEnvAssets._bake_child_meshes(root_node, "m_pine_" + str(bark_mat.get_instance_id()) + "_" + str(needle_dark.get_instance_id()), false, 155.0)
	if has_collision:
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.38
		shape.height = 4.0
		col.shape = shape
		col.position = Vector3(0, 2.0, 0)
		root_node.add_child(col)

	parent.add_child(root_node)
	return root_node


## Gnarled dry-lands/ruins tree with twisted branches and olive foliage tufts.
static func add_gnarled_tree(parent: Node3D, pos: Vector3, scale_f: float,
		bark_mat: Material, leaf_mat: Material, rng: RandomNumberGenerator, has_collision: bool = true) -> Node3D:
	var root_node: Node3D = StaticBody3D.new() if has_collision else Node3D.new()
	root_node.position = pos
	root_node.rotation.y = rng.randf_range(0.0, TAU)
	root_node.scale = Vector3.ONE * scale_f

	var trunk := MeshInstance3D.new()
	var t_mesh := CylinderMesh.new()
	t_mesh.top_radius = 0.18
	t_mesh.bottom_radius = 0.34
	t_mesh.height = 2.6
	t_mesh.radial_segments = 7
	t_mesh.material = bark_mat
	trunk.mesh = t_mesh
	trunk.position = Vector3(0, 1.3, 0)
	trunk.rotation = Vector3(0.06, 0.0, -0.08)
	root_node.add_child(trunk)

	var branches := [
		{"pos": Vector3(-0.55, 2.6, 0.15), "rot": Vector3(0.1, 0.0, 0.65), "canopy": Vector3(-1.1, 3.2, 0.25), "r": 1.05},
		{"pos": Vector3(0.55, 2.75, -0.2), "rot": Vector3(-0.15, 0.0, -0.6), "canopy": Vector3(1.05, 3.35, -0.3), "r": 0.95},
		{"pos": Vector3(0.05, 2.85, 0.45), "rot": Vector3(0.5, 0.0, 0.05), "canopy": Vector3(0.1, 3.55, 0.75), "r": 0.85}
	]
	for b in branches:
		var br := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.07
		bm.bottom_radius = 0.14
		bm.height = 1.4
		bm.radial_segments = 6
		bm.material = bark_mat
		br.mesh = bm
		br.position = b["pos"]
		br.rotation = b["rot"]
		root_node.add_child(br)

		var fol := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = b["r"]
		sm.height = b["r"] * 1.15
		sm.radial_segments = 8
		sm.rings = 5
		sm.material = leaf_mat
		fol.mesh = sm
		fol.position = b["canopy"]
		root_node.add_child(fol)

	if has_collision:
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.36
		shape.height = 2.6
		col.shape = shape
		col.position = Vector3(0, 1.3, 0)
		root_node.add_child(col)

	parent.add_child(root_node)
	return root_node


## Multi-faceted boulder cluster with moss/sand accent cap.
static func add_rock_cluster(parent: Node3D, pos: Vector3, scale_f: float,
		rock_mat: Material, accent_mat: Material, rng: RandomNumberGenerator, has_collision: bool = true) -> Node3D:
	var root_node: Node3D = StaticBody3D.new() if has_collision else Node3D.new()
	root_node.position = pos
	root_node.rotation.y = rng.randf_range(0.0, TAU)
	root_node.scale = Vector3(scale_f, scale_f * rng.randf_range(0.8, 1.15), scale_f)

	var main_rock := MeshInstance3D.new()
	var m_sph := SphereMesh.new()
	m_sph.radius = 0.85
	m_sph.height = 1.25
	m_sph.radial_segments = 6
	m_sph.rings = 3
	m_sph.material = rock_mat
	main_rock.mesh = m_sph
	main_rock.position = Vector3(0, 0.45, 0)
	main_rock.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0, TAU), rng.randf_range(-0.2, 0.2))
	main_rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main_rock.visibility_range_end = 95.0
	root_node.add_child(main_rock)

	var sub_rock := MeshInstance3D.new()
	var s_sph := SphereMesh.new()
	s_sph.radius = 0.55
	s_sph.height = 0.8
	s_sph.radial_segments = 5
	s_sph.rings = 3
	s_sph.material = rock_mat
	sub_rock.mesh = s_sph
	sub_rock.position = Vector3(0.65, 0.28, 0.35)
	sub_rock.rotation = Vector3(0.3, 0.8, -0.2)
	sub_rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sub_rock.visibility_range_end = 95.0
	root_node.add_child(sub_rock)

	if accent_mat != null:
		var cap := MeshInstance3D.new()
		var c_mesh := SphereMesh.new()
		c_mesh.radius = 0.58
		c_mesh.height = 0.24
		c_mesh.radial_segments = 6
		c_mesh.rings = 2
		c_mesh.material = accent_mat
		cap.mesh = c_mesh
		cap.position = Vector3(-0.05, 0.92, 0.05)
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cap.visibility_range_end = 95.0
		root_node.add_child(cap)
	root_node.add_to_group("perf_decor_rock")

	if has_collision:
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.88
		shape.height = 1.1
		col.shape = shape
		col.position = Vector3(0, 0.5, 0)
		root_node.add_child(col)

	parent.add_child(root_node)
	return root_node


## Fallen mossy log with optional glowing/forest mushrooms.
static func add_fallen_log(parent: Node3D, pos: Vector3, rot_y: float, length: float,
		bark_mat: Material, moss_mat: Material, mushroom_mat: Material = null, has_collision: bool = true) -> Node3D:
	var root_node: Node3D = StaticBody3D.new() if has_collision else Node3D.new()
	root_node.position = pos
	root_node.rotation.y = rot_y

	var log_m := MeshInstance3D.new()
	var c_mesh := CylinderMesh.new()
	c_mesh.top_radius = 0.26
	c_mesh.bottom_radius = 0.34
	c_mesh.height = length
	c_mesh.radial_segments = 8
	c_mesh.material = bark_mat
	log_m.mesh = c_mesh
	log_m.rotation.z = PI * 0.5
	log_m.position = Vector3(0, 0.26, 0)
	root_node.add_child(log_m)

	var moss := MeshInstance3D.new()
	var m_box := BoxMesh.new()
	m_box.size = Vector3(length * 0.65, 0.08, 0.34)
	m_box.material = moss_mat
	moss.mesh = m_box
	moss.position = Vector3(0.1, 0.52, 0)
	root_node.add_child(moss)

	if mushroom_mat != null:
		for mx in [-0.45, -0.25, 0.35]:
			var cap := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.02
			cm.bottom_radius = 0.11
			cm.height = 0.09
			cm.radial_segments = 6
			cm.material = mushroom_mat
			cap.mesh = cm
			cap.position = Vector3(mx, 0.58, 0.12 if mx > 0 else -0.1)
			root_node.add_child(cap)

	if has_collision:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(length, 0.55, 0.62)
		col.shape = shape
		col.position = Vector3(0, 0.28, 0)
		root_node.add_child(col)

	parent.add_child(root_node)
	return root_node


## Multi-part weathered stone pillar (intact or broken top) with stepped base and rune band.
static func add_ruined_pillar(parent: Node3D, pos: Vector3, height: float, broken: bool,
		stone_mat: Material, moss_mat: Material = null, rune_mat: Material = null,
		has_collision: bool = true) -> Node3D:
	var root_node: Node3D = StaticBody3D.new() if has_collision else Node3D.new()
	root_node.position = pos

	var plinth := MeshInstance3D.new()
	var p_mesh := BoxMesh.new()
	p_mesh.size = Vector3(1.35, 0.45, 1.35)
	p_mesh.material = stone_mat
	plinth.mesh = p_mesh
	plinth.position = Vector3(0, 0.225, 0)
	root_node.add_child(plinth)

	var shaft := MeshInstance3D.new()
	var s_mesh := CylinderMesh.new()
	s_mesh.top_radius = 0.44
	s_mesh.bottom_radius = 0.52
	s_mesh.height = height
	s_mesh.radial_segments = 8
	s_mesh.material = stone_mat
	shaft.mesh = s_mesh
	shaft.position = Vector3(0, 0.45 + height * 0.5, 0)
	root_node.add_child(shaft)

	if not broken:
		var cap := MeshInstance3D.new()
		var c_mesh := BoxMesh.new()
		c_mesh.size = Vector3(1.25, 0.4, 1.25)
		c_mesh.material = stone_mat
		cap.mesh = c_mesh
		cap.position = Vector3(0, 0.45 + height + 0.2, 0)
		root_node.add_child(cap)
	else:
		var jagged := MeshInstance3D.new()
		var j_mesh := PrismMesh.new()
		j_mesh.size = Vector3(0.86, 0.55, 0.86)
		j_mesh.left_to_right = 0.35
		j_mesh.material = stone_mat
		jagged.mesh = j_mesh
		jagged.position = Vector3(0, 0.45 + height + 0.2, 0)
		root_node.add_child(jagged)

	if rune_mat != null:
		var band := MeshInstance3D.new()
		var b_mesh := CylinderMesh.new()
		b_mesh.top_radius = 0.51
		b_mesh.bottom_radius = 0.51
		b_mesh.height = 0.16
		b_mesh.radial_segments = 8
		b_mesh.material = rune_mat
		band.mesh = b_mesh
		band.position = Vector3(0, minf(2.0, 0.45 + height * 0.55), 0)
		root_node.add_child(band)

	if moss_mat != null:
		var moss := MeshInstance3D.new()
		var mm := BoxMesh.new()
		mm.size = Vector3(1.1, 0.1, 0.65)
		mm.material = moss_mat
		moss.mesh = mm
		moss.position = Vector3(0.1, 0.48, 0.25)
		root_node.add_child(moss)

	if has_collision:
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.65
		shape.height = height + 0.8
		col.shape = shape
		col.position = Vector3(0, (height + 0.8) * 0.5, 0)
		root_node.add_child(col)

	parent.add_child(root_node)
	return root_node


## Overhead stone archway framing a path (collision only on outer piers so path stays clear).
static func add_stone_archway(parent: Node3D, pos: Vector3, rot_y: float, span: float, height: float,
		stone_mat: Material, trim_mat: Material, rune_mat: Material = null,
		has_collision: bool = true) -> Node3D:
	var root_node := Node3D.new()
	root_node.position = pos
	root_node.rotation.y = rot_y

	var half_span := span * 0.5
	for side in [-1.0, 1.0]:
		var pier_body: Node3D = StaticBody3D.new() if has_collision else Node3D.new()
		pier_body.position = Vector3(side * half_span, 0.0, 0.0)

		var base := MeshInstance3D.new()
		var b_mesh := BoxMesh.new()
		b_mesh.size = Vector3(1.6, 0.6, 1.6)
		b_mesh.material = trim_mat
		base.mesh = b_mesh
		base.position = Vector3(0, 0.3, 0)
		pier_body.add_child(base)

		var pier := MeshInstance3D.new()
		var p_mesh := BoxMesh.new()
		p_mesh.size = Vector3(1.25, height, 1.25)
		p_mesh.material = stone_mat
		pier.mesh = p_mesh
		pier.position = Vector3(0, 0.6 + height * 0.5, 0)
		pier_body.add_child(pier)

		if has_collision:
			var col := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(1.5, height + 0.6, 1.5)
			col.shape = shape
			col.position = Vector3(0, (height + 0.6) * 0.5, 0)
			pier_body.add_child(col)

		root_node.add_child(pier_body)

	# Lintel + Keystone
	var lintel := MeshInstance3D.new()
	var l_mesh := BoxMesh.new()
	l_mesh.size = Vector3(span + 1.8, 0.85, 1.45)
	l_mesh.material = stone_mat
	lintel.mesh = l_mesh
	lintel.position = Vector3(0, height + 0.9, 0)
	root_node.add_child(lintel)

	var cornice := MeshInstance3D.new()
	var c_mesh := BoxMesh.new()
	c_mesh.size = Vector3(span + 2.2, 0.32, 1.7)
	c_mesh.material = trim_mat
	cornice.mesh = c_mesh
	cornice.position = Vector3(0, height + 1.42, 0)
	root_node.add_child(cornice)

	if rune_mat != null:
		var keystone := MeshInstance3D.new()
		var k_mesh := BoxMesh.new()
		k_mesh.size = Vector3(0.75, 1.0, 1.55)
		k_mesh.material = rune_mat
		keystone.mesh = k_mesh
		keystone.position = Vector3(0, height + 0.92, 0)
		root_node.add_child(keystone)

	parent.add_child(root_node)
	return root_node


## Iron or stone fire brazier with optional warm OmniLight3D and CPUParticles3D sparks.
static func add_brazier(parent: Node3D, pos: Vector3, metal_mat: Material, fire_mat: Material,
		with_light: bool = true, light_color: Color = Color(1.0, 0.62, 0.22),
		light_energy: float = 2.0, light_range: float = 11.0, with_sparks: bool = true) -> Node3D:
	var body := StaticBody3D.new()
	body.position = pos

	var stand := MeshInstance3D.new()
	var s_mesh := CylinderMesh.new()
	s_mesh.top_radius = 0.28
	s_mesh.bottom_radius = 0.44
	s_mesh.height = 1.05
	s_mesh.radial_segments = 6
	s_mesh.material = metal_mat
	stand.mesh = s_mesh
	stand.position = Vector3(0, 0.525, 0)
	body.add_child(stand)

	var bowl := MeshInstance3D.new()
	var b_mesh := CylinderMesh.new()
	b_mesh.top_radius = 0.58
	b_mesh.bottom_radius = 0.24
	b_mesh.height = 0.38
	b_mesh.radial_segments = 8
	b_mesh.material = metal_mat
	bowl.mesh = b_mesh
	bowl.position = Vector3(0, 1.18, 0)
	body.add_child(bowl)

	var flame := MeshInstance3D.new()
	var f_mesh := PrismMesh.new()
	f_mesh.size = Vector3(0.45, 0.55, 0.45)
	f_mesh.material = fire_mat
	flame.mesh = f_mesh
	flame.position = Vector3(0, 1.48, 0)
	body.add_child(flame)

	if with_light:
		var light := OmniLight3D.new()
		light.light_color = light_color
		light.light_energy = light_energy
		light.omni_range = light_range
		light.omni_attenuation = 1.25
		light.shadow_enabled = false
		light.position = Vector3(0, 1.75, 0)
		body.add_child(light)

	if with_sparks:
		var sparks := CPUParticles3D.new()
		sparks.amount = 10
		sparks.lifetime = 0.9
		sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		sparks.emission_sphere_radius = 0.22
		sparks.gravity = Vector3(0, 1.6, 0)
		sparks.scale_amount_min = 0.04
		sparks.scale_amount_max = 0.08
		sparks.color = light_color
		sparks.position = Vector3(0, 1.45, 0)
		body.add_child(sparks)

	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.48
	shape.height = 1.4
	col.shape = shape
	col.position = Vector3(0, 0.7, 0)
	body.add_child(col)

	parent.add_child(body)
	return body


## Rustic timber/iron trail lantern for guiding mission pathways.
static func add_trail_lantern(parent: Node3D, pos: Vector3, rot_y: float,
		wood_mat: Material, iron_mat: Material, glow_mat: Material,
		with_light: bool = true, light_color: Color = Color(1.0, 0.82, 0.45)) -> Node3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = rot_y

	var post := MeshInstance3D.new()
	var p_mesh := CylinderMesh.new()
	p_mesh.top_radius = 0.08
	p_mesh.bottom_radius = 0.11
	p_mesh.height = 2.4
	p_mesh.radial_segments = 6
	p_mesh.material = wood_mat
	post.mesh = p_mesh
	post.position = Vector3(0, 1.2, 0)
	body.add_child(post)

	var arm := MeshInstance3D.new()
	var a_mesh := BoxMesh.new()
	a_mesh.size = Vector3(0.45, 0.07, 0.07)
	a_mesh.material = iron_mat
	arm.mesh = a_mesh
	arm.position = Vector3(0.22, 2.3, 0)
	body.add_child(arm)

	var lamp := MeshInstance3D.new()
	var l_mesh := BoxMesh.new()
	l_mesh.size = Vector3(0.22, 0.3, 0.22)
	l_mesh.material = glow_mat
	lamp.mesh = l_mesh
	lamp.position = Vector3(0.38, 2.1, 0)
	body.add_child(lamp)

	if with_light:
		var light := OmniLight3D.new()
		light.light_color = light_color
		light.light_energy = 1.6
		light.omni_range = 8.0
		light.omni_attenuation = 1.3
		light.shadow_enabled = false
		light.position = Vector3(0.38, 2.05, 0)
		body.add_child(light)

	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.14
	shape.height = 2.4
	col.shape = shape
	col.position = Vector3(0, 1.2, 0)
	body.add_child(col)

	parent.add_child(body)
	return body


## Glowing Aether / Arcane crystal cluster.
static func add_crystal_cluster(parent: Node3D, pos: Vector3, scale_f: float,
		crystal_mat: Material, rock_mat: Material, rng: RandomNumberGenerator,
		with_light: bool = true, light_color: Color = Color(0.55, 0.35, 1.0),
		light_energy: float = 2.0, light_range: float = 8.5) -> Node3D:
	var root_node := Node3D.new()
	root_node.position = pos
	root_node.scale = Vector3.ONE * scale_f

	var base := MeshInstance3D.new()
	var b_mesh := SphereMesh.new()
	b_mesh.radius = 0.65
	b_mesh.height = 0.55
	b_mesh.radial_segments = 6
	b_mesh.rings = 2
	b_mesh.material = rock_mat
	base.mesh = b_mesh
	base.position = Vector3(0, 0.2, 0)
	root_node.add_child(base)

	for i in range(5):
		var shard := MeshInstance3D.new()
		var s_mesh := PrismMesh.new()
		var h := rng.randf_range(0.65, 1.45)
		var w := rng.randf_range(0.22, 0.36)
		s_mesh.size = Vector3(w, h, w)
		s_mesh.left_to_right = 0.0
		s_mesh.material = crystal_mat
		shard.mesh = s_mesh
		var ang := float(i) * (TAU / 5.0) + rng.randf_range(-0.2, 0.2)
		var rad := 0.08 if i == 0 else rng.randf_range(0.18, 0.36)
		shard.position = Vector3(cos(ang) * rad, 0.25 + h * 0.42, sin(ang) * rad)
		shard.rotation = Vector3(rng.randf_range(-0.32, 0.32), ang, rng.randf_range(-0.32, 0.32))
		root_node.add_child(shard)

	if with_light:
		var light := OmniLight3D.new()
		light.light_color = light_color
		light.light_energy = light_energy
		light.omni_range = light_range
		light.shadow_enabled = false
		light.position = Vector3(0, 0.9, 0)
		root_node.add_child(light)

	parent.add_child(root_node)
	return root_node


## Adds lightweight CPUParticles3D atmospheric particles (fireflies, dust, spores, leaves).
static func add_ambient_particles(parent: Node3D, node_name: String, pos: Vector3,
		extents: Vector3, color: Color, amount: int = 28, lifetime: float = 4.0,
		gravity_vec: Vector3 = Vector3(0, 0.15, 0), size_min: float = 0.04, size_max: float = 0.09) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = node_name
	p.position = pos
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = 1.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.gravity = gravity_vec
	p.initial_velocity_min = 0.08
	p.initial_velocity_max = 0.28
	p.direction = Vector3(0.2, 0.4, 0.1)
	p.spread = 180.0
	p.scale_amount_min = size_min
	p.scale_amount_max = size_max
	p.color = color
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.0))
	curve.add_point(Vector2(0.4, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.set_meta("base_amount", amount)
	p.add_to_group("perf_particle_emitter")
	parent.add_child(p)
	return p
