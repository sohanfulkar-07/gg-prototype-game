class_name Player
extends CharacterBody3D

## Signals for UI, combat, and progression
signal health_changed(current_hp: int, max_hp: int)
signal died
signal xp_gained(amount: int, current_xp: int, xp_needed: int)
signal leveled_up(new_level: int)
signal coins_changed(new_amount: int)
signal attack_performed(attack_type: String)
signal combo_step_changed(step: int)
signal skill_used(skill_index: int)
signal skill_cooldown_started(skill_index: int, duration: float)
signal interact_requested

# ==========================================
# Exported Stats & Attributes
# ==========================================
@export_group("Base Stats")
@export var max_hp: int = 100
@export var current_hp: int = 100
@export var attack_damage: int = 15

@export_group("Progression")
@export var level: int = 1
@export var current_xp: int = 0
@export var xp_to_next_level: int = 100
@export var coins: int = 10

@export_group("Movement")
@export var move_speed: float = 6.0
@export var acceleration: float = 30.0
@export var friction: float = 25.0
@export var rotation_speed: float = 12.0
@export var enable_gravity: bool = true
@export var gravity: float = 14.0
@export var jump_force: float = 7.5

@export_group("Camera Settings")
@export var camera_yaw_speed: float = 0.003
@export var camera_pitch_speed: float = 0.003
@export var min_pitch: float = deg_to_rad(-60.0)
@export var max_pitch: float = deg_to_rad(-10.0)
@export var default_pitch: float = deg_to_rad(-28.0)

# ==========================================
# Node References
# ==========================================
@onready var visuals: Node3D = $Visuals
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var weapon_holder: Node3D = $Visuals/WeaponHolder
@onready var sword_node: Node3D = get_node_or_null("Visuals/WeaponHolder/Sword")
@onready var blade_mesh: MeshInstance3D = get_node_or_null("Visuals/WeaponHolder/Sword/Blade")
@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = get_node_or_null("CameraPivot/SpringArm3D")
@onready var camera: Camera3D = get_node_or_null("CameraPivot/SpringArm3D/Camera3D")
@onready var combat: PlayerCombat = $PlayerCombat
@onready var left_arm: Node3D = get_node_or_null("Visuals/LeftArm")
@onready var right_arm: Node3D = get_node_or_null("Visuals/RightArm")
@onready var left_leg: Node3D = get_node_or_null("Visuals/LeftLeg")
@onready var right_leg: Node3D = get_node_or_null("Visuals/RightLeg")

var _input_direction: Vector2 = Vector2.ZERO
var mobile_move_direction: Vector2 = Vector2.ZERO
var is_invulnerable: bool = false
var can_move: bool = true

var _trauma: float = 0.0
var _shake_time: float = 0.0
var _anim_time: float = 0.0
var _hit_stop_token: int = 0
var _torso_pivot: Node3D = null
var _head_pivot: Node3D = null
var _was_on_floor: bool = true
var _prev_visual_yaw: float = 0.0
var _land_squash: float = 0.0
var _hurt_recoil: float = 0.0
var _is_dead: bool = false
var _dodge_cooldown: float = 0.0
var _dodge_invuln_timer: float = 0.0
var _combat_stance_timer: float = 0.0

# Skill cooldowns
var skill_1_cooldown: float = 0.0 # Fire Attack (3.0s)
var skill_2_cooldown: float = 0.0 # Dash (2.0s)
var skill_3_cooldown: float = 0.0 # Power Strike (4.0s)

const SKILL_1_MAX_CD := 3.0
const SKILL_2_MAX_CD := 2.0
const SKILL_3_MAX_CD := 4.0


