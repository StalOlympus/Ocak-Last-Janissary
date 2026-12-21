shader_type canvas_item;

// Ported from Fronkon Games - Artistic: Tonemapper (URP) for Godot 4 GL Compatibility.
// Includes all 48 tonemapping operators and full pre/post color-grading pipeline.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest, repeat_disable;

uniform float intensity : hint_range(0.0, 1.0) = 1.0;
uniform int tonemapper_operator : hint_range(0, 47) = 31;
uniform bool input_is_srgb = true;

// Pre-Operator Color Filter & Grading
uniform float exposure : hint_range(-4.0, 10.0) = 0.0;
uniform vec3 color_filter : source_color = vec3(1.0, 1.0, 1.0);
uniform float temperature : hint_range(-1.0, 1.0) = 0.0;
uniform float tint : hint_range(-1.0, 1.0) = 0.0;
uniform float vibrance : hint_range(-1.0, 1.0) = 0.0;
uniform vec3 vibrance_balance = vec3(1.0, 1.0, 1.0);
uniform float contrast : hint_range(0.0, 10.0) = 1.0;
uniform float contrast_midpoint : hint_range(0.0, 1.0) = 0.18;
uniform float saturation : hint_range(0.0, 2.0) = 1.0;

// Channel Mixer
uniform vec3 red_channel_mixer = vec3(1.0, 0.0, 0.0);
uniform vec3 green_channel_mixer = vec3(0.0, 1.0, 0.0);
uniform vec3 blue_channel_mixer = vec3(0.0, 0.0, 1.0);

// Operator-Specific Controls
uniform float white_level : hint_range(0.0001, 5.0) = 1.0;
uniform float linear_white : hint_range(0.5, 2.0) = 1.5;
uniform float linear_color : hint_range(0.5, 2.0) = 1.5;
uniform float cutoff : hint_range(0.0001, 0.5) = 0.025;
uniform bool agx_punchy_look = true;
uniform float agc_expand_gamut : hint_range(0.0, 1.0) = 1.0;
uniform float agc_rgc_strength : hint_range(0.0, 1.0) = 1.0;
uniform float agc_rgc_power : hint_range(0.0001, 3.0) = 1.2;

// Post-Operator Lift / Gamma / Gain
uniform vec4 lift : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float lift_bright : hint_range(0.0, 2.0) = 1.0;
uniform vec4 midtones : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float midtones_bright : hint_range(0.0, 2.0) = 1.0;
uniform vec4 gain : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float gain_bright : hint_range(0.0, 2.0) = 1.0;

// Post-Operator Tone Curve
uniform float black_point : hint_range(0.0, 0.5) = 0.0;
uniform float white_point : hint_range(0.5, 1.0) = 1.0;
uniform float toe_strength : hint_range(0.0, 1.0) = 0.0;
uniform float shoulder_strength : hint_range(0.0, 1.0) = 0.0;

// Post-Operator Split Toning
uniform vec4 highlight_tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 shadow_tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float split_balance : hint_range(-1.0, 1.0) = 0.0;

// Post-Operator Selective Color (CMYB adjustments per range)
uniform vec4 reds_adjustment = vec4(0.0);
uniform vec4 yellows_adjustment = vec4(0.0);
uniform vec4 greens_adjustment = vec4(0.0);
uniform vec4 cyans_adjustment = vec4(0.0);
uniform vec4 blues_adjustment = vec4(0.0);
uniform vec4 magentas_adjustment = vec4(0.0);
uniform vec4 whites_adjustment = vec4(0.0);
uniform vec4 neutrals_adjustment = vec4(0.0);
uniform vec4 blacks_adjustment = vec4(0.0);

// Post-Operator Advanced Vibrance
uniform float advanced_vibrance : hint_range(-1.0, 1.0) = 0.0;
uniform float vibrance_saturation : hint_range(0.0, 2.0) = 1.0;
uniform float vibrance_protect : hint_range(0.0, 1.0) = 0.0;
uniform vec3 vibrance_color_balance = vec3(1.0, 1.0, 1.0);
uniform float vibrance_skin_tone : hint_range(-1.0, 1.0) = 0.0;
uniform float vibrance_sky : hint_range(-1.0, 1.0) = 0.0;
uniform float vibrance_foliage : hint_range(-1.0, 1.0) = 0.0;
uniform float vibrance_warmth : hint_range(-1.0, 1.0) = 0.0;
uniform float vibrance_coolness : hint_range(-1.0, 1.0) = 0.0;

// Final Color Adjust
uniform float brightness : hint_range(-1.0, 1.0) = 0.0;
uniform float gamma : hint_range(0.1, 10.0) = 1.0;
uniform float hue : hint_range(0.0, 1.0) = 0.0;

const float FLOAT_EPSILON = 1e-6;

float safe_pow_f(float base_val, float power_val) {
	return pow(max(abs(base_val), FLOAT_EPSILON), power_val);
}

vec3 safe_pow_v3(vec3 base_val, vec3 power_val) {
	return pow(max(abs(base_val), vec3(FLOAT_EPSILON)), power_val);
}

float log10_f(float x) {
	return log(max(x, FLOAT_EPSILON)) * 0.4342944819;
}

vec3 log10_v3(vec3 x) {
	return log(max(x, vec3(FLOAT_EPSILON))) * 0.4342944819;
}

vec3 mul_rows3(vec3 r0, vec3 r1, vec3 r2, vec3 v) {
	return vec3(dot(r0, v), dot(r1, v), dot(r2, v));
}

vec3 srgb_to_linear(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

vec3 linear_to_srgb(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(1.0 / 2.2));
}

vec3 rgb_to_hsv(vec3 rgb) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(rgb.bg, K.wz), vec4(rgb.gb, K.xy), step(rgb.b, rgb.g));
	vec4 q = mix(vec4(p.xyw, rgb.r), vec4(rgb.r, p.yzx), step(p.x, rgb.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv_to_rgb(vec3 hsv) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(hsv.xxx + K.xyz) * 6.0 - K.www);
	return hsv.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), hsv.y);
}

float calc_luminance(vec3 pixel) {
	return log(1.0 + max(dot(pixel, vec3(0.299, 0.587, 0.114)), 0.0));
}

