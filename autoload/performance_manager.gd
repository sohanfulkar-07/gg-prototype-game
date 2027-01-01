extends Node

## Adaptive Mobile Performance, Frame-Rate & Dynamic Graphics Manager for SwordStrike.
## Manages Battery Saver / Balanced / Performance / Custom presets, FPS pacing (30/45/60),
## resolution scaling, shadow distance/splits, foliage/particle scaling, and hysteresis-guarded adaptive throttling.

signal preset_changed(preset_name: String)
signal adaptive_tier_changed(tier: int)

const PRESETS := {
	"battery_saver": {
		"fps": 30,
		"render_scale": 0.75,
		"shadow_quality": 1,     # 0=Off, 1=Low, 2=Medium, 3=High
		"shadow_distance": 55.0,
		"ao": false,
		"aa": 0,                 # 0=Off, 1=2x MSAA
		"texture_quality": 1,    # 0=Low, 1=Medium, 2=High
		"foliage_density": 0,    # 0=Low, 1=Medium, 2=High
		"particle_quality": 0,   # 0=Low, 1=Medium, 2=High
		"view_distance": 135.0,
		"effects_quality": 0     # 0=Low (minimal post), 1=Medium, 2=High
	},
	"balanced": {
		"fps": 45,
		"render_scale": 0.85,
		"shadow_quality": 2,
		"shadow_distance": 85.0,
		"ao": false,
		"aa": 0,
		"texture_quality": 1,
		"foliage_density": 1,
		"particle_quality": 1,
		"view_distance": 180.0,
		"effects_quality": 1
	},
	"performance": {
		"fps": 60,
		"render_scale": 1.0,
		"shadow_quality": 3,
		"shadow_distance": 125.0,
		"ao": false,
		"aa": 1,
		"texture_quality": 2,
		"foliage_density": 2,
		"particle_quality": 2,
		"view_distance": 240.0,
		"effects_quality": 2
	}
}

var _monitor_timer: float = 0.0
var _slow_streak: int = 0
var _recovery_streak: int = 0
var _adaptive_tier: int = 0 # 0 = normal, 1 = light trim, 2 = medium trim, 3 = aggressive trim
var _cooldown_timer: float = 0.0
var _last_frame_ms: float = 16.6
var _smoothed_fps: float = 60.0
var _is_backgrounded: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)
	call_deferred("apply_all_settings")


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_is_backgrounded = true
			Engine.max_fps = 15 # Throttle loop overhead immediately when unfocused/paused
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			_is_backgrounded = false
			apply_fps_limit()


func _on_node_added(node: Node) -> void:
	if node.get_parent() == get_tree().root and node != self:
		call_deferred("apply_to_scene", node)


func get_recommended_default_preset() -> String:
	if OS.get_name() != "Android":
		return "performance"
	var cores := OS.get_processor_count()
	var mem_info := OS.get_memory_info()
	var phys_gb := float(mem_info.get("physical", 0)) / (1024.0 * 1024.0 * 1024.0)
	if cores <= 4 or (phys_gb > 0.5 and phys_gb < 4.5):
		return "battery_saver"
	return "balanced"


func apply_preset(preset_id: String, save_now: bool = true) -> void:
	if SaveManager == null:
		return
	var p := preset_id if PRESETS.has(preset_id) else "balanced"
	var cfg: Dictionary = PRESETS[p]
	SaveManager.settings_graphics_preset = p
	SaveManager.settings_target_fps = int(cfg["fps"])
	SaveManager.settings_render_scale = float(cfg["render_scale"])
	SaveManager.settings_shadow_quality = int(cfg["shadow_quality"])
	SaveManager.settings_shadows_enabled = int(cfg["shadow_quality"]) > 0
	SaveManager.settings_shadow_distance = float(cfg["shadow_distance"])
	SaveManager.settings_ao_enabled = bool(cfg["ao"])
	SaveManager.settings_aa_mode = int(cfg["aa"])
	SaveManager.settings_texture_quality = int(cfg["texture_quality"])
	SaveManager.settings_foliage_density = int(cfg["foliage_density"])
	SaveManager.settings_particle_quality = int(cfg["particle_quality"])
	SaveManager.settings_view_distance = float(cfg["view_distance"])
	SaveManager.settings_effects_quality = int(cfg["effects_quality"])
	_adaptive_tier = 0
	_slow_streak = 0
	_recovery_streak = 0
	apply_all_settings()
	if save_now:
		SaveManager.save_game()
	preset_changed.emit(p)


