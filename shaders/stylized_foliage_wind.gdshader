shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 albedo_color : source_color = vec4(0.18, 0.36, 0.16, 1.0);
uniform vec4 highlight_color : source_color = vec4(0.36, 0.56, 0.22, 1.0);
uniform float wind_strength = 0.048;
uniform float wind_speed = 1.65;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.86;

varying vec3 v_world_pos;
varying float v_vert_shade;

void vertex() {
	vec3 world_origin = MODEL_MATRIX[3].xyz;
	float height_factor = clamp((VERTEX.y + 0.35) * 0.45, 0.0, 1.0);
	float phase = TIME * wind_speed + world_origin.x * 0.37 + world_origin.z * 0.29 + VERTEX.x * 1.4 + VERTEX.z * 1.1;
	VERTEX.x += sin(phase) * wind_strength * height_factor;
	VERTEX.z += cos(phase * 0.83) * wind_strength * 0.65 * height_factor;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_vert_shade = COLOR.r;
}

void fragment() {
	float pat_a = sin(v_world_pos.x * 4.8 + v_world_pos.y * 5.3) * cos(v_world_pos.z * 4.6 - v_world_pos.y * 3.2);
	float pat_b = sin(v_world_pos.x * 11.0 - v_world_pos.z * 9.5);
	float leaf_fleck = pat_a * 0.5 + pat_b * 0.25;
	float up_factor = clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0);
	float mix_t = clamp(up_factor * 0.55 + leaf_fleck * 0.24, 0.0, 1.0);
	vec3 base = mix(albedo_color.rgb * 0.68, highlight_color.rgb * 0.88, mix_t);
	ALBEDO = base * clamp(v_vert_shade, 0.65, 1.15);
	ROUGHNESS = roughness_val;
	SPECULAR = 0.08;
}
