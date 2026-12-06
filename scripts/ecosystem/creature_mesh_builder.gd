class_name CreatureMeshBuilder
extends RefCounted

## Builds 20 genuinely distinct 3D creature rigs + Town Chicken & Town Mouse rigs,
## returning articulated animation pivot dictionaries (`body`, `head`, `tail`, `legs`, `wings`)
## and using cached PBR materials tuned for GL Compatibility mobile performance.

static var _mats: Dictionary = {}


static func get_materials() -> Dictionary:
	if not _mats.is_empty():
		return _mats

	var m := {}
	m["fur_rabbit"] = _make_mat("cr_rabbit", Color(0.56, 0.48, 0.40), Color(0.68, 0.59, 0.50), 0.90, 0.0, 0.16, 0.28)
	m["fur_squirrel"] = _make_mat("cr_squirrel", Color(0.52, 0.25, 0.11), Color(0.66, 0.34, 0.16), 0.88, 0.0, 0.18, 0.28)
	m["fur_fox"] = _make_mat("cr_fox", Color(0.68, 0.25, 0.09), Color(0.82, 0.34, 0.14), 0.86, 0.0, 0.16, 0.26)
	m["fur_cream"] = _make_mat("cr_cream", Color(0.68, 0.64, 0.56), Color(0.76, 0.72, 0.64), 0.88, 0.0, 0.14, 0.18)
	m["fur_hedgehog"] = _make_mat("cr_hedge", Color(0.28, 0.22, 0.17), Color(0.38, 0.30, 0.24), 0.92, 0.0, 0.24, 0.40)
	m["fur_deer"] = _make_mat("cr_deer", Color(0.52, 0.33, 0.18), Color(0.64, 0.42, 0.24), 0.86, 0.0, 0.14, 0.22)
	m["fur_boar"] = _make_mat("cr_boar", Color(0.24, 0.18, 0.15), Color(0.34, 0.25, 0.20), 0.92, 0.0, 0.22, 0.35)
	m["fur_wolf"] = _make_mat("cr_wolf", Color(0.34, 0.36, 0.40), Color(0.48, 0.50, 0.54), 0.88, 0.0, 0.18, 0.30)
	m["fur_goat"] = _make_mat("cr_goat", Color(0.58, 0.55, 0.49), Color(0.70, 0.66, 0.60), 0.90, 0.0, 0.18, 0.30)
	m["fur_bear"] = _make_mat("cr_bear", Color(0.11, 0.10, 0.11), Color(0.18, 0.16, 0.17), 0.92, 0.0, 0.20, 0.32)
	m["fur_elk"] = _make_mat("cr_elk", Color(0.32, 0.22, 0.15), Color(0.44, 0.31, 0.21), 0.88, 0.0, 0.18, 0.28)
	m["fur_frost"] = _make_mat("cr_frost", Color(0.48, 0.58, 0.66), Color(0.64, 0.74, 0.82), 0.82, 0.05, 0.18, 0.28)
	m["fur_dire"] = _make_mat("cr_dire", Color(0.16, 0.15, 0.18), Color(0.26, 0.24, 0.28), 0.90, 0.04, 0.20, 0.36)
	m["skin_troll"] = _make_mat("cr_troll", Color(0.20, 0.25, 0.19), Color(0.30, 0.36, 0.27), 0.90, 0.0, 0.20, 0.42)
	m["scale_croc"] = _make_mat("cr_croc", Color(0.18, 0.29, 0.16), Color(0.28, 0.42, 0.22), 0.68, 0.08, 0.26, 0.48)
	m["feather_eagle"] = _make_mat("cr_eagle", Color(0.34, 0.22, 0.13), Color(0.48, 0.32, 0.18), 0.84, 0.0, 0.20, 0.30)
	m["chitin_spider"] = _make_mat("cr_spider", Color(0.10, 0.09, 0.12), Color(0.19, 0.15, 0.20), 0.48, 0.22, 0.22, 0.36)
	m["scale_serpent"] = _make_mat("cr_serpent", Color(0.14, 0.34, 0.18), Color(0.26, 0.50, 0.24), 0.44, 0.15, 0.28, 0.45)
	m["armor_rhino"] = _make_mat("cr_rhino", Color(0.28, 0.30, 0.34), Color(0.40, 0.42, 0.46), 0.66, 0.28, 0.16, 0.42)
	m["scale_wyvern"] = _make_mat("cr_wyvern", Color(0.36, 0.09, 0.09), Color(0.52, 0.14, 0.12), 0.52, 0.24, 0.24, 0.46)
	m["bone"] = _make_mat("cr_bone", Color(0.68, 0.62, 0.50), Color(0.76, 0.70, 0.58), 0.72, 0.0, 0.14, 0.22)
	m["dark_horn"] = _make_mat("cr_dhorn", Color(0.18, 0.16, 0.15), Color(0.28, 0.25, 0.23), 0.68, 0.05, 0.16, 0.28)
	m["chicken_white"] = _make_mat("cr_chkn", Color(0.72, 0.68, 0.60), Color(0.78, 0.74, 0.66), 0.88, 0.0, 0.18, 0.22)
	m["mouse_grey"] = _make_mat("cr_mouse", Color(0.38, 0.38, 0.40), Color(0.48, 0.48, 0.50), 0.88, 0.0, 0.18, 0.20)
	m["pink_nose"] = _simple_mat(Color(0.74, 0.44, 0.46), 0.72)
	m["red_comb"] = _simple_mat(Color(0.68, 0.14, 0.14), 0.68)
	m["gold_beak"] = _simple_mat(Color(0.76, 0.54, 0.14), 0.55)
	m["crimson_mark"] = _simple_mat(Color(0.64, 0.12, 0.14), 0.60)
	m["eye_black"] = _simple_mat(Color(0.05, 0.05, 0.06), 0.18)
	m["eye_amber"] = _glow_mat(Color(0.95, 0.62, 0.12), Color(1.0, 0.58, 0.10), 1.15)
	m["eye_red"] = _glow_mat(Color(0.92, 0.16, 0.16), Color(1.0, 0.18, 0.16), 1.25)
	m["eye_frost"] = _glow_mat(Color(0.45, 0.88, 1.0), Color(0.35, 0.85, 1.0), 1.20)
	m["venom_glow"] = _glow_mat(Color(0.35, 0.92, 0.26), Color(0.35, 0.95, 0.25), 1.15)
	m["spirit_body"] = _simple_mat(Color(0.20, 0.56, 0.68), 0.38)
	m["spirit_horn"] = _glow_mat(Color(0.35, 0.88, 0.96), Color(0.25, 0.78, 0.92), 0.58)
	m["wyvern_ember"] = _glow_mat(Color(0.92, 0.34, 0.10), Color(0.95, 0.36, 0.10), 0.75)

	_mats = m
	return _mats


