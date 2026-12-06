class_name PlayerCombat
extends Node

## Signals for combat, UI, and enemy integration
signal attack_started(attack_name: String, combo_index: int)
signal attack_finished(attack_name: String, combo_index: int)
signal attack_hit(target: Node3D, damage: int)
signal combo_changed(combo_index: int)

# ==========================================
# Exported Settings
# ==========================================
@export_group("Combat Tuning")
@export var attack_cooldown: float = 0.15 ## Time after an attack finishes before another can start
@export var combo_reset_delay: float = 1.2 ## Seconds of inactivity before combo resets to hit 1
@export var base_damage: int = 15

# Attack pattern definitions
const ATTACKS := [
	{ "name": "Horizontal Slash", "type": "horizontal_slash", "duration": 0.20, "lunge": 0.0 },
	{ "name": "Vertical Slash",   "type": "vertical_slash",   "duration": 0.20, "lunge": 0.0 },
	{ "name": "Spin Slash",       "type": "spin_slash",       "duration": 0.28, "lunge": 1.5 },
	{ "name": "Heavy Strike",     "type": "heavy_strike",     "duration": 0.35, "lunge": 4.0 }
]

# State variables
var is_attacking: bool = false
var combo_index: int = 0
var _cooldown_timer: float = 0.0
var _combo_timer: float = 0.0
var _hit_targets_this_swing: Array[int] = []

# Initial default transforms for resetting after swings
var _weapon_initial_transform: Transform3D

# Node References
@onready var player: CharacterBody3D = get_parent() as CharacterBody3D
@onready var weapon_holder: Node3D = get_node_or_null("../Visuals/WeaponHolder")
@onready var sword_node: Node3D = get_node_or_null("../Visuals/WeaponHolder/Sword")
@onready var visuals: Node3D = get_node_or_null("../Visuals")
@onready var hitbox_area: Area3D = get_node_or_null("../Visuals/WeaponHolder/AttackHitbox")
@onready var hitbox_shape: CollisionShape3D = get_node_or_null("../Visuals/WeaponHolder/AttackHitbox/CollisionShape3D")

var _vfx_pool: CombatVFXPool = null


func _ready() -> void:
	if weapon_holder != null:
		_weapon_initial_transform = weapon_holder.transform

	if hitbox_area != null:
		hitbox_area.monitoring = false
		hitbox_area.area_entered.connect(_on_hitbox_entered)
		hitbox_area.body_entered.connect(_on_hitbox_entered)
		
	if hitbox_shape != null:
		hitbox_shape.disabled = true

	_vfx_pool = CombatVFXPool.new()
	_vfx_pool.name = "CombatVFXPool"
	add_child(_vfx_pool)
	_vfx_pool.setup(player, visuals, sword_node)


func _process(delta: float) -> void:
	# Update timers
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta

	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0 and not is_attacking:
			combo_index = 0
			combo_changed.emit(0)


## Triggers an attack (Called by Player controller or UI Attack Button)
func try_attack() -> bool:
	if is_attacking or _cooldown_timer > 0.0:
		return false
		
	_execute_attack()
	return true


## Executes the current attack pattern in the combo sequence
func _execute_attack() -> void:
	is_attacking = true
	_hit_targets_this_swing.clear()
	var current_attack = ATTACKS[combo_index]
	var attack_name: String = current_attack["name"]
	var attack_type: String = current_attack["type"]
	var duration: float = current_attack["duration"]
	var lunge_speed: float = current_attack["lunge"]

	attack_started.emit(attack_name, combo_index)
	combo_changed.emit(combo_index + 1)
	if SoundManager != null:
		SoundManager.play_sword_swing(combo_index)

	# Apply forward lunge impulse if specified
	if lunge_speed > 0.0 and player != null and visuals != null:
		var forward_dir = -visuals.global_transform.basis.z
		player.velocity += forward_dir * lunge_speed

	# Enable attack hitbox during swing
	_set_hitbox_active(true)

	# Play procedural swing animation and coordinated sword-following VFX
	_animate_swing(attack_type, duration)
	_spawn_slash_vfx(attack_type, duration)

	# Subtle camera punch on Heavy Strike slam
	if combo_index == 3 and player != null and player.has_method("trigger_camera_shake"):
		get_tree().create_timer(maxf(0.12, duration * 0.52)).timeout.connect(func():
			if player != null and is_instance_valid(player):
				player.trigger_camera_shake(0.14)
		)

	# Schedule attack completion
	var timer = get_tree().create_timer(duration)
	timer.timeout.connect(func():
		_set_hitbox_active(false)
		if _vfx_pool != null:
			_vfx_pool.stop_sword_trail()
		_reset_weapon_transform()
		
		attack_finished.emit(attack_name, combo_index)
		
		# Advance combo step
		combo_index = (combo_index + 1) % ATTACKS.size()
		_combo_timer = combo_reset_delay
		_cooldown_timer = attack_cooldown
		is_attacking = false
	)