func mark_custom_and_apply() -> void:
	if SaveManager != null:
		SaveManager.settings_graphics_preset = "custom"
		SaveManager.settings_shadows_enabled = SaveManager.settings_shadow_quality > 0
	_adaptive_tier = 0
	apply_all_settings()


func apply_all_settings() -> void:
	apply_fps_limit()
	apply_viewport_settings()
	if get_tree() != null and get_tree().current_scene != null:
		apply_to_scene(get_tree().current_scene)


func apply_fps_limit() -> void:
	if _is_backgrounded:
		return
	var target := SaveManager.settings_target_fps if SaveManager != null else 45
	if target <= 0:
		target = 60
	var hw_hz := DisplayServer.screen_get_refresh_rate()
	if hw_hz > 10.0 and float(target) > hw_hz:
		target = int(round(hw_hz))
	Engine.max_fps = clampi(target, 30, 60)


func apply_viewport_settings() -> void:
	var vp := get_viewport()
	if vp == null or SaveManager == null:
		return
	var scale := clampf(SaveManager.settings_render_scale - float(_adaptive_tier) * 0.06, 0.62, 1.0)
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = scale

	var aa := SaveManager.settings_aa_mode if _adaptive_tier < 2 else 0
	vp.msaa_3d = Viewport.MSAA_2X if aa >= 1 else Viewport.MSAA_DISABLED

	var tex_q := SaveManager.settings_texture_quality
	vp.texture_mipmap_bias = 1.0 if tex_q == 0 else (0.35 if tex_q == 1 else 0.0)

	var sh_q := maxi(0, SaveManager.settings_shadow_quality - (1 if _adaptive_tier >= 3 else 0))
	var atlas_sz := 1024 if sh_q <= 1 else (1536 if sh_q == 2 else 2048)
	RenderingServer.directional_shadow_atlas_set_size(atlas_sz, true)


func apply_to_scene(scene_root: Node) -> void:
	if scene_root == null or SaveManager == null:
		return

	var sh_q := maxi(0, SaveManager.settings_shadow_quality - (1 if _adaptive_tier >= 3 else 0))
	var sh_enabled := SaveManager.settings_shadows_enabled and sh_q > 0
	var sh_dist := maxf(40.0, SaveManager.settings_shadow_distance - float(_adaptive_tier) * 14.0)
	var eff_q := maxi(0, SaveManager.settings_effects_quality - (1 if _adaptive_tier >= 2 else 0))
	var ao_on := SaveManager.settings_ao_enabled and _adaptive_tier == 0
	var view_d := maxf(105.0, SaveManager.settings_view_distance - float(_adaptive_tier) * 18.0)
	var fol_mult := (0.55 if SaveManager.settings_foliage_density == 0 else (0.82 if SaveManager.settings_foliage_density == 1 else 1.0)) * (0.78 if _adaptive_tier >= 1 else 1.0)
	var part_ratio := (0.38 if SaveManager.settings_particle_quality == 0 else (0.72 if SaveManager.settings_particle_quality == 1 else 1.0)) * (0.55 if _adaptive_tier >= 1 else 1.0)

	_apply_node_recursive(scene_root, sh_enabled, sh_q, sh_dist, eff_q, ao_on, view_d, fol_mult, part_ratio)