vec3 exposure_and_color_filter(vec3 pixel) {
	return exp2(exposure) * pixel * color_filter;
}

vec3 white_balance(vec3 pixel) {
	float temp = mix(2000.0, 12000.0, temperature * 0.5 + 0.5);
	float temp_scale = temp / 6500.0;
	vec3 temp_rgb;
	if (temp_scale < 1.0) {
		temp_rgb.r = 0.5 + 0.5 * temp_scale;
		temp_rgb.g = 0.7 + 0.3 * temp_scale;
		temp_rgb.b = 1.0;
	} else {
		temp_rgb.r = 1.0;
		temp_rgb.g = 1.0 - 0.2 * (temp_scale - 1.0);
		temp_rgb.b = 1.0 - 0.4 * (temp_scale - 1.0);
	}
	pixel *= temp_rgb;

	vec3 tint_rgb = vec3(1.0);
	if (tint < 0.0) {
		tint_rgb.r = 1.0 + tint * 0.3;
		tint_rgb.b = 1.0 + tint * 0.1;
	} else {
		tint_rgb.g = 1.0 - tint * 0.3;
	}
	return max(pixel * tint_rgb, vec3(0.0));
}

vec3 channel_mixer(vec3 pixel) {
	vec3 res;
	res.r = dot(pixel, red_channel_mixer);
	res.g = dot(pixel, green_channel_mixer);
	res.b = dot(pixel, blue_channel_mixer);
	return max(res, vec3(0.0));
}

vec3 saturation_and_vibrance(vec3 pixel) {
	float luma = calc_luminance(pixel);
	pixel = mix(vec3(luma), pixel, saturation);
	float max_c = max(pixel.r, max(pixel.g, pixel.b));
	float min_c = min(pixel.r, min(pixel.g, pixel.b));
	float sat_col = max_c - min_c;
	vec3 coeff_vib = vibrance_balance * vibrance;
	return mix(vec3(luma), pixel, vec3(1.0) + coeff_vib * (vec3(1.0) - sign(coeff_vib) * sat_col));
}

vec3 log_contrast(vec3 pixel) {
	const float eps = 0.00001;
	vec3 adj_x = vec3(contrast_midpoint) + (log2(max(pixel, vec3(0.0)) + eps) - vec3(contrast_midpoint)) * contrast;
	return max(vec3(0.0), exp2(adj_x) - vec3(eps));
}

vec3 lift_gamma_gain(vec3 pixel) {
	vec3 l_col = lift.rgb * lift_bright;
	vec3 m_col = max(midtones.rgb * midtones_bright, vec3(0.001));
	vec3 g_col = gain.rgb * gain_bright;

	pixel.r = safe_pow_f(max(g_col.r * (pixel.r + (l_col.r - 1.0) * (1.0 - pixel.r)), 0.0), 1.0 / m_col.r);
	pixel.g = safe_pow_f(max(g_col.g * (pixel.g + (l_col.g - 1.0) * (1.0 - pixel.g)), 0.0), 1.0 / m_col.g);
	pixel.b = safe_pow_f(max(g_col.b * (pixel.b + (l_col.b - 1.0) * (1.0 - pixel.b)), 0.0), 1.0 / m_col.b);
	return pixel;
}

vec3 tone_curve(vec3 pixel) {
	float wp = max(white_point, 0.001);
	pixel = mix(pixel, vec3(1.0), black_point);
	pixel = max(pixel, vec3(black_point));
	pixel = min(pixel, vec3(wp)) / wp;

	vec3 toe = pixel;
	if (toe_strength > 0.0) {
		vec3 toe_blend = smoothstep(vec3(0.0), vec3(0.5), pixel);
		vec3 toe_amount = toe_strength * (vec3(1.0) - toe_blend);
		toe = mix(pixel, sqrt(max(pixel, vec3(0.0))), toe_amount);
	}

	vec3 shoulder = toe;
	if (shoulder_strength > 0.0) {
		vec3 shoulder_blend = smoothstep(vec3(0.5), vec3(1.0), toe);
		vec3 shoulder_amount = shoulder_strength * shoulder_blend;
		vec3 compressed = vec3(1.0) - exp(-toe * 2.0);
		shoulder = mix(toe, compressed, shoulder_amount);
	}
	return shoulder * wp;
}

vec3 split_toning(vec3 pixel) {
	if (shadow_tint.a <= 0.0001 && highlight_tint.a <= 0.0001) {
		return pixel;
	}
	float luma = calc_luminance(pixel);
	float shadow_mask = 1.0 - smoothstep(0.0, 0.5, luma);
	float highlight_mask = smoothstep(0.5, 1.0, luma);

	float balance_adj = split_balance * 0.5 + 0.5;
	shadow_mask *= (1.0 - balance_adj);
	highlight_mask *= balance_adj;

	vec3 shadow_res = pixel;
	vec3 highlight_res = pixel;

	if (shadow_mask > 0.0 && shadow_tint.a > 0.0) {
		shadow_res = mix(pixel, pixel * shadow_tint.rgb * 2.0, clamp(shadow_mask * shadow_tint.a, 0.0, 1.0));
	}
	if (highlight_mask > 0.0 && highlight_tint.a > 0.0) {
		vec3 screen_blend = vec3(1.0) - (vec3(1.0) - pixel) * (vec3(1.0) - highlight_tint.rgb);
		highlight_res = mix(pixel, screen_blend, clamp(highlight_mask * highlight_tint.a, 0.0, 1.0));
	}
	return max(mix(shadow_res, highlight_res, highlight_mask), vec3(0.0));
}

vec3 apply_cmyb(vec3 res, vec4 adj, float mask) {
	if (mask <= 0.0) {
		return res;
	}
	vec4 scaled = adj * mask;
	res.r -= scaled.x;
	res.g -= scaled.y;
	res.b -= scaled.z;
	return res * (1.0 - scaled.w);
}

