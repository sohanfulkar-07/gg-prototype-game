class_name CreatureEntity
extends CharacterBody3D

## Living Open-World Wildlife & Town Critter Entity for SwordStrike.
## Integrates seamlessly with PlayerCombat (`take_damage`), food-chain hunting,
## habitat leashing, Town exclusion, distance-throttled mobile AI,
## single-death coin/XP rewards, physical LootPickup drops, and world HP bars.

signal creature_defeated(species_id: String, killer: Node)
signal creature_damaged(current_hp: int, max_hp: int)

enum State { IDLE, ROAM, GRAZE, SLEEP, FLEE, STALK_PREY, CHASE, ATTACK, RETURN_HOME, HURT, DEATH }

@export var species_id: String = "wild_rabbit"
@export var is_town_critter: bool = false

var species_name: String = "Wild Rabbit"
var creature_level: int = 1
var rarity: String = "Common"
var behavior_mode: String = "FLEE"
var habitat_name: String = "Forest"
var max_hp: int = 15
var current_hp: int = 15
var attack_damage: int = 0
var move_speed: float = 5.0
var detection_range: float = 9.0
var attack_range: float = 1.5
var prey_targets: Array = []
var predator_flee: Array = []

var home_position: Vector3 = Vector3.ZERO
var home_radius: float = 34.0
var current_state: State = State.IDLE
var is_dead: bool:
	get:
		return current_state == State.DEATH

var _visuals: Node3D = null
var _rig: Dictionary = {}
var _target_node: Node3D = null
var _roam_target: Vector3 = Vector3.ZERO
var _state_timer: float = 1.5
var _cooldown_timer: float = 0.0
var _hurt_timer: float = 0.0
var _hunt_cooldown: float = 0.0
var _ai_throttle_timer: float = 0.0
var _anim_t: float = 0.0
var _reward_granted: bool = false
var _player_ref: Node3D = null
var _hp_bar_root: Node3D = null
var _hp_fill_mesh: MeshInstance3D = null
var _rng := RandomNumberGenerator.new()


func setup_creature(p_species_id: String, spawn_pos: Vector3, p_town_critter: bool = false) -> void:
	species_id = p_species_id
	is_town_critter = p_town_critter
	home_position = spawn_pos
	if is_inside_tree():
		global_position = spawn_pos
	else:
		position = spawn_pos


func _ready() -> void:
	_rng.randomize()
	_load_stats_from_database()
	_build_body_and_collider()

	if is_town_critter:
		add_to_group("town_critter")
	else:
		add_to_group("enemy")
		add_to_group("wildlife")
		if behavior_mode == "FLEE" or species_id in ["wild_rabbit", "squirrel", "wild_deer", "red_fox", "mountain_goat", "wild_boar"]:
			add_to_group("wildlife_prey")

	_pick_new_roam_point()
	_state_timer = _rng.randf_range(0.8, 3.2)
	_anim_t = _rng.randf_range(0.0, TAU)


func _load_stats_from_database() -> void:
	if is_town_critter:
		var tc: Dictionary = CreatureDatabase.TOWN_CRITTERS.get(species_id, {})
		species_name = str(tc.get("name", "Town Chicken"))
		creature_level = 1
		rarity = "Common"
		behavior_mode = "TOWN_CRITTER"
		habitat_name = "Town"
		max_hp = 999
		current_hp = 999
		attack_damage = 0
		move_speed = float(tc.get("speed", 2.0))
		detection_range = 4.5
		attack_range = 0.0
		home_radius = 12.0
		return

	var sp := CreatureDatabase.get_species(species_id)
	species_name = str(sp.get("name", species_id.capitalize()))
	creature_level = int(sp.get("level", 1))
	rarity = str(sp.get("rarity", "Common"))
	behavior_mode = str(sp.get("behavior_mode", "FLEE"))
	habitat_name = str(sp.get("habitat", "Forest"))
	max_hp = int(sp.get("hp", 20))
	current_hp = max_hp
	attack_damage = int(sp.get("damage", 0))
	move_speed = float(sp.get("speed", 4.0))
	detection_range = float(sp.get("detect_range", 9.0))
	attack_range = float(sp.get("attack_range", 1.6))
	prey_targets = sp.get("prey_targets", [])
	predator_flee = sp.get("predator_flee", [])


