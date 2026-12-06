class_name SlashArcVFX
extends Node3D

@onready var mesh_instance: MeshInstance3D = get_node_or_null("MeshInstance3D")

func setup(color: Color = Color(0.9, 0.95, 1.0, 0.85), scale_mult: float = 1.0, duration: float = 0.16) -> void:
	var mat: StandardMaterial3D = null
	if mesh_instance != null:
		mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = color
		mesh_instance.set_surface_override_material(0, mat)

	scale = Vector3(scale_mult * 0.72, scale_mult * 0.72, scale_mult * 0.72)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector3(scale_mult * 1.32, scale_mult * 1.32, scale_mult * 1.32), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if mat != null:
		var start_alpha: float = color.a
		tween.tween_method(func(a: float):
			var c := mat.albedo_color
			c.a = a
			mat.albedo_color = c
		, start_alpha, 0.0, duration)
	tween.chain().tween_callback(queue_free)