vec3 selective_color(vec3 pixel) {
	vec3 hsv = rgb_to_hsv(pixel);
	float h = hsv.x;
	float s = hsv.y;
	float v = hsv.z;

	float red_mask = (h < 0.0833 || h > 0.9167) ? smoothstep(0.0, 0.0833, min(h, 1.0 - h)) : 0.0;
	float yellow_mask = (h >= 0.125 && h <= 0.2083) ? smoothstep(0.125, 0.1667, h) * (1.0 - smoothstep(0.1667, 0.2083, h)) : 0.0;
	float green_mask = (h >= 0.25 && h <= 0.4167) ? smoothstep(0.25, 0.3333, h) * (1.0 - smoothstep(0.3333, 0.4167, h)) : 0.0;
	float cyan_mask = (h >= 0.4583 && h <= 0.5417) ? smoothstep(0.4583, 0.5, h) * (1.0 - smoothstep(0.5, 0.5417, h)) : 0.0;
	float blue_mask = (h >= 0.5833 && h <= 0.75) ? smoothstep(0.5833, 0.6667, h) * (1.0 - smoothstep(0.6667, 0.75, h)) : 0.0;
	float magenta_mask = (h >= 0.7917 && h <= 0.875) ? smoothstep(0.7917, 0.8333, h) * (1.0 - smoothstep(0.8333, 0.875, h)) : 0.0;

	float white_mask = smoothstep(0.8, 1.0, v) * (1.0 - smoothstep(0.8, 1.0, s));
	float neutral_mask = smoothstep(0.1, 0.3, s);
	float black_mask = smoothstep(0.0, 0.2, v);

	vec3 res = pixel;
	res = apply_cmyb(res, reds_adjustment, red_mask);
	res = apply_cmyb(res, yellows_adjustment, yellow_mask);
	res = apply_cmyb(res, greens_adjustment, green_mask);
	res = apply_cmyb(res, cyans_adjustment, cyan_mask);
	res = apply_cmyb(res, blues_adjustment, blue_mask);
	res = apply_cmyb(res, magentas_adjustment, magenta_mask);
	res = apply_cmyb(res, whites_adjustment, white_mask);
	res = apply_cmyb(res, neutrals_adjustment, neutral_mask);
	res = apply_cmyb(res, blacks_adjustment, black_mask);
	return max(res, vec3(0.0));
}

vec3 advanced_vibrance_fn(vec3 pixel) {
	vec3 hsv = rgb_to_hsv(pixel);
	float h = hsv.x;
	float s = hsv.y;
	float luma = calc_luminance(pixel);

	float skin_mask = (h >= 0.05 && h <= 0.15) ? smoothstep(0.05, 0.1, h) * (1.0 - smoothstep(0.1, 0.15, h)) : 0.0;
	float sky_mask = (h >= 0.55 && h <= 0.7) ? smoothstep(0.55, 0.625, h) * (1.0 - smoothstep(0.625, 0.7, h)) : 0.0;
	float foliage_mask = (h >= 0.25 && h <= 0.45) ? smoothstep(0.25, 0.35, h) * (1.0 - smoothstep(0.35, 0.45, h)) : 0.0;
	float warmth_mask = (h < 0.2 || h > 0.9) ? (smoothstep(0.0, 0.1, h) + smoothstep(0.9, 1.0, h)) : 0.0;
	float cool_mask = (h >= 0.5 && h <= 0.75) ? smoothstep(0.5, 0.625, h) * (1.0 - smoothstep(0.625, 0.75, h)) : 0.0;

	float vib_amt = advanced_vibrance;
	vib_amt += vibrance_skin_tone * skin_mask;
	vib_amt += vibrance_sky * sky_mask;
	vib_amt += vibrance_foliage * foliage_mask;
	vib_amt += vibrance_warmth * warmth_mask;
	vib_amt += vibrance_coolness * cool_mask;
	vib_amt *= (1.0 - s * vibrance_protect);

	vec3 bal_vib = vib_amt * vibrance_color_balance;
	vec3 sat_chg = bal_vib * (1.0 - s);
	vec3 res = pixel;
	if (vib_amt > 0.0) {
		res = mix(pixel, pixel + sat_chg * pixel, vibrance_saturation);
	} else if (vib_amt < 0.0) {
		res = mix(pixel, mix(vec3(luma), pixel, 1.0 + vib_amt), vibrance_saturation);
	}
	return max(res, vec3(0.0));
}

vec3 color_adjust(vec3 pixel, float adj_contrast, float adj_brightness, float adj_hue, float adj_gamma, float adj_sat) {
	pixel = max(vec3(0.0), (pixel - vec3(0.5)) * adj_contrast + vec3(0.5) + vec3(adj_brightness));
	if (abs(adj_hue) > 0.0001) {
		vec3 hsv = rgb_to_hsv(pixel);
		hsv.x = fract(hsv.x + adj_hue);
		pixel = hsv_to_rgb(hsv);
	}
	pixel = pow(max(pixel, vec3(FLOAT_EPSILON)), vec3(1.0 / max(adj_gamma, 0.001)));
	float luma = dot(pixel, vec3(0.2126, 0.7152, 0.0722));
	pixel = vec3(luma) + adj_sat * (pixel - vec3(luma));
	return max(vec3(0.0), pixel);
}

// ============================================================================
// 48 Tonemapping Operators (ported from Fronkon Games Operators.hlsl)
// ============================================================================

vec3 op_logarithmic(vec3 pixel) {
	float luma = max(calc_luminance(pixel), FLOAT_EPSILON);
	float wl = max(white_level, 0.0001);
	float tm_luma = log10_f(1.0 + luma) / max(log10_f(1.0 + wl), FLOAT_EPSILON);
	return tm_luma * safe_pow_v3(pixel / luma, vec3(saturation));
}

vec3 op_exponential(vec3 pixel) {
	return exp(-1.0 / (2.72 * max(pixel, vec3(0.0)) + 0.15));
}

vec3 op_simple_reinhard(vec3 pixel) {
	return pixel / (vec3(1.0) + pixel);
}

vec3 op_luma_reinhard(vec3 pixel) {
	return pixel / (1.0 + calc_luminance(pixel));
}

vec3 op_luma_inverted_reinhard(vec3 pixel) {
	return pixel / max(1.0 - calc_luminance(pixel), 0.001);
}

vec3 op_white_luma_reinhard(vec3 pixel) {
	float luma = calc_luminance(pixel);
	float wl = max(white_level, 0.0001);
	return pixel * (1.0 + luma / (wl * wl)) / (1.0 + luma);
}