func _build_body_and_collider() -> void:
	_visuals = Node3D.new()
	_visuals.name = "Visuals"
	add_child(_visuals)

	_rig = CreatureMeshBuilder.build_creature_rig(_visuals, species_id)
	var col_r: float = float(_rig.get("col_radius", 0.4))
	var col_h: float = float(_rig.get("col_height", 0.8))

	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap := CapsuleShape3D.new()
	cap.radius = col_r
	cap.height = maxf(col_r * 2.0 + 0.05, col_h)
	col.shape = cap
	col.position.y = cap.height * 0.5
	add_child(col)

	if not is_town_critter:
		_build_world_health_bar(float(_rig.get("bar_height", 1.35)))


func _build_world_health_bar(bar_y: float) -> void:
	_hp_bar_root = Node3D.new()
	_hp_bar_root.name = "CreatureHPBar"
	_hp_bar_root.position = Vector3(0.0, bar_y, 0.0)
	_hp_bar_root.visible = false
	add_child(_hp_bar_root)

	var name_lbl := Label3D.new()
	name_lbl.text = "%s  Lv.%d" % [species_name, creature_level]
	name_lbl.font_size = 24
	name_lbl.pixel_size = 0.0075
	name_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_lbl.modulate = CreatureDatabase.RARITY_COLORS.get(rarity, Color.WHITE)
	name_lbl.outline_size = 6
	name_lbl.position = Vector3(0.0, 0.16, 0.0)
	_hp_bar_root.add_child(name_lbl)

	var bg_mi := MeshInstance3D.new()
	bg_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bg_box := BoxMesh.new()
	bg_box.size = Vector3(0.88, 0.08, 0.02)
	var bg_mat := StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.albedo_color = Color(0.06, 0.06, 0.08, 0.88)
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bg_box.material = bg_mat
	bg_mi.mesh = bg_box
	_hp_bar_root.add_child(bg_mi)

	_hp_fill_mesh = MeshInstance3D.new()
	_hp_fill_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fill_box := BoxMesh.new()
	fill_box.size = Vector3(0.84, 0.055, 0.024)
	var fill_mat := StandardMaterial3D.new()
	fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill_mat.albedo_color = Color(0.86, 0.22, 0.22) if attack_damage > 0 else Color(0.32, 0.82, 0.44)
	fill_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fill_box.material = fill_mat
	_hp_fill_mesh.mesh = fill_box
	_hp_bar_root.add_child(_hp_fill_mesh)


func _physics_process(delta: float) -> void:
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta
	if _hurt_timer > 0.0:
		_hurt_timer -= delta
	if _hunt_cooldown > 0.0:
		_hunt_cooldown -= delta

	# Find player safely
	if _player_ref == null or not is_instance_valid(_player_ref):
		if get_tree() != null:
			_player_ref = get_tree().get_first_node_in_group("player") as Node3D

	var dist_to_player := 999.0
	if _player_ref != null:
		dist_to_player = global_position.distance_to(_player_ref.global_position)

	# Tiered mobile distance optimization: sleep & cull animations on distant wildlife
	if not is_town_critter and current_state != State.DEATH:
		if dist_to_player > 135.0:
			_ai_throttle_timer += delta
			if _ai_throttle_timer < 1.25:
				return
			_ai_throttle_timer = 0.0
			if not is_on_floor():
				velocity.y -= 14.0 * 1.25
				move_and_slide()
			_update_hp_bar_visibility(dist_to_player)
			return
		elif dist_to_player > 55.0:
			_ai_throttle_timer += delta
			if _ai_throttle_timer < 0.25:
				return
			delta = _ai_throttle_timer
			_ai_throttle_timer = 0.0

	if not is_on_floor():
		velocity.y -= 14.0 * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	if current_state == State.DEATH:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	_update_creature_ai(delta, dist_to_player)
	move_and_slide()
	_animate_creature(delta)
	_update_hp_bar_visibility(dist_to_player)


