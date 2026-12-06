class_name WildlifeManager
extends Node3D

## Open-World Ecosystem & Habitat Director for SwordStrike.
## 1. Spawns ONLY Town Chickens & Town Mice safely inside Starter Town (r < 17m).
## 2. Spawns all 20 wildlife species in assigned biomes outside Town (r >= 32m),
##    never inside Town boundaries (TOWN_EXCLUSION_RADIUS = 28m).
## 3. Enforces strict per-slot population caps and respawn cooldowns (Android friendly).
## 4. Builds natural Cave Alcove landmarks and the Beastmaster Hunter Outpost outside Town.

signal beastmaster_interacted

var _terrain: OpenWorldTerrain = null
var _spawners: Array[Dictionary] = []
var _town_critters: Array[CreatureEntity] = []
var _wildlife_container: Node3D = null
var _town_critter_container: Node3D = null
var _respawn_timer: float = 0.0
var _near_beastmaster: bool = false
var _player: Node3D = null


func initialize_ecosystem(town_root: Node3D, open_world: OpenWorldTerrain) -> void:
	_terrain = open_world
	_player = town_root.get_node_or_null("Player") as Node3D

	_town_critter_container = Node3D.new()
	_town_critter_container.name = "TownCritters"
	town_root.add_child(_town_critter_container)

	_wildlife_container = Node3D.new()
	_wildlife_container.name = "OpenWorldWildlife"
	town_root.add_child(_wildlife_container)

	_build_cave_landmarks(town_root)
	_build_beastmaster_outpost(town_root)
	_spawn_town_critters()
	_register_habitat_spawners()
	_populate_initial_wildlife()


func _sample_ground_y(x: float, z: float) -> float:
	if _terrain != null and _terrain.has_method("get_terrain_height"):
		return _terrain.get_terrain_height(x, z)
	return 0.0


# ==========================================
# Town-Only Animals (Chickens & Mice ONLY)
# ==========================================

func _spawn_town_critters() -> void:
	var chicken_spots := [
		Vector3(-5.8, 0.0, -3.2),
		Vector3(6.2, 0.0, 2.6),
		Vector3(-4.2, 0.0, 7.5)
	]
	for pos in chicken_spots:
		var c := CreatureEntity.new()
		c.name = "TownChicken_%d" % _town_critters.size()
		c.setup_creature("town_chicken", pos, true)
		_town_critter_container.add_child(c)
		c.global_position = pos
		_town_critters.append(c)

	var mouse_spots := [
		Vector3(5.0, 0.0, -8.2),
		Vector3(-7.4, 0.0, 5.2)
	]
	for pos in mouse_spots:
		var m := CreatureEntity.new()
		m.name = "TownMouse_%d" % _town_critters.size()
		m.setup_creature("town_mouse", pos, true)
		_town_critter_container.add_child(m)
		m.global_position = pos
		_town_critters.append(m)


# ==========================================
# 20 Wildlife Species Distributed Across Habitats
# ==========================================

func _register_habitat_spawners() -> void:
	# Strictly outside Town (all distances r >= 38m > TOWN_EXCLUSION_RADIUS 28m)
	_spawners = [
		# FOREST HABITAT (Small & Medium Prey + Forest Predators)
		{"species": "wild_rabbit", "pos": Vector2(-44, 42), "max": 2, "radius": 24.0, "cooldown": 25.0},
		{"species": "wild_rabbit", "pos": Vector2(46, 48), "max": 1, "radius": 22.0, "cooldown": 25.0},
		{"species": "squirrel", "pos": Vector2(-56, 60), "max": 2, "radius": 24.0, "cooldown": 25.0},
		{"species": "hedgehog", "pos": Vector2(-40, -48), "max": 2, "radius": 22.0, "cooldown": 28.0},
		{"species": "red_fox", "pos": Vector2(-64, 46), "max": 2, "radius": 28.0, "cooldown": 32.0},
		{"species": "wild_deer", "pos": Vector2(-74, 72), "max": 2, "radius": 32.0, "cooldown": 35.0},
		{"species": "wild_boar", "pos": Vector2(54, -68), "max": 2, "radius": 28.0, "cooldown": 35.0},
		{"species": "grey_wolf", "pos": Vector2(-84, -68), "max": 2, "radius": 32.0, "cooldown": 40.0},
		{"species": "black_bear", "pos": Vector2(-102, 84), "max": 1, "radius": 34.0, "cooldown": 50.0},
		{"species": "giant_elk", "pos": Vector2(-96, -88), "max": 1, "radius": 34.0, "cooldown": 50.0},

		# SWAMP & RIVERS HABITAT (Eastern River X ~ 85 + 32*sin(0.014*z))
		{"species": "marsh_crocodile", "pos": Vector2(88, 36), "max": 1, "radius": 22.0, "cooldown": 45.0},
		{"species": "marsh_crocodile", "pos": Vector2(82, -48), "max": 1, "radius": 22.0, "cooldown": 45.0},
		{"species": "venom_serpent", "pos": Vector2(96, 68), "max": 1, "radius": 24.0, "cooldown": 45.0},
		{"species": "venom_serpent", "pos": Vector2(76, -84), "max": 1, "radius": 24.0, "cooldown": 45.0},

		# MOUNTAINS HABITAT (High Rocky Ridges)
		{"species": "mountain_goat", "pos": Vector2(-128, -88), "max": 2, "radius": 30.0, "cooldown": 38.0},
		{"species": "frost_wolf", "pos": Vector2(-142, -118), "max": 1, "radius": 34.0, "cooldown": 55.0},
		{"species": "giant_eagle", "pos": Vector2(138, 132), "max": 1, "radius": 36.0, "cooldown": 50.0},
		{"species": "ironhide_rhino", "pos": Vector2(148, 146), "max": 1, "radius": 34.0, "cooldown": 65.0},

		# CAVES HABITAT (Boulder Cavern Alcoves)
		{"species": "cave_troll", "pos": Vector2(118, -106), "max": 1, "radius": 26.0, "cooldown": 65.0},
		{"species": "giant_cave_spider", "pos": Vector2(-118, -112), "max": 1, "radius": 24.0, "cooldown": 55.0},
		{"species": "giant_cave_spider", "pos": Vector2(108, -96), "max": 1, "radius": 24.0, "cooldown": 55.0},

		# RARE WILDERNESS HABITAT (Strictly Limited & High Cooldown)
		{"species": "dire_wolf", "pos": Vector2(-148, 132), "max": 1, "radius": 32.0, "cooldown": 75.0},
		{"species": "ancient_spirit_stag", "pos": Vector2(-162, 148), "max": 1, "radius": 30.0, "cooldown": 90.0},
		{"species": "ancient_wyvern", "pos": Vector2(158, -152), "max": 1, "radius": 36.0, "cooldown": 100.0}
	]

	for slot in _spawners:
		slot["entities"] = []
		slot["timer"] = 0.0


