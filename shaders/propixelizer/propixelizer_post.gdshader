shader_type canvas_item;

// Ported from ProPixelizer (ColorGrading.hlsl, DitherPattern, Macro-Pixel Scale & Edge Accent)
// for Godot 4 GL Compatibility.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest, repeat_disable;

uniform float intensity : hint_range(0.0, 1.0) = 1.0;
uniform int pixel_scale : hint_range(1, 4) = 1;
uniform vec2 virtual_resolution = vec2(480.0, 270.0);

// 0=Ordered 4x4, 1=Ordered 2x2, 2=ProP_Hatch, 3=ProP_Arcane, 4=ProP_Temple
uniform int dither_pattern : hint_range(0, 4) = 0;
uniform float color_steps : hint_range(4.0, 64.0) = 28.0;
uniform float dither_strength : hint_range(0.0, 1.0) = 0.0;

// ProPixelizer 256x256 16-row dithered 3D Palette LUT
uniform sampler2D palette_lut : filter_nearest, repeat_disable;
uniform bool use_palette_lut = false;
uniform bool use_lut_dither = false;
uniform float lut_strength : hint_range(0.0, 1.0) = 0.0;

// Crisp pixel-locked luminance/chromatic edge-ink accent
uniform float edge_ink_strength : hint_range(0.0, 1.0) = 0.24;
uniform float edge_threshold : hint_range(0.02, 0.6) = 0.14;
uniform vec3 edge_ink_color : source_color = vec3(0.031, 0.039, 0.094);

float get_dither_value(vec2 px_coord, int pat) {
	int x = int(mod(floor(px_coord.x), 4.0));
	int y = int(mod(floor(px_coord.y), 4.0));
	int idx = y * 4 + x;

	if (pat == 1) {
		int x2 = x % 2;
		int y2 = y % 2;
		int idx2 = y2 * 2 + x2;
		if (idx2 == 0) return 1.0 / 5.0;
		if (idx2 == 1) return 3.0 / 5.0;
		if (idx2 == 2) return 4.0 / 5.0;
		return 2.0 / 5.0;
	}
	if (pat == 2) {
		// ProP_Hatch
		if (idx == 0) return 1.0 / 17.0;
		if (idx == 1) return 5.0 / 17.0;
		if (idx == 2) return 9.0 / 17.0;
		if (idx == 3) return 13.0 / 17.0;
		if (idx == 4) return 2.0 / 17.0;
		if (idx == 5) return 6.0 / 17.0;
		if (idx == 6) return 10.0 / 17.0;
		if (idx == 7) return 14.0 / 17.0;
		if (idx == 8) return 3.0 / 17.0;
		if (idx == 9) return 7.0 / 17.0;
		if (idx == 10) return 11.0 / 17.0;
		if (idx == 11) return 15.0 / 17.0;
		if (idx == 12) return 4.0 / 17.0;
		if (idx == 13) return 8.0 / 17.0;
		if (idx == 14) return 12.0 / 17.0;
		return 16.0 / 17.0;
	}
	if (pat == 3) {
		// ProP_Arcane
		if (idx == 0) return 1.0 / 17.0;
		if (idx == 1) return 10.0 / 17.0;
		if (idx == 2) return 11.0 / 17.0;
		if (idx == 3) return 12.0 / 17.0;
		if (idx == 4) return 2.0 / 17.0;
		if (idx == 5) return 3.0 / 17.0;
		if (idx == 6) return 4.0 / 17.0;
		if (idx == 7) return 13.0 / 17.0;
		if (idx == 8) return 16.0 / 17.0;
		if (idx == 9) return 9.0 / 17.0;
		if (idx == 10) return 5.0 / 17.0;
		if (idx == 11) return 14.0 / 17.0;
		if (idx == 12) return 15.0 / 17.0;
		if (idx == 13) return 8.0 / 17.0;
		if (idx == 14) return 6.0 / 17.0;
		return 7.0 / 17.0;
	}
	if (pat == 4) {
		// ProP_Temple
		if (idx == 0) return 10.0 / 17.0;
		if (idx == 1) return 10.0 / 17.0;
		if (idx == 2) return 12.0 / 17.0;
		if (idx == 3) return 12.0 / 17.0;
		if (idx == 4) return 2.0 / 17.0;
		if (idx == 5) return 2.0 / 17.0;
		if (idx == 6) return 4.0 / 17.0;
		if (idx == 7) return 4.0 / 17.0;
		if (idx == 8) return 14.0 / 17.0;
		if (idx == 9) return 14.0 / 17.0;
		if (idx == 10) return 16.0 / 17.0;
		if (idx == 11) return 16.0 / 17.0;
		if (idx == 12) return 6.0 / 17.0;
		if (idx == 13) return 6.0 / 17.0;
		if (idx == 14) return 8.0 / 17.0;
		return 8.0 / 17.0;
	}
	// Ordered 4x4 (Bayer)
	if (idx == 0) return 1.0 / 17.0;
	if (idx == 1) return 9.0 / 17.0;
	if (idx == 2) return 3.0 / 17.0;
	if (idx == 3) return 11.0 / 17.0;
	if (idx == 4) return 13.0 / 17.0;
	if (idx == 5) return 5.0 / 17.0;
	if (idx == 6) return 15.0 / 17.0;
	if (idx == 7) return 7.0 / 17.0;
	if (idx == 8) return 4.0 / 17.0;
	if (idx == 9) return 12.0 / 17.0;
	if (idx == 10) return 2.0 / 17.0;
	if (idx == 11) return 10.0 / 17.0;
	if (idx == 12) return 16.0 / 17.0;
	if (idx == 13) return 8.0 / 17.0;
	if (idx == 14) return 14.0 / 17.0;
	return 6.0 / 17.0;
}