vec3 op_hejl2015(vec3 pixel) {
	vec3 va = (1.425 * pixel) + 0.05;
	vec3 vf = ((pixel * va + 0.004) / (pixel * (va + 0.55) + 0.0491)) - 0.0821;
	return vf / max(white_level, 0.0001);
}

vec3 op_filmic(vec3 pixel) {
	vec3 X = max(vec3(0.0), pixel - vec3(0.004));
	return safe_pow_v3((X * (6.2 * X + 0.5)) / (X * (6.2 * X + 1.7) + 0.06), vec3(2.2));
}

vec3 op_filmic_aldridge(vec3 pixel) {
	float c_off = max(cutoff, 0.0001);
	vec3 tmp = vec3(2.0 * c_off);
	vec3 x = pixel + (tmp - pixel) * clamp(tmp - pixel, vec3(0.0), vec3(1.0)) * (0.25 / c_off) - vec3(c_off);
	return (x * (6.2 * x + 0.5)) / (x * (6.2 * x + 1.7) + 0.06);
}

vec3 op_aces(vec3 pixel) {
	return clamp((pixel * (2.51 * pixel + 0.03)) / (pixel * (2.43 * pixel + 0.59) + 0.14), vec3(0.0), vec3(1.0));
}

vec3 mul_aces_input(vec3 c) {
	return vec3(
		0.59719 * c.r + 0.35458 * c.g + 0.04823 * c.b,
		0.07600 * c.r + 0.90834 * c.g + 0.01566 * c.b,
		0.02840 * c.r + 0.13383 * c.g + 0.83777 * c.b
	);
}

vec3 mul_aces_output(vec3 c) {
	return vec3(
		 1.60475 * c.r - 0.53108 * c.g - 0.07367 * c.b,
		-0.10208 * c.r + 1.10813 * c.g - 0.00605 * c.b,
		-0.00327 * c.r - 0.07276 * c.g + 1.07602 * c.b
	);
}

vec3 op_aces_oscars(vec3 pixel) {
	vec3 v = mul_aces_input(pixel);
	vec3 a = (v + 0.0245786) * v - 0.000090537;
	vec3 b = (v * 0.983729 + 0.4329510) * v + 0.238081;
	return safe_pow_v3(clamp(mul_aces_output(a / b), vec3(0.0), vec3(1.0)), vec3(1.0 / 2.2));
}

vec3 op_aces_hill(vec3 pixel) {
	vec3 v = mul_aces_input(pixel);
	vec3 a = v * (v + 0.0245786) - 0.000090537;
	vec3 b = v * (0.983729 * v + 0.4329510) + 0.238081;
	return mul_aces_output(a / b);
}

vec3 op_aces_narkowicz(vec3 pixel) {
	vec3 p = pixel * 0.6;
	return (p * (2.51 * p + 0.03)) / (p * (2.43 * p + 0.59) + 0.14);
}

float compress_agc_channel(float dist, float lim, float thr, float pwr) {
	if (dist < thr) {
		return dist;
	}
	float denom_pow = pow(max(pow(max((1.0 - thr) / max(lim - thr, 1e-4), 1e-5), -pwr) - 1.0, 1e-5), 1.0 / pwr);
	float scl = (lim - thr) / max(denom_pow, 1e-5);
	float nd = (dist - thr) / max(scl, 1e-5);
	return thr + scl * nd / pow(1.0 + pow(max(nd, 0.0), pwr), 1.0 / pwr);
}

vec3 op_aces_13_rgc(vec3 pixel) {
	const vec3 srgb2ap1_r0 = vec3(0.613097, 0.339523, 0.047379);
	const vec3 srgb2ap1_r1 = vec3(0.070194, 0.916354, 0.013452);
	const vec3 srgb2ap1_r2 = vec3(0.020616, 0.109570, 0.869815);

	const vec3 ap12srgb_r0 = vec3(1.705051, -0.621792, -0.083259);
	const vec3 ap12srgb_r1 = vec3(-0.130256, 1.140805, -0.010548);
	const vec3 ap12srgb_r2 = vec3(-0.024003, -0.128969, 1.152972);

	const vec3 xyz2ap1_r0 = vec3(1.6410233797, -0.3248032942, -0.2364246952);
	const vec3 xyz2ap1_r1 = vec3(-0.6636628587, 1.6153315917, 0.0167563477);
	const vec3 xyz2ap1_r2 = vec3(0.0117218943, -0.0082844420, 0.9883948585);

	const vec3 wide2xyz_r0 = vec3(0.5441691, 0.2395926, 0.1666943);
	const vec3 wide2xyz_r1 = vec3(0.2394656, 0.7021530, 0.0583814);
	const vec3 wide2xyz_r2 = vec3(-0.0023439, 0.0361834, 1.0552183);

	const vec3 ap1_rgb2y = vec3(0.2722287168, 0.6740817658, 0.0536895174);

	vec3 c_lin = max(pixel, vec3(0.0));
	vec3 c_ap1 = mul_rows3(srgb2ap1_r0, srgb2ap1_r1, srgb2ap1_r2, c_lin);

	if (agc_expand_gamut > 0.0) {
		float luma_ap1 = dot(c_ap1, ap1_rgb2y);
		vec3 chroma_ap1 = c_ap1 / max(luma_ap1, 1e-5);
		float chroma_dist_sqr = dot(chroma_ap1 - 1.0, chroma_ap1 - 1.0);
		float expand_amt = (1.0 - exp2(-4.0 * chroma_dist_sqr)) * (1.0 - exp2(-4.0 * agc_expand_gamut * luma_ap1 * luma_ap1));

		vec3 t1 = mul_rows3(srgb2ap1_r0, srgb2ap1_r1, srgb2ap1_r2, c_ap1);
		vec3 t2 = mul_rows3(wide2xyz_r0, wide2xyz_r1, wide2xyz_r2, t1);
		vec3 c_expand = mul_rows3(xyz2ap1_r0, xyz2ap1_r1, xyz2ap1_r2, t2);
		c_ap1 = mix(c_ap1, c_expand, expand_amt);
	}

	if (agc_rgc_strength > 0.0) {
		float ach = max(c_ap1.r, max(c_ap1.g, c_ap1.b));
		if (ach != 0.0) {
			float abs_ach = abs(ach);
			vec3 dist = (vec3(ach) - c_ap1) / max(abs_ach, 1e-5);
			float pwr = max(agc_rgc_power, 0.0001);
			vec3 cdist = vec3(
				compress_agc_channel(dist.x, 1.147, 0.815, pwr),
				compress_agc_channel(dist.y, 1.264, 0.803, pwr),
				compress_agc_channel(dist.z, 1.312, 0.880, pwr)
			);
			vec3 compressed = vec3(ach) - cdist * abs_ach;
			c_ap1 = mix(c_ap1, compressed, agc_rgc_strength);
		}
	}

	return max(mul_rows3(ap12srgb_r0, ap12srgb_r1, ap12srgb_r2, c_ap1), vec3(0.0));
}

