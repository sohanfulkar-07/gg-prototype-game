class_name CharacterRigBuilder
extends RefCounted

## Procedural Stylized-Realistic Fantasy Character & Prop Rig Builder.
## Upgrades the Player hero (inspired by crimson-armored mercenary fantasy concept art)
## and all existing NPCs (Elder, Guard, Villager, King, Princess, Brother)
## with grounded anatomy, sculpted faces & hair, textured cloth/leather/metal PBR materials,
## custom beveled broadsword geometry, and mobile-optimized polygon budgets.

static var _mat_cache: Dictionary = {}
static var _sword_blade_mesh: ArrayMesh = null


static func get_materials() -> Dictionary:
	if not _mat_cache.is_empty():
		return _mat_cache

	var mats := {}

	# Natural muted skin tones (tuned below town.tscn HDR bloom threshold 0.68)
	mats["skin_hero"] = _make_char_mat("char2_skin_hero", Color(0.56, 0.40, 0.31), Color(0.64, 0.47, 0.37), 0.78, 0.0, 0.10, 0.14, 0.12)
	mats["skin_elder"] = _make_char_mat("char2_skin_elder", Color(0.56, 0.43, 0.35), Color(0.63, 0.49, 0.40), 0.80, 0.0, 0.12, 0.20, 0.10)
	mats["skin_fair"] = _make_char_mat("char2_skin_fair", Color(0.61, 0.46, 0.37), Color(0.68, 0.53, 0.43), 0.76, 0.0, 0.09, 0.12, 0.12)

	# Woven Cloth & Robe fabrics
	mats["cloth_crimson"] = _make_char_mat("char2_cloth_crimson", Color(0.42, 0.09, 0.08), Color(0.56, 0.13, 0.11), 0.90, 0.0, 0.18, 0.34, 0.10)
	mats["cloth_charcoal"] = _make_char_mat("char2_cloth_charcoal", Color(0.13, 0.14, 0.17), Color(0.20, 0.22, 0.26), 0.90, 0.0, 0.16, 0.30, 0.10)
	mats["cloth_cobalt"] = _make_char_mat("char2_cloth_cobalt", Color(0.13, 0.20, 0.38), Color(0.19, 0.29, 0.50), 0.88, 0.0, 0.16, 0.30, 0.10)
	mats["cloth_forest"] = _make_char_mat("char2_cloth_forest", Color(0.14, 0.25, 0.15), Color(0.21, 0.36, 0.22), 0.90, 0.0, 0.16, 0.32, 0.10)
	mats["cloth_cream"] = _make_char_mat("char2_cloth_cream", Color(0.39, 0.36, 0.31), Color(0.47, 0.43, 0.37), 0.90, 0.0, 0.15, 0.24, 0.10)
	mats["cloth_royal"] = _make_char_mat("char2_cloth_royal", Color(0.25, 0.12, 0.33), Color(0.37, 0.19, 0.46), 0.86, 0.04, 0.15, 0.28, 0.12)

	# Textured Leathers
	mats["leather_brown"] = _make_char_mat("char2_leather_brown", Color(0.29, 0.18, 0.11), Color(0.40, 0.25, 0.15), 0.72, 0.04, 0.14, 0.38, 0.20)
	mats["leather_dark"] = _make_char_mat("char2_leather_dark", Color(0.17, 0.11, 0.07), Color(0.25, 0.16, 0.10), 0.76, 0.03, 0.14, 0.34, 0.18)
	mats["leather_tan"] = _make_char_mat("char2_leather_tan", Color(0.42, 0.30, 0.17), Color(0.53, 0.38, 0.22), 0.76, 0.03, 0.14, 0.30, 0.18)

	# Satin-Brushed Armour & Trim (metallic & roughness balanced to gleam cleanly without sun bloom orbs)
	mats["armor_crimson"] = _make_char_mat("char2_armor_crimson", Color(0.46, 0.10, 0.09), Color(0.60, 0.15, 0.11), 0.44, 0.28, 0.10, 0.20, 0.36)
	mats["armor_lacquer_black"] = _make_char_mat("char2_armor_lacquer", Color(0.08, 0.085, 0.10), Color(0.14, 0.15, 0.18), 0.36, 0.34, 0.12, 0.22, 0.45)
	mats["armor_steel"] = _make_char_mat("char2_armor_steel", Color(0.27, 0.30, 0.35), Color(0.39, 0.43, 0.49), 0.44, 0.48, 0.10, 0.18, 0.44)
	mats["armor_gold"] = _make_char_mat("char2_armor_gold", Color(0.48, 0.36, 0.11), Color(0.62, 0.48, 0.15), 0.40, 0.48, 0.10, 0.16, 0.44)
	mats["buckle_bronze"] = _make_char_mat("char2_buckle_bronze", Color(0.32, 0.26, 0.18), Color(0.42, 0.34, 0.22), 0.62, 0.26, 0.10, 0.18, 0.18)
	mats["straw_kasa"] = _make_char_mat("char2_straw_kasa", Color(0.40, 0.31, 0.17), Color(0.52, 0.41, 0.22), 0.92, 0.0, 0.24, 0.45, 0.10)
	mats["scarf_crimson"] = _make_char_mat("char2_scarf_crim", Color(0.48, 0.08, 0.08), Color(0.64, 0.12, 0.11), 0.88, 0.0, 0.18, 0.30, 0.12)
	mats["oni_red"] = _make_char_mat("char2_oni_red", Color(0.50, 0.07, 0.07), Color(0.68, 0.11, 0.09), 0.34, 0.22, 0.12, 0.24, 0.40)

	# Hair & Facial Feature Materials
	mats["hair_dark"] = _make_char_mat("char2_hair_dark", Color(0.10, 0.08, 0.07), Color(0.16, 0.13, 0.11), 0.88, 0.0, 0.20, 0.28, 0.10)
	mats["hair_silver"] = _make_char_mat("char2_hair_silver", Color(0.39, 0.41, 0.45), Color(0.51, 0.53, 0.57), 0.88, 0.0, 0.18, 0.24, 0.10)
	mats["hair_chestnut"] = _make_char_mat("char2_hair_chestnut", Color(0.25, 0.13, 0.08), Color(0.36, 0.19, 0.11), 0.88, 0.0, 0.18, 0.26, 0.10)
	mats["hair_auburn"] = _make_char_mat("char2_hair_auburn", Color(0.39, 0.15, 0.09), Color(0.52, 0.21, 0.12), 0.86, 0.0, 0.18, 0.24, 0.12)

	var eye_white := StandardMaterial3D.new()
	eye_white.albedo_color = Color(0.68, 0.67, 0.65)
	eye_white.roughness = 0.55
	eye_white.metallic_specular = 0.25
	mats["eye_white"] = eye_white

	var eye_iris := StandardMaterial3D.new()
	eye_iris.albedo_color = Color(0.11, 0.22, 0.34)
	eye_iris.roughness = 0.28
	eye_iris.metallic_specular = 0.40
	mats["eye_iris"] = eye_iris

	var eye_dark := StandardMaterial3D.new()
	eye_dark.albedo_color = Color(0.05, 0.05, 0.06)
	eye_dark.roughness = 0.2
	mats["eye_pupil"] = eye_dark

	var mouth_col := StandardMaterial3D.new()
	mouth_col.albedo_color = Color(0.40, 0.23, 0.20)
	mouth_col.roughness = 0.78
	mats["mouth"] = mouth_col

	var gem_crimson := StandardMaterial3D.new()
	gem_crimson.albedo_color = Color(0.62, 0.11, 0.12)
	gem_crimson.roughness = 0.24
	gem_crimson.metallic = 0.15
	gem_crimson.emission_enabled = true
	gem_crimson.emission = Color(0.55, 0.10, 0.10)
	gem_crimson.emission_energy_multiplier = 0.35
	mats["gem_crimson"] = gem_crimson

	var gem_amber := StandardMaterial3D.new()
	gem_amber.albedo_color = Color(0.75, 0.48, 0.12)
	gem_amber.roughness = 0.24
	gem_amber.emission_enabled = true
	gem_amber.emission = Color(0.78, 0.50, 0.14)
	gem_amber.emission_energy_multiplier = 0.55
	mats["gem_amber"] = gem_amber

	_mat_cache = mats
	return mats


