class_name BasicEnemy
extends CharacterBody3D

## Signals for combat and AI event tracking
signal enemy_damaged(current_hp: int, max_hp: int)
signal enemy_died
signal player_damaged(damage: int)

enum State { IDLE, CHASE, ATTACK, HURT, DEATH }

# ==========================================
# Exported Enemy Stats & Tuning
# ==========================================
@export_group("Enemy Stats")
@export var max_hp: int = 30
@export var current_hp: int = 30
@export var attack_damage: int = 5
@export var move_speed: float = 2.0
@export var detection_range: float = 7.0
@export var attack_range: float = 1.5
@export var attack_cooldown: float = 1.0
@export var xp_reward: int = 10
@export var min_coins: int = 1
@export var max_coins: int = 2

@export_group("Movement & Physics")
@export var rotation_speed: float = 10.0
@export var gravity: float = 14.0

# State variables
var current_state: State = State.IDLE
var _cooldown_timer: float = 0.0
var _hurt_timer: float = 0.0
var _target_player: Node3D = null

# Node References
@onready var visuals: Node3D = $Visuals
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var attack_area: Area3D = get_node_or_null("Visuals/EnemyAttackArea")
@onready var attack_shape: CollisionShape3D = get_node_or_null("Visuals/EnemyAttackArea/CollisionShape3D")
@onready var body_mesh: MeshInstance3D = get_node_or_null("Visuals/Body")
@onready var left_leg: Node3D = get_node_or_null("Visuals/LeftLeg")
@onready var right_leg: Node3D = get_node_or_null("Visuals/RightLeg")
@onready var left_arm: Node3D = get_node_or_null("Visuals/LeftArm")
@onready var right_arm: Node3D = get_node_or_null("Visuals/RightArm")

# Initial materials for hurt flash
var _original_material: Material = null
var _walk_cycle_time: float = 0.0
var _spawn_origin: Vector3 = Vector3.ZERO
var _patrol_target: Vector3 = Vector3.ZERO
var _patrol_wait_timer: float = 0.8
var _attack_seq: int = 0


func _ready() -> void:
	add_to_group("enemy")
	current_hp = max_hp
	_spawn_origin = global_position
	_patrol_target = _spawn_origin

	var tier := "basic"
	if max_hp >= 75:
		tier = "elite"
	elif max_hp >= 40:
		tier = "strong"
	var upgraded_body := CharacterRigBuilder.upgrade_enemy_rig(self, tier)
	if upgraded_body != null:
		body_mesh = upgraded_body
	left_leg = get_node_or_null("Visuals/LeftLeg")
	right_leg = get_node_or_null("Visuals/RightLeg")
	left_arm = get_node_or_null("Visuals/LeftArm")
	right_arm = get_node_or_null("Visuals/RightArm")

	if body_mesh != null:
		_original_material = body_mesh.get_surface_override_material(0)
		if _original_material == null and body_mesh.mesh != null:
			_original_material = body_mesh.mesh.material

	if attack_area != null:
		attack_area.monitoring = false
		attack_area.body_entered.connect(_on_attack_area_body_entered)
		
	if attack_shape != null:
		attack_shape.disabled = true

	_find_player()


func _physics_process(delta: float) -> void:
	# Decrement timers
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta
	if _hurt_timer > 0.0:
		_hurt_timer -= delta

	# Apply gravity
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	if current_state == State.DEATH:
		move_and_slide()
		return

	# Locate player safely if lost
	if _target_player == null or not is_instance_valid(_target_player):
		_find_player()

	_update_ai_state(delta)
	move_and_slide()
	_process_procedural_animation(delta)


func _process_procedural_animation(delta: float) -> void:
	var horizontal_speed = Vector2(velocity.x, velocity.z).length()
	if horizontal_speed > 0.2 and (current_state == State.CHASE or current_state == State.IDLE):
		_walk_cycle_time += delta * horizontal_speed * 4.5
		var stride = sin(_walk_cycle_time) * 0.32
		if left_leg != null:
			left_leg.rotation.x = stride
		if right_leg != null:
			right_leg.rotation.x = -stride
		if left_arm != null:
			left_arm.rotation.x = -stride * 0.6
		if right_arm != null:
			right_arm.rotation.x = stride * 0.6
	else:
		if left_leg != null:
			left_leg.rotation.x = lerp_angle(left_leg.rotation.x, 0.0, 10.0 * delta)
		if right_leg != null:
			right_leg.rotation.x = lerp_angle(right_leg.rotation.x, 0.0, 10.0 * delta)
		if left_arm != null:
			left_arm.rotation.x = lerp_angle(left_arm.rotation.x, 0.0, 10.0 * delta)
		if right_arm != null:
			right_arm.rotation.x = lerp_angle(right_arm.rotation.x, 0.0, 10.0 * delta)