func _update_creature_ai(delta: float, dist_to_player: float) -> void:
	# 1. Strict Town Exclusion for all 20 Open-World Creatures (always steer radially outward)
	if not is_town_critter:
		var out_vec := Vector3(global_position.x, 0.0, global_position.z)
		var flat_dist := out_vec.length()
		if flat_dist < CreatureDatabase.TOWN_EXCLUSION_RADIUS + 2.0:
			var out_dir := out_vec.normalized() if flat_dist > 0.05 else Vector3(0.0, 0.0, 1.0)
			current_state = State.RETURN_HOME
			_steer_toward(global_position + out_dir * 12.0, move_speed * 1.25, delta)
			return
	else:
		# Town critters remain inside safe town bounds
		if Vector2(global_position.x, global_position.z).length() > 17.5:
			_steer_toward(Vector3.ZERO, move_speed, delta)
			return

	# 2. Check habitat leash
	if current_state != State.FLEE and current_state != State.DEATH:
		if global_position.distance_to(home_position) > home_radius * 1.45:
			current_state = State.RETURN_HOME

	match current_state:
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
			if _hurt_timer <= 0.0:
				if behavior_mode in ["FLEE"]:
					current_state = State.FLEE
				elif attack_damage > 0:
					_target_node = _player_ref
					current_state = State.CHASE
				else:
					current_state = State.ROAM

		State.ATTACK:
			velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)

		State.FLEE:
			_state_timer -= delta
			var threat := _target_node if (_target_node != null and is_instance_valid(_target_node)) else _player_ref
			if threat != null:
				var away := (global_position - threat.global_position)
				away.y = 0.0
				if away.length_squared() < 0.01:
					away = Vector3(1, 0, 0)
				var flee_pt := global_position + away.normalized() * 8.0
				# Keep open-world flee vectors outside Town radius
				if not is_town_critter and Vector2(flee_pt.x, flee_pt.z).length() < CreatureDatabase.TOWN_EXCLUSION_RADIUS + 4.0:
					flee_pt = home_position
				_steer_toward(flee_pt, move_speed * 1.28, delta)
			if _state_timer <= 0.0 or (threat != null and global_position.distance_to(threat.global_position) > detection_range * 1.8):
				current_state = State.ROAM
				_pick_new_roam_point()

		State.CHASE, State.STALK_PREY:
			if _target_node == null or not is_instance_valid(_target_node):
				current_state = State.ROAM
				return
			if _target_node.get("current_state") == State.DEATH:
				_target_node = null
				current_state = State.ROAM
				return
			var dist := global_position.distance_to(_target_node.global_position)
			if dist <= attack_range:
				velocity.x = 0.0
				velocity.z = 0.0
				if _cooldown_timer <= 0.0:
					_perform_creature_attack()
			elif dist > detection_range * 1.9 or global_position.distance_to(home_position) > home_radius * 1.7:
				_target_node = null
				current_state = State.RETURN_HOME
			else:
				var spd := move_speed * (1.12 if current_state == State.CHASE else 0.92)
				_steer_toward(_target_node.global_position, spd, delta)

		State.RETURN_HOME:
			_steer_toward(home_position, move_speed, delta)
			if global_position.distance_to(home_position) <= 4.5:
				current_state = State.IDLE
				_state_timer = _rng.randf_range(1.2, 2.8)

		_:
			# IDLE / ROAM / GRAZE / SLEEP
			_state_timer -= delta
			if current_state == State.ROAM:
				_steer_toward(_roam_target, move_speed * 0.45, delta)
				if global_position.distance_to(_roam_target) < 1.2 or _state_timer <= 0.0:
					var next_r := _rng.randf()
					if next_r < 0.45:
						current_state = State.GRAZE
					elif next_r < 0.65 and not is_town_critter and attack_damage == 0:
						current_state = State.SLEEP
					else:
						current_state = State.IDLE
					_state_timer = _rng.randf_range(1.8, 4.2)
			else:
				velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
				velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
				if _state_timer <= 0.0:
					current_state = State.ROAM
					_pick_new_roam_point()

			_evaluate_surroundings(dist_to_player)