func _apply_node_recursive(node: Node, sh_enabled: bool, sh_q: int, sh_dist: float,
		eff_q: int, ao_on: bool, view_d: float, fol_mult: float, part_ratio: float) -> void:
	if node is WorldEnvironment:
		var env := (node as WorldEnvironment).environment
		if env != null:
			env.ssao_enabled = ao_on
			env.glow_enabled = eff_q >= 1
			if eff_q == 1:
				env.glow_intensity = minf(env.glow_intensity, 0.42)
				env.glow_bloom = minf(env.glow_bloom, 0.16)
			env.adjustment_enabled = eff_q >= 1
	elif node is DirectionalLight3D:
		var dl := node as DirectionalLight3D
		dl.shadow_enabled = sh_enabled
		dl.directional_shadow_max_distance = sh_dist
		if sh_q <= 1:
			dl.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			dl.directional_shadow_blend_splits = false
		elif sh_q == 2:
			dl.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			dl.directional_shadow_blend_splits = false
		else:
			dl.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			dl.directional_shadow_blend_splits = true
	elif node is OmniLight3D:
		var ol := node as OmniLight3D
		ol.shadow_enabled = false # Avoid expensive 6-pass OmniLight cubemap shadows on Android
	elif node is Camera3D:
		var cam := node as Camera3D
		cam.far = maxf(view_d, 110.0)
	elif node is GPUParticles3D:
		var gp := node as GPUParticles3D
		gp.amount_ratio = clampf(part_ratio, 0.2, 1.0)
	elif node is CPUParticles3D:
		var cp := node as CPUParticles3D
		if cp.has_meta("base_amount"):
			cp.amount = maxi(4, int(round(float(cp.get_meta("base_amount")) * part_ratio)))
	elif node is GeometryInstance3D:
		var gi := node as GeometryInstance3D
		if node.is_in_group("perf_foliage_grass"):
			gi.visible = fol_mult >= 0.45
			gi.visibility_range_end = 56.0 * fol_mult
		elif node.is_in_group("perf_foliage_bush"):
			gi.visibility_range_end = 85.0 * fol_mult
		elif node.is_in_group("perf_decor_rock"):
			gi.visibility_range_end = 115.0 * fol_mult
		elif node.is_in_group("perf_foliage_tree"):
			gi.visibility_range_end = view_d * 0.92

	for c in node.get_children():
		_apply_node_recursive(c, sh_enabled, sh_q, sh_dist, eff_q, ao_on, view_d, fol_mult, part_ratio)


func _process(delta: float) -> void:
	if _is_backgrounded or SaveManager == null:
		return
	if get_tree() != null and get_tree().paused:
		return

	_last_frame_ms = lerpf(_last_frame_ms, delta * 1000.0, 0.12)
	if not SaveManager.settings_adaptive_perf:
		return

	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta

	_monitor_timer += delta
	if _monitor_timer < 1.5:
		return
	_monitor_timer = 0.0

	var fps := Engine.get_frames_per_second()
	_smoothed_fps = lerpf(_smoothed_fps, float(fps), 0.45)
	var target := float(maxi(30, SaveManager.settings_target_fps))

	if _smoothed_fps < target * 0.82:
		_slow_streak += 1
		_recovery_streak = 0
		if _slow_streak >= 3 and _cooldown_timer <= 0.0 and _adaptive_tier < 3:
			_adaptive_tier += 1
			_slow_streak = 0
			_cooldown_timer = 8.0
			apply_all_settings()
			adaptive_tier_changed.emit(_adaptive_tier)
	elif _smoothed_fps >= target * 0.96 and _adaptive_tier > 0:
		_recovery_streak += 1
		_slow_streak = 0
		if _recovery_streak >= 12 and _cooldown_timer <= 0.0:
			_adaptive_tier -= 1
			_recovery_streak = 0
			_cooldown_timer = 16.0
			apply_all_settings()
			adaptive_tier_changed.emit(_adaptive_tier)
	else:
		_slow_streak = 0


func get_runtime_stats() -> Dictionary:
	return {
		"fps": int(round(Engine.get_frames_per_second())),
		"frame_ms": _last_frame_ms,
		"static_mem_mb": float(OS.get_static_memory_usage()) / (1024.0 * 1024.0),
		"adaptive_tier": _adaptive_tier,
		"preset": SaveManager.settings_graphics_preset if SaveManager != null else "balanced"
	}
