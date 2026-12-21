shader_type canvas_item;

uniform float slowmo_weight : hint_range(0.0, 1.0) = 0.0;
uniform float impact_flash : hint_range(0.0, 1.0) = 0.0;
uniform float impact_cut : hint_range(0.0, 1.0) = 0.0;
uniform vec4 accent_color : source_color = vec4(0.094, 0.839, 0.816, 1.0);
uniform float letterbox_amount : hint_range(0.0, 0.2) = 0.0;
uniform float fx_time = 0.0;

uniform vec2 shockwave_center = vec2(0.5, 0.5);
uniform float shockwave_progress : hint_range(0.0, 1.0) = 0.0;
uniform float shockwave_strength : hint_range(0.0, 0.1) = 0.0;
uniform vec4 shockwave_color : source_color = vec4(0.094, 0.839, 0.816, 1.0);
uniform float bloom_intensity : hint_range(0.0, 1.5) = 0.0;

uniform vec2 slice_center = vec2(0.5, 0.5);
uniform float slice_angle = -0.24;
uniform float slice_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 slice_color : source_color = vec4(0.878, 0.118, 0.282, 1.0);

uniform vec2 subpixel_offset = vec2(0.0, 0.0);
uniform float pixel_color_steps : hint_range(8.0, 64.0) = 48.0;
uniform float pixel_grade_strength : hint_range(0.0, 1.0) = 0.0;

