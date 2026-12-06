class_name ZombieWastelandEnemy
extends CharacterBody3D

## Procedural 3D Wasteland Zombie / Mutant Archetypes for Zombie Mode.
## Supports sniper headshots, SwordStrike melee combat, shock stun, and barricade siege AI.

signal zombie_killed(zombie: ZombieWastelandEnemy, was_headshot: bool, score_val: int, gold_val: int)
signal barricade_attacked(damage: int)

const ARCHETYPES := {
	"shambler": {
		"label": "Wasteland Shambler",
		"hp": 65,
		"speed": 2.45,
		"dmg": 7,
		"score": 100,
		"gold": 4,
		"scale": 1.0,
		"coat": Color(0.28, 0.32, 0.22),
		"skin": Color(0.52, 0.58, 0.48),
		"eye": Color(0.45, 1.0, 0.50),
		"armor": Color(0.22, 0.20, 0.16)
	},
	"sprinter": {
		"label": "Feral Sprinter",
		"hp": 50,
		"speed": 4.95,
		"dmg": 9,
		"score": 150,
		"gold": 6,
		"scale": 0.94,
		"coat": Color(0.32, 0.14, 0.14),
		"skin": Color(0.48, 0.45, 0.44),
		"eye": Color(1.0, 0.22, 0.18),
		"armor": Color(0.38, 0.10, 0.10)
	},
	"brute": {
		"label": "Hazmat Juggernaut",
		"hp": 185,
		"speed": 1.85,
		"dmg": 15,
		"score": 250,
		"gold": 10,
		"scale": 1.24,
		"coat": Color(0.68, 0.52, 0.14),
		"skin": Color(0.44, 0.48, 0.40),
		"eye": Color(1.0, 0.72, 0.18),
		"armor": Color(0.18, 0.19, 0.22)
	},
	"colossus": {
		"label": "Mutant Colossus",
		"hp": 420,
		"speed": 1.55,
		"dmg": 24,
		"score": 600,
		"gold": 25,
		"scale": 1.62,
		"coat": Color(0.22, 0.24, 0.20),
		"skin": Color(0.36, 0.44, 0.34),
		"eye": Color(0.35, 1.0, 0.62),
		"armor": Color(0.30, 0.12, 0.12)
	}
}

var archetype: String = "shambler"
var max_hp: int = 65
var current_hp: int = 65
var move_speed: float = 2.45
var attack_damage: int = 7
var score_reward: int = 100
var gold_reward: int = 4
var is_dead: bool = false

var target_player: Node3D = null
var barricade_z: float = 10.6

var _shock_timer: float = 0.0
var _attack_cd: float = 0.0
var _anim_t: float = 0.0
var _weave_seed: float = 0.0
var _visuals: Node3D = null
var _body_mesh: MeshInstance3D = null
var _head_node: Node3D = null
var _l_arm: Node3D = null
var _r_arm: Node3D = null
var _l_leg: Node3D = null
var _r_leg: Node3D = null
var _hp_fill: MeshInstance3D = null
var _coat_mat: StandardMaterial3D = null


func setup(kind: String, wave_num: int, player_ref: Node3D, bar_z: float = 10.6) -> void:
	archetype = kind if ARCHETYPES.has(kind) else "shambler"
	target_player = player_ref
	barricade_z = bar_z
	_weave_seed = randf() * TAU

	var cfg: Dictionary = ARCHETYPES[archetype]
	var hp_mult := 1.0 + maxf(0.0, float(wave_num - 1)) * 0.14
	max_hp = int(round(float(cfg["hp"]) * hp_mult))
	current_hp = max_hp
	move_speed = float(cfg["speed"]) * (1.0 + minf(0.25, float(wave_num - 1) * 0.03))
	attack_damage = int(cfg["dmg"])
	score_reward = int(cfg["score"])
	gold_reward = int(cfg["gold"])

	add_to_group("enemies")
	add_to_group("zombie_enemies")
	_build_physics_and_rig(cfg)