float map_to_cell(float val) {
	return (clamp(val * 16.0, 0.0, 15.0) + 0.5) / 256.0;
}

vec3 sample_propixelizer_lut(vec3 orig_srgb, vec2 px_coord) {
	vec3 orig = clamp(orig_srgb, vec3(0.0), vec3(0.9999));
	float u = map_to_cell(orig.r);
	float v = map_to_cell(orig.g);
	float cell = floor(clamp(orig.b * 16.0, 0.0, 15.0) + 0.5);
	u = cell / 16.0 + u;

	float dither_row = 0.0;
	if (use_lut_dither) {
		float ox = floor(mod(px_coord.x, 4.0));
		float oy = floor(mod(px_coord.y, 4.0));
		dither_row = (ox * 4.0 + oy) / 16.0;
	}
	v = v + dither_row;
	// ProPixelizer LUT PNGs store Unity v=0 at the bottom row; flip V for Godot top-down UV.
	return texture(palette_lut, vec2(u, 1.0 - v)).rgb;
}

void fragment() {
	vec4 raw = texture(screen_texture, SCREEN_UV);
	if (intensity <= 0.001) {
		COLOR = raw;
	} else {
		vec2 macro_res = max(floor(virtual_resolution / float(max(pixel_scale, 1))), vec2(1.0));
		vec2 px_coord = floor(SCREEN_UV * macro_res);
		vec2 snapped_uv = clamp((px_coord + vec2(0.5)) / macro_res, vec2(0.0), vec2(1.0));
		vec2 px_step = 1.0 / macro_res;

		vec3 base = texture(screen_texture, snapped_uv).rgb;
		vec3 col = base;

		if (use_palette_lut && lut_strength > 0.001) {
			vec3 graded = sample_propixelizer_lut(base, px_coord);
			col = mix(base, graded, lut_strength);
		} else {
			float d = get_dither_value(px_coord, dither_pattern) - 0.5;
			vec3 dithered = clamp(base + vec3(d * dither_strength / max(color_steps, 1.0)), vec3(0.0), vec3(1.0));
			col = floor(dithered * color_steps + 0.5) / max(color_steps, 1.0);
		}

		if (edge_ink_strength > 0.001) {
			vec3 c_r = texture(screen_texture, clamp(snapped_uv + vec2(px_step.x, 0.0), vec2(0.0), vec2(1.0))).rgb;
			vec3 c_l = texture(screen_texture, clamp(snapped_uv - vec2(px_step.x, 0.0), vec2(0.0), vec2(1.0))).rgb;
			vec3 c_u = texture(screen_texture, clamp(snapped_uv + vec2(0.0, px_step.y), vec2(0.0), vec2(1.0))).rgb;
			vec3 c_d = texture(screen_texture, clamp(snapped_uv - vec2(0.0, px_step.y), vec2(0.0), vec2(1.0))).rgb;

			float diff = max(max(length(base - c_r), length(base - c_l)), max(length(base - c_u), length(base - c_d)));
			float edge = smoothstep(edge_threshold, edge_threshold * 2.2, diff);
			float self_luma = dot(base, vec3(0.299, 0.587, 0.114));
			float dark_edge_mask = 1.0 - smoothstep(0.58, 0.88, self_luma);
			col = mix(col, edge_ink_color, edge * edge_ink_strength * dark_edge_mask);
		}

		COLOR = vec4(mix(raw.rgb, clamp(col, vec3(0.0), vec3(1.0)), intensity), raw.a);
	}
}