vec3 op_aces_odt(vec3 pixel) {
	vec3 aces = mul_rows3(
		vec3(0.695452, 0.140676, 0.163872),
		vec3(0.044795, 0.859671, 0.095534),
		vec3(0.000000, 0.033852, 0.966148),
		pixel
	);
	vec3 a = aces * (aces + 0.0245786) - 0.000090537;
	vec3 b = aces * (0.983729 * aces + 0.4329510) + 0.238081;
	vec3 tm = a / b;
	vec3 rec709 = mul_rows3(
		vec3(1.70505, -0.63434, -0.07071),
		vec3(-0.11714, 1.16730, -0.05016),
		vec3(-0.03237, -0.10668, 1.13905),
		tm
	);
	return safe_pow_v3(clamp(rec709, vec3(0.0), vec3(1.0)), vec3(1.0 / 2.2));
}

vec3 op_ue5_aces(vec3 pixel) {
	const float c_a = 0.15;
	const float c_b = 0.50;
	const float c_c = 0.10;
	const float c_d = 0.20;
	const float c_e = 0.02;
	const float c_f = 0.30;
	const float c_w = 11.2;

	vec3 res = ((pixel * (c_a * pixel + c_c * c_b) + c_d * c_e) / (pixel * (c_a * pixel + c_b) + c_d * c_f)) - c_e / c_f;
	float white = ((c_w * (c_a * c_w + c_c * c_b) + c_d * c_e) / (c_w * (c_a * c_w + c_b) + c_d * c_f)) - c_e / c_f;
	res /= white;

	float lum = dot(res, vec3(0.2126, 0.7152, 0.0722));
	float sat_boost = 1.0 + 0.1 * exp(-lum * 2.0);
	res = mix(vec3(lum), res, sat_boost);
	return clamp(res, vec3(0.0), vec3(1.0));
}

vec3 op_lottes(vec3 pixel) {
	const vec3 a = vec3(1.6);
	const vec3 d = vec3(0.977);
	const vec3 hdr_max = vec3(8.0);
	const vec3 mid_in = vec3(0.18);
	const vec3 mid_out = vec3(0.267);

	vec3 b = (-safe_pow_v3(mid_in, a) + safe_pow_v3(hdr_max, a) * mid_out) /
		((safe_pow_v3(hdr_max, a * d) - safe_pow_v3(mid_in, a * d)) * mid_out);
	vec3 c = (safe_pow_v3(hdr_max, a * d) * safe_pow_v3(mid_in, a) - safe_pow_v3(hdr_max, a) * safe_pow_v3(mid_in, a * d) * mid_out) /
		((safe_pow_v3(hdr_max, a * d) - safe_pow_v3(mid_in, a * d)) * mid_out);

	return safe_pow_v3(pixel, a) / (safe_pow_v3(pixel, a * d) * b + c);
}

vec3 op_uchimura(vec3 pixel) {
	const float P = 1.0;
	const float a = 1.0;
	const float m = 0.22;
	const float l = 0.4;
	const float c = 1.33;
	const float b = 0.0;

	float l0 = ((P - m) * l) / a;
	float S0 = m + l0;
	float S1 = m + a * l0;
	float C2 = (a * P) / (P - S1);
	float CP = -C2 / P;

	vec3 w0 = vec3(1.0) - smoothstep(vec3(0.0), vec3(m), pixel);
	vec3 w2 = step(vec3(m + l0), pixel);
	vec3 w1 = vec3(1.0) - w0 - w2;

	vec3 T = m * safe_pow_v3(pixel / m, vec3(c)) + b;
	vec3 S = vec3(P) - (P - S1) * exp(CP * (pixel - S0));
	vec3 L = vec3(m) + a * (pixel - m);
	return T * w0 + L * w1 + S * w2;
}

vec3 op_unreal3(vec3 pixel) {
	return safe_pow_v3((pixel / (pixel + vec3(0.155))) * 1.019, vec3(2.2));
}

vec3 uncharted2_fn(vec3 x) {
	const float c_a = 0.15;
	const float c_b = 0.50;
	const float c_c = 0.10;
	const float c_d = 0.20;
	const float c_e = 0.02;
	const float c_f = 0.30;
	return ((x * (c_a * x + c_c * c_b) + c_d * c_e) / (x * (c_a * x + c_b) + c_d * c_f)) - c_e / c_f;
}

vec3 op_uncharted2(vec3 pixel) {
	const float c_w = 11.2;
	vec3 curr = uncharted2_fn(2.0 * pixel);
	vec3 white_scale = uncharted2_fn(vec3(c_w));
	return curr / white_scale;
}

vec3 op_watch_dogs(vec3 pixel) {
	const vec3 c_a = vec3(0.55, 0.50, 0.45);
	const vec3 c_b = vec3(0.30, 0.27, 0.22);
	const vec3 c_c = vec3(0.10, 0.10, 0.10);
	const vec3 c_d = vec3(0.10, 0.07, 0.03);
	const vec3 c_e = vec3(0.01, 0.01, 0.01);
	const vec3 c_f = vec3(0.30, 0.30, 0.30);
	const vec3 c_w = vec3(2.80, 2.90, 3.10);

	vec3 lin_w = ((c_w * (c_a * c_w + c_c * c_b) + c_d * c_e) / (c_w * (c_a * c_w + c_b) + c_d * c_f)) - (c_e / c_f);
	vec3 lin_c = ((pixel * (c_a * pixel + c_c * c_b) + c_d * c_e) / (pixel * (c_a * pixel + c_b) + c_d * c_f)) - (c_e / c_f);
	return safe_pow_v3(clamp((lin_c * linear_color) / max(lin_w, vec3(0.001)), vec3(0.0), vec3(1.0)), vec3(linear_white));
}