func _ready() -> void:
	add_to_group("player")
	
	# Uneven terrain walking adaptation: steady speed, slope handling up to 50 deg, floor snapping
	floor_stop_on_slope = true
	floor_constant_speed = true
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.5
	
	# Exclude player body from camera spring-arm collision
	if spring_arm != null:
		spring_arm.add_excluded_object(get_rid())
		spring_arm.rotation.x = default_pitch
	
	# Synchronize stats from SaveManager
	sync_from_save()
	
	# Connect combat signals
	if combat != null:
		if combat.has_signal("attack_started"):
			combat.connect("attack_started", Callable(self, "_on_attack_started"))
		if combat.has_signal("attack_finished"):
			combat.connect("attack_finished", Callable(self, "_on_attack_finished"))
		if combat.has_signal("combo_changed"):
			combat.connect("combo_changed", func(step: int): combo_step_changed.emit(step))

	# Listen to inventory / weapon updates
	if GameManager != null:
		GameManager.inventory_updated.connect(func():
			update_weapon_visuals()
			sync_from_save()
		)

	if visuals != null:
		CharacterRigBuilder.upgrade_player_visuals(visuals)
		_torso_pivot = visuals.get_node_or_null("TorsoPivot")
		_head_pivot = visuals.get_node_or_null("TorsoPivot/HeadPivot")
		_prev_visual_yaw = visuals.rotation.y

	update_weapon_visuals()


func sync_from_save() -> void:
	var bonus_hp: int = GameManager.get_bonus_max_hp() if (GameManager != null and GameManager.has_method("get_bonus_max_hp")) else 0
	var bonus_spd: float = GameManager.get_bonus_speed() if (GameManager != null and GameManager.has_method("get_bonus_speed")) else 0.0
	if SaveManager != null:
		max_hp = SaveManager.max_hp + bonus_hp
		current_hp = mini(max_hp, SaveManager.current_hp)
		level = SaveManager.level
		current_xp = SaveManager.current_xp
		xp_to_next_level = SaveManager.xp_to_next
		coins = SaveManager.coins
	move_speed = 6.0 + bonus_spd
	health_changed.emit(current_hp, max_hp)
	coins_changed.emit(coins)


func update_weapon_visuals() -> void:
	if sword_node == null:
		return

	var weapon_id = SaveManager.current_weapon if SaveManager != null else "basic_sword"
	if weapon_id == "none":
		sword_node.visible = false
	else:
		sword_node.visible = true
		if blade_mesh != null:
			var mat = StandardMaterial3D.new()
			if weapon_id == "advanced_sword":
				mat.albedo_color = Color(0.64, 0.48, 0.14, 1.0) # Golden Runic Blade
				mat.metallic = 0.56
				mat.metallic_specular = 0.48
				mat.roughness = 0.34
				mat.emission_enabled = true
				mat.emission = Color(0.75, 0.54, 0.14, 1.0)
				mat.emission_energy_multiplier = 0.18
			else:
				mat.albedo_color = Color(0.40, 0.44, 0.50, 1.0) # Brushed Forged Steel
				mat.metallic = 0.56
				mat.metallic_specular = 0.45
				mat.roughness = 0.36
			blade_mesh.set_surface_override_material(0, mat)


func get_attack_damage() -> int:
	var base_dmg = GameManager.get_current_weapon_damage() if GameManager != null else attack_damage
	return base_dmg + (level - 1) * 2


## Rotates third-person camera horizontally around pivot and vertically clamps pitch
func rotate_camera(yaw_delta: float, pitch_delta: float) -> void:
	if camera_pivot != null:
		camera_pivot.rotation.y -= yaw_delta
	if spring_arm != null:
		spring_arm.rotation.x = clamp(spring_arm.rotation.x - pitch_delta, min_pitch, max_pitch)


func _unhandled_input(event: InputEvent) -> void:
	# PC Right Mouse Button hold to capture mouse and rotate camera smoothly
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			else:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			rotate_camera(event.relative.x * camera_yaw_speed, event.relative.y * camera_pitch_speed)