## Enables or disables the attack hitbox
func _set_hitbox_active(active: bool) -> void:
	if hitbox_area != null:
		hitbox_area.monitoring = active
	if hitbox_shape != null:
		hitbox_shape.disabled = not active


## Procedurally animates the 4 distinct sword attack patterns with synced arm & torso motion
func _animate_swing(attack_type: String, duration: float) -> void:
	if weapon_holder == null:
		return

	var tween = create_tween().set_parallel(true)
	var torso := visuals.get_node_or_null("TorsoPivot") as Node3D if visuals != null else null
	var r_arm := visuals.get_node_or_null("RightArm") as Node3D if visuals != null else null
	var l_arm := visuals.get_node_or_null("LeftArm") as Node3D if visuals != null else null
	
	match attack_type:
		"horizontal_slash":
			weapon_holder.rotation = Vector3(deg_to_rad(15), deg_to_rad(75), deg_to_rad(-20))
			tween.tween_property(weapon_holder, "rotation", Vector3(deg_to_rad(-10), deg_to_rad(-85), deg_to_rad(-40)), duration)\
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			if r_arm != null:
				r_arm.rotation = Vector3(deg_to_rad(-52), deg_to_rad(42), deg_to_rad(-24))
				tween.tween_property(r_arm, "rotation", Vector3(deg_to_rad(-38), deg_to_rad(-55), deg_to_rad(26)), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			if l_arm != null:
				tween.tween_property(l_arm, "rotation", Vector3(deg_to_rad(28), 0.0, deg_to_rad(22)), duration * 0.7)
			if torso != null:
				torso.rotation.y = deg_to_rad(-22)
				tween.tween_property(torso, "rotation:y", deg_to_rad(26), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				
		"vertical_slash":
			weapon_holder.rotation = Vector3(deg_to_rad(-82), deg_to_rad(16), deg_to_rad(14))
			tween.tween_property(weapon_holder, "rotation", Vector3(deg_to_rad(74), deg_to_rad(-12), deg_to_rad(-16)), duration)\
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			if r_arm != null:
				r_arm.rotation = Vector3(deg_to_rad(-125), deg_to_rad(12), deg_to_rad(-18))
				tween.tween_property(r_arm, "rotation", Vector3(deg_to_rad(-18), deg_to_rad(-14), deg_to_rad(16)), duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			if torso != null:
				torso.rotation.x = deg_to_rad(14)
				tween.tween_property(torso, "rotation:x", deg_to_rad(-18), duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
				
		"spin_slash":
			weapon_holder.rotation = Vector3(deg_to_rad(0), deg_to_rad(90), deg_to_rad(-72))
			if r_arm != null:
				r_arm.rotation = Vector3(deg_to_rad(-55), deg_to_rad(25), deg_to_rad(-48))
			if l_arm != null:
				l_arm.rotation = Vector3(deg_to_rad(24), 0.0, deg_to_rad(36))
			if visuals != null:
				var target_rot_y = visuals.rotation.y + TAU
				tween.tween_property(visuals, "rotation:y", target_rot_y, duration)\
					.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
					
		"heavy_strike":
			weapon_holder.rotation = Vector3(deg_to_rad(-115), deg_to_rad(0), deg_to_rad(6))
			tween.tween_property(weapon_holder, "rotation", Vector3(deg_to_rad(86), deg_to_rad(-8), deg_to_rad(-8)), duration)\
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			if r_arm != null:
				r_arm.rotation = Vector3(deg_to_rad(-145), 0.0, deg_to_rad(-12))
				tween.tween_property(r_arm, "rotation", Vector3(deg_to_rad(-16), deg_to_rad(-10), deg_to_rad(8)), duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			if l_arm != null:
				tween.tween_property(l_arm, "rotation", Vector3(deg_to_rad(36), 0.0, deg_to_rad(28)), duration)
			if torso != null:
				torso.rotation.x = deg_to_rad(20)
				tween.tween_property(torso, "rotation:x", deg_to_rad(-24), duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)


## Resets weapon, arms, and torso to default ready pose after attack
func _reset_weapon_transform() -> void:
	var reset_tween = create_tween().set_parallel(true)
	if weapon_holder != null:
		reset_tween.tween_property(weapon_holder, "transform", _weapon_initial_transform, 0.10)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if visuals != null:
		var torso := visuals.get_node_or_null("TorsoPivot") as Node3D
		if torso != null:
			reset_tween.tween_property(torso, "rotation", Vector3.ZERO, 0.12).set_trans(Tween.TRANS_SINE)
		var r_arm := visuals.get_node_or_null("RightArm") as Node3D
		if r_arm != null:
			reset_tween.tween_property(r_arm, "rotation", Vector3(0.28, 0.0, 0.04), 0.12).set_trans(Tween.TRANS_SINE)


## Callback when attack hitbox intersects with a node
func _on_hitbox_entered(target: Node) -> void:
	if target == player or target == hitbox_area:
		return

	# Traverse up hierarchy to find damagable target
	var damagable: Node = target
	while damagable != null and not damagable.has_method("take_damage") and damagable != get_tree().root:
		damagable = damagable.get_parent()

	if damagable != null and damagable.has_method("take_damage") and damagable != player:
		var target_id := damagable.get_instance_id()
		if target_id in _hit_targets_this_swing:
			return
		_hit_targets_this_swing.append(target_id)

		var knockback_dir := Vector3.ZERO
		if player != null and damagable is Node3D:
			knockback_dir = (damagable.global_position - player.global_position).normalized()
			knockback_dir.y = 0.0
			
		var final_damage = base_damage
		if player != null and player.has_method("get_attack_damage"):
			final_damage = player.get_attack_damage()
			
		damagable.call("take_damage", final_damage, knockback_dir)
		attack_hit.emit(damagable, final_damage)

		# Combat game feel: Hit sparks, Impact flash, Floating combat text, Screen shake, and Hit-stop
		_spawn_hit_feedback(damagable, final_damage, knockback_dir)


func _is_royal_blade() -> bool:
	return SaveManager != null and SaveManager.current_weapon == "advanced_sword"


## Spawns pooled hit impact burst, audio feedback, damage numbers, camera shake, and hit-stop
func _spawn_hit_feedback(target: Node3D, damage_val: int, knockback_dir: Vector3 = Vector3.ZERO) -> void:
	if get_tree() == null or get_tree().current_scene == null:
		return

	var is_heavy: bool = (combo_index == 3)
	var is_spin: bool = (combo_index == 2)

	# 1. Valid-hit-only pooled Star Flare + Shockwave Ring + Directional Needle Sparks
	var contact_pos := target.global_position
	if player != null:
		contact_pos = target.global_position.lerp(player.global_position, 0.20)
	contact_pos += Vector3(0.0, 0.78, 0.0)

	if _vfx_pool != null:
		_vfx_pool.spawn_hit_impact(contact_pos, knockback_dir, combo_index, is_heavy, _is_royal_blade())

	if SoundManager != null and SoundManager.has_method("play_sword_impact"):
		SoundManager.play_sword_impact(is_heavy, combo_index)

	# 2. Floating Damage Numbers
	var text_scene = preload("res://scenes/props/floating_text.tscn")
	if text_scene != null:
		var ftext = text_scene.instantiate()
		get_tree().current_scene.add_child(ftext)
		ftext.global_position = target.global_position + Vector3(randf_range(-0.15, 0.15), 1.15, randf_range(-0.15, 0.15))
		var color := Color(1.0, 0.35, 0.2) if is_heavy else (Color(0.75, 0.65, 1.0) if is_spin else Color(1.0, 0.92, 0.45))
		var txt := "-%d CRIT!" % damage_val if is_heavy else "-%d" % damage_val
		ftext.setup(txt, color, 28 if is_heavy else 22)

	# 3. Camera Trauma Shake
	if player != null and player.has_method("trigger_camera_shake"):
		var shake := 0.44 if is_heavy else (0.24 if is_spin else 0.16)
		player.trigger_camera_shake(shake)

	# 4. Micro Hit-Stop freeze
	if player != null and player.has_method("trigger_hit_stop"):
		var stop_dur := 0.08 if is_heavy else (0.05 if is_spin else 0.035)
		player.trigger_hit_stop(stop_dur)


## Triggers multi-layer spinning crescent & shockwave for Power Strike skill
func trigger_power_strike_vfx() -> void:
	if _vfx_pool != null:
		_vfx_pool.play_power_strike_vfx()


func trigger_skill_hit_vfx(target: Node3D, knockback_dir: Vector3) -> void:
	if target == null or not is_instance_valid(target):
		return
	var contact_pos := target.global_position + Vector3(0.0, 0.72, 0.0)
	if _vfx_pool != null:
		_vfx_pool.spawn_hit_impact(contact_pos, knockback_dir, 3, true, _is_royal_blade())


## Triggers sword-following ribbon trail, blade aura, sparks, and directional slash crescents
func _spawn_slash_vfx(attack_type: String, duration: float = 0.20) -> void:
	if _vfx_pool != null:
		_vfx_pool.play_sword_attack_vfx(attack_type, combo_index, duration, _is_royal_blade())