float pwc_ch(float x) {
	const float n = 0.0;
	const float m = 0.05;
	const float p = 0.05;
	const float f = 0.25;
	const float q = 0.35;

	if (x < n) {
		return 0.0;
	} else if (x < m) {
		return p * safe_pow_f((x - n) / (m - n), (q - p) * (m - n) / (p * (f - m)));
	} else if (x < f) {
		return (q - p) / (f - m) * x - m * (q - p) / (f - m) + p;
	}
	return q + (1.0 - q) * (q - p) * (x - f) / ((q - p) * (x - f) + (f - m) * (1.0 - q));
}

vec3 op_piecewise(vec3 pixel) {
	return vec3(pwc_ch(pixel.r), pwc_ch(pixel.g), pwc_ch(pixel.b));
}

vec3 op_rom_bin_da_house(vec3 pixel) {
	vec3 p = exp(-1.0 / (2.72 * max(pixel, vec3(0.0)) + 0.15));
	return safe_pow_v3(p, vec3(1.0 / max(gamma, 0.001)));
}

vec3 rgb2oklab(vec3 c) {
	float l = 0.4121656120 * c.r + 0.5362752080 * c.g + 0.0514575653 * c.b;
	float m = 0.2118591070 * c.r + 0.6807189584 * c.g + 0.1074065790 * c.b;
	float s = 0.0883097947 * c.r + 0.2818474174 * c.g + 0.6302613616 * c.b;

	l = safe_pow_f(max(l, 0.0), 1.0 / 3.0);
	m = safe_pow_f(max(m, 0.0), 1.0 / 3.0);
	s = safe_pow_f(max(s, 0.0), 1.0 / 3.0);

	return vec3(
		0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
		1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
		0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
	);
}

vec3 oklab2rgb(vec3 c) {
	float l = c.x + 0.3963377774 * c.y + 0.2158037573 * c.z;
	float m = c.x - 0.1055613458 * c.y - 0.0638541728 * c.z;
	float s = c.x - 0.0894841775 * c.y - 1.2914855480 * c.z;

	l = l * l * l;
	m = m * m * m;
	s = s * s * s;

	return vec3(
		 4.0767245293 * l - 3.3072168827 * m + 0.2307590544 * s,
		-1.2681437731 * l + 2.6093323231 * m - 0.3411344290 * s,
		-0.0041119885 * l - 0.7034763098 * m + 1.7068625689 * s
	);
}

vec3 op_oklab(vec3 pixel) {
	const float limit_hardness = 1.5;
	vec3 okl = rgb2oklab(pixel);
	okl.x = okl.x / safe_pow_f(safe_pow_f(max(okl.x, 0.0), limit_hardness) + 1.0, 1.0 / limit_hardness);
	float mag = length(okl.yz);
	if (mag > 1e-5) {
		float mag_after = mag * 4.0;
		mag_after = mag_after / safe_pow_f(safe_pow_f(mag_after, limit_hardness) + 1.0, 1.0 / limit_hardness);
		mag_after /= 4.0;
		okl.yz *= mag_after / mag;
	}
	return max(oklab2rgb(okl), vec3(0.0));
}

vec3 op_clamping(vec3 pixel) {
	float luma = calc_luminance(pixel);
	float wl = max(white_level, 0.0001);
	float lout = clamp(luma / wl, 0.0, 1.0);
	return (pixel / max(luma, 0.001)) * lout;
}

vec3 op_max3(vec3 pixel) {
	float max_v = max(max(pixel.x, pixel.y), pixel.z);
	return pixel / (1.0 + max_v);
}

vec3 op_max3_inverted(vec3 pixel) {
	float max_v = max(max(pixel.x, pixel.y), pixel.z);
	return pixel / max(1.0 - max_v, 0.001);
}

vec3 op_agx(vec3 pixel) {
	const mat3 srgb_to_rec2020 = mat3(
		vec3(0.6274, 0.0691, 0.0164),
		vec3(0.3293, 0.9195, 0.0880),
		vec3(0.0433, 0.0113, 0.8956)
	);
	const mat3 rec2020_to_srgb = mat3(
		vec3(1.6605, -0.1246, -0.0182),
		vec3(-0.5876, 1.1329, -0.1006),
		vec3(-0.0728, -0.0083, 1.1187)
	);
	const mat3 agx_inset_mat = mat3(
		vec3(0.856627153315983, 0.137318972929847, 0.11189821299995),
		vec3(0.0951212405381588, 0.761241990602591, 0.0767994186031903),
		vec3(0.0482516061458583, 0.101439036467562, 0.811302368396859)
	);
	const mat3 agx_outset_mat = mat3(
		vec3(1.1271005818144368, -0.1413297634984383, -0.14132976349843826),
		vec3(-0.11060664309660323, 1.157823702216272, -0.11060664309660294),
		vec3(-0.016493938717834573, -0.016493938717834257, 1.2519364065950405)
	);

	const float agx_min_ev = -12.47393;
	const float agx_max_ev = 4.026069;

	vec3 p = srgb_to_rec2020 * max(pixel, vec3(0.0));
	p = agx_inset_mat * p;
	p = max(p, vec3(1e-10));
	p = log2(p);
	p = clamp((p - agx_min_ev) / (agx_max_ev - agx_min_ev), vec3(0.0), vec3(1.0));

	vec3 x2 = p * p;
	vec3 x4 = x2 * x2;
	p = 15.5 * x4 * x2 - 40.14 * x4 * p + 31.96 * x4 - 6.868 * x2 * p + 0.4298 * x2 + 0.1191 * p - 0.00232;

	if (agx_punchy_look) {
		const vec3 lw = vec3(0.2626983, 0.6780088, 0.0592929);
		float luma = dot(p, lw);
		p = safe_pow_v3(max(p, vec3(0.0)), vec3(1.35));
		p = vec3(luma) + 1.4 * (p - vec3(luma));
	}

	p = agx_outset_mat * p;
	p = safe_pow_v3(max(p, vec3(0.0)), vec3(2.2));
	p = rec2020_to_srgb * p;
	return clamp(p, vec3(0.0), vec3(1.0));
}