func _physics_process(delta: float) -> void:
	_update_skill_cooldowns(delta)
	_process_camera_shake(delta)
	_process_procedural_animation(delta)
	
	if can_move:
		_handle_input()
		_apply_movement(delta)
		_apply_rotation(delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.z = move_toward(velocity.z, 0.0, friction * delta)
		
	_apply_gravity(delta)
	move_and_slide()
	
	if is_on_floor() and velocity.y <= 0.0:
		floor_snap_length = 0.5


## Procedural hero animation: Idle, Walk/Run blend, Turn bank, Jump/Landing, Hurt recoil, and Death
func _process_procedural_animation(delta: float) -> void:
	if visuals == null:
		return

	if _is_dead:
		visuals.rotation.x = lerpf(visuals.rotation.x, -1.32, 7.0 * delta)
		visuals.position.y = lerpf(visuals.position.y, 0.16, 7.0 * delta)
		return

	var on_floor := is_on_floor()
	if not _was_on_floor and on_floor:
		_land_squash = 1.0
	_was_on_floor = on_floor

	if _land_squash > 0.0:
		_land_squash = maxf(0.0, _land_squash - delta * 5.8)
	if _hurt_recoil > 0.0:
		_hurt_recoil = maxf(0.0, _hurt_recoil - delta * 6.0)

	# Turning angular velocity leans torso smoothly into turns
	var yaw_delta := wrapf(visuals.rotation.y - _prev_visual_yaw, -PI, PI)
	_prev_visual_yaw = visuals.rotation.y
	var turn_bank := clampf(yaw_delta / maxf(delta, 0.005) * 0.028, -0.16, 0.16)

	var is_attacking: bool = combat != null and combat.get("is_attacking") == true
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var speed_t := clampf(horizontal_speed / maxf(move_speed, 0.1), 0.0, 1.0)

	if not on_floor:
		visuals.position.y = 0.0
		if not is_attacking:
			if left_leg != null:
				left_leg.rotation.x = lerpf(left_leg.rotation.x, 0.44, 10.0 * delta)
			if right_leg != null:
				right_leg.rotation.x = lerpf(right_leg.rotation.x, -0.28, 10.0 * delta)
			if left_arm != null:
				left_arm.rotation.x = lerpf(left_arm.rotation.x, 0.52, 10.0 * delta)
				left_arm.rotation.z = lerpf(left_arm.rotation.z, -0.22, 10.0 * delta)
			if right_arm != null:
				right_arm.rotation.x = lerpf(right_arm.rotation.x, 0.34, 10.0 * delta)
			if _torso_pivot != null:
				_torso_pivot.rotation.x = lerpf(_torso_pivot.rotation.x, -0.12 if velocity.y > 0.0 else 0.08, 8.0 * delta)
		return

	if horizontal_speed > 0.3:
		_anim_time += delta * lerpf(8.5, 12.0, speed_t)
		var leg_amp := lerpf(0.34, 0.54, speed_t)
		var leg_angle := sin(_anim_time) * leg_amp

		visuals.position.y = absf(sin(_anim_time)) * (0.028 * speed_t) - _land_squash * 0.06
		visuals.rotation.z = lerpf(visuals.rotation.z, sin(_anim_time * 0.5) * 0.025 + turn_bank, 10.0 * delta)
		visuals.scale = Vector3.ONE

		if left_leg != null:
			left_leg.rotation.x = -leg_angle
		if right_leg != null:
			right_leg.rotation.x = leg_angle

		if not is_attacking:
			var arm_angle := sin(_anim_time) * lerpf(0.28, 0.48, speed_t)
			if left_arm != null:
				left_arm.rotation.x = arm_angle
				left_arm.rotation.z = lerpf(left_arm.rotation.z, -0.06, 8.0 * delta)
			if right_arm != null:
				right_arm.rotation.x = 0.28 - arm_angle * 0.40
			if _torso_pivot != null:
				_torso_pivot.rotation.x = lerpf(_torso_pivot.rotation.x, -0.13 * speed_t + _hurt_recoil * 0.35, 10.0 * delta)
				_torso_pivot.rotation.y = lerpf(_torso_pivot.rotation.y, -sin(_anim_time) * 0.08 * speed_t, 10.0 * delta)
			if _head_pivot != null:
				_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, 0.09 * speed_t, 10.0 * delta)
	else:
		_anim_time += delta * 2.4
		visuals.position.y = sin(_anim_time) * 0.008 - _land_squash * 0.055
		visuals.scale = Vector3.ONE
		visuals.rotation.z = lerpf(visuals.rotation.z, turn_bank * 0.5, 10.0 * delta)

		if left_leg != null:
			left_leg.rotation.x = lerp_angle(left_leg.rotation.x, 0.0, 10.0 * delta)
		if right_leg != null:
			right_leg.rotation.x = lerp_angle(right_leg.rotation.x, 0.0, 10.0 * delta)

		if not is_attacking:
			var stance_t := clampf(_combat_stance_timer, 0.0, 1.0)
			if left_arm != null:
				left_arm.rotation.x = lerp_angle(left_arm.rotation.x, 0.06 + sin(_anim_time) * 0.03 + stance_t * 0.24, 9.0 * delta)
				left_arm.rotation.z = lerpf(left_arm.rotation.z, -0.06 - stance_t * 0.10, 8.0 * delta)
			if right_arm != null:
				right_arm.rotation.x = lerp_angle(right_arm.rotation.x, 0.28 + sin(_anim_time) * 0.025 + stance_t * 0.28, 9.0 * delta)
				right_arm.rotation.y = lerp_angle(right_arm.rotation.y, stance_t * -0.18, 9.0 * delta)
				right_arm.rotation.z = lerp_angle(right_arm.rotation.z, 0.04, 9.0 * delta)
			if _torso_pivot != null:
				_torso_pivot.position.y = 0.92 + sin(_anim_time) * 0.008 - stance_t * 0.04
				_torso_pivot.rotation.x = lerpf(_torso_pivot.rotation.x, _hurt_recoil * 0.38 - stance_t * 0.10, 10.0 * delta)
				_torso_pivot.rotation.y = lerpf(_torso_pivot.rotation.y, stance_t * 0.22, 9.0 * delta)
			if _head_pivot != null:
				_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, -0.03 * sin(_anim_time * 0.5), 8.0 * delta)


