shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform float streak_scroll = 0.0;
uniform float alpha_mult : hint_range(0.0, 2.0) = 1.0;
uniform vec4 tip_core_color : source_color = vec4(0.98, 1.0, 1.0, 1.0);
uniform vec4 trail_mid_color : source_color = vec4(0.18, 0.80, 1.0, 1.0);
uniform vec4 trail_tail_color : source_color = vec4(0.24, 0.16, 0.88, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.12);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	float u = clamp(UV.x, 0.0, 1.0);
	float v = clamp(UV.y, 0.0, 1.0);

	float n1 = value_noise(vec2(u * 12.0 - streak_scroll * 4.0, v * 7.0));
	float n2 = value_noise(vec2(u * 26.0 - streak_scroll * 8.0, v * 15.0));
	float streaks = mix(n1, n2, 0.45);

	float life = clamp(COLOR.a, 0.0, 1.0);
	float tail_fade = smoothstep(0.05, 0.88, life - (1.0 - streaks) * 0.24);

	float tip_rim = smoothstep(0.66, 0.96, v) * (1.0 - smoothstep(0.97, 1.0, v));
	float base_soft = smoothstep(0.06, 0.36, v);
	float body = base_soft * (0.42 + 0.58 * streaks) * tail_fade;
	float leading_hot = smoothstep(0.76, 1.0, life) * tip_rim;

	vec3 col = mix(trail_tail_color.rgb * 0.78, trail_mid_color.rgb, smoothstep(0.18, 0.76, life * 0.65 + v * 0.35));
	float hot = clamp(tip_rim * 0.78 * life + leading_hot * 0.95, 0.0, 1.0);
	col = mix(col, tip_core_color.rgb, hot);

	ALBEDO = col * (1.0 + hot * 0.45);
	ALPHA = clamp((body * 0.82 + leading_hot * 0.85) * alpha_mult, 0.0, 1.0);
}
