shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float thickness : hint_range(0.005, 0.2) = 0.04;
uniform int shape_mode = 0;
uniform float start_radius : hint_range(0.0, 1.0) = 0.12;
uniform float end_radius : hint_range(0.0, 1.0) = 0.92;
uniform vec4 outer_color : source_color = vec4(0.094, 0.839, 0.816, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.992, 0.961, 1.0);
uniform float alpha_mult : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	if (alpha_mult < 0.08) {
		discard;
	}

	vec2 p = (UV - vec2(0.5)) * 2.0;

	if (shape_mode == 3) {
		// 4-point concave anime parry star glint
		float star_d = pow(max(abs(p.x), 0.0001), 0.45) + pow(max(abs(p.y), 0.0001), 0.45);
		float grow = sin(clamp(progress * 1.35, 0.0, 1.0) * 1.5707963);
		float pinch = 1.0 - smoothstep(0.52, 1.0, progress) * 0.96;
		float star_r = mix(0.22, 0.98, grow) * pinch;
		if (star_d > star_r || star_r < 0.02) {
			discard;
		}
		vec3 star_col = (star_d < star_r * 0.68) ? core_color.rgb : outer_color.rgb;
		ALBEDO = star_col;
		ALPHA = 1.0;
	} else {
		float d = length(p);
		if (shape_mode == 1) {
			d = (abs(p.x) + abs(p.y)) * 0.70710678;
		} else if (shape_mode == 2) {
			vec2 pr = vec2(
				p.x * 0.70710678 - p.y * 0.70710678,
				p.x * 0.70710678 + p.y * 0.70710678
			);
			d = min((abs(p.x) + abs(p.y)) * 0.70710678, (abs(pr.x) + abs(pr.y)) * 0.70710678);
		}

		float r = mix(start_radius, end_radius, progress);
		float half_w = max(thickness * mix(1.0, 0.28, progress), 0.012);
		float ring_dist = abs(d - r);

		// 4 crisp corner ticks for diamond execution lock-on
		float tick_dist = 999.0;
		if (shape_mode == 1) {
			float tick_r = r * 1.41421356;
			float v_tick = max(abs(p.x), abs(abs(p.y) - tick_r) * 0.25);
			float h_tick = max(abs(p.y), abs(abs(p.x) - tick_r) * 0.25);
			tick_dist = min(v_tick, h_tick);
		}

		float dist_use = min(ring_dist, tick_dist);
		if (dist_use > half_w) {
			discard;
		}

		vec3 col = (dist_use < half_w * 0.48) ? core_color.rgb : outer_color.rgb;
		ALBEDO = col;
		ALPHA = 1.0;
	}
}