## Safely locates the player in the tree using Godot groups
func _find_player() -> void:
	_target_player = get_tree().get_first_node_in_group("player") as Node3D


## AI State Machine handling IDLE, CHASE, ATTACK, and HURT states
func _update_ai_state(delta: float) -> void:
	if _target_player == null:
		current_state = State.IDLE
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
		return

	var dist_to_player = global_position.distance_to(_target_player.global_position)
	var player_dir = (_target_player.global_position - global_position)
	player_dir.y = 0.0
	
	match current_state:
		State.IDLE:
			if dist_to_player <= detection_range:
				current_state = State.CHASE
			else:
				_update_idle_patrol(delta)

		State.CHASE:
			if dist_to_player <= attack_range:
				velocity.x = 0.0
				velocity.z = 0.0
				if _cooldown_timer <= 0.0:
					_perform_attack()
			elif dist_to_player > detection_range + 3.0:
				current_state = State.IDLE
			else:
				_update_chase_movement(delta, dist_to_player, player_dir)

		State.HURT:
			# Decelerate knockback
			velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
			if _hurt_timer <= 0.0:
				current_state = State.CHASE

		State.ATTACK:
			# Decelerate during attack animation
			velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)


## Executes enemy melee strike with visual telegraph and active damage window
func _update_idle_patrol(delta: float) -> void:
	var to_target := _patrol_target - global_position
	to_target.y = 0.0
	if to_target.length() <= 0.35:
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
		_patrol_wait_timer -= delta
		if _patrol_wait_timer <= 0.0:
			var angle := randf() * TAU
			var radius := randf_range(0.8, 2.4)
			_patrol_target = _spawn_origin + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
			_patrol_wait_timer = randf_range(1.2, 2.6)
	else:
		var dir := to_target.normalized()
		var patrol_speed := move_speed * 0.45
		velocity.x = dir.x * patrol_speed
		velocity.z = dir.z * patrol_speed
		if visuals != null:
			var target_rot = atan2(-dir.x, -dir.z)
			visuals.rotation.y = lerp_angle(visuals.rotation.y, target_rot, rotation_speed * 0.6 * delta)


func _get_separation_offset() -> Vector3:
	if get_tree() == null:
		return Vector3.ZERO
	var push := Vector3.ZERO
	for node in get_tree().get_nodes_in_group("enemy"):
		if node == self or not (node is Node3D):
			continue
		var diff := global_position - (node as Node3D).global_position
		diff.y = 0.0
		var dist := diff.length()
		if dist > 0.01 and dist < 1.35:
			push += diff.normalized() * ((1.35 - dist) / 1.35)
	return push.limit_length(1.2)


func _update_chase_movement(delta: float, _dist_to_player: float, player_dir: Vector3) -> void:
	if player_dir.length() < 0.001:
		return
	var desired_dir := (player_dir.normalized() + _get_separation_offset() * 0.6).normalized()
	velocity.x = desired_dir.x * move_speed
	velocity.z = desired_dir.z * move_speed
	if visuals != null:
		var look_dir := player_dir.normalized()
		var target_rot = atan2(-look_dir.x, -look_dir.z)
		visuals.rotation.y = lerp_angle(visuals.rotation.y, target_rot, rotation_speed * delta)


