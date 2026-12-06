class_name MainMenuEnvironment
extends Node3D

signal shot_changed(shot_index: int, shot_name: String)
signal cinematic_completed

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var camera: Camera3D = $Camera3D
@onready var hero_root: Node3D = $Hero
@onready var hero_visuals: Node3D = $Hero/Visuals
@onready var hero_sword: Node3D = get_node_or_null("Hero/Visuals/WeaponHolder/Sword")
@onready var hero_blade: MeshInstance3D = get_node_or_null("Hero/Visuals/WeaponHolder/Sword/Blade")
@onready var hero_weapon_holder: Node3D = get_node_or_null("Hero/Visuals/WeaponHolder")
@onready var hero_left_arm: Node3D = get_node_or_null("Hero/Visuals/LeftArm")
@onready var hero_right_arm: Node3D = get_node_or_null("Hero/Visuals/RightArm")

@onready var sun_light: DirectionalLight3D = $SunLight
@onready var lantern_light_1: OmniLight3D = get_node_or_null("Lanterns/Lantern1/Lamp/WarmLight")
@onready var lantern_light_2: OmniLight3D = get_node_or_null("Lanterns/Lantern2/Lamp/WarmLight")
@onready var flag_banner: Node3D = get_node_or_null("Banners/FlagPole/Banner")
@onready var town_guard: Node3D = get_node_or_null("NPCs/TownGuard")
@onready var town_elder: Node3D = get_node_or_null("NPCs/TownElder")

enum State { CINEMATIC, MENU_IDLE }
var current_state: State = State.MENU_IDLE

var _cinematic_time: float = 0.0
var _anim_time: float = 0.0
var _idle_time: float = 0.0
var _current_shot: int = 1
var _torso_pivot: Node3D = null
var _head_pivot: Node3D = null
var _atmo_tween: Tween = null
var _cam_blend: float = 0.0 # 0 = hub showcase, 1 = close character inspection
var _target_cam_blend: float = 0.0

const SHOT_1_DURATION := 2.5
const SHOT_2_DURATION := 3.6
const SHOT_3_DURATION := 3.8
const SHOT_4_DURATION := 3.6
const SHOT_5_DURATION := 2.2

# Hub idle camera frames Hero (at (2.1, 0.8, 3.4)) center-stage against the sunlit valley & ruins
var menu_cam_pos := Vector3(2.85, 1.92, 6.55)
var menu_cam_look := Vector3(2.05, 1.56, 3.20)
var inspect_cam_pos := Vector3(2.42, 1.92, 6.40)
var inspect_cam_look := Vector3(1.75, 1.68, 3.35)


func _ready() -> void:
	_setup_hero_visuals()
	_upgrade_backdrop_npcs()
	_ensure_hero_rim_light()
	var mats := TownEnvAssets.get_materials()
	TownEnvAssets._upgrade_feudal_buildings(self, mats)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261206
	TownEnvAssets.add_sakura_tree(self, Vector3(-5.2, 0.0, -3.5), 1.02, rng, false)
	TownEnvAssets.add_sakura_tree(self, Vector3(7.4, 0.0, -2.5), 1.08, rng, false)
	TownEnvAssets.add_ishi_doro_lantern(self, Vector3(0.4, 0.0, 4.6), mats)
	TownEnvAssets.add_ishi_doro_lantern(self, Vector3(4.2, 0.0, 2.2), mats)
	TownEnvAssets._add_sakura_petal_particles(self)
	if world_env != null and world_env.environment != null:
		world_env.environment.glow_hdr_threshold = 0.96
		world_env.environment.glow_intensity = 0.42
		world_env.environment.glow_bloom = 0.14