func _build_physics_and_rig(cfg: Dictionary) -> void:
	var sc := float(cfg["scale"])

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38 * sc
	cap.height = 1.65 * sc
	col.shape = cap
	col.position = Vector3(0, 0.85 * sc, 0)
	add_child(col)

	_visuals = Node3D.new()
	_visuals.name = "Visuals"
	_visuals.scale = Vector3.ONE * sc
	add_child(_visuals)

	_coat_mat = StandardMaterial3D.new()
	_coat_mat.albedo_color = cfg["coat"]
	_coat_mat.roughness = 0.86

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = cfg["skin"]
	skin_mat.roughness = 0.82

	var armor_mat := StandardMaterial3D.new()
	armor_mat.albedo_color = cfg["armor"]
	armor_mat.metallic = 0.35
	armor_mat.roughness = 0.55

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = cfg["eye"]
	eye_mat.emission_enabled = true
	eye_mat.emission = cfg["eye"]
	eye_mat.emission_energy_multiplier = 2.4

	# Torso & Shoulder Plates
	_body_mesh = _add_box(_visuals, "Torso", Vector3(0.46, 0.58, 0.28), Vector3(0, 1.06, 0), _coat_mat)
	if archetype in ["brute", "colossus"]:
		_add_box(_visuals, "ArmorChest", Vector3(0.54, 0.36, 0.34), Vector3(0, 1.14, 0), armor_mat)
		_add_box(_visuals, "ShoulderL", Vector3(0.20, 0.18, 0.28), Vector3(-0.32, 1.32, 0), armor_mat)
		_add_box(_visuals, "ShoulderR", Vector3(0.20, 0.18, 0.28), Vector3(0.32, 1.32, 0), armor_mat)
	if archetype == "colossus":
		# Glowing toxic spine crystals on mutant boss
		_add_box(_visuals, "MutantCrystal", Vector3(0.18, 0.42, 0.18), Vector3(0, 1.48, -0.18), eye_mat)

	# Head + Glowing Eyes + Dedicated Headshot Hitbox Area
	_head_node = Node3D.new()
	_head_node.name = "Head"
	_head_node.position = Vector3(0, 1.48, 0.04)
	_visuals.add_child(_head_node)
	_add_box(_head_node, "Skull", Vector3(0.30, 0.32, 0.30), Vector3.ZERO, skin_mat)
	_add_box(_head_node, "EyeL", Vector3(0.06, 0.05, 0.04), Vector3(-0.07, 0.04, 0.15), eye_mat)
	_add_box(_head_node, "EyeR", Vector3(0.06, 0.05, 0.04), Vector3(0.07, 0.04, 0.15), eye_mat)

	var head_area := Area3D.new()
	head_area.name = "HeadHitbox"
	head_area.collision_layer = 2
	head_area.collision_mask = 0
	head_area.set_meta("zombie_owner", self)
	head_area.set_meta("is_headshot", true)
	var h_shape := CollisionShape3D.new()
	var h_sphere := SphereShape3D.new()
	h_sphere.radius = 0.27
	h_shape.shape = h_sphere
	head_area.add_child(h_shape)
	_head_node.add_child(head_area)

	var body_area := Area3D.new()
	body_area.name = "BodyHitbox"
	body_area.collision_layer = 2
	body_area.collision_mask = 0
	body_area.set_meta("zombie_owner", self)
	body_area.set_meta("is_headshot", false)
	var b_shape := CollisionShape3D.new()
	var b_box := BoxShape3D.new()
	b_box.size = Vector3(0.56, 0.96, 0.44)
	b_shape.shape = b_box
	b_shape.position = Vector3(0, 0.92, 0)
	body_area.add_child(b_shape)
	_visuals.add_child(body_area)

	# Outstretched Shambling Arms & Legs
	_l_arm = Node3D.new()
	_l_arm.position = Vector3(-0.29, 1.28, 0)
	_l_arm.rotation.x = deg_to_rad(-65.0)
	_visuals.add_child(_l_arm)
	_add_box(_l_arm, "ArmL", Vector3(0.14, 0.52, 0.14), Vector3(0, -0.24, 0), skin_mat if archetype != "brute" else _coat_mat)

	_r_arm = Node3D.new()
	_r_arm.position = Vector3(0.29, 1.28, 0)
	_r_arm.rotation.x = deg_to_rad(-60.0)
	_visuals.add_child(_r_arm)
	_add_box(_r_arm, "ArmR", Vector3(0.14, 0.52, 0.14), Vector3(0, -0.24, 0), skin_mat if archetype != "brute" else _coat_mat)

	_l_leg = Node3D.new()
	_l_leg.position = Vector3(-0.12, 0.76, 0)
	_visuals.add_child(_l_leg)
	_add_box(_l_leg, "LegL", Vector3(0.16, 0.72, 0.18), Vector3(0, -0.36, 0), armor_mat)

	_r_leg = Node3D.new()
	_r_leg.position = Vector3(0.12, 0.76, 0)
	_visuals.add_child(_r_leg)
	_add_box(_r_leg, "LegR", Vector3(0.16, 0.72, 0.18), Vector3(0, -0.36, 0), armor_mat)

	# Compact overhead health bar
	var hp_bg := MeshInstance3D.new()
	var bgm := BoxMesh.new()
	bgm.size = Vector3(0.76, 0.08, 0.04)
	var bg_mat := StandardMaterial3D.new()
	bg_mat.albedo_color = Color(0.08, 0.08, 0.08, 0.85)
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bgm.material = bg_mat
	hp_bg.mesh = bgm
	hp_bg.position = Vector3(0, 1.85, 0)
	_visuals.add_child(hp_bg)

	_hp_fill = MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.72, 0.06, 0.05)
	var f_mat := StandardMaterial3D.new()
	f_mat.albedo_color = Color(0.90, 0.22, 0.20)
	f_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.material = f_mat
	_hp_fill.mesh = fm
	_hp_fill.position = Vector3(0, 1.85, 0.01)
	_visuals.add_child(_hp_fill)