vec3 sample_bright(sampler2D tex, vec2 uv) {
	vec3 c = texture(tex, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
	float peak = max(c.r, max(c.g, c.b));
	float min_c = min(c.r, min(c.g, c.b));
	float w = smoothstep(0.86, 1.0, peak) * smoothstep(0.42, 0.82, min_c);
	return c * w;
}

vec3 sample_bloom(sampler2D tex, vec2 uv, vec2 px) {
	vec3 acc = vec3(0.0);
	acc += sample_bright(tex, uv + vec2(px.x * 1.15, 0.0)) * 0.16;
	acc += sample_bright(tex, uv - vec2(px.x * 1.15, 0.0)) * 0.16;
	acc += sample_bright(tex, uv + vec2(0.0, px.y * 1.15)) * 0.16;
	acc += sample_bright(tex, uv - vec2(0.0, px.y * 1.15)) * 0.16;
	acc += sample_bright(tex, uv + vec2(px.x * 2.0, px.y * 2.0)) * 0.09;
	acc += sample_bright(tex, uv + vec2(-px.x * 2.0, px.y * 2.0)) * 0.09;
	acc += sample_bright(tex, uv + vec2(px.x * 2.0, -px.y * 2.0)) * 0.09;
	acc += sample_bright(tex, uv - vec2(px.x * 2.0, px.y * 2.0)) * 0.09;
	return acc;
}

void fragment() {
	vec2 px = vec2(1.0 / 480.0, 1.0 / 270.0);
	float border_px = 1.0 / 270.0;

	if (letterbox_amount > 0.001 && (UV.y < letterbox_amount || UV.y > (1.0 - letterbox_amount))) {
		vec3 bar_col = vec3(0.031, 0.035, 0.078);
		bool near_edge = abs(UV.y - letterbox_amount) < border_px || abs(UV.y - (1.0 - letterbox_amount)) < border_px;
		if (near_edge && letterbox_amount > border_px) {
			bar_col = mix(bar_col, accent_color.rgb, clamp(max(slowmo_weight, impact_cut) * 0.95, 0.0, 1.0));
		}
		COLOR = vec4(bar_col, 1.0);
	} else {
		vec2 base_uv = clamp(UV + vec2(subpixel_offset.x * px.x, -subpixel_offset.y * px.y), vec2(0.0), vec2(1.0));
		vec2 aspect_diff = (UV - shockwave_center) * vec2(1.7777778, 1.0);
		float sw_dist = length(aspect_diff);
		vec2 sw_dir = sw_dist > 0.0001 ? normalize(UV - shockwave_center) : vec2(0.0);

		vec2 warp_uv = base_uv;
		float sw_crest = 0.0;
		if (shockwave_strength > 0.0005) {
			float ring_r = mix(0.04, 1.05, shockwave_progress);
			float band = mix(0.085, 0.042, shockwave_progress);
			float ring_mask = 1.0 - smoothstep(0.0, band, abs(sw_dist - ring_r));
			float wave = sin((sw_dist - ring_r) / max(band, 0.001) * 3.14159265) * ring_mask * shockwave_strength;
			warp_uv = clamp(base_uv - sw_dir * wave, vec2(0.0), vec2(1.0));
			sw_crest = pow(ring_mask, 2.2) * clamp(shockwave_strength / 0.032, 0.0, 1.25);
		}

		// Full-screen Katana ZERO screen-split slice
		float line_dist = 999.0;
		float line_w = 0.0;
		if (slice_strength > 0.005) {
			vec2 slice_diff = (UV - slice_center) * vec2(1.7777778, 1.0);
			vec2 cut_dir = vec2(cos(slice_angle), sin(slice_angle));
			vec2 cut_nrm = vec2(-cut_dir.y, cut_dir.x);
			float signed_perp = dot(slice_diff, cut_nrm);
			float side = signed_perp >= 0.0 ? 1.0 : -1.0;
			warp_uv = clamp(warp_uv - cut_dir * side * slice_strength * (5.0 / 480.0), vec2(0.0), vec2(1.0));
			line_dist = abs(signed_perp);
			line_w = mix(0.004, 0.022, slice_strength * slice_strength);
		}

		vec2 centered = UV - vec2(0.5);
		float radius = length(centered * vec2(1.7777778, 1.0));

		vec3 col = texture(TEXTURE, warp_uv).rgb;

		// Selective high-threshold bloom (incandescent white-hot cores only)
		vec3 bloom = sample_bloom(TEXTURE, warp_uv, px);
		float total_bloom = bloom_intensity + slowmo_weight * 0.18 + impact_flash * 0.30;
		col += bloom * total_bloom;

		if (sw_crest > 0.001) {
			col = mix(col, vec3(1.0, 0.992, 0.961), clamp(sw_crest * 0.30, 0.0, 0.45));
		}

		if (impact_cut > 0.5) {
			// Radial anime speed lines & screen-slice razor fed into ArtisticOneBitRect
			vec2 rad_origin = (slice_strength > 0.01) ? slice_center : shockwave_center;
			vec2 rad_vec = (UV - rad_origin) * vec2(1.7777778, 1.0);
			float rad_dist = length(rad_vec);
			float ang = atan(rad_vec.y, rad_vec.x);
			float speed_streak = sin(ang * 44.0) * 0.5 + 0.5;
			float speed_mask = smoothstep(0.42, 0.88, rad_dist) * step(0.84, speed_streak);
			if (speed_mask > 0.5) {
				col = mix(col, vec3(1.0, 0.992, 0.961), 0.9);
			}
			if (slice_strength > 0.005 && line_dist < line_w) {
				col = (line_dist < line_w * 0.48) ? vec3(1.0, 0.992, 0.961) : slice_color.rgb;
			}
			COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
		} else {
			if (slowmo_weight > 0.001 || impact_flash > 0.001) {
				float luma = dot(col, vec3(0.299, 0.587, 0.114));
				col = mix(col, vec3(luma), slowmo_weight * 0.20 * smoothstep(0.28, 0.88, radius));
				col = (col - 0.5) * (1.0 + slowmo_weight * 0.10) + 0.5;

				float vig = smoothstep(0.44, 1.05, radius) * slowmo_weight;
				vec3 vig_col = vec3(0.031, 0.035, 0.078);
				col = mix(col, vig_col, vig * 0.56);

				float rim_flash = smoothstep(0.68, 1.0, radius) * impact_flash;
				vec3 rim_col = vec3(1.0, 0.992, 0.961);
				col = mix(col, rim_col, clamp(rim_flash * 0.28, 0.0, 0.42));
			}

			if (slice_strength > 0.005 && line_dist < line_w) {
				col = (line_dist < line_w * 0.48) ? vec3(1.0, 0.992, 0.961) : slice_color.rgb;
			}

			if (pixel_grade_strength > 0.001) {
				vec3 q_col = floor(clamp(col, vec3(0.0), vec3(1.0)) * pixel_color_steps + 0.5) / pixel_color_steps;
				col = mix(col, q_col, pixel_grade_strength);
			}

			COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
		}
	}
}