func _setup_hero_visuals() -> void:
	if hero_visuals != null:
		CharacterRigBuilder.upgrade_player_visuals(hero_visuals)
		_torso_pivot = hero_visuals.get_node_or_null("TorsoPivot")
		_head_pivot = hero_visuals.get_node_or_null("TorsoPivot/HeadPivot")

	# Dramatic heroic broadsword showcase pose matching WeaponHolder/Sword
	if hero_weapon_holder != null:
		hero_weapon_holder.position = Vector3(0.32, 0.96, -0.14)
		hero_weapon_holder.rotation = Vector3(-0.32, -0.12, -0.22)
	if hero_right_arm != null:
		hero_right_arm.rotation = Vector3(0.34, 0.0, 0.08)
	if hero_left_arm != null:
		hero_left_arm.rotation = Vector3(0.14, 0.0, -0.10)

	refresh_hero_weapon()


func refresh_hero_weapon() -> void:
	var blade := get_node_or_null("Hero/Visuals/WeaponHolder/Sword/Blade") as MeshInstance3D
	if blade == null:
		return
	var weapon_id: String = SaveManager.current_weapon if SaveManager != null else "basic_sword"
	var mat := StandardMaterial3D.new()
	if weapon_id == "advanced_sword":
		mat.albedo_color = Color(0.68, 0.50, 0.14, 1.0)
		mat.metallic = 0.58
		mat.metallic_specular = 0.50
		mat.roughness = 0.30
		mat.emission_enabled = true
		mat.emission = Color(0.82, 0.58, 0.16, 1.0)
		mat.emission_energy_multiplier = 0.25
	else:
		mat.albedo_color = Color(0.42, 0.46, 0.52, 1.0)
		mat.metallic = 0.58
		mat.metallic_specular = 0.46
		mat.roughness = 0.32
	blade.set_surface_override_material(0, mat)


func _upgrade_backdrop_npcs() -> void:
	if town_guard != null:
		CharacterRigBuilder.upgrade_npc_rig(town_guard, "guard")
	if town_elder != null:
		CharacterRigBuilder.upgrade_npc_rig(town_elder, "elder")


func _ensure_hero_rim_light() -> void:
	if hero_root != null and hero_root.get_node_or_null("HeroKeyFill") == null:
		var fill := OmniLight3D.new()
		fill.name = "HeroKeyFill"
		fill.position = Vector3(-0.65, 2.15, -1.65)
		fill.light_color = Color(1.0, 0.88, 0.70)
		fill.light_energy = 1.65
		fill.omni_range = 6.5
		hero_root.add_child(fill)


func set_hub_focus(focus_tab: String) -> void:
	_target_cam_blend = 1.0 if focus_tab == "characters" else 0.0


func set_mode_atmosphere(mode_id: String) -> void:
	if world_env == null or world_env.environment == null or sun_light == null:
		return
	var env := world_env.environment
	var target_sun_col := Color(1.0, 0.90, 0.76)
	var target_sun_energy := 1.35
	var target_fog_col := Color(0.45, 0.38, 0.48)
	var target_ambient_col := Color(0.24, 0.22, 0.35)
	var target_rim_col := Color(1.0, 0.86, 0.66)

	match mode_id:
		"zombie":
			target_sun_col = Color(0.60, 0.82, 0.72)
			target_sun_energy = 0.95
			target_fog_col = Color(0.14, 0.28, 0.22)
			target_ambient_col = Color(0.10, 0.20, 0.16)
			target_rim_col = Color(0.45, 0.95, 0.62)
		"future_01":
			target_sun_col = Color(0.84, 0.70, 0.96)
			target_sun_energy = 1.05
			target_fog_col = Color(0.28, 0.16, 0.38)
			target_ambient_col = Color(0.18, 0.12, 0.28)
			target_rim_col = Color(0.76, 0.48, 0.98)
		"future_02":
			target_sun_col = Color(0.74, 0.88, 1.0)
			target_sun_energy = 1.15
			target_fog_col = Color(0.20, 0.32, 0.48)
			target_ambient_col = Color(0.14, 0.22, 0.36)
			target_rim_col = Color(0.55, 0.84, 1.0)
		_:
			pass

	if _atmo_tween != null:
		_atmo_tween.kill()
	_atmo_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_atmo_tween.tween_property(sun_light, "light_color", target_sun_col, 0.45)
	_atmo_tween.tween_property(sun_light, "light_energy", target_sun_energy, 0.45)
	_atmo_tween.tween_property(env, "fog_light_color", target_fog_col, 0.45)
	_atmo_tween.tween_property(env, "ambient_light_color", target_ambient_col, 0.45)
	var fill := hero_root.get_node_or_null("HeroKeyFill") as OmniLight3D if hero_root != null else null
	if fill != null:
		_atmo_tween.tween_property(fill, "light_color", target_rim_col, 0.45)