static func _make_char_mat(key: String, col_a: Color, col_b: Color, rough: float, met: float,
		freq: float, normal_s: float, spec: float) -> StandardMaterial3D:
	var textures := MissionEnvBuilder.get_noise_textures(
		key, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, freq, col_a, col_b, 1.8, 2
	)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = textures["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = textures["normal"]
	mat.normal_scale = normal_s
	mat.roughness = rough
	mat.metallic = met
	mat.metallic_specular = spec
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(2.4, 2.4, 2.4)
	return mat


# ==========================================
# Custom Sculpted Fantasy Broadsword Mesh
# ==========================================

static func get_hero_sword_blade_mesh() -> ArrayMesh:
	if _sword_blade_mesh != null:
		return _sword_blade_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Sleek beveled broadsword blade with subtle fantasy fuller notch (y = 0.08 .. 0.86)
	var secs := [
		[0.08, 0.044, 0.013],
		[0.17, 0.058, 0.015], # Broad ricasso shoulder
		[0.23, 0.040, 0.014], # Blade notch
		[0.44, 0.052, 0.014], # Tapered belly
		[0.70, 0.036, 0.010],
		[0.86, 0.002, 0.002]  # Razor point
	]

	for i in range(secs.size() - 1):
		var s0: Array = secs[i]
		var s1: Array = secs[i + 1]
		var y0: float = s0[0]
		var w0: float = s0[1]
		var t0: float = s0[2]
		var y1: float = s1[0]
		var w1: float = s1[1]
		var t1: float = s1[2]

		var r0 := Vector3(w0, y0, 0.0)
		var f0 := Vector3(0.0, y0, t0)
		var l0 := Vector3(-w0, y0, 0.0)
		var b0 := Vector3(0.0, y0, -t0)

		var r1 := Vector3(w1, y1, 0.0)
		var f1 := Vector3(0.0, y1, t1)
		var l1 := Vector3(-w1, y1, 0.0)
		var b1 := Vector3(0.0, y1, -t1)

		var quads := [
			[f0, r0, r1, f1],
			[r0, b0, b1, r1],
			[b0, l0, l1, b1],
			[l0, f0, f1, l1]
		]
		for q in quads:
			st.add_vertex(q[0])
			st.add_vertex(q[1])
			st.add_vertex(q[2])
			st.add_vertex(q[0])
			st.add_vertex(q[2])
			st.add_vertex(q[3])

	st.generate_normals()
	_sword_blade_mesh = st.commit()
	return _sword_blade_mesh


# ==========================================
# Player Hero Redesign (Preserving Rig Contract)
# ==========================================

## Upgrades Player's Visuals subtree into a detailed stylized-realistic warrior hero
## while preserving LeftArm, RightArm, LeftLeg, RightLeg, WeaponHolder, Sword, Blade, and AttackHitbox.
static func upgrade_player_visuals(visuals: Node3D) -> void:
	if visuals == null or visuals.has_node("HeroVisualFlag"):
		return

	var flag := Node.new()
	flag.name = "HeroVisualFlag"
	visuals.add_child(flag)

	var mats := get_materials()

	for child_name in ["Body", "Neck", "Head"]:
		var old := visuals.get_node_or_null(child_name)
		if old != null:
			old.name = child_name + "_Old"
			old.visible = false
			old.queue_free()

	for limb_name in ["LeftArm", "RightArm", "LeftLeg", "RightLeg"]:
		var limb := visuals.get_node_or_null(limb_name) as Node3D
		if limb != null:
			limb.scale = Vector3.ONE
			limb.rotation = Vector3.ZERO
			if limb is MeshInstance3D:
				(limb as MeshInstance3D).mesh = null
			for sub in limb.get_children():
				sub.visible = false
				sub.queue_free()

	# --- 1. ATHLETIC V-TAPER TORSO, CRIMSON SURCOAT & PELVIS ---
	var torso := Node3D.new()
	torso.name = "TorsoPivot"
	torso.position = Vector3(0.0, 0.92, 0.0)
	visuals.add_child(torso)

	# Charcoal athletic ribcage & waist tapered cleanly into rounded hip pelvis + smooth shoulder bridge
	_add_cyl(torso, "RibcageV", 0.215, 0.160, 0.40, Vector3(0.0, 0.23, 0.0), Vector3.ZERO, mats["cloth_charcoal"], Vector3(1.06, 1.0, 0.68))
	_add_capsule(torso, "ShoulderBridge", Vector3(0.46, 0.16, 0.28), Vector3(0.0, 0.40, 0.0), mats["cloth_charcoal"])
	_add_cyl(torso, "WaistCore", 0.162, 0.172, 0.14, Vector3(0.0, 0.02, 0.0), Vector3.ZERO, mats["cloth_charcoal"], Vector3(1.04, 1.0, 0.68))
	_add_cyl(torso, "PelvisBlock", 0.174, 0.162, 0.14, Vector3(0.0, -0.07, 0.0), Vector3.ZERO, mats["cloth_charcoal"], Vector3(1.05, 1.0, 0.70))

	# Sculpted Crimson & Lacquered Obsidian Do-Armor Breastplate + Flowing Shadow Scarf Collar
	_add_capsule(torso, "SurcoatPecL", Vector3(0.205, 0.33, 0.26), Vector3(-0.10, 0.27, -0.025), mats["armor_lacquer_black"], Vector3(0, 0, 0.10))
	_add_capsule(torso, "SurcoatPecR", Vector3(0.205, 0.33, 0.26), Vector3(0.10, 0.27, -0.025), mats["armor_lacquer_black"], Vector3(0, 0, -0.10))
	for lam_i in range(3):
		var ly := 0.14 + float(lam_i) * 0.085
		_add_box(torso, "ChestLamella%d" % lam_i, Vector3(0.34, 0.042, 0.255), Vector3(0.0, ly, -0.01), Vector3(0.06, 0, 0), mats["armor_crimson"] if lam_i % 2 == 0 else mats["armor_lacquer_black"])
	_add_cyl(torso, "SurcoatBack", 0.21, 0.16, 0.40, Vector3(0.0, 0.23, 0.03), Vector3.ZERO, mats["armor_lacquer_black"], Vector3(1.0, 1.0, 0.56))
	_add_cyl(torso, "Collar", 0.142, 0.168, 0.125, Vector3(0.0, 0.43, 0.015), Vector3(0.14, 0, 0), mats["scarf_crimson"])
	_add_box(torso, "ScarfTailL", Vector3(0.085, 0.50, 0.028), Vector3(-0.085, 0.16, 0.155), Vector3(0.18, 0.12, -0.14), mats["scarf_crimson"])
	_add_box(torso, "ScarfTailR", Vector3(0.072, 0.42, 0.025), Vector3(0.095, 0.20, 0.155), Vector3(0.16, -0.10, 0.16), mats["scarf_crimson"])

	# Layered Kusazuri Thigh Tassets (4 overlapping lacquered plates with bronze studs)
	_add_box(torso, "KusazuriL", Vector3(0.155, 0.28, 0.22), Vector3(-0.132, -0.12, 0.0), Vector3(0.04, 0, -0.16), mats["armor_lacquer_black"])
	_add_box(torso, "KusazuriR", Vector3(0.155, 0.28, 0.22), Vector3(0.132, -0.12, 0.0), Vector3(0.04, 0, 0.16), mats["armor_lacquer_black"])
	_add_box(torso, "KusazuriFront", Vector3(0.22, 0.24, 0.038), Vector3(0.0, -0.11, -0.135), Vector3(-0.14, 0, 0), mats["armor_crimson"])
	_add_box(torso, "CoatTailBack", Vector3(0.32, 0.30, 0.045), Vector3(0.0, -0.13, 0.138), Vector3(0.15, 0, 0), mats["cloth_charcoal"])
	_add_box(torso, "CoatTrimL", Vector3(0.162, 0.028, 0.224), Vector3(-0.142, -0.24, 0.01), Vector3(0.04, 0, -0.16), mats["armor_gold"])
	_add_box(torso, "CoatTrimR", Vector3(0.162, 0.028, 0.224), Vector3(0.142, -0.24, 0.01), Vector3(0.04, 0, 0.16), mats["armor_gold"])

	# Cross-chest leather harness straps + crimson kumihimo cord + bronze crest
	_add_box(torso, "HarnessDiagA", Vector3(0.068, 0.48, 0.275), Vector3(0.0, 0.25, 0.0), Vector3(0, 0, 0.64), mats["leather_brown"])
	_add_box(torso, "HarnessDiagB", Vector3(0.058, 0.45, 0.27), Vector3(0.02, 0.26, 0.0), Vector3(0, 0, -0.68), mats["leather_dark"])
	_add_cyl(torso, "ChestBuckle", 0.040, 0.040, 0.026, Vector3(0.035, 0.27, -0.138), Vector3(PI * 0.5, 0, 0), mats["armor_gold"])

	# Wide Crimson Obi Wrap + Utility Belt + Crest Buckle + Companion Wakizashi
	_add_cyl(torso, "ObiWrap", 0.174, 0.180, 0.115, Vector3(0.0, 0.03, 0.0), Vector3.ZERO, mats["scarf_crimson"], Vector3(1.04, 1.0, 0.72))
	_add_cyl(torso, "WaistBelt", 0.180, 0.186, 0.065, Vector3(0.0, 0.0, 0.0), Vector3.ZERO, mats["leather_dark"], Vector3(1.05, 1.0, 0.73))
	_add_cyl(torso, "BeltBuckle", 0.044, 0.044, 0.026, Vector3(0.0, 0.0, -0.136), Vector3(PI * 0.5, 0, 0), mats["buckle_bronze"])
	_add_box(torso, "PouchR", Vector3(0.085, 0.105, 0.07), Vector3(0.15, -0.01, -0.105), Vector3(0, -0.45, 0), mats["leather_brown"])
	_add_box(torso, "PouchL", Vector3(0.09, 0.11, 0.075), Vector3(-0.16, -0.02, -0.075), Vector3(0, 0.65, 0), mats["leather_brown"])
	_add_cyl(torso, "WakizashiSheath", 0.018, 0.022, 0.46, Vector3(-0.19, -0.04, 0.06), Vector3(1.28, 0.25, 0.10), mats["armor_lacquer_black"])
	_add_cyl(torso, "WakizashiHilt", 0.016, 0.018, 0.14, Vector3(-0.22, 0.03, -0.15), Vector3(1.28, 0.25, 0.10), mats["scarf_crimson"])

	# 3-Tiered Stacked Lamellar Sode Shoulder Pauldrons
	for side_s: float in [-1.0, 1.0]:
		var sx: float = side_s * 0.265
		var is_left: bool = (side_s < 0.0)
		var sc: float = 1.06 if is_left else 0.96
		_add_box(torso, "SodeTop" + ("L" if is_left else "R"), Vector3(0.18 * sc, 0.065, 0.23 * sc), Vector3(sx, 0.44, 0.0), Vector3(0, 0, -side_s * 0.24), mats["armor_crimson"])
		_add_box(torso, "SodeMid" + ("L" if is_left else "R"), Vector3(0.17 * sc, 0.055, 0.21 * sc), Vector3(sx + side_s * 0.03, 0.37, 0.0), Vector3(0, 0, -side_s * 0.34), mats["armor_lacquer_black"])
		_add_box(torso, "SodeLow" + ("L" if is_left else "R"), Vector3(0.15 * sc, 0.050, 0.19 * sc), Vector3(sx + side_s * 0.055, 0.30, 0.0), Vector3(0, 0, -side_s * 0.42), mats["armor_steel"])

	# Back scabbard & secondary blade hilt behind left shoulder
	var scabbard := Node3D.new()
	scabbard.name = "BackScabbard"
	scabbard.position = Vector3(-0.07, 0.28, 0.155)
	scabbard.rotation = Vector3(0.06, 0.0, 0.52)
	torso.add_child(scabbard)
	_add_box(scabbard, "Sheath", Vector3(0.072, 0.62, 0.03), Vector3(0, -0.08, 0), Vector3.ZERO, mats["leather_dark"])
	_add_box(scabbard, "SheathTip", Vector3(0.08, 0.08, 0.035), Vector3(0, -0.37, 0), Vector3.ZERO, mats["armor_steel"])
	_add_cyl(scabbard, "BackHilt", 0.020, 0.022, 0.18, Vector3(0, 0.33, 0), Vector3.ZERO, mats["leather_brown"])
	_add_box(scabbard, "BackGuard", Vector3(0.14, 0.032, 0.04), Vector3(0, 0.24, 0), Vector3.ZERO, mats["armor_steel"])
	_add_cyl(scabbard, "BackPommel", 0.028, 0.024, 0.04, Vector3(0, 0.43, 0), Vector3.ZERO, mats["armor_steel"])

	# --- 2. PROPORTIONATE HEAD, RUGGED FACE, BEARD & SLEEK SWEPT HAIR ---
	var head := Node3D.new()
	head.name = "HeadPivot"
	head.position = Vector3(0.0, 0.45, 0.0)
	torso.add_child(head)

	_add_human_head(head, mats["skin_hero"], true)
	_add_styled_face(head, mats, mats["hair_dark"], true)
	_add_hero_spiked_hair(head, mats["hair_dark"])
	# Warrior Headband + Crimson Tie Tails
	_add_cyl(head, "WarriorHeadband", 0.104, 0.104, 0.028, Vector3(0.0, 0.205, 0.005), Vector3(0.06, 0, 0), mats["scarf_crimson"])
	_add_box(head, "BandTailL", Vector3(0.024, 0.16, 0.012), Vector3(-0.02, 0.14, 0.118), Vector3(0.32, 0, -0.22), mats["scarf_crimson"])
	_add_box(head, "BandTailR", Vector3(0.022, 0.13, 0.012), Vector3(0.02, 0.15, 0.118), Vector3(0.28, 0, 0.24), mats["scarf_crimson"])

	# --- 3. MUSCULAR ARMS, LEATHER BRACERS & ALIGNED SWORD GRIP ---
	for side_a in [
		{"name": "LeftArm", "x": -0.275, "is_left": true},
		{"name": "RightArm", "x": 0.275, "is_left": false}
	]:
		var arm := visuals.get_node_or_null(side_a["name"]) as Node3D
		if arm != null:
			arm.position = Vector3(side_a["x"], 1.32, 0.0)
			if not side_a["is_left"]:
				arm.rotation = Vector3(0.28, 0.0, 0.04)
			else:
				arm.rotation = Vector3(0.06, 0.0, -0.06)
			_add_cyl(arm, "Sleeve", 0.078, 0.084, 0.11, Vector3(0, -0.04, 0), Vector3.ZERO, mats["cloth_charcoal"])
			_add_capsule(arm, "Bicep", Vector3(0.12, 0.20, 0.12), Vector3(0, -0.14, 0), mats["skin_hero"])
			_add_cyl(arm, "ForearmSkin", 0.052, 0.058, 0.11, Vector3(0, -0.24, 0.0), Vector3.ZERO, mats["skin_hero"])
			_add_cyl(arm, "Bracer", 0.054, 0.066, 0.16, Vector3(0, -0.32, -0.01), Vector3(0.12, 0, 0), mats["leather_brown"])
			if side_a["is_left"]:
				_add_cyl(arm, "WristMedallion", 0.028, 0.028, 0.018, Vector3(-0.048, -0.33, -0.01), Vector3(0, 0, PI * 0.5), mats["armor_steel"])
				_add_cyl(arm, "WristGem", 0.015, 0.015, 0.022, Vector3(-0.050, -0.33, -0.01), Vector3(0, 0, PI * 0.5), mats["gem_crimson"])
			_add_capsule(arm, "GloveHand", Vector3(0.080, 0.088, 0.082), Vector3(0.01 if not side_a["is_left"] else 0.0, -0.395, -0.02), mats["leather_dark"])
			_add_capsule(arm, "Fingers", Vector3(0.068, 0.055, 0.052), Vector3(0.01 if not side_a["is_left"] else 0.0, -0.435, -0.025), mats["skin_hero"])

	# --- 4. SEAMLESS HERO LEGS, CRIMSON KNEE GREAVES & FITTED BOOTS ---
	for side_l in [
		{"name": "LeftLeg", "x": -0.115},
		{"name": "RightLeg", "x": 0.115}
	]:
		var leg := visuals.get_node_or_null(side_l["name"]) as Node3D
		if leg != null:
			leg.position = Vector3(side_l["x"], 0.86, 0.0)
			_add_cyl(leg, "Thigh", 0.092, 0.075, 0.36, Vector3(0, -0.16, 0), Vector3.ZERO, mats["cloth_charcoal"], Vector3(1.02, 1.0, 0.96))
			_add_capsule(leg, "KneeJoint", Vector3(0.145, 0.14, 0.15), Vector3(0, -0.35, 0), mats["cloth_charcoal"])
			_add_cyl(leg, "BootCuff", 0.086, 0.096, 0.12, Vector3(0, -0.40, 0.0), Vector3.ZERO, mats["leather_brown"])
			_add_box(leg, "KneePlate", Vector3(0.098, 0.10, 0.045), Vector3(0, -0.37, -0.072), Vector3(-0.18, 0, 0), mats["armor_crimson"])
			_add_cyl(leg, "ShinBoot", 0.068, 0.084, 0.31, Vector3(0, -0.57, 0.0), Vector3.ZERO, mats["leather_dark"])
			_add_capsule(leg, "FootBoot", Vector3(0.122, 0.095, 0.23), Vector3(0, -0.77, -0.042), mats["leather_brown"])
			_add_capsule(leg, "BootSole", Vector3(0.126, 0.032, 0.238), Vector3(0, -0.815, -0.042), mats["cloth_charcoal"])

	# --- 5. SLEEK FANTASY GREATSWORD HELD AT READY ANGLE (Preserves WeaponHolder/Sword/Blade) ---
	var sword := visuals.get_node_or_null("WeaponHolder/Sword") as Node3D
	if sword != null:
		sword.rotation = Vector3(-0.46, 0.0, -0.06)
		var old_cg := sword.get_node_or_null("Crossguard")
		if old_cg != null:
			old_cg.visible = false
			old_cg.queue_free()
		var blade := sword.get_node_or_null("Blade") as MeshInstance3D
		if blade != null:
			blade.mesh = get_hero_sword_blade_mesh()
			blade.position = Vector3.ZERO
			blade.scale = Vector3.ONE
		var guard := sword.get_node_or_null("Guard") as MeshInstance3D
		if guard != null:
			var gm := CylinderMesh.new()
			gm.top_radius = 0.095
			gm.bottom_radius = 0.095
			gm.height = 0.026
			gm.radial_segments = 12
			gm.material = mats["armor_gold"]
			guard.mesh = gm
			guard.position = Vector3(0.0, 0.075, 0.0)
		var grip := sword.get_node_or_null("Grip") as MeshInstance3D
		if grip != null:
			var grm := CylinderMesh.new()
			grm.top_radius = 0.020
			grm.bottom_radius = 0.022
			grm.height = 0.17
			grm.radial_segments = 8
			grm.material = mats["leather_brown"]
			grip.mesh = grm
			grip.position = Vector3(0.0, -0.02, 0.0)
		var pommel := sword.get_node_or_null("Pommel") as MeshInstance3D
		if pommel != null:
			var pm := CylinderMesh.new()
			pm.top_radius = 0.030
			pm.bottom_radius = 0.022
			pm.height = 0.045
			pm.radial_segments = 8
			pm.material = mats["armor_steel"]
			pommel.mesh = pm
			pommel.position = Vector3(0.0, -0.11, 0.0)


# ==========================================
# Individualized NPC Character Designs
# ==========================================

## Replaces placeholder NPC boxes with articulated, role-specific stylized-realistic characters
## and attaches an idle/look/talk procedural animation controller while keeping existing Area3D triggers.
static func upgrade_npc_rig(npc: Node3D, role: String) -> void:
	if npc == null or npc.has_node("CharacterRigRoot"):
		return

	for child in npc.get_children():
		if child is Area3D or child.name == "CharacterRigRoot":
			continue
		child.visible = false
		child.queue_free()

	var mats := get_materials()
	var rig := Node3D.new()
	rig.name = "CharacterRigRoot"
	npc.add_child(rig)

	var torso := Node3D.new()
	torso.name = "TorsoPivot"
	torso.position = Vector3(0.0, 0.90, 0.0)
	rig.add_child(torso)

	var head := Node3D.new()
	head.name = "HeadPivot"
	head.position = Vector3(0.0, 0.43, 0.0)
	torso.add_child(head)

	var l_arm := Node3D.new()
	l_arm.name = "LeftArm"
	l_arm.position = Vector3(-0.25, 1.30, 0.0)
	rig.add_child(l_arm)

	var r_arm := Node3D.new()
	r_arm.name = "RightArm"
	r_arm.position = Vector3(0.25, 1.30, 0.0)
	rig.add_child(r_arm)

	var l_leg := Node3D.new()
	l_leg.name = "LeftLeg"
	l_leg.position = Vector3(-0.105, 0.84, 0.0)
	rig.add_child(l_leg)

	var r_leg := Node3D.new()
	r_leg.name = "RightLeg"
	r_leg.position = Vector3(0.105, 0.84, 0.0)
	rig.add_child(r_leg)

	var sh_mat := StandardMaterial3D.new()
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh_mat.albedo_color = Color(0.04, 0.04, 0.06, 0.42)
	_add_cyl(rig, "ShadowDisc", 0.34, 0.34, 0.008, Vector3(0, 0.006, 0), Vector3.ZERO, sh_mat)

	match role:
		"elder":
			_build_elder_npc(torso, head, l_arm, r_arm, l_leg, r_leg, mats)
		"guard":
			_build_guard_npc(torso, head, l_arm, r_arm, l_leg, r_leg, mats)
		"king":
			_build_king_npc(torso, head, l_arm, r_arm, l_leg, r_leg, mats)
		"princess":
			_build_princess_npc(torso, head, l_arm, r_arm, l_leg, r_leg, mats)
		"brother":
			_build_brother_npc(torso, head, l_arm, r_arm, l_leg, r_leg, mats)
		"beastmaster":
			_build_beastmaster_npc(torso, head, l_arm, r_arm, l_leg, r_leg, mats)
		_:
			_build_villager_npc(torso, head, l_arm, r_arm, l_leg, r_leg, mats)

	var ctrl := NPCAnimator.new()
	ctrl.name = "NPCAnimator"
	rig.add_child(ctrl)
	ctrl.setup(npc, torso, head, l_arm, r_arm)


static func _build_elder_npc(torso: Node3D, head: Node3D, l_arm: Node3D, r_arm: Node3D, l_leg: Node3D, r_leg: Node3D, mats: Dictionary) -> void:
	# Royal indigo scholar robes with tailored mantle, gold sash & long flowing silver beard
	_add_cyl(torso, "RobeChest", 0.195, 0.16, 0.42, Vector3(0, 0.22, 0), Vector3.ZERO, mats["cloth_cobalt"], Vector3(1.04, 1.0, 0.72))
	_add_cyl(torso, "Shawl", 0.15, 0.25, 0.15, Vector3(0, 0.38, 0), Vector3.ZERO, mats["cloth_royal"])
	_add_cyl(torso, "RobeSkirt", 0.175, 0.28, 0.78, Vector3(0, -0.40, 0), Vector3.ZERO, mats["cloth_cobalt"], Vector3(1.02, 1.0, 0.85))
	_add_cyl(torso, "RobeHemGold", 0.284, 0.292, 0.05, Vector3(0, -0.77, 0), Vector3.ZERO, mats["armor_gold"], Vector3(1.02, 1.0, 0.85))
	_add_box(torso, "FrontStole", Vector3(0.085, 0.68, 0.035), Vector3(0, -0.10, -0.16), Vector3(-0.10, 0, 0), mats["cloth_royal"])
	_add_cyl(torso, "WaistSash", 0.172, 0.180, 0.075, Vector3(0, 0.01, 0), Vector3.ZERO, mats["leather_brown"], Vector3(1.04, 1.0, 0.74))

	_add_human_head(head, mats["skin_elder"], true)
	_add_styled_face(head, mats, mats["hair_silver"], false)
	# Sculpted cone beard & parted silver hair
	_add_cyl(head, "ElderBeard", 0.075, 0.018, 0.28, Vector3(0, -0.03, -0.09), Vector3(-0.10, 0, 0), mats["hair_silver"], Vector3(1.1, 1.0, 0.75))
	_add_box(head, "Moustache", Vector3(0.082, 0.018, 0.03), Vector3(0, 0.115, -0.102), Vector3.ZERO, mats["hair_silver"])
	_add_capsule(head, "SilverHairBack", Vector3(0.22, 0.20, 0.20), Vector3(0, 0.18, 0.03), mats["hair_silver"])
	_add_cyl(head, "HairLockL", 0.025, 0.008, 0.13, Vector3(-0.085, 0.20, -0.02), Vector3(0.3, 0.1, 0.25), mats["hair_silver"])
	_add_cyl(head, "HairLockR", 0.025, 0.008, 0.13, Vector3(0.085, 0.20, -0.02), Vector3(0.3, -0.1, -0.25), mats["hair_silver"])

	for side in [{"arm": l_arm, "x": -0.235}, {"arm": r_arm, "x": 0.235}]:
		var a: Node3D = side["arm"]
		a.position = Vector3(side["x"], 1.28, 0.0)
		_add_capsule(a, "Sleeve", Vector3(0.115, 0.36, 0.115), Vector3(0, -0.17, 0), mats["cloth_cobalt"])
		_add_cyl(a, "CuffGold", 0.056, 0.062, 0.035, Vector3(0, -0.32, 0), Vector3.ZERO, mats["armor_gold"])
		_add_capsule(a, "Hand", Vector3(0.070, 0.082, 0.070), Vector3(0, -0.38, 0), mats["skin_elder"])

	# Positive X bends forearm FORWARD toward -Z so staff is held cleanly out front
	r_arm.rotation = Vector3(0.36, 0.0, 0.06)
	var staff := Node3D.new()
	staff.name = "ElderStaff"
	staff.position = Vector3(0.0, -0.36, -0.02)
	staff.rotation = Vector3(-0.32, 0.0, 0.0)
	r_arm.add_child(staff)
	_add_cyl(staff, "Shaft", 0.024, 0.026, 1.50, Vector3(0, 0.18, 0), Vector3.ZERO, mats["leather_brown"])
	_add_cyl(staff, "HeadCollar", 0.042, 0.030, 0.075, Vector3(0, 0.94, 0), Vector3.ZERO, mats["armor_gold"])
	_add_capsule(staff, "Crystal", Vector3(0.095, 0.15, 0.095), Vector3(0, 1.05, 0), mats["gem_amber"])

	for leg in [l_leg, r_leg]:
		_add_capsule(leg, "Boot", Vector3(0.105, 0.095, 0.19), Vector3(0, -0.78, -0.03), mats["leather_dark"])


static func _build_guard_npc(torso: Node3D, head: Node3D, l_arm: Node3D, r_arm: Node3D, l_leg: Node3D, r_leg: Node3D, mats: Dictionary) -> void:
	# Feudal Kabuto Sentinel: Lacquered dark-iron lamellar cuirass, horned kabuto helm, crimson crest & naginata polearm
	torso.position.y = 0.92
	head.position.y = 0.42
	_add_cyl(torso, "PlateChest", 0.215, 0.160, 0.40, Vector3(0, 0.23, 0), Vector3.ZERO, mats["armor_lacquer_black"], Vector3(1.08, 1.0, 0.72))
	_add_capsule(torso, "ShoulderBridge", Vector3(0.45, 0.15, 0.27), Vector3(0, 0.39, 0), mats["armor_lacquer_black"])
	_add_box(torso, "ChestCord", Vector3(0.24, 0.08, 0.255), Vector3(0, 0.25, -0.01), Vector3.ZERO, mats["scarf_crimson"])
	_add_cyl(torso, "Pelvis", 0.168, 0.155, 0.14, Vector3(0, -0.06, 0), Vector3.ZERO, mats["cloth_charcoal"], Vector3(1.05, 1.0, 0.72))
	_add_box(torso, "KusazuriL", Vector3(0.14, 0.24, 0.21), Vector3(-0.125, -0.11, 0), Vector3(0, 0, -0.14), mats["armor_lacquer_black"])
	_add_box(torso, "KusazuriR", Vector3(0.14, 0.24, 0.21), Vector3(0.125, -0.11, 0), Vector3(0, 0, 0.14), mats["armor_lacquer_black"])
	_add_cyl(torso, "Belt", 0.172, 0.180, 0.085, Vector3(0, 0.01, 0), Vector3.ZERO, mats["scarf_crimson"], Vector3(1.06, 1.0, 0.74))
	_add_box(torso, "SodeL", Vector3(0.16, 0.18, 0.22), Vector3(-0.26, 0.36, 0), Vector3(0, 0, 0.30), mats["armor_lacquer_black"])
	_add_box(torso, "SodeR", Vector3(0.16, 0.18, 0.22), Vector3(0.26, 0.36, 0), Vector3(0, 0, -0.30), mats["armor_lacquer_black"])

	_add_human_head(head, mats["skin_hero"], false)
	_add_styled_face(head, mats, mats["hair_dark"], false)
	# Feudal Kabuto Helmet with Shikoro neck flares, Menpo half-mask & Gold Kuwagata horns
	_add_capsule(head, "KabutoBowl", Vector3(0.245, 0.185, 0.255), Vector3(0, 0.215, 0.01), mats["armor_lacquer_black"])
	_add_cyl(head, "KabutoBrim", 0.135, 0.145, 0.025, Vector3(0, 0.195, -0.02), Vector3(0.18, 0, 0), mats["armor_lacquer_black"])
	_add_cyl(head, "ShikoroFlare", 0.115, 0.165, 0.13, Vector3(0, 0.115, 0.045), Vector3(-0.18, 0, 0), mats["armor_lacquer_black"])
	_add_box(head, "MenpoMask", Vector3(0.13, 0.065, 0.07), Vector3(0, 0.095, -0.082), Vector3.ZERO, mats["armor_lacquer_black"])
	_add_cyl(head, "HornL", 0.005, 0.018, 0.17, Vector3(-0.045, 0.285, -0.105), Vector3(0.22, 0, 0.42), mats["armor_gold"])
	_add_cyl(head, "HornR", 0.005, 0.018, 0.17, Vector3(0.045, 0.285, -0.105), Vector3(0.22, 0, -0.42), mats["armor_gold"])
	_add_box(head, "HelmCrest", Vector3(0.038, 0.08, 0.18), Vector3(0, 0.31, 0.02), Vector3(0.08, 0, 0), mats["scarf_crimson"])

	for side in [{"arm": l_arm, "x": -0.265}, {"arm": r_arm, "x": 0.265}]:
		var a: Node3D = side["arm"]
		a.position = Vector3(side["x"], 1.30, 0.0)
		_add_capsule(a, "UpperArm", Vector3(0.12, 0.22, 0.12), Vector3(0, -0.12, 0), mats["cloth_crimson"])
		_add_cyl(a, "Vambrace", 0.052, 0.064, 0.20, Vector3(0, -0.29, 0), Vector3.ZERO, mats["armor_steel"])
		_add_capsule(a, "Gauntlet", Vector3(0.078, 0.088, 0.078), Vector3(0, -0.40, 0), mats["armor_steel"])

	r_arm.rotation = Vector3(0.32, 0.0, 0.05)
	var halberd := Node3D.new()
	halberd.name = "GuardHalberd"
	halberd.position = Vector3(0.0, -0.37, -0.02)
	halberd.rotation = Vector3(-0.30, 0.0, 0.0)
	r_arm.add_child(halberd)
	_add_cyl(halberd, "Shaft", 0.021, 0.023, 1.98, Vector3(0, 0.42, 0), Vector3.ZERO, mats["leather_brown"])
	_add_box(halberd, "AxeHead", Vector3(0.22, 0.30, 0.022), Vector3(0.08, 1.28, 0), Vector3.ZERO, mats["armor_steel"])
	_add_cyl(halberd, "SpearTip", 0.004, 0.034, 0.26, Vector3(0, 1.50, 0), Vector3.ZERO, mats["armor_steel"])

	for side_l in [{"leg": l_leg, "x": -0.11}, {"leg": r_leg, "x": 0.11}]:
		var leg: Node3D = side_l["leg"]
		leg.position.x = side_l["x"]
		_add_cyl(leg, "Thigh", 0.088, 0.072, 0.36, Vector3(0, -0.16, 0), Vector3.ZERO, mats["cloth_charcoal"], Vector3(1.02, 1.0, 0.96))
		_add_capsule(leg, "KneeCop", Vector3(0.145, 0.13, 0.145), Vector3(0, -0.35, 0), mats["armor_steel"])
		_add_cyl(leg, "SteelGreave", 0.068, 0.082, 0.34, Vector3(0, -0.54, 0), Vector3.ZERO, mats["armor_steel"])
		_add_capsule(leg, "SabatonBoot", Vector3(0.115, 0.095, 0.22), Vector3(0, -0.77, -0.04), mats["armor_steel"])


static func _build_villager_npc(torso: Node3D, head: Node3D, l_arm: Node3D, r_arm: Node3D, l_leg: Node3D, r_leg: Node3D, mats: Dictionary) -> void:
	# Tailored sage-forest tunic vest over cream linen shirt, rounded shoulders & neat chestnut hair
	head.position.y = 0.41
	_add_cyl(torso, "ShirtChest", 0.175, 0.145, 0.38, Vector3(0, 0.21, 0), Vector3.ZERO, mats["cloth_cream"], Vector3(1.04, 1.0, 0.68))
	_add_capsule(torso, "ShoulderBridge", Vector3(0.38, 0.14, 0.23), Vector3(0, 0.38, 0), mats["cloth_cream"])
	_add_cyl(torso, "VestBody", 0.184, 0.152, 0.32, Vector3(0, 0.19, 0.004), Vector3.ZERO, mats["cloth_forest"], Vector3(1.04, 1.0, 0.70))
	_add_cyl(torso, "Pelvis", 0.156, 0.146, 0.15, Vector3(0, -0.05, 0), Vector3.ZERO, mats["cloth_charcoal"], Vector3(1.04, 1.0, 0.70))
	_add_cyl(torso, "Belt", 0.156, 0.162, 0.065, Vector3(0, 0.01, 0), Vector3.ZERO, mats["leather_brown"], Vector3(1.04, 1.0, 0.72))
	_add_box(torso, "BeltPouch", Vector3(0.085, 0.105, 0.055), Vector3(-0.135, -0.04, -0.08), Vector3(0, 0.35, 0), mats["leather_tan"])

	_add_human_head(head, mats["skin_fair"], false)
	_add_styled_face(head, mats, mats["hair_chestnut"], false)
	# Contoured hair + Woven Bamboo Conical Kasa Hat
	_add_capsule(head, "HairCap", Vector3(0.218, 0.165, 0.23), Vector3(0, 0.205, 0.015), mats["hair_chestnut"])
	_add_cyl(head, "KasaBrim", 0.04, 0.34, 0.14, Vector3(0, 0.285, 0.0), Vector3(-0.06, 0, 0), mats["straw_kasa"])
	_add_cyl(head, "KasaCrown", 0.008, 0.045, 0.05, Vector3(0, 0.365, -0.005), Vector3(-0.06, 0, 0), mats["leather_brown"])

	for side in [{"arm": l_arm, "x": -0.225}, {"arm": r_arm, "x": 0.225}]:
		var a: Node3D = side["arm"]
		a.position = Vector3(side["x"], 1.26, 0.0)
		_add_capsule(a, "Sleeve", Vector3(0.10, 0.22, 0.10), Vector3(0, -0.11, 0), mats["cloth_cream"])
		_add_cyl(a, "Forearm", 0.044, 0.050, 0.20, Vector3(0, -0.26, 0), Vector3.ZERO, mats["skin_fair"])
		_add_capsule(a, "Hand", Vector3(0.065, 0.075, 0.065), Vector3(0, -0.37, 0), mats["skin_fair"])

	for side_l in [{"leg": l_leg, "x": -0.10}, {"leg": r_leg, "x": 0.10}]:
		var leg: Node3D = side_l["leg"]
		leg.position.x = side_l["x"]
		_add_cyl(leg, "Trousers", 0.082, 0.068, 0.38, Vector3(0, -0.16, 0), Vector3.ZERO, mats["cloth_charcoal"])
		_add_capsule(leg, "Knee", Vector3(0.13, 0.12, 0.13), Vector3(0, -0.36, 0), mats["cloth_charcoal"])
		_add_cyl(leg, "Boots", 0.062, 0.074, 0.34, Vector3(0, -0.55, 0), Vector3.ZERO, mats["leather_brown"])
		_add_capsule(leg, "Foot", Vector3(0.105, 0.088, 0.20), Vector3(0, -0.77, -0.035), mats["leather_dark"])


static func _build_king_npc(torso: Node3D, head: Node3D, l_arm: Node3D, r_arm: Node3D, l_leg: Node3D, r_leg: Node3D, mats: Dictionary) -> void:
	torso.position.y = 0.92
	head.position.y = 0.43
	_add_cyl(torso, "RoyalDoublet", 0.21, 0.16, 0.40, Vector3(0, 0.22, 0), Vector3.ZERO, mats["cloth_royal"], Vector3(1.06, 1.0, 0.72))
	_add_capsule(torso, "ShoulderBridge", Vector3(0.46, 0.16, 0.28), Vector3(0, 0.39, 0), mats["cloth_cream"])
	_add_box(torso, "RoyalCape", Vector3(0.46, 0.94, 0.045), Vector3(0, -0.08, 0.16), Vector3(0.12, 0, 0), mats["cloth_crimson"])
	_add_cyl(torso, "ErmineCollar", 0.16, 0.21, 0.09, Vector3(0, 0.41, 0.01), Vector3.ZERO, mats["cloth_cream"])
	_add_cyl(torso, "RoyalSkirt", 0.18, 0.30, 0.76, Vector3(0, -0.38, 0), Vector3.ZERO, mats["cloth_royal"], Vector3(1.02, 1.0, 0.86))
	_add_cyl(torso, "GoldSash", 0.175, 0.185, 0.075, Vector3(0, 0.01, 0), Vector3.ZERO, mats["armor_gold"], Vector3(1.05, 1.0, 0.74))

	_add_human_head(head, mats["skin_elder"], true)
	_add_styled_face(head, mats, mats["hair_silver"], true)
	_add_cyl(head, "CrownBand", 0.108, 0.102, 0.055, Vector3(0, 0.24, 0), Vector3.ZERO, mats["armor_gold"])
	for k in range(5):
		var a := float(k) * (TAU / 5.0)
		_add_cyl(head, "CrownSpire%d" % k, 0.005, 0.018, 0.06, Vector3(cos(a) * 0.092, 0.288, sin(a) * 0.092), Vector3.ZERO, mats["armor_gold"])

	for side in [{"arm": l_arm, "x": -0.24}, {"arm": r_arm, "x": 0.24}]:
		var a: Node3D = side["arm"]
		a.position = Vector3(side["x"], 1.30, 0.0)
		_add_capsule(a, "Sleeve", Vector3(0.12, 0.36, 0.12), Vector3(0, -0.17, 0), mats["cloth_crimson"])
		_add_capsule(a, "Hand", Vector3(0.07, 0.08, 0.07), Vector3(0, -0.39, 0), mats["skin_elder"])

	for leg in [l_leg, r_leg]:
		_add_capsule(leg, "Boot", Vector3(0.11, 0.095, 0.21), Vector3(0, -0.77, -0.03), mats["leather_dark"])


static func _build_princess_npc(torso: Node3D, head: Node3D, l_arm: Node3D, r_arm: Node3D, l_leg: Node3D, r_leg: Node3D, mats: Dictionary) -> void:
	torso.position.y = 0.88
	head.position.y = 0.39
	_add_cyl(torso, "Tunic", 0.155, 0.125, 0.36, Vector3(0, 0.19, 0), Vector3.ZERO, mats["cloth_forest"], Vector3(1.02, 1.0, 0.66))
	_add_capsule(torso, "ShoulderBridge", Vector3(0.34, 0.13, 0.21), Vector3(0, 0.35, 0), mats["cloth_forest"])
	_add_cyl(torso, "Skirt", 0.135, 0.245, 0.56, Vector3(0, -0.24, 0), Vector3.ZERO, mats["cloth_forest"], Vector3(1.02, 1.0, 0.84))
	_add_cyl(torso, "GoldTrim", 0.245, 0.252, 0.036, Vector3(0, -0.50, 0), Vector3.ZERO, mats["armor_gold"], Vector3(1.02, 1.0, 0.84))
	_add_box(torso, "QuiverStrap", Vector3(0.042, 0.38, 0.20), Vector3(0, 0.20, 0), Vector3(0, 0, 0.62), mats["leather_brown"])
	_add_cyl(torso, "Quiver", 0.046, 0.038, 0.36, Vector3(0.11, 0.22, 0.11), Vector3(0, 0, -0.45), mats["leather_brown"])

	_add_human_head(head, mats["skin_fair"], false)
	_add_styled_face(head, mats, mats["hair_auburn"], false)
	_add_capsule(head, "HairTop", Vector3(0.215, 0.16, 0.225), Vector3(0, 0.20, 0.015), mats["hair_auburn"])
	_add_capsule(head, "SideLockL", Vector3(0.055, 0.20, 0.09), Vector3(-0.095, 0.11, 0.01), mats["hair_auburn"], Vector3(0.15, 0, 0.12))
	_add_capsule(head, "SideLockR", Vector3(0.055, 0.20, 0.09), Vector3(0.095, 0.11, 0.01), mats["hair_auburn"], Vector3(0.15, 0, -0.12))
	_add_cyl(head, "BraidBack", 0.045, 0.018, 0.34, Vector3(0, 0.02, 0.115), Vector3(-0.15, 0, 0), mats["hair_auburn"])
	_add_cyl(head, "Tiara", 0.098, 0.098, 0.018, Vector3(0, 0.23, -0.01), Vector3(0.08, 0, 0), mats["armor_gold"])
	_add_capsule(head, "TiaraGem", Vector3(0.022, 0.028, 0.018), Vector3(0, 0.245, -0.105), mats["gem_crimson"])

	for side in [{"arm": l_arm, "x": -0.175}, {"arm": r_arm, "x": 0.175}]:
		var a: Node3D = side["arm"]
		a.position = Vector3(side["x"], 1.24, 0.0)
		_add_capsule(a, "Arm", Vector3(0.085, 0.32, 0.085), Vector3(0, -0.16, 0), mats["skin_fair"])
		_add_cyl(a, "ArcherBracer", 0.044, 0.050, 0.15, Vector3(0, -0.29, 0), Vector3.ZERO, mats["leather_brown"])
		_add_capsule(a, "Hand", Vector3(0.058, 0.070, 0.058), Vector3(0, -0.38, 0), mats["skin_fair"])

	for side_l in [{"leg": l_leg, "x": -0.09}, {"leg": r_leg, "x": 0.09}]:
		var leg: Node3D = side_l["leg"]
		leg.position.x = side_l["x"]
		_add_cyl(leg, "RidingBoot", 0.058, 0.072, 0.38, Vector3(0, -0.57, 0), Vector3.ZERO, mats["leather_brown"])
		_add_capsule(leg, "Foot", Vector3(0.092, 0.082, 0.18), Vector3(0, -0.77, -0.03), mats["leather_dark"])


static func _build_brother_npc(torso: Node3D, head: Node3D, l_arm: Node3D, r_arm: Node3D, l_leg: Node3D, r_leg: Node3D, mats: Dictionary) -> void:
	torso.position.y = 0.92
	head.position.y = 0.42
	_add_cyl(torso, "Chest", 0.205, 0.155, 0.39, Vector3(0, 0.22, 0), Vector3.ZERO, mats["cloth_cobalt"], Vector3(1.06, 1.0, 0.70))
	_add_capsule(torso, "ShoulderBridge", Vector3(0.44, 0.15, 0.27), Vector3(0, 0.39, 0), mats["cloth_cobalt"])
	_add_cyl(torso, "Pelvis", 0.165, 0.155, 0.14, Vector3(0, -0.06, 0), Vector3.ZERO, mats["cloth_charcoal"], Vector3(1.04, 1.0, 0.70))
	_add_box(torso, "Harness", Vector3(0.065, 0.44, 0.265), Vector3(0, 0.23, 0), Vector3(0, 0, 0.62), mats["leather_brown"])
	_add_cyl(torso, "Belt", 0.168, 0.175, 0.075, Vector3(0, 0.01, 0), Vector3.ZERO, mats["leather_dark"], Vector3(1.05, 1.0, 0.72))
	_add_capsule(torso, "PauldronL", Vector3(0.19, 0.12, 0.22), Vector3(-0.24, 0.39, 0), mats["armor_steel"], Vector3(0, 0, 0.24))
	_add_capsule(torso, "PauldronR", Vector3(0.19, 0.12, 0.22), Vector3(0.24, 0.39, 0), mats["armor_steel"], Vector3(0, 0, -0.24))

	_add_human_head(head, mats["skin_hero"], true)
	_add_styled_face(head, mats, mats["hair_chestnut"], true)
	_add_hero_spiked_hair(head, mats["hair_chestnut"])

	for side in [{"arm": l_arm, "x": -0.265}, {"arm": r_arm, "x": 0.265}]:
		var a: Node3D = side["arm"]
		a.position = Vector3(side["x"], 1.30, 0.0)
		_add_capsule(a, "Arm", Vector3(0.11, 0.22, 0.11), Vector3(0, -0.13, 0), mats["skin_hero"])
		_add_cyl(a, "Bracer", 0.052, 0.064, 0.18, Vector3(0, -0.30, 0), Vector3.ZERO, mats["leather_brown"])
		_add_capsule(a, "Glove", Vector3(0.075, 0.085, 0.075), Vector3(0, -0.41, 0), mats["leather_dark"])

	for side_l in [{"leg": l_leg, "x": -0.11}, {"leg": r_leg, "x": 0.11}]:
		var leg: Node3D = side_l["leg"]
		leg.position.x = side_l["x"]
		_add_cyl(leg, "Thigh", 0.088, 0.072, 0.36, Vector3(0, -0.16, 0), Vector3.ZERO, mats["cloth_charcoal"], Vector3(1.02, 1.0, 0.96))
		_add_capsule(leg, "Knee", Vector3(0.14, 0.13, 0.14), Vector3(0, -0.35, 0), mats["cloth_charcoal"])
		_add_cyl(leg, "Boot", 0.068, 0.082, 0.34, Vector3(0, -0.54, 0), Vector3.ZERO, mats["leather_brown"])
		_add_capsule(leg, "Foot", Vector3(0.115, 0.095, 0.22), Vector3(0, -0.77, -0.04), mats["leather_dark"])


static func _build_beastmaster_npc(torso: Node3D, head: Node3D, l_arm: Node3D, r_arm: Node3D, l_leg: Node3D, r_leg: Node3D, mats: Dictionary) -> void:
	# Veteran Fantasy Monster-Hunter & Craftsman: olive-brown leather cuirass, wolf-fur shoulder mantle, quiver, trophy necklace & spear
	torso.position.y = 0.92
	head.position.y = 0.43
	_add_cyl(torso, "HunterTunic", 0.21, 0.16, 0.42, Vector3(0, 0.23, 0), Vector3.ZERO, mats["cloth_forest"], Vector3(1.06, 1.0, 0.72))
	_add_capsule(torso, "ShoulderBridge", Vector3(0.45, 0.16, 0.28), Vector3(0, 0.39, 0), mats["leather_brown"])
	_add_cyl(torso, "FurMantle", 0.175, 0.255, 0.14, Vector3(0, 0.38, 0.01), Vector3.ZERO, mats["leather_tan"], Vector3(1.06, 1.0, 0.80))
	_add_box(torso, "HunterCape", Vector3(0.42, 0.76, 0.04), Vector3(0, -0.02, 0.16), Vector3(0.14, 0, 0), mats["leather_dark"])
	_add_cyl(torso, "Pelvis", 0.17, 0.16, 0.14, Vector3(0, -0.06, 0), Vector3.ZERO, mats["leather_dark"], Vector3(1.05, 1.0, 0.72))
	_add_cyl(torso, "Belt", 0.175, 0.182, 0.08, Vector3(0, 0.01, 0), Vector3.ZERO, mats["leather_brown"], Vector3(1.05, 1.0, 0.74))
	_add_box(torso, "HerbPouch", Vector3(0.095, 0.115, 0.07), Vector3(-0.15, -0.02, -0.09), Vector3(0, 0.45, 0), mats["leather_tan"])
	_add_cyl(torso, "Quiver", 0.055, 0.045, 0.48, Vector3(0.14, 0.26, 0.15), Vector3(0.12, 0, -0.45), mats["leather_brown"])

	_add_human_head(head, mats["skin_hero"], true)
	_add_styled_face(head, mats, mats["hair_chestnut"], true)
	_add_capsule(head, "HoodTrim", Vector3(0.22, 0.15, 0.235), Vector3(0, 0.215, 0.02), mats["hair_chestnut"])
	_add_capsule(head, "HairFlow", Vector3(0.15, 0.10, 0.16), Vector3(0, 0.255, 0.005), mats["hair_chestnut"], Vector3(-0.25, 0, 0))

	for side in [{"arm": l_arm, "x": -0.265}, {"arm": r_arm, "x": 0.265}]:
		var a: Node3D = side["arm"]
		a.position = Vector3(side["x"], 1.30, 0.0)
		_add_capsule(a, "Sleeve", Vector3(0.115, 0.22, 0.115), Vector3(0, -0.12, 0), mats["cloth_forest"])
		_add_cyl(a, "Bracer", 0.055, 0.068, 0.19, Vector3(0, -0.29, 0), Vector3.ZERO, mats["leather_brown"])
		_add_capsule(a, "Glove", Vector3(0.078, 0.086, 0.078), Vector3(0, -0.40, 0), mats["leather_dark"])

	r_arm.rotation = Vector3(0.34, 0.0, 0.06)
	var spear := Node3D.new()
	spear.name = "HunterSpear"
	spear.position = Vector3(0.0, -0.36, -0.02)
	spear.rotation = Vector3(-0.32, 0.0, 0.0)
	r_arm.add_child(spear)
	_add_cyl(spear, "Shaft", 0.020, 0.022, 1.95, Vector3(0, 0.36, 0), Vector3.ZERO, mats["leather_brown"])
	_add_cyl(spear, "SpearHead", 0.004, 0.036, 0.28, Vector3(0, 1.44, 0), Vector3.ZERO, mats["armor_steel"])

	for side_l in [{"leg": l_leg, "x": -0.115}, {"leg": r_leg, "x": 0.115}]:
		var leg: Node3D = side_l["leg"]
		leg.position.x = side_l["x"]
		_add_cyl(leg, "Trousers", 0.09, 0.074, 0.36, Vector3(0, -0.16, 0), Vector3.ZERO, mats["leather_dark"])
		_add_capsule(leg, "Knee", Vector3(0.145, 0.135, 0.145), Vector3(0, -0.35, 0), mats["leather_tan"])
		_add_cyl(leg, "Boot", 0.07, 0.084, 0.34, Vector3(0, -0.54, 0), Vector3.ZERO, mats["leather_brown"])
		_add_capsule(leg, "Foot", Vector3(0.12, 0.095, 0.22), Vector3(0, -0.77, -0.04), mats["leather_dark"])


# ==========================================
# Facial Details & Hair Helpers
# ==========================================

static func _add_human_head(head: Node3D, skin_mat: Material, strong_jaw: bool) -> void:
	_add_cyl(head, "Neck", 0.070, 0.088, 0.10, Vector3(0.0, 0.02, 0.0), Vector3.ZERO, skin_mat)
	_add_capsule(head, "HeadSkull", Vector3(0.20, 0.215, 0.22), Vector3(0.0, 0.148, 0.0), skin_mat)
	var jaw_w := 0.078 if strong_jaw else 0.068
	_add_cyl(head, "JawContour", jaw_w, 0.052, 0.09, Vector3(0.0, 0.082, -0.022), Vector3(0.18, 0, 0), skin_mat, Vector3(1.08, 1.0, 1.12))
	_add_cyl(head, "NoseBridge", 0.008, 0.016, 0.048, Vector3(0.0, 0.140, -0.108), Vector3(-0.34, 0, 0), skin_mat)


static func _add_styled_face(head: Node3D, mats: Dictionary, brow_mat: Material, with_beard: bool) -> void:
	for sx: float in [-1.0, 1.0]:
		var ex: float = sx * 0.038
		_add_box(head, "Brow" + ("L" if sx < 0.0 else "R"), Vector3(0.042, 0.012, 0.018), Vector3(ex, 0.178, -0.098), Vector3(0, 0, sx * 0.14), brow_mat)
		_add_box(head, "EyeW" + ("L" if sx < 0.0 else "R"), Vector3(0.028, 0.015, 0.014), Vector3(ex, 0.156, -0.097), Vector3.ZERO, mats["eye_white"])
		_add_box(head, "EyeI" + ("L" if sx < 0.0 else "R"), Vector3(0.016, 0.015, 0.016), Vector3(ex, 0.156, -0.099), Vector3.ZERO, mats["eye_iris"])
		_add_box(head, "EyeP" + ("L" if sx < 0.0 else "R"), Vector3(0.008, 0.008, 0.018), Vector3(ex, 0.156, -0.101), Vector3.ZERO, mats["eye_pupil"])

	_add_box(head, "Mouth", Vector3(0.038, 0.010, 0.014), Vector3(0.0, 0.095, -0.095), Vector3.ZERO, mats["mouth"])

	if with_beard:
		# Sculpted jawline beard + tapered goatee & angled moustache (no boxy slab!)
		_add_capsule(head, "JawBeard", Vector3(0.155, 0.085, 0.13), Vector3(0.0, 0.075, -0.042), brow_mat, Vector3(0.18, 0, 0))
		_add_cyl(head, "ChinGoatee", 0.048, 0.020, 0.075, Vector3(0.0, 0.062, -0.084), Vector3(-0.18, 0, 0), brow_mat)
		_add_cyl(head, "MoustacheL", 0.012, 0.006, 0.052, Vector3(-0.020, 0.108, -0.096), Vector3(0, 0, 1.32), brow_mat)
		_add_cyl(head, "MoustacheR", 0.012, 0.006, 0.052, Vector3(0.020, 0.108, -0.096), Vector3(0, 0, -1.32), brow_mat)


static func _add_hero_spiked_hair(head: Node3D, hair_mat: Material) -> void:
	_add_capsule(head, "HairBase", Vector3(0.212, 0.135, 0.228), Vector3(0.0, 0.210, 0.015), hair_mat)
	# Swept-back thick textured warrior quiff & layered temple locks (matching hero concept art)
	_add_capsule(head, "HairQuiffMain", Vector3(0.145, 0.095, 0.175), Vector3(0.0, 0.262, 0.005), hair_mat, Vector3(-0.26, 0.0, 0.0))
	_add_capsule(head, "HairQuiffL", Vector3(0.085, 0.075, 0.155), Vector3(-0.048, 0.250, 0.012), hair_mat, Vector3(-0.22, 0.12, 0.15))
	_add_capsule(head, "HairQuiffR", Vector3(0.085, 0.075, 0.155), Vector3(0.048, 0.250, 0.012), hair_mat, Vector3(-0.22, -0.12, -0.15))
	_add_capsule(head, "HairBackFlow", Vector3(0.165, 0.095, 0.120), Vector3(0.0, 0.215, 0.085), hair_mat, Vector3(0.35, 0.0, 0.0))
	_add_capsule(head, "TempleFadeL", Vector3(0.042, 0.115, 0.115), Vector3(-0.092, 0.168, 0.012), hair_mat, Vector3(0, 0, 0.08))
	_add_capsule(head, "TempleFadeR", Vector3(0.042, 0.115, 0.115), Vector3(0.092, 0.168, 0.012), hair_mat, Vector3(0, 0, -0.08))


# ==========================================
# Lightweight Geometry Helpers
# ==========================================

static func _add_capsule(parent: Node3D, node_name: String, dims: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var sph := SphereMesh.new()
	sph.radius = 0.5
	sph.height = 1.0
	sph.radial_segments = 10
	sph.rings = 6
	sph.material = mat
	mi.mesh = sph
	mi.scale = dims
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi



static func _add_cyl(parent: Node3D, node_name: String, top_r: float, bot_r: float, h: float,
		pos: Vector3, rot: Vector3, mat: Material, non_uniform_scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var cyl := CylinderMesh.new()
	cyl.top_radius = top_r
	cyl.bottom_radius = bot_r
	cyl.height = h
	cyl.radial_segments = 10
	cyl.material = mat
	mi.mesh = cyl
	mi.scale = non_uniform_scale
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi



static func _add_box(parent: Node3D, node_name: String, dims: Vector3, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var box := BoxMesh.new()
	box.size = dims
	box.material = mat
	mi.mesh = box
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


# ==========================================
# Feudal Shadow Enemy & Boss Upgrades (Preserves Colliders & Signals)
# ==========================================

## Replaces primitive enemy boxes with layered feudal-fantasy Ashigaru, Ronin & Oni Warlord rigs.
## Returns the primary torso MeshInstance3D so hurt-flash material swaps continue cleanly.
static func upgrade_enemy_rig(enemy: Node3D, tier: String) -> MeshInstance3D:
	if enemy == null:
		return null
	var visuals := enemy.get_node_or_null("Visuals") as Node3D
	if visuals == null or visuals.has_node("EnemyRigFlag"):
		return visuals.get_node_or_null("Body") as MeshInstance3D if visuals != null else null

	var flag := Node.new()
	flag.name = "EnemyRigFlag"
	visuals.add_child(flag)

	# Hide/queue legacy primitive meshes while keeping EnemyAttackArea & limb pivot nodes
	for c in visuals.get_children():
		if c.name == "EnemyAttackArea" or c.name == "EnemyRigFlag":
			continue
		if c.name in ["LeftLeg", "RightLeg", "LeftArm", "RightArm"]:
			if c is MeshInstance3D:
				(c as MeshInstance3D).mesh = null
			for sub in c.get_children():
				sub.visible = false
				sub.queue_free()
		elif c is MeshInstance3D:
			c.name = c.name + "_Legacy"
			c.visible = false
			c.queue_free()

	var mats := get_materials()
	var sc := 1.0 if tier == "basic" else (1.12 if tier == "strong" else 1.24)
	visuals.scale = Vector3.ONE * sc

	var coat_mat: Material = mats["cloth_charcoal"] if tier == "basic" else (mats["cloth_cobalt"] if tier == "strong" else mats["armor_lacquer_black"])
	var trim_mat: Material = mats["leather_brown"] if tier == "basic" else (mats["armor_steel"] if tier == "strong" else mats["oni_red"])

	var body := _add_cyl(visuals, "Body", 0.21, 0.16, 0.42, Vector3(0, 1.12, 0), Vector3.ZERO, coat_mat, Vector3(1.06, 1.0, 0.72))
	_add_capsule(visuals, "Shoulders", Vector3(0.45, 0.15, 0.27), Vector3(0, 1.30, 0), trim_mat)
	_add_cyl(visuals, "ObiBelt", 0.172, 0.180, 0.08, Vector3(0, 0.90, 0), Vector3.ZERO, mats["scarf_crimson"] if tier == "elite" else mats["leather_dark"], Vector3(1.05, 1.0, 0.72))
	_add_cyl(visuals, "Hakama", 0.175, 0.215, 0.24, Vector3(0, 0.78, 0), Vector3.ZERO, mats["cloth_charcoal"], Vector3(1.05, 1.0, 0.75))

	if tier == "elite":
		_add_box(visuals, "SodeL", Vector3(0.16, 0.18, 0.22), Vector3(-0.26, 1.26, 0), Vector3(0, 0, 0.30), mats["oni_red"])
		_add_box(visuals, "SodeR", Vector3(0.16, 0.18, 0.22), Vector3(0.26, 1.26, 0), Vector3(0, 0, -0.30), mats["oni_red"])

	var head := Node3D.new()
	head.name = "EnemyHead"
	head.position = Vector3(0, 1.35, 0)
	visuals.add_child(head)
	_add_human_head(head, mats["skin_hero"], true)
	if tier == "basic":
		_add_cyl(head, "Bandana", 0.106, 0.106, 0.045, Vector3(0, 0.19, 0.0), Vector3.ZERO, mats["cloth_crimson"])
		_add_box(head, "MaskCloth", Vector3(0.135, 0.075, 0.07), Vector3(0, 0.095, -0.075), Vector3.ZERO, mats["cloth_charcoal"])
	elif tier == "strong":
		# Broad Straw-Iron Jingasa Hat & Mask
		_add_cyl(head, "JingasaHat", 0.035, 0.32, 0.12, Vector3(0, 0.26, 0), Vector3.ZERO, mats["armor_steel"])
		_add_box(head, "RoninMask", Vector3(0.13, 0.065, 0.07), Vector3(0, 0.095, -0.078), Vector3.ZERO, mats["armor_lacquer_black"])
	else:
		# Horned Oni Warlord Kabuto
		_add_capsule(head, "OniHelm", Vector3(0.24, 0.18, 0.25), Vector3(0, 0.21, 0.01), mats["armor_lacquer_black"])
		_add_box(head, "OniFaceMask", Vector3(0.145, 0.095, 0.075), Vector3(0, 0.11, -0.085), Vector3.ZERO, mats["oni_red"])
		_add_cyl(head, "HornL", 0.005, 0.022, 0.20, Vector3(-0.06, 0.29, -0.09), Vector3(0.25, 0, 0.38), mats["armor_gold"])
		_add_cyl(head, "HornR", 0.005, 0.022, 0.20, Vector3(0.06, 0.29, -0.09), Vector3(0.25, 0, -0.38), mats["armor_gold"])

	# Arms + Feudal Katana / Odachi in RightArm
	for side_a in [{"name": "LeftArm", "x": -0.255, "is_r": false}, {"name": "RightArm", "x": 0.255, "is_r": true}]:
		var arm := visuals.get_node_or_null(side_a["name"]) as Node3D
		if arm == null:
			arm = Node3D.new()
			arm.name = side_a["name"]
			visuals.add_child(arm)
		arm.position = Vector3(side_a["x"], 1.28, 0.0)
		_add_capsule(arm, "Sleeve", Vector3(0.105, 0.24, 0.105), Vector3(0, -0.14, 0), coat_mat)
		_add_cyl(arm, "Bracer", 0.048, 0.056, 0.16, Vector3(0, -0.28, 0), Vector3.ZERO, trim_mat)
		if side_a["is_r"]:
			var blade_len := 0.72 if tier == "basic" else (0.88 if tier == "strong" else 1.10)
			_add_box(arm, "Tsuba", Vector3(0.12, 0.02, 0.12), Vector3(0, -0.40, -0.14), Vector3(1.15, 0, 0), mats["armor_gold"])
			_add_box(arm, "KatanaBlade", Vector3(0.024, blade_len, 0.055), Vector3(0, -0.40 - sin(1.15) * (blade_len * 0.45), -0.16 - cos(1.15) * (blade_len * 0.45)), Vector3(-0.45, 0, 0), mats["armor_steel"])

	for side_l in [{"name": "LeftLeg", "x": -0.105}, {"name": "RightLeg", "x": 0.105}]:
		var leg := visuals.get_node_or_null(side_l["name"]) as Node3D
		if leg == null:
			leg = Node3D.new()
			leg.name = side_l["name"]
			visuals.add_child(leg)
		leg.position = Vector3(side_l["x"], 0.84, 0.0)
		_add_cyl(leg, "Thigh", 0.085, 0.070, 0.36, Vector3(0, -0.17, 0), Vector3.ZERO, mats["cloth_charcoal"])
		_add_cyl(leg, "Greave", 0.065, 0.075, 0.36, Vector3(0, -0.52, 0), Vector3.ZERO, trim_mat)
		_add_capsule(leg, "Boot", Vector3(0.11, 0.085, 0.20), Vector3(0, -0.77, -0.03), mats["leather_dark"])

	return body


## Upgrades FinalBoss ("Masked Warrior") to a Horned Eclipse Warlord preserving Head/Mask reveal node.
static func upgrade_boss_rig(boss: Node3D) -> Dictionary:
	var out := {"body": null, "mask": null}
	if boss == null:
		return out
	var visuals := boss.get_node_or_null("Visuals") as Node3D
	if visuals == null or visuals.has_node("BossRigFlag"):
		return out

	var flag := Node.new()
	flag.name = "BossRigFlag"
	visuals.add_child(flag)

	# Keep MeleeHitbox, GroundSlamIndicator, WeaponHolder, Head(rebuilt cleanly), Legs, LeftArmUpper
	for c in visuals.get_children():
		if c.name in ["MeleeHitbox", "GroundSlamIndicator", "WeaponHolder", "BossRigFlag", "LeftLeg", "RightLeg", "LeftArmUpper"]:
			if c.name in ["LeftLeg", "RightLeg", "LeftArmUpper"]:
				if c is MeshInstance3D:
					(c as MeshInstance3D).mesh = null
				for sub in c.get_children():
					sub.visible = false
					sub.queue_free()
			continue
		c.name = c.name + "_Legacy"
		c.visible = false
		c.queue_free()

	var mats := get_materials()
	var body := _add_cyl(visuals, "Body", 0.32, 0.24, 0.62, Vector3(0, 1.48, 0), Vector3.ZERO, mats["armor_lacquer_black"], Vector3(1.12, 1.0, 0.76))
	_add_capsule(visuals, "ShoulderBridge", Vector3(0.72, 0.22, 0.40), Vector3(0, 1.75, 0), mats["armor_lacquer_black"])
	_add_box(visuals, "EclipseCape", Vector3(0.68, 1.32, 0.05), Vector3(0, 1.06, 0.24), Vector3(0.14, 0, 0), mats["scarf_crimson"])
	_add_cyl(visuals, "GoldObi", 0.26, 0.27, 0.11, Vector3(0, 1.15, 0), Vector3.ZERO, mats["armor_gold"], Vector3(1.10, 1.0, 0.78))
	for sx: float in [-1.0, 1.0]:
		_add_box(visuals, "BossSodeT" + ("L" if sx < 0 else "R"), Vector3(0.24, 0.09, 0.34), Vector3(sx * 0.40, 1.76, 0), Vector3(0, 0, -sx * 0.25), mats["oni_red"])
		_add_box(visuals, "BossSodeB" + ("L" if sx < 0 else "R"), Vector3(0.22, 0.09, 0.30), Vector3(sx * 0.44, 1.64, 0), Vector3(0, 0, -sx * 0.35), mats["armor_lacquer_black"])
		_add_box(visuals, "BossKusazuri" + ("L" if sx < 0 else "R"), Vector3(0.22, 0.38, 0.32), Vector3(sx * 0.21, 0.96, 0), Vector3(0.05, 0, -sx * 0.16), mats["armor_lacquer_black"])

	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 1.88, 0)
	visuals.add_child(head)
	_add_human_head(head, mats["skin_hero"], true)
	_add_hero_spiked_hair(head, mats["hair_chestnut"])
	_add_capsule(head, "WarlordHelm", Vector3(0.32, 0.22, 0.33), Vector3(0, 0.24, 0.01), mats["armor_lacquer_black"])
	_add_cyl(head, "HornL", 0.008, 0.030, 0.32, Vector3(-0.08, 0.36, -0.14), Vector3(0.28, 0, 0.42), mats["armor_gold"])
	_add_cyl(head, "HornR", 0.008, 0.030, 0.32, Vector3(0.08, 0.36, -0.14), Vector3(0.28, 0, -0.42), mats["armor_gold"])
	# Exact Mask node path for Boss Defeat Cutscene
	var mask := _add_box(head, "Mask", Vector3(0.20, 0.18, 0.08), Vector3(0, 0.12, -0.12), Vector3.ZERO, mats["oni_red"])

	var l_arm := visuals.get_node_or_null("LeftArmUpper") as Node3D
	if l_arm != null:
		_add_capsule(l_arm, "Upper", Vector3(0.16, 0.34, 0.16), Vector3(0, -0.16, 0), mats["armor_lacquer_black"])
		_add_cyl(l_arm, "Kote", 0.08, 0.095, 0.28, Vector3(0, -0.42, 0), Vector3.ZERO, mats["armor_steel"])

	for side_l in [{"name": "LeftLeg", "x": -0.17}, {"name": "RightLeg", "x": 0.17}]:
		var leg := visuals.get_node_or_null(side_l["name"]) as Node3D
		if leg != null:
			_add_cyl(leg, "Thigh", 0.125, 0.105, 0.50, Vector3(0, -0.25, 0), Vector3.ZERO, mats["cloth_charcoal"])
			_add_cyl(leg, "Greave", 0.10, 0.115, 0.48, Vector3(0, -0.72, 0), Vector3.ZERO, mats["armor_lacquer_black"])

	out["body"] = body
	out["mask"] = mask
	return out
