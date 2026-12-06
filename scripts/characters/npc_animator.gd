class_name NPCAnimator
extends Node

## Lightweight procedural idle, turning, and dialogue gesture animator for Town & Ending NPCs.
## Zero skeleton overhead — blends smoothly on mobile GL Compatibility.

var _npc_root: Node3D = null
var _torso: Node3D = null
var _head: Node3D = null
var _left_arm: Node3D = null
var _right_arm: Node3D = null

var _base_yaw: float = 0.0
var _time_offset: float = 0.0
var _t: float = 0.0
var _is_talking: bool = false
var _player_near: bool = false
var _player: Node3D = null


func setup(npc_root: Node3D, torso: Node3D, head: Node3D, l_arm: Node3D, r_arm: Node3D) -> void:
	_npc_root = npc_root
	_torso = torso
	_head = head
	_left_arm = l_arm
	_right_arm = r_arm
	if _npc_root != null:
		_base_yaw = _npc_root.rotation.y
	_time_offset = float(abs(npc_root.name.hash() % 100)) * 0.07

	var area := npc_root.get_node_or_null("Area3D") as Area3D
	if area != null:
		area.body_entered.connect(func(b):
			if b.is_in_group("player"):
				_player = b
				_player_near = true
		)
		area.body_exited.connect(func(b):
			if b == _player:
				_player_near = false
		)


func set_talking(active: bool) -> void:
	_is_talking = active


func _process(delta: float) -> void:
	if _npc_root == null or not is_instance_valid(_npc_root):
		return

	_t += delta
	var phase := _t + _time_offset

	# Gentle idle torso breathing
	if _torso != null:
		var breath := sin(phase * 2.1)
		_torso.position.y = 0.90 + breath * 0.008
		_torso.rotation.x = sin(phase * 1.1) * 0.02 + (0.04 * sin(phase * 4.5) if _is_talking else 0.0)
		_torso.rotation.z = cos(phase * 0.85) * 0.015

	# Head look-around at rest + expressive nod/turn when player is nearby or talking
	if _head != null:
		var target_head_yaw := sin(phase * 0.65) * 0.16
		var target_head_pitch := sin(phase * 1.15) * 0.04
		if _is_talking:
			target_head_yaw = sin(phase * 2.4) * 0.10
			target_head_pitch = sin(phase * 5.2) * 0.09
		elif _player_near:
			target_head_yaw = 0.0
			target_head_pitch = -0.04
		_head.rotation.y = lerp_angle(_head.rotation.y, target_head_yaw, 6.0 * delta)
		_head.rotation.x = lerpf(_head.rotation.x, target_head_pitch, 6.0 * delta)

	# Smoothly turn body toward player when nearby/conversing, return to post facing when alone
	var desired_yaw := _base_yaw
	if (_player_near or _is_talking) and _player != null and is_instance_valid(_player):
		var to_p := _player.global_position - _npc_root.global_position
		to_p.y = 0.0
		if to_p.length_squared() > 0.05:
			desired_yaw = atan2(-to_p.x, -to_p.z)
	_npc_root.rotation.y = lerp_angle(_npc_root.rotation.y, desired_yaw, 5.5 * delta)

	# Left arm relaxed sway / conversational gesture (keeps RightArm weapon/staff planted)
	if _left_arm != null:
		var arm_x := sin(phase * 1.4) * 0.05
		var arm_z := -0.04
		if _is_talking:
			arm_x = 0.42 + sin(phase * 4.6) * 0.22
			arm_z = -0.16 - cos(phase * 3.1) * 0.08
		_left_arm.rotation.x = lerpf(_left_arm.rotation.x, arm_x, 7.0 * delta)
		_left_arm.rotation.z = lerpf(_left_arm.rotation.z, arm_z, 7.0 * delta)