func _populate_initial_wildlife() -> void:
	for slot in _spawners:
		var count := int(slot["max"])
		for _i in range(count):
			_spawn_into_slot(slot)


func _spawn_into_slot(slot: Dictionary) -> void:
	var sp_id := str(slot["species"])
	var c2: Vector2 = slot["pos"]
	var jitter := Vector2(randf_range(-4.5, 4.5), randf_range(-4.5, 4.5))
	var px := c2.x + jitter.x
	var pz := c2.y + jitter.y

	# Hard safeguard against ever spawning inside Town radius
	if Vector2(px, pz).length() < CreatureDatabase.TOWN_EXCLUSION_RADIUS + 6.0:
		px = c2.x
		pz = c2.y

	var py := _sample_ground_y(px, pz)
	var spawn_pt := Vector3(px, py + 0.05, pz)
	var creature := CreatureEntity.new()
	creature.name = "%s_%d" % [sp_id, randi() % 9999]
	creature.home_radius = float(slot["radius"])
	creature.setup_creature(sp_id, spawn_pt, false)
	_wildlife_container.add_child(creature)
	creature.global_position = spawn_pt

	var arr: Array = slot["entities"]
	arr.append(creature)


func _process(delta: float) -> void:
	_respawn_timer += delta
	if _respawn_timer < 3.0:
		return
	var elapsed := _respawn_timer
	_respawn_timer = 0.0

	for slot in _spawners:
		var arr: Array = slot["entities"]
		var alive: Array = []
		for e in arr:
			if e != null and is_instance_valid(e) and e.current_state != CreatureEntity.State.DEATH:
				alive.append(e)
		slot["entities"] = alive

		if alive.size() < int(slot["max"]):
			slot["timer"] = float(slot["timer"]) + elapsed
			if float(slot["timer"]) >= float(slot["cooldown"]):
				slot["timer"] = 0.0
				_spawn_into_slot(slot)


# ==========================================
# Cave Outcrops & Beastmaster Hunter Outpost
# ==========================================

func _build_cave_landmarks(parent_root: Node3D) -> void:
	var mats := TownEnvAssets.get_materials()
	var dark_stone: Material = mats["wall_ashlar"]
	for cave_center in [Vector2(116, -104), Vector2(-118, -112)]:
		var cy := _sample_ground_y(cave_center.x, cave_center.y)
		var cave := Node3D.new()
		cave.name = "CaveAlcove"
		cave.position = Vector3(cave_center.x, cy, cave_center.y)
		parent_root.add_child(cave)

		for a_idx in range(5):
			var a := -0.8 + float(a_idx) * 0.45
			var pillar := StaticBody3D.new()
			var mi := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(3.4, 4.6, 3.4)
			b.material = dark_stone
			mi.mesh = b
			pillar.position = Vector3(cos(a) * 4.8, 2.1, sin(a) * 4.8)
			pillar.rotation.y = a
			pillar.add_child(mi)
			var col := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = b.size
			col.shape = bs
			pillar.add_child(col)
			cave.add_child(pillar)


