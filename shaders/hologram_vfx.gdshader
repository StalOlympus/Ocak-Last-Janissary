shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform sampler2D scanline_tex : source_color, filter_linear, repeat_enable;
uniform vec4 holo_color : source_color = vec4(0.094, 0.839, 0.816, 1.0);
uniform float scan_speed = 1.6;
uniform float glitch_strength : hint_range(0.0, 0.5) = 0.08;
uniform float opacity : hint_range(0.0, 1.0) = 0.72;

void vertex() {
	float step_t = floor(TIME * 12.0);
	float pulse = step(0.88, fract(sin(step_t * 43.17) * 43758.5453));
	VERTEX.x += sin(VERTEX.y * 18.0 + step_t * 9.0) * glitch_strength * pulse;
}

void fragment() {
	float fresnel = pow(max(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0), 1.8);
	float scan = texture(scanline_tex, vec2(UV.x, fract(UV.y * 2.5 - TIME * scan_speed * 0.35))).r;
	float bars = 0.55 + 0.45 * sin(UV.y * 64.0 - TIME * scan_speed * 6.0);
	float intensity = clamp(0.32 + fresnel * 0.75 + scan * 0.55, 0.0, 1.6) * bars;
	ALBEDO = holo_color.rgb * intensity;
	ALPHA = clamp(intensity * opacity, 0.0, 1.0);
}
