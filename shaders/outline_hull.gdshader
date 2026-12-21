shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;

uniform vec4 outline_color : source_color = vec4(0.051, 0.063, 0.129, 1.0);
uniform float outline_px : hint_range(0.5, 4.0) = 1.0;
uniform vec2 viewport_size = vec2(480.0, 270.0);

void vertex() {
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	view_pos.z -= 0.03;
	vec4 clip_pos = PROJECTION_MATRIX * view_pos;
	vec3 view_normal = mat3(MODELVIEW_MATRIX) * NORMAL;
	vec4 clip_normal = PROJECTION_MATRIX * vec4(view_normal, 0.0);
	float len = length(clip_normal.xy);
	vec2 dir = len > 0.0001 ? clip_normal.xy / len : vec2(0.0);
	clip_pos.xy += dir * (outline_px * 2.0 / viewport_size) * clip_pos.w;
	POSITION = clip_pos;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