func _evaluate_surroundings(dist_to_player: float) -> void:
	if is_town_critter:
		if _player_ref != null and dist_to_player < 2.8:
			_target_node = _player_ref
			current_state = State.FLEE
			_state_timer = 1.6
		return

	# Peaceful / Herbivore reacts to player proximity or nearby predators
	if behavior_mode == "FLEE":
		if _player_ref != null and dist_to_player < detection_range:
			_target_node = _player_ref
			current_state = State.FLEE
			_state_timer = 3.2
			return
		var pred := _find_nearby_predator()
		if pred != null:
			_target_node = pred
			current_state = State.FLEE
			_state_timer = 3.6
			return

	# Hostile / Predator / Territorial threat checks against player
	if _player_ref != null and dist_to_player <= detection_range:
		if behavior_mode in ["HOSTILE", "PREDATOR", "AERIAL_PREDATOR", "AMBUSH_WATER"]:
			if dist_to_player <= detection_range * (0.75 if behavior_mode == "AMBUSH_WATER" else 0.95):
				_target_node = _player_ref
				current_state = State.CHASE
				return
		elif behavior_mode in ["TERRITORIAL", "TERRITORIAL_HUNTER"]:
			if dist_to_player <= detection_range * 0.62:
				_target_node = _player_ref
				current_state = State.CHASE
				return

	# Food-Chain Hunting: Predators occasionally hunt nearby prey species
	if _hunt_cooldown <= 0.0 and not prey_targets.is_empty():
		var prey := _find_nearby_prey()
		if prey != null:
			_target_node = prey
			current_state = State.STALK_PREY


func _find_nearby_predator() -> Node3D:
	if predator_flee.is_empty() or get_tree() == null:
		return null
	for w in get_tree().get_nodes_in_group("wildlife"):
		if w == self or not is_instance_valid(w) or not (w is CreatureEntity):
			continue
		if w.species_id in predator_flee and w.current_state != State.DEATH:
			if global_position.distance_to(w.global_position) <= detection_range * 1.25:
				return w
	return null


func _find_nearby_prey() -> Node3D:
	if get_tree() == null:
		return null
	var best: Node3D = null
	var best_d := detection_range * 1.4
	for p in get_tree().get_nodes_in_group("wildlife_prey"):
		if p == self or not is_instance_valid(p) or not (p is CreatureEntity):
			continue
		if p.current_state == State.DEATH:
			continue
		if p.species_id in prey_targets:
			var d := global_position.distance_to(p.global_position)
			if d < best_d:
				best_d = d
				best = p
	return best


func _steer_toward(dest: Vector3, spd: float, delta: float) -> void:
	var dir := dest - global_position
	dir.y = 0.0
	if dir.length_squared() > 0.02:
		dir = dir.normalized()
		velocity.x = dir.x * spd
		velocity.z = dir.z * spd
		if _visuals != null:
			var yaw := atan2(-dir.x, -dir.z)
			_visuals.rotation.y = lerp_angle(_visuals.rotation.y, yaw, 9.0 * delta)
	else:
		velocity.x = 0.0
		velocity.z = 0.0


func _pick_new_roam_point() -> void:
	for _attempt in range(5):
		var a := _rng.randf_range(0.0, TAU)
		var d := _rng.randf_range(4.0, home_radius * 0.85)
		var pt := home_position + Vector3(cos(a) * d, 0.0, sin(a) * d)
		if is_town_critter:
			if Vector2(pt.x, pt.z).length() < 15.5:
				_roam_target = pt
				return
		else:
			if Vector2(pt.x, pt.z).length() > CreatureDatabase.TOWN_EXCLUSION_RADIUS + 4.0:
				_roam_target = pt
				return
	_roam_target = home_position


func _perform_creature_attack() -> void:
	if attack_damage <= 0 or _target_node == null or not is_instance_valid(_target_node):
		return
	current_state = State.ATTACK
	_cooldown_timer = 1.25 if creature_level < 12 else 1.05

	var dir := (_target_node.global_position - global_position)
	dir.y = 0.0
	if dir.length_squared() > 0.01 and _visuals != null:
		_visuals.rotation.y = atan2(-dir.x, -dir.z)

	if _visuals != null:
		var tw := create_tween()
		tw.tween_property(_visuals, "position:y", 0.24, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_visuals, "position:y", 0.0, 0.12).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_IN)

	get_tree().create_timer(0.16).timeout.connect(func():
		if not is_instance_valid(self) or current_state == State.DEATH:
			return
		if _target_node != null and is_instance_valid(_target_node) and _target_node.has_method("take_damage"):
			var dist := global_position.distance_to(_target_node.global_position)
			if dist <= attack_range + 0.85:
				if _target_node.is_in_group("player"):
					_target_node.take_damage(attack_damage)
				else:
					var kb := (_target_node.global_position - global_position).normalized()
					kb.y = 0.0
					_target_node.call("take_damage", attack_damage, kb)
					_hunt_cooldown = 16.0
		if current_state != State.DEATH and current_state != State.HURT:
			current_state = State.CHASE
	)