## Triggers smooth trauma-based camera shake
func trigger_camera_shake(amount: float) -> void:
	_trauma = clamp(_trauma + amount, 0.0, 1.0)


func _process_camera_shake(delta: float) -> void:
	if _trauma > 0.0:
		_trauma = max(0.0, _trauma - delta * 2.5)
		_shake_time += delta * 28.0
		var shake_sq = _trauma * _trauma
		if camera != null:
			camera.h_offset = sin(_shake_time * 1.6) * 0.3 * shake_sq
			camera.v_offset = cos(_shake_time * 2.1) * 0.22 * shake_sq
	elif camera != null and (camera.h_offset != 0.0 or camera.v_offset != 0.0):
		camera.h_offset = 0.0
		camera.v_offset = 0.0


## Micro hit-stop freeze frame for impactful weapon strikes
func trigger_hit_stop(duration: float = 0.05) -> void:
	_hit_stop_token += 1
	var my_token := _hit_stop_token
	Engine.time_scale = 0.05
	var timer = get_tree().create_timer(duration * 0.05, true, false, true)
	timer.timeout.connect(func():
		if _hit_stop_token == my_token:
			Engine.time_scale = 1.0
	)


func _update_skill_cooldowns(delta: float) -> void:
	if skill_1_cooldown > 0.0:
		skill_1_cooldown = max(0.0, skill_1_cooldown - delta)
	if skill_2_cooldown > 0.0:
		skill_2_cooldown = max(0.0, skill_2_cooldown - delta)
	if skill_3_cooldown > 0.0:
		skill_3_cooldown = max(0.0, skill_3_cooldown - delta)
	if _dodge_cooldown > 0.0:
		_dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)
	if _dodge_invuln_timer > 0.0:
		_dodge_invuln_timer = maxf(0.0, _dodge_invuln_timer - delta)
		if _dodge_invuln_timer <= 0.0:
			is_invulnerable = false
	if _combat_stance_timer > 0.0:
		_combat_stance_timer = maxf(0.0, _combat_stance_timer - delta)


func set_mobile_move(dir: Vector2) -> void:
	mobile_move_direction = dir


