class_name LootPickup
extends Node3D

## Physical World Drop spawned when an open-world creature dies.
## Displays distinct 3D geometry per material type, proximity prompt via GameUI,
## single-collection lock, sound & tween collection feedback, and despawn timer.

signal collected(mat_id: String, qty: int)

@export var mat_id: String = "rabbit_fur"
@export var quantity: int = 1
@export var despawn_seconds: float = 90.0

var _is_collected: bool = false
var _player_near: bool = false
var _player_ref: Node3D = null
var _visual_root: Node3D = null
var _label_3d: Label3D = null
var _age: float = 0.0


func setup(p_mat_id: String, p_qty: int, spawn_pos: Vector3) -> void:
	mat_id = p_mat_id
	quantity = maxi(1, p_qty)
	if is_inside_tree():
		global_position = spawn_pos
	else:
		position = spawn_pos


func _ready() -> void:
	add_to_group("loot_pickup")
	_build_visual()
	_build_trigger()


func _build_visual() -> void:
	var info := CreatureDatabase.get_material(mat_id)
	var mat_name := str(info.get("name", mat_id.capitalize()))
	var rarity := str(info.get("rarity", "Common"))
	var base_col: Color = info.get("color", Color(0.8, 0.75, 0.6))
	var shape_type := str(info.get("shape", "fur"))
	var rar_col: Color = CreatureDatabase.RARITY_COLORS.get(rarity, Color.WHITE)

	_visual_root = Node3D.new()
	_visual_root.name = "DropVisual"
	_visual_root.position.y = 0.28
	add_child(_visual_root)

	var item_mat := StandardMaterial3D.new()
	item_mat.albedo_color = base_col
	item_mat.roughness = 0.48
	item_mat.metallic = 0.15
	if rarity in ["Rare", "Elite", "Legendary"]:
		item_mat.emission_enabled = true
		item_mat.emission = rar_col
		item_mat.emission_energy_multiplier = 0.55

	# Distinct 3D silhouette matching dropped material type
	match shape_type:
		"horn", "fang":
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.01
			mesh.bottom_radius = 0.06
			mesh.height = 0.30
			mesh.material = item_mat
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.rotation = Vector3(0.35, 0.0, 0.42)
			_visual_root.add_child(mi)
		"claw":
			for k in [-1, 1]:
				var mesh := CylinderMesh.new()
				mesh.top_radius = 0.008
				mesh.bottom_radius = 0.036
				mesh.height = 0.24
				mesh.material = item_mat
				var mi := MeshInstance3D.new()
				mi.mesh = mesh
				mi.position = Vector3(k * 0.05, 0.0, 0.0)
				mi.rotation = Vector3(0.45, 0.0, -k * 0.2)
				_visual_root.add_child(mi)
		"scale", "feather", "tail":
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.22, 0.04, 0.30) if shape_type == "scale" else Vector3(0.14, 0.03, 0.36)
			mesh.material = item_mat
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.rotation = Vector3(0.35, 0.25, 0.20)
			_visual_root.add_child(mi)
		"essence", "silk":
			var mesh := SphereMesh.new()
			mesh.radius = 0.14
			mesh.height = 0.28
			mesh.material = item_mat
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			_visual_root.add_child(mi)
		_:
			# Fur / Hide rolled leather bundle
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.11
			mesh.bottom_radius = 0.11
			mesh.height = 0.32
			mesh.material = item_mat
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.rotation = Vector3(0.0, 0.2, PI * 0.5)
			_visual_root.add_child(mi)

	# Ground rarity ring
	var ring := MeshInstance3D.new()
	var rc := CylinderMesh.new()
	rc.top_radius = 0.32
	rc.bottom_radius = 0.34
	rc.height = 0.015
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(rar_col.r, rar_col.g, rar_col.b, 0.65)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.emission_enabled = true
	rm.emission = rar_col
	rm.emission_energy_multiplier = 1.2
	rc.material = rm
	ring.mesh = rc
	ring.position.y = 0.02
	add_child(ring)

	# Floating Item Name (visible when player approaches)
	_label_3d = Label3D.new()
	_label_3d.text = "%dx %s [%s]" % [quantity, mat_name, rarity]
	_label_3d.font_size = 24
	_label_3d.pixel_size = 0.008
	_label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label_3d.modulate = rar_col
	_label_3d.outline_modulate = Color(0.03, 0.03, 0.05, 0.95)
	_label_3d.outline_size = 6
	_label_3d.position = Vector3(0.0, 0.72, 0.0)
	_label_3d.visible = false
	add_child(_label_3d)


