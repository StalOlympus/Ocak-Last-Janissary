shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D flipbook_tex : source_color, filter_linear;
uniform int cols = 4;
uniform int rows = 4;
uniform float progress : hint_range(-1.0, 1.0) = -1.0;
uniform float loop_fps = 15.0;
uniform vec4 outer_color : source_color = vec4(0.094, 0.839, 0.816, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.992, 0.961, 1.0);
uniform float alpha_mult : hint_range(0.0, 1.0) = 1.0;
uniform float alpha_cutoff : hint_range(0.0, 1.0) = 0.18;
uniform bool use_luma_alpha = false;
uniform bool use_tex_color = false;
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
	int c_cnt = max(cols, 1);
	int r_cnt = max(rows, 1);
	int total = c_cnt * r_cnt;
	int frame = 0;
	if (progress < 0.0) {
		frame = int(mod(floor(TIME * loop_fps), float(total)));
	} else {
		frame = clamp(int(floor(clamp(progress, 0.0, 0.9999) * float(total))), 0, total - 1);
	}

	int fx = frame % c_cnt;
	int fy = frame / c_cnt;
	vec2 cell_size = vec2(1.0 / float(c_cnt), 1.0 / float(r_cnt));
	vec2 sample_uv = (vec2(float(fx), float(fy)) + UV) * cell_size;

	vec4 tex = texture(flipbook_tex, sample_uv);
	float mask = use_luma_alpha ? max(tex.r, max(tex.g, tex.b)) : tex.a;
	if (mask < alpha_cutoff || alpha_mult < 0.02) {
		discard;
	}

	vec3 col = use_tex_color ? (tex.rgb * outer_color.rgb) : (mask > 0.68 ? core_color.rgb : outer_color.rgb);
	ALBEDO = col;
	ALPHA = clamp(mask * alpha_mult, 0.0, 1.0);
}