func _perform_attack() -> void:
	current_state = State.ATTACK
	_attack_seq += 1
	var seq := _attack_seq
	_cooldown_timer = attack_cooldown

	# Face player before striking
	if _target_player != null and visuals != null:
		var dir = (_target_player.global_position - global_position)
		dir.y = 0.0
		if dir.length() > 0.01:
			dir = dir.normalized()
			visuals.rotation.y = atan2(-dir.x, -dir.z)

	# Telegraph attack (windup)
	var tween = create_tween()
	tween.tween_property(visuals, "position:y", 0.3, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(visuals, "position:y", 0.0, 0.1).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_IN)

	# Activate hitbox mid-swing, guarded against stun or death during windup
	get_tree().create_timer(0.15).timeout.connect(func():
		if not is_instance_valid(self) or seq != _attack_seq or current_state != State.ATTACK:
			return
		_set_attack_hitbox_active(true)
		get_tree().create_timer(0.15).timeout.connect(func():
			if not is_instance_valid(self):
				return
			_set_attack_hitbox_active(false)
			if seq == _attack_seq and current_state == State.ATTACK:
				current_state = State.CHASE
		)
	)


## Enables or disables enemy attack hitbox
func _set_attack_hitbox_active(active: bool) -> void:
	if attack_area != null:
		attack_area.monitoring = active
	if attack_shape != null:
		attack_shape.disabled = not active


## Called when player's sword or attack hitbox strikes the enemy
func take_damage(amount: int, knockback_dir: Vector3 = Vector3.ZERO) -> void:
	if current_state == State.DEATH:
		return

	current_hp = max(0, current_hp - amount)
	enemy_damaged.emit(current_hp, max_hp)
	if SoundManager != null:
		SoundManager.play_hit()

	# Apply knockback force
	if knockback_dir != Vector3.ZERO:
		velocity.x = knockback_dir.x * 5.0
		velocity.z = knockback_dir.z * 5.0

	# Flash hurt visual
	_flash_hurt()

	if current_hp <= 0:
		die()
	else:
		_attack_seq += 1
		_set_attack_hitbox_active(false)
		current_state = State.HURT
		_hurt_timer = 0.25


## Brief visual flash feedback when hit
func _flash_hurt() -> void:
	if body_mesh == null:
		return
		
	var flash_mat = StandardMaterial3D.new()
	flash_mat.albedo_color = Color(1.0, 0.2, 0.2, 1.0)
	body_mesh.set_surface_override_material(0, flash_mat)
	
	get_tree().create_timer(0.12).timeout.connect(func():
		if is_instance_valid(self) and body_mesh != null:
			body_mesh.set_surface_override_material(0, _original_material)
	)


## Handles enemy death logic
func die() -> void:
	if current_state == State.DEATH:
		return
	current_state = State.DEATH
	_attack_seq += 1
	enemy_died.emit()
	if SoundManager != null:
		SoundManager.play_enemy_death()

	# Grant XP to player and spawn floating reward text
	if _target_player != null and is_instance_valid(_target_player) and _target_player.has_method("add_xp"):
		_target_player.add_xp(xp_reward)
		var text_scene = preload("res://scenes/props/floating_text.tscn")
		if text_scene != null and get_tree() != null and get_tree().current_scene != null:
			var ftext = text_scene.instantiate()
			get_tree().current_scene.add_child(ftext)
			ftext.global_position = global_position + Vector3(0, 1.3, 0)
			ftext.setup("+%d XP" % xp_reward, Color(0.3, 0.9, 1.0), 24)

	# Spawn coins
	_spawn_coins()
	
	if collision_shape != null:
		collision_shape.disabled = true
	_set_attack_hitbox_active(false)

	# Death animation: shrink, rotate, fade
	var tween = create_tween().set_parallel(true)
	tween.tween_property(visuals, "scale", Vector3(0.01, 0.01, 0.01), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(visuals, "rotation:x", deg_to_rad(90), 0.45)
	
	get_tree().create_timer(0.5).timeout.connect(queue_free)


func _spawn_coins() -> void:
	var coin_count = randi_range(min_coins, max_coins)
	var coin_scene = preload("res://scenes/levels/coin_pickup.tscn")
	var parent_node = get_parent()
	if parent_node == null:
		return

	for i in range(coin_count):
		var coin = coin_scene.instantiate()
		parent_node.call_deferred("add_child", coin)
		var offset = Vector3(randf_range(-0.5, 0.5), 0.2, randf_range(-0.5, 0.5))
		coin.set_deferred("global_position", global_position + offset)


## Callback when enemy attack hitbox strikes player
func _on_attack_area_body_entered(body: Node) -> void:
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(attack_damage)
		player_damaged.emit(attack_damage)