func start_cinematic() -> void:
	current_state = State.CINEMATIC
	_cinematic_time = 0.0
	_current_shot = 1
	_apply_cinematic_camera(0.0)
	shot_changed.emit(1, "Darkness")


func skip_to_menu() -> void:
	current_state = State.MENU_IDLE
	_cinematic_time = 999.0
	_current_shot = 5
	if camera != null:
		camera.position = menu_cam_pos
		camera.look_at(menu_cam_look, Vector3.UP)
		camera.fov = 44.0
	cinematic_completed.emit()


func _process(delta: float) -> void:
	_anim_time += delta
	_animate_environment(delta)
	_animate_hero(delta)

	match current_state:
		State.CINEMATIC:
			_process_cinematic(delta)
		State.MENU_IDLE:
			_process_menu_idle(delta)


func _process_cinematic(delta: float) -> void:
	_cinematic_time += delta

	var t1 = SHOT_1_DURATION
	var t2 = t1 + SHOT_2_DURATION
	var t3 = t2 + SHOT_3_DURATION
	var t4 = t3 + SHOT_4_DURATION
	var t5 = t4 + SHOT_5_DURATION

	if _cinematic_time < t1:
		if _current_shot != 1:
			_current_shot = 1
			shot_changed.emit(1, "Darkness")
		var p = _cinematic_time / t1
		_interpolate_camera(
			Vector3(-8.0, 16.0, -16.0), Vector3(-6.0, 14.5, -14.0),
			Vector3(-0.35, 0.45, 0.0), Vector3(-0.30, 0.40, 0.0),
			p, 52.0
		)
	elif _cinematic_time < t2:
		if _current_shot != 2:
			_current_shot = 2
			shot_changed.emit(2, "The World")
		var p = (_cinematic_time - t1) / SHOT_2_DURATION
		_interpolate_camera(
			Vector3(-10.0, 12.0, -8.0), Vector3(-2.5, 6.5, -4.5),
			Vector3(-0.25, 0.65, 0.0), Vector3(-0.18, 0.35, 0.0),
			p, 50.0
		)
	elif _cinematic_time < t3:
		if _current_shot != 3:
			_current_shot = 3
			shot_changed.emit(3, "The Kingdom")
		var p = (_cinematic_time - t2) / SHOT_3_DURATION
		_interpolate_camera(
			Vector3(-1.8, 3.4, -4.0), Vector3(0.4, 2.3, 1.2),
			Vector3(-0.12, 0.28, 0.0), Vector3(-0.08, 0.35, 0.0),
			p, 48.0
		)
	elif _cinematic_time < t4:
		if _current_shot != 4:
			_current_shot = 4
			shot_changed.emit(4, "The Hero")
		var p = (_cinematic_time - t3) / SHOT_4_DURATION
		_interpolate_camera(
			Vector3(1.2, 2.1, 7.6), menu_cam_pos + Vector3(0.25, 0.08, 0.4),
			Vector3(-0.06, -0.1, 0.0), Vector3(-0.08, -0.22, 0.0),
			p, 45.0
		)
	elif _cinematic_time < t5:
		if _current_shot != 5:
			_current_shot = 5
			shot_changed.emit(5, "Title Reveal")
		if camera != null:
			var p = (_cinematic_time - t4) / SHOT_5_DURATION
			var eased = p * p * (3.0 - 2.0 * p)
			camera.position = (menu_cam_pos + Vector3(0.25, 0.08, 0.4)).lerp(menu_cam_pos, eased)
			camera.look_at(menu_cam_look, Vector3.UP)
			camera.fov = lerpf(45.0, 44.0, eased)
	else:
		current_state = State.MENU_IDLE
		cinematic_completed.emit()


