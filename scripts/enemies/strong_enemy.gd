class_name StrongEnemy
extends BasicEnemy

var _strafe_sign: float = 1.0
var _strafe_timer: float = 0.0
var _combo_step: int = 0


func _init() -> void:
	max_hp = 45
	current_hp = 45
	attack_damage = 8
	move_speed = 2.2
	detection_range = 8.0
	attack_range = 1.6
	attack_cooldown = 0.9
	xp_reward = 20
	min_coins = 2
	max_coins = 3


func _update_chase_movement(delta: float, dist_to_player: float, player_dir: Vector3) -> void:
	if player_dir.length() < 0.001:
		return
	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_sign = -_strafe_sign
		_strafe_timer = randf_range(1.1, 2.0)

	var forward := player_dir.normalized()
	var tangent := Vector3(-forward.z, 0.0, forward.x) * _strafe_sign
	# Circle/flank slightly as a duelist when closing in
	var flank_weight := 0.55 if dist_to_player <= 3.6 else 0.15
	var desired := (forward + tangent * flank_weight + _get_separation_offset() * 0.6).normalized()
	velocity.x = desired.x * move_speed
	velocity.z = desired.z * move_speed
	if visuals != null:
		var target_rot = atan2(-forward.x, -forward.z)
		visuals.rotation.y = lerp_angle(visuals.rotation.y, target_rot, rotation_speed * delta)


func _perform_attack() -> void:
	_combo_step = (_combo_step + 1) % 2
	if _combo_step == 1:
		# Fast two-strike duelist combo with guarded hit windows
		current_state = State.ATTACK
		_attack_seq += 1
		var seq := _attack_seq
		_cooldown_timer = attack_cooldown * 1.15
		if _target_player != null and visuals != null:
			var dir = (_target_player.global_position - global_position)
			dir.y = 0.0
			if dir.length() > 0.01:
				dir = dir.normalized()
				visuals.rotation.y = atan2(-dir.x, -dir.z)

		var tw = create_tween()
		tw.tween_property(visuals, "position:y", 0.25, 0.12)
		tw.chain().tween_property(visuals, "position:y", 0.0, 0.08)
		tw.chain().tween_property(visuals, "position:y", 0.28, 0.12)
		tw.chain().tween_property(visuals, "position:y", 0.0, 0.08)

		get_tree().create_timer(0.12).timeout.connect(func():
			if not is_instance_valid(self) or seq != _attack_seq or current_state != State.ATTACK:
				return
			_set_attack_hitbox_active(true)
			get_tree().create_timer(0.10).timeout.connect(func():
				if not is_instance_valid(self):
					return
				_set_attack_hitbox_active(false)
				get_tree().create_timer(0.12).timeout.connect(func():
					if not is_instance_valid(self) or seq != _attack_seq or current_state != State.ATTACK:
						return
					_set_attack_hitbox_active(true)
					get_tree().create_timer(0.11).timeout.connect(func():
						if not is_instance_valid(self):
							return
						_set_attack_hitbox_active(false)
						if seq == _attack_seq and current_state == State.ATTACK:
							current_state = State.CHASE
					)
				)
			)
		)
	else:
		super._perform_attack()
