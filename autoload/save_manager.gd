extends Node

const SAVE_PATH := "user://save_game.json"
const SAVE_TMP_PATH := "user://save_game.json.tmp"
const SAVE_BACKUP_PATH := "user://save_game.json.bak"
const SAVE_VERSION: int = 2

signal data_loaded
signal data_saved
signal data_reset

# Game Identity & Version
const GAME_NAME: String = "SwordStrike"
const GAME_VERSION: String = "5.6.1"
var game_name: String = GAME_NAME
var game_version: String = GAME_VERSION
var save_version: int = SAVE_VERSION

# Default starting gameplay values
var coins: int = 10
var owned_weapons: Array = [] # e.g. ["basic_sword", "advanced_sword"]
var current_weapon: String = "none" # "none", "basic_sword", "advanced_sword"
var unlocked_skills: Array = [] # e.g. ["fire_attack", "dash", "power_strike"]
var potion_count: int = 0
var level: int = 1
var current_xp: int = 0
var xp_to_next: int = 100
var max_hp: int = 100
var current_hp: int = 100
var completed_missions: Array = [] # e.g. [1, 2, 3]
var boss_defeated: bool = false
var story_progress: int = 0

# Open-World Wildlife, Materials, Crafting, Quests & Bestiary Persistence
var materials: Dictionary = {} # mat_id -> int count
var crafted_items: Array = [] # recipe_id list
var equipped_armor: String = ""
var equipped_boots: String = ""
var equipped_accessory: String = ""
var bestiary_discovered: Dictionary = {} # species_id -> bool
var bestiary_kills: Dictionary = {} # species_id -> int
var hunt_quest_progress: Dictionary = {} # quest_id -> int
var completed_hunt_quests: Array = []
var tracked_species_id: String = ""

# Standalone Zombie Mode (Wasteland Sniper & Outpost Defense) Persistence
var zombie_best_wave: int = 0
var zombie_total_kills: int = 0
var zombie_high_score: int = 0
var zombie_rifle_tier: int = 1

# Persistent user preferences & intro status
var has_watched_intro: bool = false
var settings_master_volume: float = 1.0
var settings_sfx_volume: float = 1.0
var settings_music_volume: float = 0.8
var settings_target_fps: int = 45
var settings_shadows_enabled: bool = true
var settings_camera_sensitivity: float = 1.0

# Mobile Graphics & Adaptive Performance Persistence
var settings_graphics_preset: String = "balanced"
var settings_render_scale: float = 0.85
var settings_shadow_quality: int = 2
var settings_shadow_distance: float = 85.0
var settings_ao_enabled: bool = false
var settings_aa_mode: int = 0
var settings_texture_quality: int = 1
var settings_foliage_density: int = 1
var settings_particle_quality: int = 1
var settings_view_distance: float = 180.0
var settings_effects_quality: int = 1
var settings_adaptive_perf: bool = true


func _ready() -> void:
	if has_save_file():
		load_game()
	else:
		_apply_platform_default_graphics()


func _apply_platform_default_graphics() -> void:
	if OS.get_name() == "Android":
		var cores := OS.get_processor_count()
		var phys_gb := float(OS.get_memory_info().get("physical", 0)) / (1024.0 * 1024.0 * 1024.0)
		if cores <= 4 or (phys_gb > 0.5 and phys_gb < 4.5):
			settings_graphics_preset = "battery_saver"
			settings_target_fps = 30
			settings_render_scale = 0.75
			settings_shadow_quality = 1
			settings_shadow_distance = 55.0
			settings_foliage_density = 0
			settings_particle_quality = 0
			settings_view_distance = 135.0
			settings_effects_quality = 0
		else:
			settings_graphics_preset = "balanced"
			settings_target_fps = 45
			settings_render_scale = 0.85
			settings_shadow_quality = 2
			settings_shadow_distance = 85.0
			settings_foliage_density = 1
			settings_particle_quality = 1
			settings_view_distance = 180.0
			settings_effects_quality = 1
	else:
		settings_graphics_preset = "performance"
		settings_target_fps = 60
		settings_render_scale = 1.0
		settings_shadow_quality = 3
		settings_shadow_distance = 125.0
		settings_aa_mode = 1
		settings_texture_quality = 2
		settings_foliage_density = 2
		settings_particle_quality = 2
		settings_view_distance = 240.0
		settings_effects_quality = 2


