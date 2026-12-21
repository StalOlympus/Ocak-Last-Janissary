shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D streak_tex : source_color, filter_linear;
uniform float streak_strength : hint_range(0.0, 1.0) = 0.65;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float sweep_dir : hint_range(-1.0, 1.0) = 1.0;
uniform vec4 outer_color : source_color = vec4(0.094, 0.839, 0.816, 1.0);
uniform vec4 mid_color : source_color = vec4(0.961, 0.651, 0.137, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.992, 0.961, 1.0);
uniform float alpha_mult : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float u = sweep_dir >= 0.0 ? UV.x : (1.0 - UV.x);
	float v = UV.y;

	float u_head = clamp(progress * 1.95 + 0.14, 0.0, 1.05);
	float u_tail = clamp((progress - 0.16) * 1.45, 0.0, 1.05);

	if (u < u_tail || u > u_head || alpha_mult < 0.05) {
		discard;
	}

	float t = clamp((u - u_tail) / max(u_head - u_tail, 0.001), 0.0, 1.0);
	float streak = texture(streak_tex, vec2(fract(u * 1.4 - progress * 0.65), clamp(v, 0.0, 1.0))).r;
	float tail_cut = 1.0 - pow(max(t, 0.0001), 0.56) * 0.94;
	float nose_cut = smoothstep(0.84, 1.0, t) * 0.96;
	float min_v = max(tail_cut, nose_cut) + (1.0 - streak) * streak_strength * (1.0 - t) * 0.42;

	if (v < min_v) {
		discard;
	}

	float core_thresh = mix(0.86, 0.56, pow(max(t, 0.0001), 1.35));
	bool hot_streak = (streak > 0.62 && v > 0.62);
	vec3 col = (v >= core_thresh || t >= 0.76 || hot_streak) ? core_color.rgb : outer_color.rgb;

	ALBEDO = col;
	ALPHA = 1.0;
}