func _build_trigger() -> void:
	var area := Area3D.new()
	area.name = "PickupArea"
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 2.0
	col.shape = sph
	col.position.y = 0.4
	area.add_child(col)
	add_child(area)

	area.body_entered.connect(func(body: Node):
		if _is_collected or not body.is_in_group("player"):
			return
		_player_near = true
		_player_ref = body as Node3D
		if _label_3d != null:
			_label_3d.visible = true
		if body.has_signal("interact_requested"):
			if not body.interact_requested.is_connected(_on_player_interact):
				body.interact_requested.connect(_on_player_interact)
		_push_ui_prompt(true)
	)
	area.body_exited.connect(func(body: Node):
		if body == _player_ref:
			_player_near = false
			if _label_3d != null:
				_label_3d.visible = false
			if body.has_signal("interact_requested") and body.interact_requested.is_connected(_on_player_interact):
				body.interact_requested.disconnect(_on_player_interact)
			_push_ui_prompt(false)
			_player_ref = null
	)


func _push_ui_prompt(show: bool) -> void:
	var ui := get_tree().get_first_node_in_group("game_ui") if get_tree() != null else null
	if ui == null or not ui.has_method("set_interact_prompt"):
		return
	if show:
		var info := CreatureDatabase.get_material(mat_id)
		var mat_name := str(info.get("name", mat_id))
		ui.set_interact_prompt("[E] Pick up %dx %s" % [quantity, mat_name], true)
	else:
		var next_prompt := ""
		if get_tree() != null:
			for n in get_tree().get_nodes_in_group("loot_pickup"):
				if n != self and n is LootPickup and not n._is_collected and n._player_near:
					var ninfo := CreatureDatabase.get_material(n.mat_id)
					next_prompt = "[E] Pick up %dx %s" % [n.quantity, str(ninfo.get("name", n.mat_id))]
					break
		if next_prompt != "":
			ui.set_interact_prompt(next_prompt, true)
		else:
			ui.set_interact_prompt("", false)


func _unhandled_input(event: InputEvent) -> void:
	if _player_near and not _is_collected and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		_on_player_interact()


func _on_player_interact() -> void:
	if _is_collected or not _player_near:
		return
	collect()


func collect() -> bool:
	if _is_collected:
		return false
	_is_collected = true
	_push_ui_prompt(false)

	if SaveManager != null:
		SaveManager.add_material(mat_id, quantity)
		SaveManager.advance_collect_quests(mat_id, quantity)
	if SoundManager != null:
		SoundManager.play_coin()

	var info := CreatureDatabase.get_material(mat_id)
	var mat_name := str(info.get("name", mat_id))
	var rarity := str(info.get("rarity", "Common"))
	var rar_col: Color = CreatureDatabase.RARITY_COLORS.get(rarity, Color.WHITE)
	var ui := get_tree().get_first_node_in_group("game_ui") if get_tree() != null else null
	if ui != null and ui.has_method("show_reward_toast"):
		ui.show_reward_toast("+%dx %s" % [quantity, mat_name], "%s Material Collected" % rarity, rar_col)

	collected.emit(mat_id, quantity)

	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "scale", Vector3(0.05, 0.05, 0.05), 0.18)
	tw.tween_property(self, "position:y", position.y + 0.6, 0.18)
	tw.chain().tween_callback(queue_free)
	return true


func _process(delta: float) -> void:
	if _is_collected:
		return
	_age += delta
	if _visual_root != null:
		_visual_root.rotation.y += delta * 1.9
		_visual_root.position.y = 0.28 + sin(_age * 3.2) * 0.06
	if _age >= despawn_seconds and not _player_near:
		queue_free()
