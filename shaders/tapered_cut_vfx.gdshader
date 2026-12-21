shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 outer_color : source_color = vec4(0.878, 0.118, 0.282, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.992, 0.961, 1.0);
uniform float alpha_mult : hint_range(0.0, 1.0) = 1.0;
uniform float taper_power : hint_range(0.5, 3.0) = 1.35;

void fragment() {
	float u_head = clamp(progress * 2.25 + 0.14, 0.0, 1.08);
	float u_tail = clamp((progress - 0.36) * 1.72, 0.0, 1.08);

	if (UV.x < u_tail || UV.x > u_head || alpha_mult < 0.05) {
		discard;
	}

	float half_w = pow(max(sin(clamp(UV.x, 0.0, 1.0) * 3.14159265), 0.0001), taper_power) * mix(0.48, 0.03, progress);
	float dy = abs(UV.y - 0.5);

	if (dy > half_w) {
		discard;
	}

	vec3 col = (dy < half_w * 0.52) ? core_color.rgb : outer_color.rgb;
	ALBEDO = col;
	ALPHA = 1.0;
}