vec3 op_pbr_neutral(vec3 pixel) {
	const float start_comp = 0.76;
	const float desat = 0.15;
	float x = min(pixel.r, min(pixel.g, pixel.b));
	float offset = x < 0.08 ? x - 6.25 * x * x : 0.04;
	pixel -= offset;
	float peak = max(pixel.r, max(pixel.g, pixel.b));
	if (peak < start_comp) {
		return max(pixel, vec3(0.0));
	}
	float d = 1.0 - start_comp;
	float new_peak = 1.0 - d * d / (peak + d - start_comp);
	pixel *= new_peak / max(peak, FLOAT_EPSILON);
	float g = 1.0 - 1.0 / (desat * (peak - new_peak) + 1.0);
	return mix(pixel, new_peak * normalize(max(pixel, vec3(1e-5))), g);
}

vec3 op_schlick(vec3 pixel) {
	float p = max(white_level, 0.0001);
	return pixel / (vec3(p) + pixel);
}

vec3 op_drago(vec3 pixel) {
	const float bias = 0.85;
	float ldmax = max(white_level, 0.0001);
	float lw = calc_luminance(pixel);
	if (lw <= 0.0) {
		return pixel;
	}
	float log_lw = log10_f(lw + 1.0);
	float log_ldmax = max(log10_f(ldmax + 1.0), FLOAT_EPSILON);
	float log_bias = log10_f(bias) / log10_f(0.5);
	float ld = (log_lw / log_ldmax) * safe_pow_f(max(log_lw / log_ldmax, 0.0), log_bias);
	return pixel * (ld / max(lw, FLOAT_EPSILON));
}

vec3 op_tumblin_rushmeier(vec3 pixel) {
	float ldmax = max(white_level, 0.0001) * 100.0;
	const float lwa = 100.0;
	float lw = calc_luminance(pixel);
	float log_lw = log10_f(max(lw, 1e-10));
	float log_ldmax = log10_f(ldmax);
	float m = (log_ldmax - log_lw) / (log_ldmax + 1.0);
	float ld = lw * safe_pow_f(ldmax / (lwa + 1.0), m);
	return pixel * (ld / max(lw, 1e-10));
}

vec3 op_ward(vec3 pixel) {
	float ldmax = max(white_level, 0.0001) * 100.0;
	float lwa = calc_luminance(pixel);
	float sf = pow((1.219 + pow(ldmax * 0.5, 0.4)) / (1.219 + pow(max(lwa, 1e-10), 0.4)), 2.5);
	return pixel * sf / ldmax;
}

vec3 op_naka_rushton(vec3 pixel) {
	float sigma = max(white_level, 0.0001) * 0.18;
	return pixel / (pixel + vec3(sigma));
}

vec3 op_weber_fechner(vec3 pixel) {
	return clamp(0.5 * log10_v3(max(pixel / 0.01, vec3(1.0))), vec3(0.0), vec3(1.0));
}

vec3 op_michaelis_menten(vec3 pixel) {
	float km = max(white_level, 0.0001) * 0.25;
	return pixel / (vec3(km) + pixel);
}

vec3 op_cryengine(vec3 pixel) {
	const float c_a = 0.15;
	const float c_b = 0.50;
	const float c_c = 0.10;
	const float c_d = 0.20;
	const float c_e = 0.02;
	const float c_f = 0.30;
	const float c_w = 11.2;
	vec3 curr = ((pixel * (c_a * pixel + c_c * c_b) + c_d * c_e) / (pixel * (c_a * pixel + c_b) + c_d * c_f)) - c_e / c_f;
	float white_s = ((c_w * (c_a * c_w + c_c * c_b) + c_d * c_e) / (c_w * (c_a * c_w + c_b) + c_d * c_f)) - c_e / c_f;
	return curr / white_s;
}

vec3 op_frostbite(vec3 pixel) {
	vec3 res = (pixel * (2.51 * pixel + 0.03)) / (pixel * (2.43 * pixel + 0.59) + 0.14);
	return safe_pow_v3(clamp(res, vec3(0.0), vec3(1.0)), vec3(0.9));
}

vec3 op_call_of_duty(vec3 pixel) {
	vec3 res = clamp((pixel * (2.51 * pixel + 0.03)) / (pixel * (2.43 * pixel + 0.59) + 0.14), vec3(0.0), vec3(1.0));
	return safe_pow_v3(res, vec3(1.1));
}

vec3 op_bleach_bypass(vec3 pixel) {
	float amount = white_level * 0.5;
	vec3 ov;
	ov.r = pixel.r < 0.5 ? 2.0 * pixel.r * (1.0 - pixel.r) : 1.0 - 2.0 * (1.0 - pixel.r) * pixel.r;
	ov.g = pixel.g < 0.5 ? 2.0 * pixel.g * (1.0 - pixel.g) : 1.0 - 2.0 * (1.0 - pixel.g) * pixel.g;
	ov.b = pixel.b < 0.5 ? 2.0 * pixel.b * (1.0 - pixel.b) : 1.0 - 2.0 * (1.0 - pixel.b) * pixel.b;
	float luma = calc_luminance(pixel);
	return clamp(mix(pixel, ov * vec3(luma), amount), vec3(0.0), vec3(1.0));
}

vec3 op_cross_process(vec3 pixel) {
	float luma = calc_luminance(pixel);
	vec3 res = pixel;
	res.r *= mix(0.9, 1.0, luma);
	res.b *= mix(1.2, 1.0, luma);
	res.r *= mix(1.0, 1.1, luma);
	res.g *= mix(1.0, 1.05, luma);
	return safe_pow_v3(clamp(res, vec3(0.0), vec3(1.0)), vec3(0.85));
}

vec3 op_vintage_film(vec3 pixel) {
	vec3 res = pixel + vec3(0.05);
	res.r *= 1.1;
	res.b *= 0.9;
	float luma = calc_luminance(res);
	res = mix(vec3(luma), res, 0.85);
	res = mix(res, res * 0.9 + vec3(0.1), 0.2);
	return clamp(res, vec3(0.0), vec3(1.0));
}