func _add_box(parent: Node3D, node_name: String, dims: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = dims
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)
	return mi


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if _attack_cd > 0.0:
		_attack_cd -= delta
	if _shock_timer > 0.0:
		_shock_timer -= delta

	if not is_on_floor():
		velocity.y -= 16.0 * delta
	else:
		velocity.y = 0.0

	# Move toward Hero if on ground level inside/near barricade, else advance straight onto Camp Barricade (+Z)
	var goal := Vector3(global_position.x, 0.0, barricade_z)
	var attacking_player := false
	if target_player != null and is_instance_valid(target_player):
		if target_player.global_position.y < 1.5 and target_player.global_position.z < barricade_z + 3.5:
			goal = target_player.global_position
			attacking_player = true

	var to_goal := goal - global_position
	to_goal.y = 0.0
	var dist := to_goal.length()
	var spd_mult := 0.30 if _shock_timer > 0.0 else 1.0

	if dist > 1.35:
		var dir := to_goal.normalized()
		if archetype == "sprinter" and _shock_timer <= 0.0 and dist > 4.0:
			var side := Vector3(-dir.z, 0.0, dir.x)
			dir = (dir + side * sin(_anim_t * 4.5 + _weave_seed) * 0.42).normalized()
		velocity.x = lerpf(velocity.x, dir.x * move_speed * spd_mult, 8.0 * delta)
		velocity.z = lerpf(velocity.z, dir.z * move_speed * spd_mult, 8.0 * delta)
		if _visuals != null:
			var yaw := atan2(dir.x, dir.z)
			_visuals.rotation.y = lerp_angle(_visuals.rotation.y, yaw, 8.0 * delta)
	else:
		velocity.x = lerpf(velocity.x, 0.0, 10.0 * delta)
		velocity.z = lerpf(velocity.z, 0.0, 10.0 * delta)
		if _attack_cd <= 0.0:
			_attack_cd = 1.25 if archetype != "sprinter" else 0.90
			_perform_slam(attacking_player)

	move_and_slide()
	_animate_walk(delta, Vector2(velocity.x, velocity.z).length())