## Reads keyboard, mouse, and mobile movement input
func _handle_input() -> void:
	# If mobile virtual joystick provides input, prioritize it
	if mobile_move_direction.length_squared() > 0.01:
		_input_direction = mobile_move_direction
	else:
		var raw_input := Vector2.ZERO
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_action_pressed("ui_up"):
			raw_input.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.is_action_pressed("ui_down"):
			raw_input.y += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or Input.is_action_pressed("ui_left"):
			raw_input.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or Input.is_action_pressed("ui_right"):
			raw_input.x += 1.0
		_input_direction = raw_input.normalized()

	# Attack input (Left Mouse Click, attack action, or J key)
	if Input.is_action_just_pressed("attack") or Input.is_key_pressed(KEY_J):
		perform_attack()

	# Jump input (Spacebar or jump action)
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_accept"):
		perform_jump()

	# Dodge Roll / Shadow Step input (Shift or C)
	if Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_C):
		perform_dodge()

	# Keyboard hotkeys for Skills & Potion & Interaction
	if Input.is_action_just_pressed("skill_1") or Input.is_key_pressed(KEY_1):
		use_skill(1)
	if Input.is_action_just_pressed("skill_2") or Input.is_key_pressed(KEY_2):
		use_skill(2)
	if Input.is_action_just_pressed("skill_3") or Input.is_key_pressed(KEY_3):
		use_skill(3)
	if Input.is_action_just_pressed("potion") or Input.is_key_pressed(KEY_Q):
		use_potion()
	if Input.is_action_just_pressed("interact") or Input.is_key_pressed(KEY_E):
		trigger_interaction()