vec3 op_technicolor(vec3 pixel) {
	float luma = calc_luminance(pixel);
	vec3 res = mix(vec3(luma), pixel, 1.3);
	res.r = mix(res.r, res.r * 1.05, 0.5);
	res.b = mix(res.b, res.b * 0.95, 0.5);
	return safe_pow_v3(clamp(res, vec3(0.0), vec3(1.0)), vec3(0.95));
}

vec3 op_sepia(vec3 pixel) {
	float luma = calc_luminance(pixel);
	return clamp(vec3(luma) * vec3(1.2, 1.0, 0.8), vec3(0.0), vec3(1.0));
}

vec3 op_reinhard_extended(vec3 pixel) {
	float L = calc_luminance(pixel);
	float L_toe = L + toe_strength * 0.1;
	float white = max(white_level, 0.0001);
	float ld = L_toe * (1.0 + L_toe / (white * white)) / (1.0 + L_toe);
	if (shoulder_strength > 0.001 && ld > 1.0 - shoulder_strength) {
		float t = (ld - (1.0 - shoulder_strength)) / shoulder_strength;
		ld = (1.0 - shoulder_strength) + shoulder_strength * (1.0 - exp(-t));
	}
	return pixel * (ld / max(L, 1e-10));
}

vec3 op_aces_extended(vec3 pixel) {
	vec3 res = clamp((pixel * (2.51 * pixel + 0.03)) / (pixel * (2.43 * pixel + 0.59) + 0.14), vec3(0.0), vec3(1.0));
	res = safe_pow_v3(res, vec3(1.0 + contrast * 0.5));
	float luma = calc_luminance(res);
	return mix(vec3(luma), res, saturation);
}

vec3 op_custom_scurve(vec3 pixel) {
	vec3 x = clamp((pixel - black_point) / max(white_point - black_point, 1e-5), vec3(0.0), vec3(1.0));
	vec3 toe_region = x;
	if (toe_strength > 0.001) {
		vec3 toe_blend = smoothstep(vec3(0.0), vec3(toe_strength), x);
		toe_region = mix(sqrt(max(x, vec3(0.0))), x, toe_blend);
	}
	vec3 res = toe_region;
	if (shoulder_strength > 0.001) {
		vec3 sh_blend = smoothstep(vec3(1.0 - shoulder_strength), vec3(1.0), toe_region);
		vec3 compressed = vec3(1.0) - exp(-toe_region * 2.0);
		res = mix(toe_region, compressed, sh_blend);
	}
	return res;
}

vec3 apply_operator(int op, vec3 p) {
	if (op == 0) return p;
	if (op == 1) return op_logarithmic(p);
	if (op == 2) return op_exponential(p);
	if (op == 3) return op_simple_reinhard(p);
	if (op == 4) return op_luma_reinhard(p);
	if (op == 5) return op_luma_inverted_reinhard(p);
	if (op == 6) return op_white_luma_reinhard(p);
	if (op == 7) return op_hejl2015(p);
	if (op == 8) return op_filmic(p);
	if (op == 9) return op_filmic_aldridge(p);
	if (op == 10) return op_aces(p);
	if (op == 11) return op_aces_oscars(p);
	if (op == 12) return op_aces_hill(p);
	if (op == 13) return op_aces_narkowicz(p);
	if (op == 14) return op_aces_13_rgc(p);
	if (op == 15) return op_aces_odt(p);
	if (op == 16) return op_ue5_aces(p);
	if (op == 17) return op_lottes(p);
	if (op == 18) return op_uchimura(p);
	if (op == 19) return op_unreal3(p);
	if (op == 20) return op_uncharted2(p);
	if (op == 21) return op_watch_dogs(p);
	if (op == 22) return op_piecewise(p);
	if (op == 23) return op_rom_bin_da_house(p);
	if (op == 24) return op_oklab(p);
	if (op == 25) return op_clamping(p);
	if (op == 26) return op_max3(p);
	if (op == 27) return op_max3_inverted(p);
	if (op == 28) return op_pbr_neutral(p);
	if (op == 29) return op_schlick(p);
	if (op == 30) return op_drago(p);
	if (op == 31) return op_agx(p);
	if (op == 32) return op_tumblin_rushmeier(p);
	if (op == 33) return op_ward(p);
	if (op == 34) return op_naka_rushton(p);
	if (op == 35) return op_weber_fechner(p);
	if (op == 36) return op_michaelis_menten(p);
	if (op == 37) return op_cryengine(p);
	if (op == 38) return op_frostbite(p);
	if (op == 39) return op_call_of_duty(p);
	if (op == 40) return op_bleach_bypass(p);
	if (op == 41) return op_cross_process(p);
	if (op == 42) return op_vintage_film(p);
	if (op == 43) return op_technicolor(p);
	if (op == 44) return op_sepia(p);
	if (op == 45) return op_reinhard_extended(p);
	if (op == 46) return op_aces_extended(p);
	if (op == 47) return op_custom_scurve(p);
	return p;
}

vec3 pre_operator(vec3 pixel) {
	if (input_is_srgb) {
		pixel = srgb_to_linear(pixel);
	}
	pixel = exposure_and_color_filter(pixel);
	pixel = white_balance(pixel);
	pixel = channel_mixer(pixel);
	pixel = saturation_and_vibrance(pixel);
	return log_contrast(pixel);
}

vec3 post_operator(vec3 pixel) {
	pixel = lift_gamma_gain(pixel);
	pixel = tone_curve(pixel);
	pixel = split_toning(pixel);
	pixel = selective_color(pixel);
	pixel = advanced_vibrance_fn(pixel);
	pixel = color_adjust(pixel, 1.0, brightness, hue, gamma, 1.0);
	if (input_is_srgb) {
		pixel = linear_to_srgb(pixel);
	}
	return clamp(pixel, vec3(0.0), vec3(1.0));
}

void fragment() {
	vec4 color = texture(screen_texture, SCREEN_UV);
	vec3 pixel = pre_operator(color.rgb);
	pixel = clamp(apply_operator(tonemapper_operator, pixel), vec3(0.0), vec3(1.0));
	pixel = post_operator(pixel);
	COLOR = vec4(mix(color.rgb, pixel, intensity), color.a);
}
