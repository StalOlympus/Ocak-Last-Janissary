shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D mask_tex : source_color, filter_linear;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 outer_color : source_color = vec4(0.961, 0.651, 0.137, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.992, 0.961, 1.0);
uniform float alpha_mult : hint_range(0.0, 1.0) = 1.0;
uniform bool billboard_enabled = true;
uniform float spin_rad = 0.0;

void vertex() {
	float c = cos(spin_rad);
	float s = sin(spin_rad);
	vec2 rv = vec2(VERTEX.x * c - VERTEX.y * s, VERTEX.x * s + VERTEX.y * c);
	VERTEX.x = rv.x;
	VERTEX.y = rv.y;
	if (billboard_enabled) {
		vec3 scl = vec3(
			length(MODEL_MATRIX[0].xyz),
			length(MODEL_MATRIX[1].xyz),
			length(MODEL_MATRIX[2].xyz)
		);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(INV_VIEW_MATRIX[0].xyz * scl.x, 0.0),
			vec4(INV_VIEW_MATRIX[1].xyz * scl.y, 0.0),
			vec4(INV_VIEW_MATRIX[2].xyz * scl.z, 0.0),
			MODEL_MATRIX[3]
		);
	}
}

void fragment() {
	if (alpha_mult < 0.04) {
		discard;
	}
	float mask = texture(mask_tex, UV).r;
	float cut = mix(0.12, 0.96, progress);
	if (mask < cut) {
		discard;
	}
	vec3 col = (mask > cut + 0.24) ? core_color.rgb : outer_color.rgb;
	ALBEDO = col;
	ALPHA = 1.0;
}
