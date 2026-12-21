shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform sampler2D hex_tex : source_color, filter_linear, repeat_enable;
uniform vec4 shield_color : source_color = vec4(1.0, 0.698, 0.141, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.992, 0.961, 1.0);
uniform float hex_tiling = 4.0;
uniform float opacity : hint_range(0.0, 1.0) = 0.78;
uniform float hit_ripple : hint_range(0.0, 1.0) = 0.0;
uniform float shatter_progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 hex_uv = UV * vec2(hex_tiling, hex_tiling * 1.4) + vec2(0.0, TIME * 0.12);
	float hex_val = texture(hex_tex, hex_uv).r;
	if (shatter_progress > 0.01 && hex_val < mix(0.05, 1.05, shatter_progress)) {
		discard;
	}

	float fresnel = pow(max(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0), 2.2);
	float hex_edge = smoothstep(0.58, 0.74, hex_val);
	float scan = smoothstep(0.86, 1.0, sin((UV.y - TIME * 1.1) * 16.0) * 0.5 + 0.5) * 0.45;

	float r_dist = length((UV - vec2(0.5)) * 2.0);
	float ripple_ring = exp(-pow((r_dist - hit_ripple * 1.15) * 7.0, 2.0)) * (1.0 - hit_ripple) * step(0.01, hit_ripple);

	float intensity = clamp(fresnel * 0.85 + hex_edge * 0.42 + scan + ripple_ring * 1.35 + 0.14, 0.0, 1.8);
	vec3 col = mix(shield_color.rgb, core_color.rgb, clamp(ripple_ring * 0.85 + fresnel * 0.35 + hex_edge * 0.25, 0.0, 1.0));
	ALBEDO = col * intensity;
	ALPHA = clamp(intensity * opacity * (1.0 - shatter_progress), 0.0, 1.0);
}
