shader_type spatial;
render_mode ambient_light_disabled;

uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_albedo_texture : hint_range(0.0, 1.0) = 0.0;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy : hint_range(0.0, 8.0) = 0.0;

uniform vec4 shadow_tint : source_color = vec4(0.106, 0.133, 0.251, 1.0);
uniform float band1_cut : hint_range(0.0, 1.0) = 0.18;
uniform float band2_cut : hint_range(0.0, 1.0) = 0.58;
uniform float ambient_floor : hint_range(0.0, 1.0) = 0.30;
uniform float shadow_lift : hint_range(0.0, 0.5) = 0.0;
uniform float albedo_light_lift : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(0.61, 0.92, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.18;

uniform float albedo_darken : hint_range(0.2, 1.6) = 1.0;
uniform float albedo_desaturate : hint_range(0.0, 1.0) = 0.0;
uniform float specular_strength : hint_range(0.0, 1.0) = 0.15;
uniform float ambient_rim_strength : hint_range(0.0, 1.0) = 0.0;
uniform float texture_lod : hint_range(0.0, 5.0) = 0.0;
uniform float light_wrap : hint_range(0.0, 1.0) = 0.0;

// ProPixelizer Object-Anchored 4x4 Ordered-Dithered Cel Bands (0.0 = crisp solid cel bands, no stipple)
uniform float dither_band_width : hint_range(0.0, 0.25) = 0.0;
uniform bool use_object_dither_lock = true;
uniform vec2 virtual_resolution = vec2(480.0, 270.0);

varying vec2 prop_obj_px;

float bayer4x4_cel(vec2 px_pos) {
	int x = int(mod(floor(px_pos.x), 4.0));
	int y = int(mod(floor(px_pos.y), 4.0));
	int idx = y * 4 + x;
	if (idx == 0) return 0.5 / 16.0;
	if (idx == 1) return 8.5 / 16.0;
	if (idx == 2) return 2.5 / 16.0;
	if (idx == 3) return 10.5 / 16.0;
	if (idx == 4) return 12.5 / 16.0;
	if (idx == 5) return 4.5 / 16.0;
	if (idx == 6) return 14.5 / 16.0;
	if (idx == 7) return 6.5 / 16.0;
	if (idx == 8) return 3.5 / 16.0;
	if (idx == 9) return 11.5 / 16.0;
	if (idx == 10) return 1.5 / 16.0;
	if (idx == 11) return 9.5 / 16.0;
	if (idx == 12) return 15.5 / 16.0;
	if (idx == 13) return 7.5 / 16.0;
	if (idx == 14) return 13.5 / 16.0;
	return 5.5 / 16.0;
}

void vertex() {
	vec4 obj_clip = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0));
	vec2 obj_ndc = obj_clip.xy / max(abs(obj_clip.w), 0.0001);
	prop_obj_px = (obj_ndc * 0.5 + 0.5) * virtual_resolution;
}

void fragment() {
	vec3 sampled_tex = texture_lod > 0.01 ? textureLod(albedo_texture, UV, texture_lod).rgb : texture(albedo_texture, UV).rgb;
	vec3 tex_col = mix(vec3(1.0), sampled_tex, step(0.5, use_albedo_texture));
	vec3 base = tex_col * albedo_color.rgb;
	float luma = dot(base, vec3(0.299, 0.587, 0.114));
	base = mix(base, vec3(luma), albedo_desaturate) * albedo_darken;

	ALBEDO = base;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;

	float view_rim = smoothstep(0.58, 0.92, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
	vec3 ambient_col = (base * mix(vec3(0.55), shadow_tint.rgb * 2.2, 0.72) + shadow_tint.rgb * shadow_lift) * ambient_floor;
	EMISSION = emission_color.rgb * emission_energy + ambient_col + rim_color.rgb * view_rim * ambient_rim_strength;
}

void light() {
	float raw_ndotl = dot(NORMAL, LIGHT);
	float ndotl = clamp((raw_ndotl + light_wrap) / (1.0 + light_wrap), 0.0, 1.0);
	float b1;
	float b2;
	if (dither_band_width > 0.001) {
		vec2 rel_px = use_object_dither_lock ? floor(FRAGCOORD.xy - floor(prop_obj_px)) : floor(FRAGCOORD.xy);
		float bayer = bayer4x4_cel(rel_px);
		float s1 = smoothstep(band1_cut - dither_band_width, band1_cut + dither_band_width, ndotl);
		float s2 = smoothstep(band2_cut - dither_band_width, band2_cut + dither_band_width, ndotl);
		b1 = step(bayer, s1);
		b2 = step(bayer, s2);
	} else {
		b1 = smoothstep(band1_cut - 0.04, band1_cut + 0.04, ndotl);
		b2 = smoothstep(band2_cut - 0.05, band2_cut + 0.05, ndotl);
	}
	float cel_angle = mix(0.0, 0.45, b1);
	cel_angle = mix(cel_angle, 1.0, b2);

	float atten = clamp(ATTENUATION, 0.0, 1.5);
	vec3 light_c = LIGHT_COLOR / (vec3(1.0) + LIGHT_COLOR * 0.38);
	vec3 lit_albedo = mix(ALBEDO, max(pow(max(ALBEDO, vec3(0.0005)), vec3(0.45)), vec3(0.14)), albedo_light_lift);
	DIFFUSE_LIGHT += lit_albedo * light_c * cel_angle * atten * 0.95;

	// Broad, noise-free stylized sheen (no 1px sub-pixel sparkling dots)
	vec3 h = normalize(LIGHT + VIEW);
	float spec = smoothstep(0.72, 0.92, clamp(dot(NORMAL, h), 0.0, 1.0)) * b1 * atten * specular_strength * 0.45;
	DIFFUSE_LIGHT += light_c * spec;

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	float rim = smoothstep(0.38, 0.76, fresnel) * b1 * atten * rim_strength;
	DIFFUSE_LIGHT += rim_color.rgb * light_c * rim;
}