## Integration with PlayerCombat AttackHitbox & Skill attacks
func take_damage(amount: int, knockback_dir: Vector3 = Vector3.ZERO) -> void:
	if is_town_critter or current_state == State.DEATH:
		return

	current_hp = maxi(0, current_hp - amount)
	creature_damaged.emit(current_hp, max_hp)
	_update_hp_bar_fill()

	# First discover creature on engagement
	if SaveManager != null and SaveManager.has_method("mark_creature_discovered"):
		SaveManager.mark_creature_discovered(species_id)

	if SoundManager != null:
		SoundManager.play_hit()

	var kb_scale := 4.5 if creature_level < 10 else 2.2
	velocity.x = knockback_dir.x * kb_scale
	velocity.z = knockback_dir.z * kb_scale

	if current_hp <= 0:
		_die()
		return

	_hurt_timer = 0.22
	current_state = State.HURT
	if _visuals != null:
		var tw := create_tween()
		tw.tween_property(_visuals, "scale", Vector3(1.12, 0.88, 1.12), 0.06)
		tw.tween_property(_visuals, "scale", Vector3.ONE, 0.10)

	# Defensive creatures & predators fight back when hit; pure prey flee!
	if behavior_mode in ["DEFENSIVE", "HUNTER_DEFENSIVE", "TERRITORIAL", "TERRITORIAL_HUNTER", "PREDATOR", "AERIAL_PREDATOR", "AMBUSH_WATER", "HOSTILE"]:
		_target_node = _player_ref
	elif behavior_mode == "FLEE":
		_target_node = _player_ref


func _die() -> void:
	if current_state == State.DEATH:
		return
	current_state = State.DEATH
	if _hp_bar_root != null:
		_hp_bar_root.visible = false

	var col := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col != null:
		col.set_deferred("disabled", true)

	if not _reward_granted and not is_town_critter:
		_reward_granted = true
		_grant_hunt_rewards()

	if SoundManager != null:
		if creature_level >= 15:
			SoundManager.play_boss_roar()
		else:
			SoundManager.play_enemy_death()

	creature_defeated.emit(species_id, _player_ref)

	if _visuals != null:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_visuals, "rotation:z", 1.35, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_visuals, "position:y", -0.15, 0.35)
		tw.chain().tween_interval(1.2)
		tw.chain().tween_callback(queue_free)
	else:
		queue_free()


func _grant_hunt_rewards() -> void:
	var sp := CreatureDatabase.get_species(species_id)
	var coin_reward := CreatureDatabase.roll_coins(species_id)
	var xp_reward := int(sp.get("xp", 10))
	var luck_bonus: float = GameManager.get_drop_luck_bonus() if (GameManager != null and GameManager.has_method("get_drop_luck_bonus")) else 0.0
	var drops := CreatureDatabase.roll_drops(species_id, luck_bonus)

	# Award coins & XP via existing Player/SaveManager systems
	if _player_ref != null and is_instance_valid(_player_ref):
		if _player_ref.has_method("add_coins"):
			_player_ref.add_coins(coin_reward)
		if _player_ref.has_method("add_xp"):
			_player_ref.add_xp(xp_reward)
	elif SaveManager != null:
		SaveManager.coins += coin_reward
		SaveManager.save_game()

	# Record Bestiary kill & Hunting Quest progress
	if SaveManager != null and SaveManager.has_method("record_creature_kill"):
		SaveManager.record_creature_kill(species_id)

	# Spawn physical ground LootPickup nodes
	var parent_world := get_parent()
	if parent_world != null:
		for i in range(drops.size()):
			var d: Dictionary = drops[i]
			var pickup := LootPickup.new()
			var ang := float(i) * 2.1 + _rng.randf_range(0.0, 1.0)
			var offset := Vector3(cos(ang) * 0.75, 0.0, sin(ang) * 0.75)
			var drop_pos := global_position + offset
			pickup.setup(str(d["mat_id"]), int(d["qty"]), drop_pos)
			parent_world.add_child(pickup)
			pickup.global_position = drop_pos

	# Reward Notification via GameUI
	var ui := get_tree().get_first_node_in_group("game_ui") if get_tree() != null else null
	if ui != null and ui.has_method("show_reward_toast"):
		var drop_summary := ""
		if not drops.is_empty():
			var first_mat := CreatureDatabase.get_material(str(drops[0]["mat_id"]))
			drop_summary = " • Dropped %dx %s" % [int(drops[0]["qty"]), str(first_mat.get("name", "Loot"))]
		ui.show_reward_toast("%s Defeated!" % species_name, "+%d Coins • +%d XP%s" % [coin_reward, xp_reward, drop_summary], CreatureDatabase.RARITY_COLORS.get(rarity, UIThemeHelper.COL_GOLD_BRIGHT))