func _perform_slam(hit_player: bool) -> void:
	if _l_arm != null and _r_arm != null:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_l_arm, "rotation:x", deg_to_rad(-115.0), 0.14)
		tw.tween_property(_r_arm, "rotation:x", deg_to_rad(-115.0), 0.14)
		tw.chain().tween_property(_l_arm, "rotation:x", deg_to_rad(-65.0), 0.18)
		tw.parallel().tween_property(_r_arm, "rotation:x", deg_to_rad(-60.0), 0.18)

	if hit_player and target_player != null and target_player.has_method("take_damage"):
		target_player.call("take_damage", attack_damage, global_position)
	else:
		barricade_attacked.emit(attack_damage)


func _animate_walk(delta: float, horiz_spd: float) -> void:
	_anim_t += delta * maxf(1.5, horiz_spd * 2.2)
	var swing := sin(_anim_t) * clampf(horiz_spd * 0.18, 0.0, 0.65)
	if _l_leg != null:
		_l_leg.rotation.x = swing
	if _r_leg != null:
		_r_leg.rotation.x = -swing
	if _head_node != null:
		_head_node.rotation.z = sin(_anim_t * 0.5) * 0.08


func apply_shock(duration: float, dmg: int) -> void:
	_shock_timer = maxf(_shock_timer, duration)
	if _coat_mat != null:
		_coat_mat.emission_enabled = true
		_coat_mat.emission = Color(0.28, 0.78, 1.0)
		_coat_mat.emission_energy_multiplier = 0.8
	take_damage(dmg, Vector3.ZERO, false)


func get_head_world_position() -> Vector3:
	if _head_node != null and is_instance_valid(_head_node):
		return _head_node.global_position
	return global_position + Vector3(0, 1.45, 0)


func take_damage(amount: int, knockback_dir: Vector3 = Vector3.ZERO, is_headshot: bool = false) -> void:
	if is_dead:
		return
	current_hp = maxi(0, current_hp - amount)
	if knockback_dir.length_squared() > 0.01:
		velocity.x += knockback_dir.x * 4.5
		velocity.z += knockback_dir.z * 4.5

	if _hp_fill != null:
		var ratio := clampf(float(current_hp) / float(maxi(1, max_hp)), 0.0, 1.0)
		_hp_fill.scale.x = maxf(0.02, ratio)

	if _coat_mat != null:
		_coat_mat.emission_enabled = true
		_coat_mat.emission = Color(1.0, 0.35, 0.25) if is_headshot else Color(0.85, 0.85, 0.85)
		_coat_mat.emission_energy_multiplier = 1.4
		get_tree().create_timer(0.10).timeout.connect(func():
			if is_instance_valid(self) and _coat_mat != null and not is_dead:
				_coat_mat.emission_enabled = _shock_timer > 0.0
				if _shock_timer > 0.0:
					_coat_mat.emission = Color(0.28, 0.78, 1.0)
		)

	if current_hp <= 0:
		_die(is_headshot)


func _die(was_headshot: bool) -> void:
	is_dead = true
	set_physics_process(false)
	zombie_killed.emit(self, was_headshot, score_reward, gold_reward)
	if _visuals != null:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_visuals, "rotation:x", deg_to_rad(-88.0), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(_visuals, "position:y", -0.35, 0.28)
		tw.chain().tween_callback(queue_free)
	else:
		queue_free()