## Calculates 3D camera-relative movement using camera pivot horizontal orientation
func _apply_movement(delta: float) -> void:
	var cam_forward := Vector3.FORWARD
	var cam_right := Vector3.RIGHT
	
	if camera_pivot != null:
		var cam_basis = camera_pivot.global_transform.basis
		cam_forward = -cam_basis.z
		cam_forward.y = 0.0
		cam_forward = cam_forward.normalized()
		cam_right = cam_basis.x
		cam_right.y = 0.0
		cam_right = cam_right.normalized()

	# _input_direction.y is -1.0 for W/forward, +1.0 for S/backward
	# _input_direction.x is -1.0 for A/left, +1.0 for D/right
	var move_direction := (cam_forward * (-_input_direction.y) + cam_right * _input_direction.x)
	if move_direction.length_squared() > 0.01:
		move_direction = move_direction.normalized()

	var is_attacking: bool = combat != null and combat.get("is_attacking") == true
	var speed_factor: float = 0.5 if is_attacking else 1.0
	var target_speed: float = move_speed * speed_factor

	if move_direction != Vector3.ZERO:
		var target_vel = move_direction * target_speed
		velocity.x = move_toward(velocity.x, target_vel.x, acceleration * delta)
		velocity.z = move_toward(velocity.z, target_vel.z, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.z = move_toward(velocity.z, 0.0, friction * delta)


## Smoothly rotates the visual model to face the movement direction
func _apply_rotation(delta: float) -> void:
	var horizontal_velocity := Vector2(velocity.x, velocity.z)
	var is_attacking: bool = combat != null and combat.get("is_attacking") == true
	var combo_index: int = combat.get("combo_index") if combat != null else 0
	if is_attacking and combo_index == 3:
		return

	if horizontal_velocity.length() > 0.2 and visuals != null:
		var target_rotation_y := atan2(-velocity.x, -velocity.z)
		visuals.rotation.y = lerp_angle(visuals.rotation.y, target_rotation_y, rotation_speed * delta)


func _apply_gravity(delta: float) -> void:
	if not enable_gravity:
		velocity.y = 0.0
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0


# ==========================================
# Combat & Actions
# ==========================================

func jump() -> void:
	perform_jump()


func perform_jump() -> void:
	if not can_move:
		return
	if is_on_floor():
		floor_snap_length = 0.0
		velocity.y = jump_force
		if SoundManager != null:
			SoundManager.play_wind_whoosh()
		if visuals != null:
			var tw = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(visuals, "scale", Vector3(0.92, 1.12, 0.92), 0.08)
			tw.tween_property(visuals, "scale", Vector3.ONE, 0.15)


func perform_attack() -> void:
	if not can_move:
		return
	if combat != null and combat.has_method("try_attack"):
		combat.try_attack()


func use_skill(skill_index: int) -> void:
	if not can_move:
		return
	match skill_index:
		1:
			_cast_fire_attack()
		2:
			_cast_dash()
		3:
			_cast_power_strike()


func _cast_fire_attack() -> void:
	if skill_1_cooldown > 0.0:
		return
	if not ("fire_attack" in SaveManager.unlocked_skills):
		return

	skill_1_cooldown = SKILL_1_MAX_CD
	skill_cooldown_started.emit(1, SKILL_1_MAX_CD)
	skill_used.emit(1)
	if SoundManager != null:
		SoundManager.play_skill_fire()

	# Spawn projectile facing player's visual orientation
	var proj_scene = preload("res://scenes/player/skill_projectile.tscn")
	var proj = proj_scene.instantiate()
	get_parent().add_child(proj)
	
	var forward_dir = -visuals.global_transform.basis.z if visuals != null else -global_transform.basis.z
	proj.global_position = global_position + Vector3(0, 0.8, 0) + forward_dir * 0.8
	proj.setup(forward_dir, 25)


func _cast_dash() -> void:
	if skill_2_cooldown > 0.0:
		return
	if not ("dash" in SaveManager.unlocked_skills):
		return

	skill_2_cooldown = SKILL_2_MAX_CD
	skill_cooldown_started.emit(2, SKILL_2_MAX_CD)
	skill_used.emit(2)
	if SoundManager != null:
		SoundManager.play_skill_dash()

	var forward_dir = -visuals.global_transform.basis.z if visuals != null else -global_transform.basis.z
	velocity = forward_dir * 18.0
	is_invulnerable = true

	# Dash ghost / trail visual
	if visuals != null:
		var tween = create_tween()
		tween.tween_property(visuals, "scale", Vector3(0.8, 1.2, 1.4), 0.1)
		tween.tween_property(visuals, "scale", Vector3(1.0, 1.0, 1.0), 0.15)

	get_tree().create_timer(0.25).timeout.connect(func():
		is_invulnerable = false
	)


func _cast_power_strike() -> void:
	if skill_3_cooldown > 0.0:
		return
	if not ("power_strike" in SaveManager.unlocked_skills):
		return

	skill_3_cooldown = SKILL_3_MAX_CD
	skill_cooldown_started.emit(3, SKILL_3_MAX_CD)
	skill_used.emit(3)
	if SoundManager != null:
		SoundManager.play_skill_power()
	if combat != null and combat.has_method("trigger_power_strike_vfx"):
		combat.trigger_power_strike_vfx()

	# Spin jump animation
	if visuals != null:
		var tween = create_tween().set_parallel(true)
		tween.tween_property(visuals, "rotation:y", visuals.rotation.y + TAU * 2.0, 0.35)
		tween.tween_property(visuals, "position:y", 0.5, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.chain().tween_property(visuals, "position:y", 0.0, 0.17).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_IN)

	# Area damage to nearby enemies
	get_tree().create_timer(0.2).timeout.connect(func():
		trigger_camera_shake(0.32)
		var enemies = get_tree().get_nodes_in_group("enemy")
		for enemy in enemies:
			if enemy is Node3D and is_instance_valid(enemy):
				var d = global_position.distance_to(enemy.global_position)
				if d <= 3.8 and enemy.has_method("take_damage"):
					var knock = (enemy.global_position - global_position).normalized() * 8.0
					knock.y = 0.0
					enemy.take_damage(35, knock)
					if combat != null and combat.has_method("trigger_skill_hit_vfx"):
						combat.trigger_skill_hit_vfx(enemy, knock)
	)


func use_potion() -> void:
	if GameManager != null:
		GameManager.use_potion(self)


func trigger_interaction() -> void:
	interact_requested.emit()


func _on_attack_started(attack_name: String, _combo_step: int) -> void:
	_combat_stance_timer = 2.6
	attack_performed.emit(attack_name)


func perform_dodge() -> void:
	if not can_move or _is_dead or _dodge_cooldown > 0.0:
		return
	_dodge_cooldown = 0.65
	_dodge_invuln_timer = 0.30
	is_invulnerable = true
	_combat_stance_timer = 2.0
	if SoundManager != null:
		SoundManager.play_dodge()

	var dodge_dir := -visuals.global_transform.basis.z if visuals != null else -global_transform.basis.z
	if _input_direction.length_squared() > 0.05 and camera_pivot != null:
		var cb := camera_pivot.global_transform.basis
		var cf := Vector3(-cb.z.x, 0.0, -cb.z.z).normalized()
		var cr := Vector3(cb.x.x, 0.0, cb.x.z).normalized()
		var desired := (cf * (-_input_direction.y) + cr * _input_direction.x).normalized()
		if desired.length_squared() > 0.05:
			dodge_dir = desired
			if visuals != null:
				visuals.rotation.y = atan2(-dodge_dir.x, -dodge_dir.z)

	velocity.x = dodge_dir.x * 13.5
	velocity.z = dodge_dir.z * 13.5

	if visuals != null:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(visuals, "scale", Vector3(0.88, 0.78, 1.18), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(visuals, "rotation:x", -0.35, 0.11)
		tw.chain().tween_property(visuals, "scale", Vector3.ONE, 0.15)
		tw.parallel().tween_property(visuals, "rotation:x", 0.0, 0.15)


func _on_attack_finished(_attack_name: String, _combo_step: int) -> void:
	pass


func take_damage(amount: int) -> void:
	if is_invulnerable:
		return

	var defense: int = GameManager.get_bonus_defense() if (GameManager != null and GameManager.has_method("get_bonus_defense")) else 0
	var reduced: int = maxi(1, amount - defense)
	current_hp = max(0, current_hp - reduced)
	if SaveManager != null:
		SaveManager.current_hp = current_hp
	health_changed.emit(current_hp, max_hp)
	if SoundManager != null:
		SoundManager.play_hit()

	_hurt_recoil = 1.0
	if visuals != null:
		var tween = create_tween()
		tween.tween_property(visuals, "scale", Vector3(1.06, 0.94, 1.06), 0.07)
		tween.tween_property(visuals, "scale", Vector3(1.0, 1.0, 1.0), 0.10)

	if current_hp <= 0:
		die()


func heal(amount: int) -> void:
	current_hp = min(max_hp, current_hp + amount)
	if SaveManager != null:
		SaveManager.current_hp = current_hp
	health_changed.emit(current_hp, max_hp)


func die() -> void:
	if _is_dead:
		return
	_is_dead = true
	died.emit()
	can_move = false
	# Respawn in town after brief delay
	get_tree().create_timer(1.2).timeout.connect(func():
		current_hp = max_hp
		if SaveManager != null:
			SaveManager.current_hp = max_hp
			SaveManager.save_game()
		if GameManager != null:
			GameManager.change_scene_safely("res://scenes/town/town.tscn")
	)


func add_xp(amount: int) -> void:
	current_xp += amount
	if SaveManager != null:
		SaveManager.current_xp = current_xp
	xp_gained.emit(amount, current_xp, xp_to_next_level)
	while current_xp >= xp_to_next_level:
		current_xp -= xp_to_next_level
		level_up()


func level_up() -> void:
	level += 1
	xp_to_next_level = int(xp_to_next_level * 1.5)
	max_hp += 15
	current_hp = max_hp
	if SaveManager != null:
		SaveManager.level = level
		SaveManager.xp_to_next = xp_to_next_level
		SaveManager.max_hp = max_hp
		SaveManager.current_hp = current_hp
		SaveManager.save_game()
	
	if SoundManager != null:
		SoundManager.play_level_up()
	leveled_up.emit(level)
	health_changed.emit(current_hp, max_hp)


func add_coins(amount: int) -> void:
	coins += amount
	if SaveManager != null:
		SaveManager.coins = coins
		SaveManager.save_game()
	coins_changed.emit(coins)
	if GameManager != null:
		GameManager.coins_updated.emit(coins)