func _update_hp_bar_fill() -> void:
	if _hp_fill_mesh == null:
		return
	var frac := clampf(float(current_hp) / maxf(1.0, float(max_hp)), 0.0, 1.0)
	_hp_fill_mesh.scale.x = maxf(0.01, frac)
	_hp_fill_mesh.position.x = -0.42 * (1.0 - frac)


func _update_hp_bar_visibility(dist_to_player: float) -> void:
	if _hp_bar_root == null:
		return
	var show := (current_hp < max_hp and dist_to_player < 26.0) or dist_to_player < 12.5
	_hp_bar_root.visible = show and current_state != State.DEATH


func _animate_creature(delta: float) -> void:
	if _rig.is_empty():
		return
	var body := _rig.get("body") as Node3D
	var head := _rig.get("head") as Node3D
	var tail := _rig.get("tail") as Node3D
	var legs: Array = _rig.get("legs", [])
	var wings: Array = _rig.get("wings", [])

	var speed := Vector2(velocity.x, velocity.z).length()
	var is_moving := speed > 0.25
	_anim_t += delta * (speed * 2.8 if is_moving else 2.2)

	if current_state == State.SLEEP:
		if body != null:
			body.scale.y = lerpf(body.scale.y, 0.78, 5.0 * delta)
		if head != null:
			head.rotation.x = lerpf(head.rotation.x, 0.35, 5.0 * delta)
		return
	elif body != null:
		body.scale.y = lerpf(body.scale.y, 1.0, 8.0 * delta)

	# Hopping rabbits & fluttering wings vs 4-legged gallop
	if is_moving:
		var leg_amp := 0.52 if current_state == State.FLEE or current_state == State.CHASE else 0.32
		for i in range(legs.size()):
			var leg := legs[i] as Node3D
			if leg != null:
				var phase := _anim_t + (0.0 if (i % 2 == 0) else PI)
				if species_id == "giant_cave_spider":
					leg.rotation.z = sin(phase + i * 0.7) * 0.22
				else:
					leg.rotation.x = sin(phase) * leg_amp
		if body != null and species_id in ["wild_rabbit", "squirrel"]:
			body.position.y = (0.18 if species_id == "wild_rabbit" else 0.15) + absf(sin(_anim_t)) * 0.08
	else:
		for leg in legs:
			if leg != null:
				leg.rotation.x = lerpf(leg.rotation.x, 0.0, 10.0 * delta)
				leg.rotation.z = lerpf(leg.rotation.z, 0.0, 10.0 * delta)

	# Wing flapping for Eagle & Wyvern
	for i in range(wings.size()):
		var w := wings[i] as Node3D
		if w != null:
			var side := -1.0 if i == 0 else 1.0
			var flap_rate := 8.5 if is_moving else 3.2
			var flap_amp := 0.42 if is_moving else 0.16
			w.rotation.z = side * (0.12 + sin(_anim_t * flap_rate * 0.25) * flap_amp)

	# Idle grazing / pecking / head look & tail sway
	if head != null:
		if current_state == State.GRAZE:
			head.rotation.x = lerpf(head.rotation.x, 0.42 + sin(_anim_t * 2.4) * 0.12, 6.0 * delta)
		else:
			head.rotation.x = lerpf(head.rotation.x, sin(_anim_t * 0.8) * 0.05, 6.0 * delta)
			head.rotation.y = sin(_anim_t * 0.6) * 0.16
	if tail != null:
		tail.rotation.y = sin(_anim_t * 1.6) * 0.22