func _build_beastmaster_outpost(parent_root: Node3D) -> void:
	# Positioned just outside South Town Gate road (-8.5, Z = 29.0) — near Town, zero wildlife inside Town
	var bx := -8.5
	var bz := 29.0
	var by := _sample_ground_y(bx, bz)

	var outpost := Node3D.new()
	outpost.name = "BeastmasterOutpost"
	outpost.position = Vector3(bx, by, bz)
	parent_root.add_child(outpost)

	var mats := TownEnvAssets.get_materials()
	var wood_mat: Material = mats["wood_oak"]
	var stone_mat: Material = mats["wall_ashlar"]

	# Raised timber & stone outpost deck (keeps ground clean under NPC & crate)
	var deck := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(5.0, 0.14, 3.8)
	dm.material = stone_mat
	deck.mesh = dm
	deck.position = Vector3(0.0, 0.05, -0.1)
	outpost.add_child(deck)

	# Timber hunter awning / tanning rack
	for side_x in [-1.6, 1.6]:
		var post := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.08
		pm.bottom_radius = 0.10
		pm.height = 2.6
		pm.material = wood_mat
		post.mesh = pm
		post.position = Vector3(side_x, 1.3, -1.2)
		outpost.add_child(post)

	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3.6, 0.16, 0.16)
	bm.material = wood_mat
	beam.mesh = bm
	beam.position = Vector3(0.0, 2.5, -1.2)
	outpost.add_child(beam)

	var sign_lbl := Label3D.new()
	sign_lbl.text = "THE BEASTMASTER\n[Hunt • Sell • Craft Gear]"
	sign_lbl.font_size = 30
	sign_lbl.pixel_size = 0.0085
	sign_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_lbl.modulate = Color(0.98, 0.84, 0.42)
	sign_lbl.outline_size = 8
	sign_lbl.position = Vector3(0.0, 2.65, 0.0)
	outpost.add_child(sign_lbl)

	# Tanning crate & warm campfire beside outpost
	var crate_mat := StandardMaterial3D.new()
	crate_mat.albedo_color = Color(0.42, 0.27, 0.15)
	crate_mat.roughness = 0.85
	var crate := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.95, 0.72, 0.75)
	cm.material = crate_mat
	crate.mesh = cm
	crate.position = Vector3(1.5, 0.44, 0.4)
	outpost.add_child(crate)

	var fire_ring := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 0.42
	fm.bottom_radius = 0.55
	fm.height = 0.14
	fm.material = stone_mat
	fire_ring.mesh = fm
	fire_ring.position = Vector3(-1.8, 0.07, 0.8)
	outpost.add_child(fire_ring)

	var fire_light := OmniLight3D.new()
	fire_light.position = Vector3(-1.8, 0.65, 0.8)
	fire_light.light_color = Color(1.0, 0.58, 0.20)
	fire_light.light_energy = 1.6
	fire_light.omni_range = 8.0
	outpost.add_child(fire_light)

	# The Beastmaster NPC Rig & Interaction Area
	var npc := Node3D.new()
	npc.name = "BeastmasterNPC"
	npc.position = Vector3(0.0, 0.0, 0.0)
	npc.rotation.y = PI * 0.15
	outpost.add_child(npc)

	var area := Area3D.new()
	area.name = "Area3D"
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 2.9
	col.shape = sph
	col.position.y = 1.0
	area.add_child(col)
	npc.add_child(area)

	CharacterRigBuilder.upgrade_npc_rig(npc, "beastmaster")

	area.body_entered.connect(func(b: Node):
		if b.is_in_group("player"):
			_near_beastmaster = true
			_update_beastmaster_prompt(true)
	)
	area.body_exited.connect(func(b: Node):
		if b.is_in_group("player"):
			_near_beastmaster = false
			_update_beastmaster_prompt(false)
	)


func _update_beastmaster_prompt(visible_state: bool) -> void:
	var tree := get_tree()
	if tree == null:
		return
	var ui := tree.get_first_node_in_group("game_ui")
	if ui != null and ui.has_method("set_interact_prompt"):
		if visible_state:
			ui.set_interact_prompt("[E] Talk to The Beastmaster", true)
		else:
			ui.set_interact_prompt("", false)


func is_player_near_beastmaster() -> bool:
	return _near_beastmaster


func get_beastmaster_world_position() -> Vector3:
	var outpost := get_parent().get_node_or_null("BeastmasterOutpost") as Node3D if get_parent() != null else null
	if outpost != null:
		return outpost.global_position
	return Vector3(-8.5, 0.0, 29.0)


func get_active_wildlife_nodes() -> Array[CreatureEntity]:
	var out: Array[CreatureEntity] = []
	if _wildlife_container == null:
		return out
	for c in _wildlife_container.get_children():
		if c is CreatureEntity and is_instance_valid(c):
			out.append(c)
	return out


func get_town_critter_nodes() -> Array[CreatureEntity]:
	var out: Array[CreatureEntity] = []
	if _town_critter_container == null:
		return out
	for c in _town_critter_container.get_children():
		if c is CreatureEntity and is_instance_valid(c):
			out.append(c)
	return out
