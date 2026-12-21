shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform vec4 glow_color : source_color = vec4(1.0, 0.62, 0.16, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.96, 0.82, 1.0);
uniform float intensity : hint_range(0.0, 2.0) = 1.0;
uniform int glow_mode = 0;

void fragment() {
	float val = 0.0;
	float hot = 0.0;

	if (glow_mode == 0) {
		float d = clamp(length((UV - vec2(0.5)) * 2.0), 0.0, 1.0);
		float radial = pow(max(1.0 - d, 0.0), 2.8);
		val = radial;
		hot = pow(max(1.0 - d, 0.0), 5.5);
	} else if (glow_mode == 1) {
		float half_w = mix(0.16, 0.96, UV.y);
		float hx = abs(UV.x - 0.5) * 2.0;
		float h_fade = 1.0 - smoothstep(half_w * 0.22, half_w, hx);
		float v_fade = pow(max(1.0 - UV.y, 0.0), 1.45) * smoothstep(0.0, 0.08, UV.y);
		float cone = h_fade * v_fade;
		val = cone;
		hot = h_fade * pow(max(1.0 - UV.y, 0.0), 3.4) * 0.75;
	} else {
		float half_w = mix(0.45, 0.88, UV.y);
		float hx = abs(UV.x - 0.5) * 2.0;
		float h_fade = pow(clamp(1.0 - smoothstep(0.0, half_w, hx), 0.0, 1.0), 1.4);
		float v_fade = pow(clamp(UV.y, 0.0, 1.0), 1.8) * smoothstep(1.0, 0.82, UV.y);
		val = h_fade * v_fade;
		hot = 0.0;
	}

	float final_alpha = clamp(val * intensity, 0.0, 1.0);
	if (final_alpha < 0.04) {
		discard;
	}

	vec3 col = mix(glow_color.rgb, core_color.rgb, clamp(hot, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = final_alpha;
}