static func _make_mat(key: String, col_a: Color, col_b: Color, rough: float, met: float, freq: float, norm: float) -> StandardMaterial3D:
	var textures := MissionEnvBuilder.get_noise_textures(
		key, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, freq, col_a, col_b, 1.8, 2
	)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = textures["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = textures["normal"]
	mat.normal_scale = norm
	mat.roughness = rough
	mat.metallic = met
	mat.metallic_specular = 0.25 if met < 0.15 else 0.42
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(2.2, 2.2, 2.2)
	return mat


static func _simple_mat(col: Color, rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	return mat


static func _glow_mat(col: Color, em_col: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.35
	mat.emission_enabled = true
	mat.emission = em_col
	mat.emission_energy_multiplier = energy
	return mat


## Builds distinct 3D creature geometry under `visuals` and returns pivot dict + collision radius/height.
static func build_creature_rig(visuals: Node3D, species_id: String) -> Dictionary:
	var mats := get_materials()
	var body := Node3D.new()
	body.name = "BodyPivot"
	visuals.add_child(body)

	var head := Node3D.new()
	head.name = "HeadPivot"
	body.add_child(head)

	var tail := Node3D.new()
	tail.name = "TailPivot"
	body.add_child(tail)

	var legs: Array[Node3D] = []
	var wings: Array[Node3D] = []
	var col_radius := 0.35
	var col_height := 0.90
	var bar_height := 1.25

	match species_id:
		"wild_rabbit":
			_build_rabbit(body, head, tail, legs, mats)
			col_radius = 0.26; col_height = 0.55; bar_height = 0.72
		"squirrel":
			_build_squirrel(body, head, tail, legs, mats)
			col_radius = 0.22; col_height = 0.50; bar_height = 0.68
		"hedgehog":
			_build_hedgehog(body, head, tail, legs, mats)
			col_radius = 0.26; col_height = 0.48; bar_height = 0.65
		"red_fox":
			_build_fox(body, head, tail, legs, mats)
			col_radius = 0.38; col_height = 0.78; bar_height = 0.98
		"wild_deer":
			_build_deer(body, head, tail, legs, mats)
			col_radius = 0.52; col_height = 1.45; bar_height = 1.75
		"wild_boar":
			_build_boar(body, head, tail, legs, mats)
			col_radius = 0.52; col_height = 0.95; bar_height = 1.18
		"grey_wolf":
			_build_canine(body, head, tail, legs, mats, mats["fur_wolf"], 1.0, false, false)
			col_radius = 0.52; col_height = 1.05; bar_height = 1.30
		"mountain_goat":
			_build_goat(body, head, tail, legs, mats)
			col_radius = 0.50; col_height = 1.15; bar_height = 1.42
		"black_bear":
			_build_bear(body, head, tail, legs, mats)
			col_radius = 0.78; col_height = 1.55; bar_height = 1.85
		"giant_elk":
			_build_elk(body, head, tail, legs, mats)
			col_radius = 0.72; col_height = 1.95; bar_height = 2.40
		"cave_troll":
			_build_troll(body, head, tail, legs, mats)
			col_radius = 0.72; col_height = 2.15; bar_height = 2.45
		"marsh_crocodile":
			_build_crocodile(body, head, tail, legs, mats)
			col_radius = 0.68; col_height = 0.75; bar_height = 1.05
		"frost_wolf":
			_build_canine(body, head, tail, legs, mats, mats["fur_frost"], 1.18, true, false)
			col_radius = 0.60; col_height = 1.22; bar_height = 1.52
		"giant_eagle":
			_build_eagle(body, head, tail, legs, wings, mats)
			col_radius = 0.60; col_height = 1.35; bar_height = 1.85
		"giant_cave_spider":
			_build_spider(body, head, tail, legs, mats)
			col_radius = 0.76; col_height = 0.95; bar_height = 1.28
		"venom_serpent":
			_build_serpent(body, head, tail, legs, mats)
			col_radius = 0.52; col_height = 1.10; bar_height = 1.42
		"dire_wolf":
			_build_canine(body, head, tail, legs, mats, mats["fur_dire"], 1.36, false, true)
			col_radius = 0.70; col_height = 1.42; bar_height = 1.75
		"ironhide_rhino":
			_build_rhino(body, head, tail, legs, mats)
			col_radius = 0.90; col_height = 1.70; bar_height = 2.05
		"ancient_spirit_stag":
			_build_spirit_stag(body, head, tail, legs, mats)
			col_radius = 0.74; col_height = 2.15; bar_height = 2.60
		"ancient_wyvern":
			_build_wyvern(body, head, tail, legs, wings, mats)
			col_radius = 1.05; col_height = 2.35; bar_height = 2.95
		"town_chicken":
			_build_chicken(body, head, tail, legs, wings, mats)
			col_radius = 0.22; col_height = 0.45; bar_height = 0.62
		"town_mouse":
			_build_mouse(body, head, tail, legs, mats)
			col_radius = 0.16; col_height = 0.28; bar_height = 0.45
		_:
			_build_rabbit(body, head, tail, legs, mats)

	return {
		"body": body,
		"head": head,
		"tail": tail,
		"legs": legs,
		"wings": wings,
		"col_radius": col_radius,
		"col_height": col_height,
		"bar_height": bar_height
	}


# ==========================================
# 1-4: Small Creatures
# ==========================================

static func _build_rabbit(body: Node3D, head: Node3D, tail: Node3D, legs: Array[Node3D], m: Dictionary) -> void:
	body.position.y = 0.18
	_sph(body, "Torso", Vector3(0.24, 0.22, 0.34), Vector3(0, 0.04, 0.02), m["fur_rabbit"])
	_sph(body, "Belly", Vector3(0.18, 0.14, 0.26), Vector3(0, -0.02, 0.02), m["fur_cream"])
	head.position = Vector3(0, 0.14, -0.15)
	_sph(head, "Head", Vector3(0.18, 0.16, 0.20), Vector3(0, 0, -0.04), m["fur_rabbit"])
	_sph(head, "Nose", Vector3(0.04, 0.03, 0.03), Vector3(0, -0.01, -0.14), m["pink_nose"])
	for sx: float in [-1.0, 1.0]:
		_sph(head, "Ear" + ("L" if sx < 0 else "R"), Vector3(0.05, 0.20, 0.07), Vector3(sx * 0.05, 0.14, 0.02), m["fur_rabbit"], Vector3(0.25, 0, -sx * 0.18))
		_sph(head, "Eye" + ("L" if sx < 0 else "R"), Vector3(0.026, 0.026, 0.026), Vector3(sx * 0.07, 0.03, -0.09), m["eye_black"])
	tail.position = Vector3(0, 0.04, 0.20)
	_sph(tail, "CottonTail", Vector3(0.10, 0.10, 0.10), Vector3.ZERO, m["fur_cream"])
	_add_quad_legs(body, legs, 0.08, 0.10, -0.10, 0.12, 0.04, 0.16, m["fur_rabbit"], -0.04)


static func _build_squirrel(body: Node3D, head: Node3D, tail: Node3D, legs: Array[Node3D], m: Dictionary) -> void:
	body.position.y = 0.15
	_sph(body, "Torso", Vector3(0.17, 0.16, 0.26), Vector3(0, 0.03, 0), m["fur_squirrel"], Vector3(-0.22, 0, 0))
	head.position = Vector3(0, 0.11, -0.12)
	_sph(head, "Head", Vector3(0.14, 0.13, 0.16), Vector3(0, 0, -0.02), m["fur_squirrel"])
	_sph(head, "Snout", Vector3(0.06, 0.05, 0.07), Vector3(0, -0.02, -0.09), m["fur_cream"])
	for sx: float in [-1.0, 1.0]:
		_cyl(head, "Ear" + ("L" if sx < 0 else "R"), 0.004, 0.024, 0.06, Vector3(sx * 0.045, 0.07, 0.01), Vector3.ZERO, m["fur_squirrel"])
		_sph(head, "Eye" + ("L" if sx < 0 else "R"), Vector3(0.024, 0.024, 0.024), Vector3(sx * 0.058, 0.02, -0.065), m["eye_black"])
	tail.position = Vector3(0, 0.06, 0.12)
	_sph(tail, "TailBase", Vector3(0.10, 0.18, 0.12), Vector3(0, 0.09, 0.05), m["fur_squirrel"], Vector3(-0.35, 0, 0))
	_sph(tail, "TailPlume", Vector3(0.13, 0.22, 0.14), Vector3(0, 0.23, 0.02), m["fur_squirrel"], Vector3(0.45, 0, 0))
	_add_quad_legs(body, legs, 0.065, 0.075, -0.08, 0.08, 0.026, 0.12, m["fur_squirrel"], -0.03)


static func _build_hedgehog(body: Node3D, head: Node3D, _tail: Node3D, legs: Array[Node3D], m: Dictionary) -> void:
	body.position.y = 0.13
	_sph(body, "QuillDome", Vector3(0.28, 0.22, 0.34), Vector3(0, 0.05, 0.02), m["fur_hedgehog"])
	for k in range(12):
		var a := float(k) * (TAU / 12.0)
		var ring_r := 0.08 if k % 2 == 0 else 0.11
		_cyl(body, "Quill%d" % k, 0.003, 0.018, 0.09, Vector3(cos(a) * ring_r, 0.14, sin(a) * ring_r + 0.02), Vector3(sin(a) * 0.55 + 0.25, 0, -cos(a) * 0.55), m["bone"])
	head.position = Vector3(0, 0.04, -0.15)
	_cyl(head, "SnoutCone", 0.022, 0.075, 0.12, Vector3(0, 0, -0.05), Vector3(PI * 0.5, 0, 0), m["fur_cream"])
	_sph(head, "Nose", Vector3(0.032, 0.030, 0.032), Vector3(0, 0, -0.115), m["eye_black"])
	for sx: float in [-1.0, 1.0]:
		_sph(head, "Eye" + ("L" if sx < 0 else "R"), Vector3(0.022, 0.022, 0.022), Vector3(sx * 0.045, 0.03, -0.045), m["eye_black"])
	_add_quad_legs(body, legs, 0.09, 0.09, -0.08, 0.08, 0.025, 0.09, m["fur_hedgehog"], -0.02)


static func _build_fox(body: Node3D, head: Node3D, tail: Node3D, legs: Array[Node3D], m: Dictionary) -> void:
	body.position.y = 0.36
	_cyl(body, "Torso", 0.125, 0.135, 0.54, Vector3(0, 0.02, 0), Vector3(PI * 0.5, 0, 0), m["fur_fox"], Vector3(0.95, 1.0, 1.05))
	_sph(body, "ChestRuff", Vector3(0.24, 0.22, 0.22), Vector3(0, -0.01, -0.21), m["fur_cream"])
	head.position = Vector3(0, 0.12, -0.28)
	_sph(head, "Skull", Vector3(0.22, 0.20, 0.24), Vector3(0, 0.02, -0.04), m["fur_fox"])
	_cyl(head, "Muzzle", 0.028, 0.068, 0.16, Vector3(0, -0.02, -0.18), Vector3(PI * 0.5, 0, 0), m["fur_fox"])
	_sph(head, "Nose", Vector3(0.038, 0.034, 0.038), Vector3(0, -0.015, -0.26), m["eye_black"])
	for sx: float in [-1.0, 1.0]:
		_cyl(head, "Ear" + ("L" if sx < 0 else "R"), 0.006, 0.044, 0.12, Vector3(sx * 0.075, 0.14, 0.01), Vector3(0, 0, -sx * 0.18), m["fur_fox"])
		_sph(head, "Eye" + ("L" if sx < 0 else "R"), Vector3(0.03, 0.026, 0.026), Vector3(sx * 0.065, 0.035, -0.115), m["eye_amber"])
	tail.position = Vector3(0, 0.02, 0.28)
	_sph(tail, "FoxTail", Vector3(0.14, 0.14, 0.38), Vector3(0, -0.02, 0.18), m["fur_fox"], Vector3(0.22, 0, 0))
	_sph(tail, "TailTip", Vector3(0.11, 0.11, 0.14), Vector3(0, -0.06, 0.36), m["fur_cream"])
	_add_quad_legs(body, legs, 0.095, 0.095, -0.20, 0.20, 0.036, 0.34, m["fur_fox"], -0.03)


# ==========================================
# 5-8: Medium Creatures
# ==========================================

static func _build_deer(body: Node3D, head: Node3D, tail: Node3D, legs: Array[Node3D], m: Dictionary) -> void:
	body.position.y = 0.72
	_cyl(body, "Torso", 0.19, 0.20, 0.84, Vector3(0, 0.04, 0), Vector3(PI * 0.5, 0, 0), m["fur_deer"], Vector3(0.88, 1.0, 1.08))
	_cyl(body, "Neck", 0.095, 0.135, 0.42, Vector3(0, 0.26, -0.38), Vector3(-0.42, 0, 0), m["fur_deer"])
	head.position = Vector3(0, 0.45, -0.50)
	_sph(head, "Skull", Vector3(0.20, 0.20, 0.28), Vector3(0, 0.0, -0.06), m["fur_deer"])
	_cyl(head, "Snout", 0.042, 0.072, 0.16, Vector3(0, -0.03, -0.20), Vector3(PI * 0.45, 0, 0), m["fur_deer"])
	for sx: float in [-1.0, 1.0]:
		_sph(head, "Ear" + ("L" if sx < 0 else "R"), Vector3(0.055, 0.13, 0.08), Vector3(sx * 0.10, 0.11, 0.04), m["fur_deer"], Vector3(0.2, 0, -sx * 0.65))
		_cyl(head, "AntlerMain" + ("L" if sx < 0 else "R"), 0.012, 0.022, 0.34, Vector3(sx * 0.09, 0.22, 0.02), Vector3(0.18, 0, -sx * 0.36), m["bone"])
		_cyl(head, "AntlerFork" + ("L" if sx < 0 else "R"), 0.008, 0.015, 0.18, Vector3(sx * 0.15, 0.29, -0.03), Vector3(-0.35, 0, -sx * 0.15), m["bone"])
		_sph(head, "Eye" + ("L" if sx < 0 else "R"), Vector3(0.034, 0.030, 0.030), Vector3(sx * 0.082, 0.02, -0.09), m["eye_black"])
	tail.position = Vector3(0, 0.08, 0.42)
	_sph(tail, "Tail", Vector3(0.10, 0.14, 0.10), Vector3(0, 0.02, 0.04), m["fur_cream"])
	_add_quad_legs(body, legs, 0.13, 0.13, -0.32, 0.32, 0.040, 0.70, m["fur_deer"], -0.02)


static func _build_boar(body: Node3D, head: Node3D, tail: Node3D, legs: Array[Node3D], m: Dictionary) -> void:
	body.position.y = 0.42
	_cyl(body, "Torso", 0.26, 0.22, 0.78, Vector3(0, 0.05, 0), Vector3(PI * 0.5, 0, 0), m["fur_boar"], Vector3(1.0, 1.0, 1.12))
	_box(body, "BristleCrest", Vector3(0.06, 0.12, 0.52), Vector3(0, 0.29, -0.04), Vector3.ZERO, m["fur_boar"])
	head.position = Vector3(0, 0.04, -0.40)
	_sph(head, "Head", Vector3(0.32, 0.30, 0.34), Vector3(0, 0, -0.06), m["fur_boar"])
	_cyl(head, "Snout", 0.075, 0.105, 0.16, Vector3(0, -0.04, -0.22), Vector3(PI * 0.5, 0, 0), m["pink_nose"])
	for sx: float in [-1.0, 1.0]:
		_cyl(head, "Tusk" + ("L" if sx < 0 else "R"), 0.008, 0.024, 0.18, Vector3(sx * 0.095, -0.01, -0.20), Vector3(-0.35, 0, -sx * 0.45), m["bone"])
		_sph(head, "Ear" + ("L" if sx < 0 else "R"), Vector3(0.06, 0.10, 0.08), Vector3(sx * 0.13, 0.12, 0.02), m["fur_boar"])
		_sph(head, "Eye" + ("L" if sx < 0 else "R"), Vector3(0.032, 0.030, 0.030), Vector3(sx * 0.11, 0.05, -0.14), m["eye_red"])
	tail.position = Vector3(0, 0.08, 0.38)
	_cyl(tail, "Tail", 0.012, 0.018, 0.20, Vector3(0, -0.05, 0.06), Vector3(0.75, 0, 0), m["fur_boar"])
	_add_quad_legs(body, legs, 0.16, 0.16, -0.26, 0.26, 0.055, 0.40, m["fur_boar"], -0.02)


static func _build_canine(body: Node3D, head: Node3D, tail: Node3D, legs: Array[Node3D], m: Dictionary, coat_mat: Material, s: float, ice_shards: bool, bone_ridges: bool) -> void:
	body.position.y = 0.56 * s
	_cyl(body, "Torso", 0.21 * s, 0.17 * s, 0.78 * s, Vector3(0, 0.04 * s, 0), Vector3(PI * 0.5, 0, 0), coat_mat, Vector3(0.95, 1.0, 1.12))
	_sph(body, "HackleRuff", Vector3(0.42 * s, 0.38 * s, 0.34 * s), Vector3(0, 0.08 * s, -0.24 * s), coat_mat)
	if ice_shards:
		for k in range(4):
			_cyl(body, "IceShard%d" % k, 0.008 * s, 0.045 * s, 0.26 * s, Vector3(0, (0.24 - k * 0.02) * s, (-0.18 + k * 0.16) * s), Vector3(0.45, 0, 0), m["spirit_horn"])
	if bone_ridges:
		for sx: float in [-1.0, 1.0]:
			_box(body, "ShoulderPlate" + ("L" if sx < 0 else "R"), Vector3(0.08 * s, 0.22 * s, 0.26 * s), Vector3(sx * 0.20 * s, 0.12 * s, -0.22 * s), Vector3(0, 0, -sx * 0.3), m["bone"])

	head.position = Vector3(0, 0.18 * s, -0.40 * s)
	_sph(head, "Skull", Vector3(0.28 * s, 0.26 * s, 0.30 * s), Vector3(0, 0.02 * s, -0.05 * s), coat_mat)
	_cyl(head, "Muzzle", 0.045 * s, 0.085 * s, 0.20 * s, Vector3(0, -0.02 * s, -0.22 * s), Vector3(PI * 0.5, 0, 0), coat_mat)
	_sph(head, "Nose", Vector3(0.045 * s, 0.04 * s, 0.045 * s), Vector3(0, 0.0, -0.32 * s), m["eye_black"])
	var eye_mat: Material = m["eye_frost"] if ice_shards else m["eye_amber"]
	for sx: float in [-1.0, 1.0]:
		_cyl(head, "Ear" + ("L" if sx < 0 else "R"), 0.008 * s, 0.048 * s, 0.14 * s, Vector3(sx * 0.095 * s, 0.16 * s, 0.02 * s), Vector3(0, 0, -sx * 0.16), coat_mat)
		_sph(head, "Eye" + ("L" if sx < 0 else "R"), Vector3(0.036 * s, 0.030 * s, 0.030 * s), Vector3(sx * 0.082 * s, 0.045 * s, -0.145 * s), eye_mat)

	tail.position = Vector3(0, 0.06 * s, 0.38 * s)
	_sph(tail, "WolfTail", Vector3(0.14 * s, 0.14 * s, 0.42 * s), Vector3(0, -0.08 * s, 0.18 * s), coat_mat, Vector3(0.45, 0, 0))
	_add_quad_legs(body, legs, 0.13 * s, 0.13 * s, -0.28 * s, 0.28 * s, 0.052 * s, 0.54 * s, coat_mat, -0.02 * s)


static func _build_goat(body: Node3D, head: Node3D, tail: Node3D, legs: Array[Node3D], m: Dictionary) -> void:
	body.position.y = 0.54
	_cyl(body, "Torso", 0.18, 0.18, 0.72, Vector3(0, 0.04, 0), Vector3(PI * 0.5, 0, 0), m["fur_goat"], Vector3(0.90, 1.0, 1.08))
	_cyl(body, "Neck", 0.09, 0.125, 0.32, Vector3(0, 0.20, -0.32), Vector3(-0.35, 0, 0), m["fur_goat"])
	head.position = Vector3(0, 0.34, -0.44)
	_sph(head, "Skull", Vector3(0.21, 0.21, 0.26), Vector3(0, 0, -0.05), m["fur_goat"])
	_cyl(head, "Snout", 0.045, 0.072, 0.14, Vector3(0, -0.03, -0.18), Vector3(PI * 0.5, 0, 0), m["fur_goat"])
	_cyl(head, "GoateeBeard", 0.042, 0.008, 0.14, Vector3(0, -0.11, -0.16), Vector3(0.15, 0, 0), m["fur_cream"])
	for sx: float in [-1.0, 1.0]:
		_cyl(head, "HornA" + ("L" if sx < 0 else "R"), 0.024, 0.036, 0.24, Vector3(sx * 0.07, 0.16, 0.02), Vector3(0.55, 0, -sx * 0.22), m["dark_horn"])
		_cyl(head, "HornB" + ("L" if sx < 0 else "R"), 0.010, 0.024, 0.20, Vector3(sx * 0.11, 0.22, 0.16), Vector3(1.15, 0, -sx * 0.28), m["dark_horn"])
		_sph(head, "Eye" + ("L" if sx < 0 else "R"), Vector3(0.032, 0.026, 0.026), Vector3(sx * 0.078, 0.03, -0.10), m["eye_amber"])
	tail.position = Vector3(0, 0.10, 0.36)
	_sph(tail, "Tail", Vector3(0.08, 0.12, 0.08), Vector3(0, 0.04, 0.04), m["fur_goat"])
	_add_quad_legs(body, legs, 0.12, 0.12, -0.24, 0.24, 0.044, 0.52, m["fur_goat"], -0.02)


# ==========================================
# 9-12: Large Creatures
# ==========================================

static func _build_bear(body: Node3D, head: Node3D, tail: Node3D, legs: Array[Node3D], m: Dictionary) -> void:
	body.position.y = 0.72
	_sph(body, "Torso", Vector3(0.76, 0.72, 1.24), Vector3(0, 0.08, 0.02), m["fur_bear"])
	_sph(body, "ShoulderHump", Vector3(0.68, 0.66, 0.56), Vector3(0, 0.20, -0.34), m["fur_bear"])
	head.position = Vector3(0, 0.22, -0.62)
	_sph(head, "Skull", Vector3(0.44, 0.40, 0.44), Vector3(0, 0.02, -0.08), m["fur_bear"])
	_cyl(head, "Muzzle", 0.085, 0.125, 0.22, Vector3(0, -0.04, -0.26), Vector3(PI * 0.5, 0, 0), m["fur_elk"])
	for sx: float in [-1.0, 1.0]:
		_sph(head, "Ear" + ("L" if sx < 0 else "R"), Vector3(0.11, 0.11, 0.06), Vector3(sx * 0.16, 0.18, 0.02), m["fur_bear"])
		_sph(head, "Eye" + ("L" if sx < 0 else "R"), Vector3(0.042, 0.042, 0.042), Vector3(sx * 0.11, 0.06, -0.22), m["eye_red"])
	tail.position = Vector3(0, 0.10, 0.62)
	_sph(tail, "StubTail", Vector3(0.14, 0.14, 0.14), Vector3.ZERO, m["fur_bear"])
	_add_quad_legs(body, legs, 0.25, 0.25, -0.38, 0.38, 0.105, 0.70, m["fur_bear"], -0.04)


static func _build_elk(body: Node3D, head: Node3D, tail: Node3D, legs: Array[Node3D], m: Dictionary) -> void:
	body.position.y = 0.94
	_cyl(body, "Torso", 0.29, 0.27, 1.15, Vector3(0, 0.06, 0), Vector3(PI * 0.5, 0, 0), m["fur_elk"], Vector3(0.90, 1.0, 1.10))
	_sph(body, "ChestMane", Vector3(0.54, 0.56, 0.46), Vector3(0, 0.10, -0.44), m["fur_boar"])
	_cyl(body, "Neck", 0.14, 0.20, 0.52, Vector3(0, 0.34, -0.52), Vector3(-0.38, 0, 0), m["fur_boar"])
	head.position = Vector3(0, 0.56, -0.68)
	_sph(head, "Skull", Vector3(0.28, 0.26, 0.38), Vector3(0, 0, -0.08), m["fur_elk"])
	for sx: float in [-1.0, 1.0]:
		_cyl(head, "Beam" + ("L" if sx < 0 else "R"), 0.020, 0.034, 0.68, Vector3(sx * 0.24, 0.28, 0.08), Vector3(0.45, 0, -sx * 0.55), m["bone"])
		_cyl(head, "TineA" + ("L" if sx < 0 else "R"), 0.012, 0.022, 0.28, Vector3(sx * 0.22, 0.26, -0.10), Vector3(-0.45, 0, -sx * 0.25), m["bone"])
		_cyl(head, "TineB" + ("L" if sx < 0 else "R"), 0.012, 0.020, 0.30, Vector3(sx * 0.40, 0.46, 0.14), Vector3(0.15, 0, -sx * 0.18), m["bone"])
		_sph(head, "Eye" + ("L" if sx < 0 else "R"), Vector3(0.04, 0.04, 0.04), Vector3(sx * 0.11, 0.03, -0.14), m["eye_amber"])
	tail.position = Vector3(0, 0.10, 0.56)
	_sph(tail, "Tail", Vector3(0.14, 0.18, 0.14), Vector3.ZERO, m["fur_cream"])
	_add_quad_legs(body, legs, 0.18, 0.18, -0.44, 0.42, 0.056, 0.90, m["fur_elk"], -0.02)


static func _build_troll(body: Node3D, head: Node3D, _tail: Node3D, legs: Array[Node3D], m: Dictionary) -> void:
	# Upright hunched muscular Cave Troll with underbite tusks & jagged warclub
	body.position.y = 0.96
	_cyl(body, "Torso", 0.36, 0.24, 0.78, Vector3(0, 0.28, 0), Vector3(0.18, 0, 0), m["skin_troll"], Vector3(1.12, 1.0, 0.78))
	_sph(body, "Belly", Vector3(0.56, 0.44, 0.46), Vector3(0, 0.05, -0.04), m["skin_troll"])
	head.position = Vector3(0, 0.68, -0.16)
	_sph(head, "Skull", Vector3(0.36, 0.34, 0.36), Vector3(0, 0.06, -0.02), m["skin_troll"])
	_box(head, "BrowRidge", Vector3(0.32, 0.09, 0.14), Vector3(0, 0.14, -0.16), Vector3.ZERO, m["skin_troll"])
	_box(head, "UnderbiteJaw", Vector3(0.28, 0.11, 0.18), Vector3(0, -0.06, -0.12), Vector3.ZERO, m["skin_troll"])
	for sx: float in [-1.0, 1.0]:
		_cyl(head, "TrollTusk" + ("L" if sx < 0 else "R"), 0.008, 0.022, 0.10, Vector3(sx * 0.09, 0.01, -0.20), Vector3(-0.2, 0, 0), m["bone"])
		_sph(head, "Eye" + ("L" if sx < 0 else "R"), Vector3(0.042, 0.036, 0.036), Vector3(sx * 0.08, 0.08, -0.18), m["eye_red"])

	for sx: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "Arm" + ("L" if sx < 0 else "R")
		arm.position = Vector3(sx * 0.44, 0.56, -0.04)
		body.add_child(arm)
		_cyl(arm, "ArmCyl", 0.12, 0.14, 0.68, Vector3(0, -0.32, -0.06), Vector3(0.18, 0, 0), m["skin_troll"])
		if sx > 0:
			_cyl(arm, "Club", 0.11, 0.045, 0.85, Vector3(0.04, -0.62, -0.36), Vector3(-1.25, 0, 0), m["dark_horn"])
		var leg := Node3D.new()
		leg.name = "Leg" + ("L" if sx < 0 else "R")
		leg.position = Vector3(sx * 0.22, -0.08, 0)
		body.add_child(leg)
		_cyl(leg, "LegCyl", 0.13, 0.14, 0.86, Vector3(0, -0.42, 0), Vector3.ZERO, m["skin_troll"])
		legs.append(leg)


static func _build_crocodile(body: Node3D, head: Node3D, tail: Node3D, legs: Array[Node3D], m: Dictionary) -> void:
	body.position.y = 0.24
	_cyl(body, "Torso", 0.22, 0.24, 1.05, Vector3(0, 0, 0), Vector3(PI * 0.5, 0, 0), m["scale_croc"], Vector3(1.25, 1.0, 0.55))
	for i in range(6):
		_box(body, "Scute%d" % i, Vector3(0.14, 0.07, 0.12), Vector3(0, 0.15, -0.35 + i * 0.15), Vector3.ZERO, m["dark_horn"])
	head.position = Vector3(0, 0.02, -0.54)
	_box(head, "UpperJaw", Vector3(0.28, 0.11, 0.56), Vector3(0, 0.03, -0.26), Vector3.ZERO, m["scale_croc"])
	_box(head, "LowerJaw", Vector3(0.24, 0.07, 0.52), Vector3(0, -0.05, -0.24), Vector3.ZERO, m["bone"])
	for sx: float in [-1.0, 1.0]:
		_sph(head, "Eye" + ("L" if sx < 0 else "R"), Vector3(0.045, 0.045, 0.045), Vector3(sx * 0.10, 0.10, -0.06), m["eye_amber"])
	tail.position = Vector3(0, 0, 0.54)
	_cyl(tail, "TailSeg", 0.03, 0.16, 0.92, Vector3(0, -0.02, 0.44), Vector3(PI * 0.5, 0, 0), m["scale_croc"], Vector3(1.1, 1.0, 0.55))
	_add_quad_legs(body, legs, 0.24, 0.26, -0.34, 0.34, 0.062, 0.26, m["scale_croc"], 0.02)


# ==========================================
# 13-16: Predators & Special Creatures
# ==========================================

static func _build_eagle(body: Node3D, head: Node3D, tail: Node3D, legs: Array[Node3D], wings: Array[Node3D], m: Dictionary) -> void:
	body.position.y = 0.72
	_sph(body, "Torso", Vector3(0.36, 0.42, 0.62), Vector3(0, 0.05, 0), m["feather_eagle"], Vector3(-0.38, 0, 0))
	head.position = Vector3(0, 0.28, -0.28)
	_sph(head, "Head", Vector3(0.22, 0.22, 0.26), Vector3(0, 0, -0.04), m["fur_cream"])
	_cyl(head, "Beak", 0.012, 0.055, 0.16, Vector3(0, -0.02, -0.18), Vector3(PI * 0.55, 0, 0), m["gold_beak"])
	for sx: float in [-1.0, 1.0]:
		_sph(head, "Eye" + ("L" if sx < 0 else "R"), Vector3(0.038, 0.036, 0.036), Vector3(sx * 0.08, 0.04, -0.11), m["eye_amber"])
		var wing := Node3D.new()
		wing.name = "Wing" + ("L" if sx < 0 else "R")
		wing.position = Vector3(sx * 0.18, 0.14, -0.04)
		body.add_child(wing)
		_box(wing, "WingInner", Vector3(0.68, 0.045, 0.34), Vector3(sx * 0.34, 0, 0.04), Vector3(0, -sx * 0.18, sx * 0.08), m["feather_eagle"])
		_box(wing, "WingOuter", Vector3(0.56, 0.032, 0.24), Vector3(sx * 0.90, 0.02, 0.10), Vector3(0, -sx * 0.32, sx * 0.04), m["dark_horn"])
		wings.append(wing)
		var leg := Node3D.new()
		leg.name = "Talon" + ("L" if sx < 0 else "R")
		leg.position = Vector3(sx * 0.11, -0.12, 0.06)
		body.add_child(leg)
		_cyl(leg, "LegCyl", 0.035, 0.028, 0.32, Vector3(0, -0.16, 0), Vector3.ZERO, m["gold_beak"])
		legs.append(leg)
	tail.position = Vector3(0, -0.04, 0.30)
	_box(tail, "TailFan", Vector3(0.38, 0.035, 0.34), Vector3(0, 0, 0.16), Vector3(0.25, 0, 0), m["feather_eagle"])


static func _build_spider(body: Node3D, head: Node3D, _tail: Node3D, legs: Array[Node3D], m: Dictionary) -> void:
	body.position.y = 0.42
	_sph(body, "Cephalothorax", Vector3(0.42, 0.30, 0.46), Vector3(0, 0.02, -0.18), m["chitin_spider"])
	_sph(body, "Abdomen", Vector3(0.62, 0.50, 0.72), Vector3(0, 0.12, 0.36), m["chitin_spider"])
	_box(body, "CrimsonMark", Vector3(0.18, 0.04, 0.36), Vector3(0, 0.36, 0.36), Vector3.ZERO, m["crimson_mark"])
	head.position = Vector3(0, 0.02, -0.40)
	for sx: float in [-1.0, 1.0]:
		_cyl(head, "Fang" + ("L" if sx < 0 else "R"), 0.008, 0.028, 0.14, Vector3(sx * 0.07, -0.08, -0.06), Vector3(0.4, 0, -sx * 0.2), m["venom_glow"])
		_sph(head, "EyeMain" + ("L" if sx < 0 else "R"), Vector3(0.052, 0.052, 0.052), Vector3(sx * 0.075, 0.04, -0.06), m["eye_red"])
		_sph(head, "EyeSide" + ("L" if sx < 0 else "R"), Vector3(0.032, 0.032, 0.032), Vector3(sx * 0.13, 0.05, -0.02), m["eye_red"])
		for k in range(4):
			var leg := Node3D.new()
			leg.name = "SpLeg_%s_%d" % ["L" if sx < 0 else "R", k]
			var z_off := -0.32 + float(k) * 0.16
			leg.position = Vector3(sx * 0.18, 0.02, z_off)
			body.add_child(leg)
			_cyl(leg, "Femur", 0.030, 0.036, 0.44, Vector3(sx * 0.19, 0.14, 0), Vector3(0, 0, -sx * 1.1), m["chitin_spider"])
			_cyl(leg, "Tibia", 0.012, 0.028, 0.56, Vector3(sx * 0.42, -0.10, 0), Vector3(0, 0, -sx * 0.25), m["chitin_spider"])
			legs.append(leg)


static func _build_serpent(body: Node3D, head: Node3D, tail: Node3D, _legs: Array[Node3D], m: Dictionary) -> void:
	body.position.y = 0.14
	# S-curved segmented coils + upright hooded cobra neck
	var pts := [
		Vector3(0.0, 0.02, 0.08),
		Vector3(0.18, 0.02, 0.26),
		Vector3(-0.04, 0.02, 0.48),
		Vector3(-0.22, 0.02, 0.68),
		Vector3(0.0, 0.02, 0.88)
	]
	for i in range(pts.size()):
		_sph(body, "Coil%d" % i, Vector3(0.20, 0.16, 0.28), pts[i], m["scale_serpent"])
	_cyl(body, "NeckStalk", 0.08, 0.11, 0.54, Vector3(0, 0.28, -0.12), Vector3(-0.22, 0, 0), m["scale_serpent"])
	_box(body, "CobraHood", Vector3(0.34, 0.28, 0.06), Vector3(0, 0.42, -0.16), Vector3(-0.18, 0, 0), m["scale_serpent"])
	_box(body, "HoodPattern", Vector3(0.22, 0.16, 0.07), Vector3(0, 0.42, -0.16), Vector3(-0.18, 0, 0), m["venom_glow"])
	head.position = Vector3(0, 0.56, -0.22)
	_sph(head, "Head", Vector3(0.22, 0.15, 0.28), Vector3(0, 0, -0.08), m["scale_serpent"])
	for sx: float in [-1.0, 1.0]:
		_cyl(head, "Fang" + ("L" if sx < 0 else "R"), 0.004, 0.014, 0.09, Vector3(sx * 0.045, -0.07, -0.18), Vector3.ZERO, m["bone"])
		_sph(head, "Eye" + ("L" if sx < 0 else "R"), Vector3(0.036, 0.032, 0.032), Vector3(sx * 0.08, 0.03, -0.12), m["venom_glow"])
	tail.position = Vector3(0, 0.02, 0.96)
	_cyl(tail, "TailTip", 0.012, 0.065, 0.36, Vector3(0, 0, 0.16), Vector3(PI * 0.5, 0, 0), m["scale_serpent"])


# ==========================================
# 17-20: Rare & Legendary Creatures
# ==========================================

static func _build_rhino(body: Node3D, head: Node3D, tail: Node3D, legs: Array[Node3D], m: Dictionary) -> void:
	body.position.y = 0.78
	_cyl(body, "Torso", 0.38, 0.36, 1.28, Vector3(0, 0.08, 0), Vector3(PI * 0.5, 0, 0), m["armor_rhino"], Vector3(1.05, 1.0, 1.08))
	_box(body, "ArmorPlateMid", Vector3(0.84, 0.54, 0.52), Vector3(0, 0.14, 0.0), Vector3.ZERO, m["armor_rhino"])
	_box(body, "ArmorShoulder", Vector3(0.86, 0.56, 0.40), Vector3(0, 0.16, -0.44), Vector3(0.12, 0, 0), m["armor_rhino"])
	head.position = Vector3(0, 0.08, -0.68)
	_box(head, "Skull", Vector3(0.42, 0.38, 0.52), Vector3(0, 0.0, -0.16), Vector3(0.14, 0, 0), m["armor_rhino"])
	_cyl(head, "FrontHorn", 0.016, 0.085, 0.42, Vector3(0, 0.18, -0.38), Vector3(-0.35, 0, 0), m["bone"])
	_cyl(head, "RearHorn", 0.012, 0.055, 0.22, Vector3(0, 0.20, -0.22), Vector3(-0.18, 0, 0), m["bone"])
	for sx: float in [-1.0, 1.0]:
		_sph(head, "Eye" + ("L" if sx < 0 else "R"), Vector3(0.045, 0.045, 0.045), Vector3(sx * 0.19, 0.06, -0.18), m["eye_red"])
	tail.position = Vector3(0, 0.10, 0.64)
	_cyl(tail, "Tail", 0.02, 0.032, 0.38, Vector3(0, -0.12, 0.12), Vector3(0.55, 0, 0), m["armor_rhino"])
	_add_quad_legs(body, legs, 0.28, 0.28, -0.44, 0.44, 0.12, 0.76, m["armor_rhino"], -0.02)


static func _build_spirit_stag(body: Node3D, head: Node3D, tail: Node3D, legs: Array[Node3D], m: Dictionary) -> void:
	body.position.y = 0.98
	_cyl(body, "Torso", 0.24, 0.21, 1.08, Vector3(0, 0.05, 0), Vector3(PI * 0.5, 0, 0), m["spirit_body"], Vector3(0.88, 1.0, 1.12))
	_sph(body, "SpiritCore", Vector3(0.32, 0.32, 0.32), Vector3(0, 0.08, -0.32), m["spirit_horn"])
	_cyl(body, "Neck", 0.11, 0.16, 0.54, Vector3(0, 0.34, -0.48), Vector3(-0.42, 0, 0), m["spirit_body"])
	head.position = Vector3(0, 0.58, -0.64)
	_sph(head, "Skull", Vector3(0.24, 0.24, 0.34), Vector3(0, 0, -0.06), m["spirit_body"])
	for sx: float in [-1.0, 1.0]:
		_cyl(head, "Beam" + ("L" if sx < 0 else "R"), 0.015, 0.028, 0.82, Vector3(sx * 0.26, 0.34, 0.06), Vector3(0.35, 0, -sx * 0.55), m["spirit_horn"])
		_cyl(head, "Crown" + ("L" if sx < 0 else "R"), 0.010, 0.020, 0.42, Vector3(sx * 0.42, 0.56, 0.08), Vector3(-0.25, 0, -sx * 0.12), m["spirit_horn"])
		_sph(head, "Eye" + ("L" if sx < 0 else "R"), Vector3(0.045, 0.045, 0.045), Vector3(sx * 0.095, 0.03, -0.14), m["spirit_horn"])
	tail.position = Vector3(0, 0.10, 0.52)
	_sph(tail, "Tail", Vector3(0.14, 0.24, 0.16), Vector3(0, 0.06, 0.08), m["spirit_horn"])
	_add_quad_legs(body, legs, 0.15, 0.15, -0.40, 0.40, 0.048, 0.94, m["spirit_body"], -0.02)


static func _build_wyvern(body: Node3D, head: Node3D, tail: Node3D, legs: Array[Node3D], wings: Array[Node3D], m: Dictionary) -> void:
	body.position.y = 1.08
	_cyl(body, "Torso", 0.36, 0.30, 1.24, Vector3(0, 0.12, 0), Vector3(1.18, 0, 0), m["scale_wyvern"], Vector3(0.95, 1.0, 1.08))
	_sph(body, "EmberChest", Vector3(0.46, 0.42, 0.44), Vector3(0, 0.26, -0.32), m["wyvern_ember"])
	_cyl(body, "Neck", 0.15, 0.21, 0.72, Vector3(0, 0.54, -0.58), Vector3(-0.46, 0, 0), m["scale_wyvern"])
	head.position = Vector3(0, 0.86, -0.86)
	_box(head, "DragonSkull", Vector3(0.36, 0.28, 0.54), Vector3(0, 0.0, -0.14), Vector3.ZERO, m["scale_wyvern"])
	_box(head, "DragonJaw", Vector3(0.30, 0.12, 0.48), Vector3(0, -0.12, -0.16), Vector3(0.14, 0, 0), m["dark_horn"])
	for sx: float in [-1.0, 1.0]:
		_cyl(head, "Horn" + ("L" if sx < 0 else "R"), 0.010, 0.042, 0.44, Vector3(sx * 0.16, 0.18, 0.12), Vector3(1.05, 0, -sx * 0.32), m["dark_horn"])
		_sph(head, "Eye" + ("L" if sx < 0 else "R"), Vector3(0.055, 0.048, 0.048), Vector3(sx * 0.15, 0.06, -0.22), m["wyvern_ember"])
		# Articulated Wyvern Bat Wings
		var wing := Node3D.new()
		wing.name = "WyvernWing" + ("L" if sx < 0 else "R")
		wing.position = Vector3(sx * 0.28, 0.36, -0.22)
		body.add_child(wing)
		_cyl(wing, "WingArm", 0.042, 0.058, 1.05, Vector3(sx * 0.48, 0.26, 0.05), Vector3(0, 0, -sx * 1.12), m["scale_wyvern"])
		_box(wing, "WingMembraneIn", Vector3(0.95, 0.035, 0.62), Vector3(sx * 0.52, 0.12, 0.28), Vector3(0.1, -sx * 0.18, sx * 0.32), m["crimson_mark"])
		_box(wing, "WingMembraneOut", Vector3(0.92, 0.03, 0.54), Vector3(sx * 1.32, 0.34, 0.36), Vector3(0.12, -sx * 0.35, -sx * 0.18), m["scale_wyvern"])
		wings.append(wing)
		# Muscular hind legs
		var leg := Node3D.new()
		leg.name = "WyvernLeg" + ("L" if sx < 0 else "R")
		leg.position = Vector3(sx * 0.26, -0.10, 0.22)
		body.add_child(leg)
		_cyl(leg, "LegCyl", 0.11, 0.085, 0.94, Vector3(0, -0.45, 0), Vector3.ZERO, m["scale_wyvern"])
		legs.append(leg)
	tail.position = Vector3(0, -0.14, 0.56)
	_cyl(tail, "TailMain", 0.035, 0.16, 1.35, Vector3(0, -0.06, 0.64), Vector3(1.42, 0, 0), m["scale_wyvern"])
	_cyl(tail, "TailSpike", 0.005, 0.09, 0.30, Vector3(0, -0.18, 1.35), Vector3(1.42, 0, 0), m["wyvern_ember"])


# ==========================================
# Town-Only Peaceful Critters (Chickens & Mice)
# ==========================================

static func _build_chicken(body: Node3D, head: Node3D, tail: Node3D, legs: Array[Node3D], wings: Array[Node3D], m: Dictionary) -> void:
	body.position.y = 0.18
	_sph(body, "PlumpBody", Vector3(0.22, 0.20, 0.28), Vector3(0, 0.03, 0), m["chicken_white"])
	head.position = Vector3(0, 0.14, -0.11)
	_sph(head, "Head", Vector3(0.11, 0.11, 0.12), Vector3(0, 0, -0.02), m["chicken_white"])
	_cyl(head, "Beak", 0.004, 0.022, 0.06, Vector3(0, -0.01, -0.08), Vector3(PI * 0.5, 0, 0), m["gold_beak"])
	_box(head, "Comb", Vector3(0.022, 0.05, 0.07), Vector3(0, 0.065, -0.02), Vector3.ZERO, m["red_comb"])
	_sph(head, "Wattle", Vector3(0.03, 0.04, 0.03), Vector3(0, -0.045, -0.05), m["red_comb"])
	for sx: float in [-1.0, 1.0]:
		_sph(head, "Eye" + ("L" if sx < 0 else "R"), Vector3(0.02, 0.02, 0.02), Vector3(sx * 0.045, 0.02, -0.045), m["eye_black"])
		var w := Node3D.new()
		w.position = Vector3(sx * 0.11, 0.04, 0)
		body.add_child(w)
		_sph(w, "Wing", Vector3(0.04, 0.10, 0.16), Vector3(0, 0, 0.02), m["chicken_white"])
		wings.append(w)
		var l := Node3D.new()
		l.position = Vector3(sx * 0.05, -0.06, 0)
		body.add_child(l)
		_cyl(l, "Leg", 0.014, 0.014, 0.12, Vector3(0, -0.06, 0), Vector3.ZERO, m["gold_beak"])
		legs.append(l)
	tail.position = Vector3(0, 0.08, 0.14)
	_box(tail, "TailFeathers", Vector3(0.06, 0.12, 0.08), Vector3(0, 0.04, 0.03), Vector3(-0.35, 0, 0), m["chicken_white"])


static func _build_mouse(body: Node3D, head: Node3D, tail: Node3D, legs: Array[Node3D], m: Dictionary) -> void:
	body.position.y = 0.065
	_sph(body, "Body", Vector3(0.11, 0.09, 0.17), Vector3(0, 0, 0), m["mouse_grey"])
	head.position = Vector3(0, 0.01, -0.08)
	_cyl(head, "NoseCone", 0.010, 0.042, 0.09, Vector3(0, 0, -0.04), Vector3(PI * 0.5, 0, 0), m["mouse_grey"])
	_sph(head, "Nose", Vector3(0.02, 0.02, 0.02), Vector3(0, 0, -0.085), m["pink_nose"])
	for sx: float in [-1.0, 1.0]:
		_sph(head, "Ear" + ("L" if sx < 0 else "R"), Vector3(0.05, 0.05, 0.018), Vector3(sx * 0.038, 0.04, 0.01), m["pink_nose"])
		_sph(head, "Eye" + ("L" if sx < 0 else "R"), Vector3(0.016, 0.016, 0.016), Vector3(sx * 0.025, 0.015, -0.04), m["eye_black"])
	tail.position = Vector3(0, 0, 0.09)
	_cyl(tail, "MouseTail", 0.005, 0.010, 0.16, Vector3(0, -0.01, 0.08), Vector3(PI * 0.45, 0, 0), m["pink_nose"])
	_add_quad_legs(body, legs, 0.04, 0.04, -0.04, 0.04, 0.014, 0.06, m["mouse_grey"], -0.02)


# ==========================================
# Shared Geometry Helpers
# ==========================================

static func _add_quad_legs(body: Node3D, legs: Array[Node3D], w_front: float, w_back: float, z_front: float, z_back: float, rad: float, h: float, mat: Material, hip_y: float) -> void:
	var slots := [
		{"name": "LegFL", "x": -w_front, "z": z_front},
		{"name": "LegFR", "x": w_front, "z": z_front},
		{"name": "LegBL", "x": -w_back, "z": z_back},
		{"name": "LegBR", "x": w_back, "z": z_back}
	]
	for sl in slots:
		var leg := Node3D.new()
		leg.name = sl["name"]
		leg.position = Vector3(sl["x"], hip_y, sl["z"])
		body.add_child(leg)
		_cyl(leg, "Cyl", rad, rad * 0.78, h, Vector3(0, -h * 0.5, 0), Vector3.ZERO, mat)
		legs.append(leg)


static func _sph(parent: Node3D, n: String, dims: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var sph := SphereMesh.new()
	sph.radius = 0.5
	sph.height = 1.0
	sph.radial_segments = 8
	sph.rings = 5
	sph.material = mat
	mi.mesh = sph
	mi.scale = dims
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func _cyl(parent: Node3D, n: String, top_r: float, bot_r: float, h: float, pos: Vector3, rot: Vector3, mat: Material, sc: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var c := CylinderMesh.new()
	c.top_radius = top_r
	c.bottom_radius = bot_r
	c.height = h
	c.radial_segments = 8
	c.material = mat
	mi.mesh = c
	mi.scale = sc
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func _box(parent: Node3D, n: String, dims: Vector3, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var b := BoxMesh.new()
	b.size = dims
	b.material = mat
	mi.mesh = b
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi
