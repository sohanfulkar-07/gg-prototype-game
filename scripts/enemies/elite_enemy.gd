class_name EliteEnemy
extends BasicEnemy

var _slam_cycle: int = 0
var _slam_ring: MeshInstance3D = null


func _init() -> void:
	max_hp = 80
	current_hp = 80
	attack_damage = 12
	move_speed = 2.0
	detection_range = 9.0
	attack_range = 1.8
	attack_cooldown = 0.8
	xp_reward = 40
	min_coins = 3
	max_coins = 5


func _ready() -> void:
	super._ready()
	_slam_ring = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 2.6
	cyl.bottom_radius = 2.6
	cyl.height = 0.05
	_slam_ring.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.28, 0.12, 0.42)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_slam_ring.material_override = mat
	_slam_ring.position.y = 0.04
	_slam_ring.visible = false
	add_child(_slam_ring)


func _perform_attack() -> void:
	_slam_cycle = (_slam_cycle + 1) % 2
	if _slam_cycle == 0:
		_perform_heavy_slam()
	else:
		super._perform_attack()


func _perform_heavy_slam() -> void:
	current_state = State.ATTACK
	_attack_seq += 1
	var seq := _attack_seq
	_cooldown_timer = attack_cooldown * 1.45

	if _target_player != null and visuals != null:
		var dir := (_target_player.global_position - global_position)
		dir.y = 0.0
		if dir.length() > 0.01:
			dir = dir.normalized()
			visuals.rotation.y = atan2(-dir.x, -dir.z)

	if _slam_ring != null:
		_slam_ring.visible = true
		_slam_ring.scale = Vector3(0.2, 1.0, 0.2)
		var ring_tw := create_tween()
		ring_tw.tween_property(_slam_ring, "scale", Vector3.ONE, 0.36)

	var jump_tw := create_tween()
	if visuals != null:
		jump_tw.tween_property(visuals, "position:y", 0.55, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		jump_tw.chain().tween_property(visuals, "position:y", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	get_tree().create_timer(0.36).timeout.connect(func():
		if not is_instance_valid(self):
			return
		if _slam_ring != null:
			_slam_ring.visible = false
		if seq != _attack_seq or current_state != State.ATTACK:
			return
		if SoundManager != null:
			SoundManager.play_hit()
		if _target_player != null and is_instance_valid(_target_player):
			var dist := global_position.distance_to(_target_player.global_position)
			if dist <= 2.6 and _target_player.has_method("take_damage"):
				var dmg := attack_damage + 4
				_target_player.take_damage(dmg)
				player_damaged.emit(dmg)
		if seq == _attack_seq and current_state == State.ATTACK:
			current_state = State.CHASE
	)


func die() -> void:
	if _slam_ring != null:
		_slam_ring.visible = false
	super.die()
