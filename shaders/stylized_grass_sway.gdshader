shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform float wind_strength = 0.065;
uniform float wind_speed = 1.9;

void vertex() {
	float h = clamp(VERTEX.y * 2.1, 0.0, 1.0);
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(TIME * wind_speed + world_pos.x * 0.75 + world_pos.z * 0.62);
	VERTEX.x += wave * wind_strength * h * h;
	VERTEX.z += cos(wave * 0.9) * wind_strength * 0.55 * h * h;
	// Force upward normal so crossed grass blades never turn black on either face
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	NORMAL = vec3(0.0, 1.0, 0.0);
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.92;
	SPECULAR = 0.04;
}