func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(SAVE_BACKUP_PATH)


func save_game() -> bool:
	var save_data := {
		"save_version": SAVE_VERSION,
		"game_name": game_name,
		"game_version": game_version,
		"coins": coins,
		"owned_weapons": owned_weapons,
		"current_weapon": current_weapon,
		"unlocked_skills": unlocked_skills,
		"potion_count": potion_count,
		"level": level,
		"current_xp": current_xp,
		"xp_to_next": xp_to_next,
		"max_hp": max_hp,
		"current_hp": current_hp,
		"completed_missions": completed_missions,
		"boss_defeated": boss_defeated,
		"story_progress": story_progress,
		# Ecosystem & Crafting Persistence
		"materials": materials,
		"crafted_items": crafted_items,
		"equipped_armor": equipped_armor,
		"equipped_boots": equipped_boots,
		"equipped_accessory": equipped_accessory,
		"bestiary_discovered": bestiary_discovered,
		"bestiary_kills": bestiary_kills,
		"hunt_quest_progress": hunt_quest_progress,
		"completed_hunt_quests": completed_hunt_quests,
		"tracked_species_id": tracked_species_id,
		# Zombie Mode Persistence
		"zombie_best_wave": zombie_best_wave,
		"zombie_total_kills": zombie_total_kills,
		"zombie_high_score": zombie_high_score,
		"zombie_rifle_tier": zombie_rifle_tier,
		# Persistent settings
		"has_watched_intro": has_watched_intro,
		"settings_master_volume": settings_master_volume,
		"settings_sfx_volume": settings_sfx_volume,
		"settings_music_volume": settings_music_volume,
		"settings_target_fps": settings_target_fps,
		"settings_shadows_enabled": settings_shadows_enabled,
		"settings_camera_sensitivity": settings_camera_sensitivity,
		"settings_graphics_preset": settings_graphics_preset,
		"settings_render_scale": settings_render_scale,
		"settings_shadow_quality": settings_shadow_quality,
		"settings_shadow_distance": settings_shadow_distance,
		"settings_ao_enabled": settings_ao_enabled,
		"settings_aa_mode": settings_aa_mode,
		"settings_texture_quality": settings_texture_quality,
		"settings_foliage_density": settings_foliage_density,
		"settings_particle_quality": settings_particle_quality,
		"settings_view_distance": settings_view_distance,
		"settings_effects_quality": settings_effects_quality,
		"settings_adaptive_perf": settings_adaptive_perf
	}

	var json_string := JSON.stringify(save_data, "\t")
	# Keep a rolling backup of the previous valid save before writing the new one
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(
			ProjectSettings.globalize_path(SAVE_PATH),
			ProjectSettings.globalize_path(SAVE_BACKUP_PATH)
		)

	var file := FileAccess.open(SAVE_TMP_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: Failed to open temp save file for write: %s" % FileAccess.get_open_error())
		return false

	file.store_string(json_string)
	file.flush()
	file.close()

	var rename_err := DirAccess.rename_absolute(
		ProjectSettings.globalize_path(SAVE_TMP_PATH),
		ProjectSettings.globalize_path(SAVE_PATH)
	)
	if rename_err != OK:
		# Fallback direct write if filesystem rename across paths fails
		var direct_file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if direct_file == null:
			push_error("SaveManager: Failed atomic rename (%s) and direct fallback write." % rename_err)
			return false
		direct_file.store_string(json_string)
		direct_file.flush()
		direct_file.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_TMP_PATH))

	data_saved.emit()
	print("SaveManager: Game successfully saved to ", SAVE_PATH)
	return true