func _interpolate_camera(p1: Vector3, p2: Vector3, r1: Vector3, r2: Vector3, progress: float, fov_val: float) -> void:
	if camera == null:
		return
	var eased = progress * progress * (3.0 - 2.0 * progress)
	camera.position = p1.lerp(p2, eased)
	camera.rotation.x = lerp_angle(r1.x, r2.x, eased)
	camera.rotation.y = lerp_angle(r1.y, r2.y, eased)
	camera.rotation.z = lerp_angle(r1.z, r2.z, eased)
	camera.fov = fov_val


func _apply_cinematic_camera(_progress: float) -> void:
	if camera == null:
		return
	camera.position = Vector3(-8.0, 16.0, -16.0)
	camera.rotation = Vector3(-0.35, 0.45, 0.0)
	camera.fov = 52.0


## Living 3D background camera: subtle breathing drift framing the hero cleanly between Hub panels
func _process_menu_idle(delta: float) -> void:
	if camera == null:
		return
	_idle_time += delta
	_cam_blend = lerpf(_cam_blend, _target_cam_blend, 4.5 * delta)

	var base_pos := menu_cam_pos.lerp(inspect_cam_pos, _cam_blend)
	var base_look := menu_cam_look.lerp(inspect_cam_look, _cam_blend)

	var sway_x := sin(_idle_time * 0.42) * 0.06
	var sway_y := cos(_idle_time * 0.34) * 0.03

	camera.position = base_pos + Vector3(sway_x, sway_y, 0.0)
	camera.look_at(base_look + Vector3(sway_x * 0.2, 0.0, 0.0), Vector3.UP)
	camera.fov = lerpf(44.0, 40.0, _cam_blend)


## Natural procedural idle animation for the upgraded SwordStrike Hero
func _animate_hero(_delta: float) -> void:
	if hero_visuals == null:
		return
	var breath := sin(_anim_time * 2.1)
	if _torso_pivot != null:
		_torso_pivot.position.y = 0.92 + breath * 0.008
		_torso_pivot.rotation.y = -0.14 + sin(_anim_time * 0.65) * 0.03
		_torso_pivot.rotation.x = breath * 0.015
	if _head_pivot != null:
		_head_pivot.rotation.y = 0.16 + sin(_anim_time * 0.55) * 0.06
		_head_pivot.rotation.x = -0.02 + cos(_anim_time * 1.1) * 0.02
	if hero_left_arm != null:
		hero_left_arm.rotation.x = 0.12 + sin(_anim_time * 1.6) * 0.03
		hero_left_arm.rotation.z = -0.09
	if hero_right_arm != null:
		hero_right_arm.rotation.x = 0.34 + cos(_anim_time * 1.6) * 0.025
		hero_right_arm.rotation.z = 0.08


func _animate_environment(_delta: float) -> void:
	if flag_banner != null:
		flag_banner.rotation.z = sin(_anim_time * 3.6) * 0.14 + sin(_anim_time * 7.2) * 0.04

	var flicker = sin(_anim_time * 7.5) * 0.12 + cos(_anim_time * 11.0) * 0.06
	if lantern_light_1 != null:
		lantern_light_1.light_energy = 1.9 + flicker
	if lantern_light_2 != null:
		lantern_light_2.light_energy = 1.8 - flicker
