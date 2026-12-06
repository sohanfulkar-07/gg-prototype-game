extends Node

## Persistent Mobile Control Layout Manager using Godot ConfigFile (user://controls_layout.cfg).
## Stores normalized screen positions (0.0..1.0) and scale factors (0.75..1.40)
## so customized layouts stay aligned across mobile resolutions and aspect ratios.

signal layout_changed

const LAYOUT_PATH := "user://controls_layout.cfg"
const SECTION_POS := "positions"
const SECTION_SCALE := "scales"

const CONTROL_IDS := [
	"joystick",
	"attack",
	"jump",
	"skill_1",
	"skill_2",
	"skill_3",
	"potion",
	"interact",
	"pause"
]

const CONTROL_LABELS := {
	"joystick": "Move Stick",
	"attack": "Attack",
	"jump": "Jump",
	"skill_1": "Fire Skill",
	"skill_2": "Dash / Dodge",
	"skill_3": "Power Strike",
	"potion": "Potion",
	"interact": "Interact",
	"pause": "Pause"
}

const DEFAULT_LAYOUT := {
	"joystick": {"nx": 0.115, "ny": 0.785, "scale": 1.0},
	"attack": {"nx": 0.905, "ny": 0.820, "scale": 1.0},
	"jump": {"nx": 0.765, "ny": 0.775, "scale": 1.0},
	"skill_1": {"nx": 0.805, "ny": 0.880, "scale": 1.0},
	"skill_2": {"nx": 0.835, "ny": 0.680, "scale": 1.0},
	"skill_3": {"nx": 0.920, "ny": 0.625, "scale": 1.0},
	"potion": {"nx": 0.865, "ny": 0.085, "scale": 1.0},
	"interact": {"nx": 0.780, "ny": 0.530, "scale": 1.0},
	"pause": {"nx": 0.955, "ny": 0.085, "scale": 1.0}
}

var _current_layout: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_layout()


func get_default_layout() -> Dictionary:
	return DEFAULT_LAYOUT.duplicate(true)


func get_all_configs() -> Dictionary:
	return _current_layout.duplicate(true)


func get_control_config(id: String) -> Dictionary:
	if _current_layout.has(id):
		return _current_layout[id].duplicate()
	if DEFAULT_LAYOUT.has(id):
		return DEFAULT_LAYOUT[id].duplicate()
	return {"nx": 0.5, "ny": 0.5, "scale": 1.0}


func set_control_config(id: String, nx: float, ny: float, sc: float) -> void:
	_current_layout[id] = {
		"nx": clampf(nx, 0.04, 0.96),
		"ny": clampf(ny, 0.06, 0.94),
		"scale": clampf(sc, 0.75, 1.40)
	}


func reset_to_default(persist: bool = true) -> void:
	_current_layout = get_default_layout()
	if persist:
		save_layout()
	else:
		layout_changed.emit()


func load_layout() -> void:
	_current_layout = get_default_layout()
	var cfg := ConfigFile.new()
	var err := cfg.load(LAYOUT_PATH)
	if err != OK:
		return

	for id in CONTROL_IDS:
		var def: Dictionary = DEFAULT_LAYOUT[id]
		var pos_val = cfg.get_value(SECTION_POS, id, Vector2(def["nx"], def["ny"]))
		var scale_val = float(cfg.get_value(SECTION_SCALE, id, def["scale"]))
		if pos_val is Vector2:
			set_control_config(id, pos_val.x, pos_val.y, scale_val)


func save_layout() -> bool:
	var cfg := ConfigFile.new()
	for id in CONTROL_IDS:
		var item: Dictionary = get_control_config(id)
		cfg.set_value(SECTION_POS, id, Vector2(item["nx"], item["ny"]))
		cfg.set_value(SECTION_SCALE, id, float(item["scale"]))

	var err := cfg.save(LAYOUT_PATH)
	if err != OK:
		push_warning("ControlLayoutManager: Could not save layout to %s (err %d)" % [LAYOUT_PATH, err])
		layout_changed.emit()
		return false

	layout_changed.emit()
	return true


## Positions and scales a single Control node centered at its normalized viewport coordinate,
## safely clamped inside viewport bounds + safe insets.
func apply_control_transform(ctrl: Control, id: String, vp_size: Vector2,
		margin_left: float = 16.0, margin_right: float = 16.0,
		margin_top: float = 14.0, margin_bottom: float = 14.0,
		override_layout: Dictionary = {}) -> void:
	if ctrl == null or vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return

	var cfg: Dictionary = override_layout.get(id, get_control_config(id))
	var sc := clampf(float(cfg.get("scale", 1.0)), 0.75, 1.40)
	var base_size := ctrl.custom_minimum_size
	if base_size.x <= 0.0 or base_size.y <= 0.0:
		base_size = ctrl.size

	ctrl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	ctrl.size = base_size
	ctrl.pivot_offset = base_size * 0.5
	ctrl.scale = Vector2(sc, sc)

	var half_w := base_size.x * 0.5 * sc
	var half_h := base_size.y * 0.5 * sc
	var target_center := Vector2(float(cfg["nx"]) * vp_size.x, float(cfg["ny"]) * vp_size.y)
	target_center.x = clampf(target_center.x, margin_left + half_w, vp_size.x - margin_right - half_w)
	target_center.y = clampf(target_center.y, margin_top + half_h, vp_size.y - margin_bottom - half_h)

	ctrl.position = target_center - base_size * 0.5