func _read_and_parse_save(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var content := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(content) != OK:
		push_warning("SaveManager: Failed to parse JSON at %s: %s" % [path, json.get_error_message()])
		return null
	if not (json.data is Dictionary):
		push_warning("SaveManager: Save data at %s is not a Dictionary." % path)
		return null
	return json.data


func load_game() -> bool:
	if not has_save_file():
		print("SaveManager: No save file found.")
		return false

	var data: Variant = _read_and_parse_save(SAVE_PATH)
	if data == null and FileAccess.file_exists(SAVE_BACKUP_PATH):
		push_warning("SaveManager: Primary save unreadable/corrupted; restoring from backup.")
		data = _read_and_parse_save(SAVE_BACKUP_PATH)
		if data is Dictionary:
			DirAccess.copy_absolute(
				ProjectSettings.globalize_path(SAVE_BACKUP_PATH),
				ProjectSettings.globalize_path(SAVE_PATH)
			)

	if not (data is Dictionary):
		push_error("SaveManager: Failed to load primary save or backup.")
		return false

	save_version = maxi(1, int(data.get("save_version", 1)))
	game_name = str(data.get("game_name", GAME_NAME))
	game_version = str(data.get("game_version", GAME_VERSION))
	coins = maxi(0, int(data.get("coins", 10)))
	owned_weapons = data.get("owned_weapons", []) if data.get("owned_weapons") is Array else []
	current_weapon = str(data.get("current_weapon", "none"))
	unlocked_skills = data.get("unlocked_skills", []) if data.get("unlocked_skills") is Array else []
	potion_count = maxi(0, int(data.get("potion_count", 0)))
	level = clampi(int(data.get("level", 1)), 1, 999)
	current_xp = maxi(0, int(data.get("current_xp", 0)))
	xp_to_next = maxi(10, int(data.get("xp_to_next", 100)))
	max_hp = clampi(int(data.get("max_hp", 100)), 10, 9999)
	current_hp = clampi(int(data.get("current_hp", max_hp)), 0, max_hp)
	completed_missions = data.get("completed_missions", []) if data.get("completed_missions") is Array else []
	boss_defeated = bool(data.get("boss_defeated", false))
	story_progress = maxi(0, int(data.get("story_progress", 0)))

	# Ecosystem & Crafting Persistence (safe defaults for existing saves)
	materials = data.get("materials", {}) if data.get("materials") is Dictionary else {}
	crafted_items = data.get("crafted_items", []) if data.get("crafted_items") is Array else []
	equipped_armor = str(data.get("equipped_armor", ""))
	equipped_boots = str(data.get("equipped_boots", ""))
	equipped_accessory = str(data.get("equipped_accessory", ""))
	bestiary_discovered = data.get("bestiary_discovered", {}) if data.get("bestiary_discovered") is Dictionary else {}
	bestiary_kills = data.get("bestiary_kills", {}) if data.get("bestiary_kills") is Dictionary else {}
	hunt_quest_progress = data.get("hunt_quest_progress", {}) if data.get("hunt_quest_progress") is Dictionary else {}
	completed_hunt_quests = data.get("completed_hunt_quests", []) if data.get("completed_hunt_quests") is Array else []
	tracked_species_id = str(data.get("tracked_species_id", ""))

	# Zombie Mode Persistence (safe defaults for existing saves)
	zombie_best_wave = maxi(0, int(data.get("zombie_best_wave", 0)))
	zombie_total_kills = maxi(0, int(data.get("zombie_total_kills", 0)))
	zombie_high_score = maxi(0, int(data.get("zombie_high_score", 0)))
	zombie_rifle_tier = clampi(int(data.get("zombie_rifle_tier", 1)), 1, 3)

	# Settings
	has_watched_intro = bool(data.get("has_watched_intro", false))
	settings_master_volume = float(data.get("settings_master_volume", 1.0))
	settings_sfx_volume = float(data.get("settings_sfx_volume", 1.0))
	settings_music_volume = float(data.get("settings_music_volume", 0.8))
	settings_target_fps = int(data.get("settings_target_fps", 45 if OS.get_name() == "Android" else 60))
	settings_shadows_enabled = bool(data.get("settings_shadows_enabled", true))
	settings_camera_sensitivity = float(data.get("settings_camera_sensitivity", 1.0))
	settings_graphics_preset = str(data.get("settings_graphics_preset", "balanced" if OS.get_name() == "Android" else "performance"))
	settings_render_scale = float(data.get("settings_render_scale", 0.85 if OS.get_name() == "Android" else 1.0))
	settings_shadow_quality = clampi(int(data.get("settings_shadow_quality", 2 if OS.get_name() == "Android" else 3)), 0, 3)
	settings_shadow_distance = clampf(float(data.get("settings_shadow_distance", 85.0 if OS.get_name() == "Android" else 125.0)), 40.0, 160.0)
	settings_ao_enabled = bool(data.get("settings_ao_enabled", false))
	settings_aa_mode = clampi(int(data.get("settings_aa_mode", 0 if OS.get_name() == "Android" else 1)), 0, 1)
	settings_texture_quality = clampi(int(data.get("settings_texture_quality", 1 if OS.get_name() == "Android" else 2)), 0, 2)
	settings_foliage_density = clampi(int(data.get("settings_foliage_density", 1 if OS.get_name() == "Android" else 2)), 0, 2)
	settings_particle_quality = clampi(int(data.get("settings_particle_quality", 1 if OS.get_name() == "Android" else 2)), 0, 2)
	settings_view_distance = clampf(float(data.get("settings_view_distance", 180.0 if OS.get_name() == "Android" else 240.0)), 100.0, 260.0)
	settings_effects_quality = clampi(int(data.get("settings_effects_quality", 1 if OS.get_name() == "Android" else 2)), 0, 2)
	settings_adaptive_perf = bool(data.get("settings_adaptive_perf", true))

	data_loaded.emit()
	print("SaveManager: Game loaded successfully. Level: ", level, " Coins: ", coins)
	return true


func reset_to_default() -> void:
	coins = 10
	owned_weapons = []
	current_weapon = "none"
	unlocked_skills = []
	potion_count = 0
	level = 1
	current_xp = 0
	xp_to_next = 100
	max_hp = 100
	current_hp = 100
	completed_missions = []
	boss_defeated = false
	story_progress = 0
	materials = {}
	crafted_items = []
	equipped_armor = ""
	equipped_boots = ""
	equipped_accessory = ""
	bestiary_discovered = {}
	bestiary_kills = {}
	hunt_quest_progress = {}
	completed_hunt_quests = []
	tracked_species_id = ""
	# Notice: user settings and has_watched_intro are intentionally preserved!
	data_reset.emit()
	print("SaveManager: Reset to default state.")


# ==========================================
# Material, Bestiary & Hunt Quest Helpers
# ==========================================

func add_material(mat_id: String, qty: int) -> void:
	if qty <= 0 or mat_id == "":
		return
	materials[mat_id] = int(materials.get(mat_id, 0)) + qty
	save_game()
	if GameManager != null:
		GameManager.inventory_updated.emit()


func consume_material(mat_id: String, qty: int) -> bool:
	var owned := int(materials.get(mat_id, 0))
	if owned < qty:
		return false
	var remaining := owned - qty
	if remaining <= 0:
		materials.erase(mat_id)
	else:
		materials[mat_id] = remaining
	return true


func get_material_count(mat_id: String) -> int:
	return int(materials.get(mat_id, 0))


func mark_creature_discovered(species_id: String) -> void:
	if species_id == "" or bool(bestiary_discovered.get(species_id, false)):
		return
	bestiary_discovered[species_id] = true
	save_game()


func record_creature_kill(species_id: String) -> void:
	if species_id == "":
		return
	bestiary_discovered[species_id] = true
	bestiary_kills[species_id] = int(bestiary_kills.get(species_id, 0)) + 1
	for q in CreatureDatabase.HUNT_QUESTS:
		var qid: String = q["id"]
		if qid in completed_hunt_quests:
			continue
		if q["type"] == "kill" and q["target_id"] == species_id:
			var cur := int(hunt_quest_progress.get(qid, 0))
			hunt_quest_progress[qid] = mini(int(q["required"]), cur + 1)
	save_game()


func advance_collect_quests(_mat_id: String, _qty: int) -> void:
	# Collect quests read live owned material quantity cleanly via SaveManager.get_material_count()
	pass
