shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform float progress : hint_range(0.0, 1.0) = 0.25;
uniform float alpha_mult : hint_range(0.0, 2.0) = 1.0;
uniform float arc_width : hint_range(0.05, 1.0) = 0.56;
uniform float sweep_reverse : hint_range(0.0, 1.0) = 0.0;
uniform vec4 core_color : source_color = vec4(0.98, 1.0, 1.0, 1.0);
uniform vec4 mid_color : source_color = vec4(0.18, 0.80, 1.0, 1.0);
uniform vec4 outer_color : source_color = vec4(0.24, 0.16, 0.88, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	float u = mix(UV.x, 1.0 - UV.x, step(0.5, sweep_reverse));
	float v = clamp(UV.y, 0.0, 1.0);

	// Razor sharp tapered horns at both arc tips
	float end_taper = smoothstep(0.0, 0.16, u) * smoothstep(1.0, 0.80, u);

	// Sweeping wipe front & wispy dissolved wake
	float head_pos = mix(0.12, 1.22, progress);
	float tail_pos = head_pos - arc_width;
	float lead_mask = 1.0 - smoothstep(head_pos - 0.05, head_pos + 0.01, u);

	float streak_noise = value_noise(vec2(u * 16.0 - progress * 4.5, v * 6.0));
	float fine_noise = value_noise(vec2(u * 36.0 - progress * 8.0, v * 14.0));
	float wispy = mix(streak_noise, fine_noise, 0.42);

	float tail_edge = clamp((u - tail_pos) / max(0.05, arc_width), 0.0, 1.0);
	float tail_mask = smoothstep(0.0, 0.48, tail_edge - (1.0 - wispy) * 0.30);

	// Outer razor edge + rich colored wake body + subtle inner edge
	float outer_rim = smoothstep(0.66, 0.94, v) * (1.0 - smoothstep(0.95, 1.0, v));
	float neon_band = smoothstep(0.32, 0.82, v) * (1.0 - smoothstep(0.88, 1.0, v));
	float wake_body = smoothstep(0.04, 0.55, v) * (1.0 - smoothstep(0.75, 0.99, v)) * (0.45 + 0.55 * wispy);

	float hot_front = exp(-pow((u - head_pos + 0.04) * 14.0, 2.0)) * lead_mask * smoothstep(0.28, 0.96, v);
	float arc_mask = end_taper * lead_mask * tail_mask;

	// High-contrast layering so slash pops even over bright sunlit terrain
	vec3 col = mix(outer_color.rgb * 0.72, mid_color.rgb, smoothstep(0.18, 0.72, v));
	float bright_mix = clamp(outer_rim * 0.92 + hot_front * 0.95, 0.0, 1.0);
	col = mix(col, core_color.rgb, bright_mix);

	float alpha_body = arc_mask * (wake_body * 0.68 + neon_band * 0.72 + outer_rim * 0.98) + hot_front * 0.85 * end_taper;
	float life_fade = sin(clamp(progress, 0.0, 1.0) * 3.14159265);
	life_fade = pow(clamp(life_fade * 1.25, 0.0, 1.0), 0.48);

	ALBEDO = col * (1.0 + bright_mix * 0.55);
	ALPHA = clamp(alpha_body * life_fade * alpha_mult, 0.0, 1.0);
}
