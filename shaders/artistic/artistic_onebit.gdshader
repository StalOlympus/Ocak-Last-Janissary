shader_type canvas_item;

// Ported from Fronkon Games - Artistic: One Bit (URP) for Godot 4 GL Compatibility.
// Includes 3x3 edge-sharpening kernel, StepNoise dithering, all 23 ColorBlend modes, and 5 ColorModes.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest, repeat_disable;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float edges : hint_range(0.0, 10.0) = 0.5;
uniform float noise_strength : hint_range(0.0, 10.0) = 0.25;
uniform float noise_seed : hint_range(0.0, 5.0) = 1.7;
uniform bool invert_color = false;

// 0=Additive, 1=Burn, 2=Color, 3=Darken, 4=Darker, 5=Difference, 6=Divide, 7=Dodge,
// 8=HardMix, 9=Hue, 10=HardLight, 11=Lighten, 12=Lighter, 13=Multiply, 14=Overlay,
// 15=Screen, 16=Solid, 17=SoftLight, 18=PinLight, 19=Saturation, 20=Subtract, 21=VividLight, 22=Luminosity
uniform int blend_mode : hint_range(0, 22) = 13;

// 0=Solid, 1=Gradient, 2=Horizontal, 3=Vertical, 4=Circular
uniform int color_mode : hint_range(0, 4) = 0;

uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 color0 : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 color1 : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D gradient_tex : filter_nearest, repeat_disable;
uniform bool use_gradient_tex = false;
uniform float lum_range_min : hint_range(0.0, 1.0) = 0.0;
uniform float lum_range_max : hint_range(0.0, 1.0) = 1.0;
uniform float gradient_radius : hint_range(0.0, 10.0) = 2.0;
uniform float gradient_horizontal_offset : hint_range(0.0, 2.0) = 1.0;
uniform float gradient_vertical_offset : hint_range(0.0, 2.0) = 1.0;

uniform int red_count : hint_range(1, 255) = 255;
uniform int green_count : hint_range(1, 255) = 255;
uniform int blue_count : hint_range(1, 255) = 255;

uniform float brightness : hint_range(-1.0, 1.0) = 0.0;
uniform float contrast : hint_range(0.0, 10.0) = 1.0;
uniform float gamma : hint_range(0.1, 10.0) = 1.0;
uniform float hue : hint_range(0.0, 1.0) = 0.0;
uniform float saturation : hint_range(0.0, 2.0) = 1.0;

// Pixel-art alignment (locks kernel & StepNoise to the 480x270 virtual grid)
uniform bool use_virtual_resolution = true;
uniform vec2 virtual_resolution = vec2(480.0, 270.0);

float luminance601(vec3 pixel) {
	return dot(vec3(0.299, 0.587, 0.114), pixel);
}

float luminance709(vec3 pixel) {
	return dot(vec3(0.2126, 0.7152, 0.0722), pixel);
}

vec3 rgb2hsv(vec3 c) {
	const vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	const float eps = 1.0e-10;
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + eps)), d / (q.x + eps), q.x);
}

vec3 hsv2rgb(vec3 c) {
	const vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

vec2 step_noise(vec2 p, float size) {
	p += 10.0;
	float x = floor(p.x / size) * size;
	float y = floor(p.y / size) * size;

	x = fract(x * 0.1) + 1.0 + x * 0.0002;
	y = fract(y * 0.1) + 1.0 + y * 0.0003;

	float a = fract(1.0 / (0.000001 * x * y + 0.00001));
	a = fract(1.0 / (0.000001234 * a + 0.00001));

	float b = fract(1.0 / (0.000002 * (x * y + x) + 0.00001));
	b = fract(1.0 / (0.0000235 * b + 0.00001));
	return vec2(a, b);
}

float dither_mask(vec2 p) {
	p += (step_noise(p, 5.5) - 0.5) * 8.12235325;
	float f = fract(p.x * noise_seed + p.y / (noise_seed + 0.15555)) * noise_strength * 0.1;
	return (pow(max(abs(f), 1e-6), 150.0) + f) / 2.3;
}

float luminance_sample(float x, float y, vec2 uv, vec2 px_step) {
	vec3 pixel = texture(screen_texture, clamp(uv + vec2(x, y) * px_step, vec3(0.0).xy, vec2(1.0))).rgb;
	return luminance709(pixel);
}

// Per-channel helpers for all 23 ColorBlend modes
float burn_ch(float s, float d) {
	return s > 0.0001 ? clamp(1.0 - (1.0 - d) / s, 0.0, 1.0) : 0.0;
}

float divide_ch(float s, float d) {
	return d > 0.0001 ? s / d : s;
}

float dodge_ch(float s, float d) {
	return s < 0.9999 ? clamp(d / (1.0 - s), 0.0, 1.0) : s;
}

float hard_light_ch(float s, float d) {
	return s < 0.5 ? 2.0 * s * d : 1.0 - 2.0 * (1.0 - s) * (1.0 - d);
}

float overlay_ch(float s, float d) {
	return s > 0.5 ? 1.0 - 2.0 * (1.0 - s) * (1.0 - d) : 2.0 * s * d;
}

float pin_light_ch(float s, float d) {
	return (2.0 * s - 1.0 > d) ? (2.0 * s - 1.0) : (s < 0.5 * d ? 2.0 * s : d);
}

float vivid_light_ch(float s, float d) {
	if (s < 0.5) {
		return s > 0.0001 ? clamp(1.0 - (1.0 - d) / (2.0 * s), 0.0, 1.0) : s;
	}
	return s < 0.9999 ? clamp(d / (2.0 * (1.0 - s)), 0.0, 1.0) : s;
}

vec3 blend_luminosity(vec3 s, vec3 d) {
	float d_lum = luminance601(s);
	float s_lum = luminance601(d);
	vec3 c = d + vec3(s_lum - d_lum);
	float min_c = min(min(c.r, c.g), c.b);
	float max_c = max(max(c.r, c.g), c.b);
	if (min_c < 0.0) {
		return vec3(s_lum) + ((c - vec3(s_lum)) * s_lum) / max(s_lum - min_c, 1e-5);
	}
	if (max_c > 1.0) {
		return vec3(s_lum) + ((c - vec3(s_lum)) * (1.0 - s_lum)) / max(max_c - s_lum, 1e-5);
	}
	return c;
}

vec3 color_blend(int op, vec3 s, vec3 d) {
	if (op == 0) return s + d;
	if (op == 1) return vec3(burn_ch(s.r, d.r), burn_ch(s.g, d.g), burn_ch(s.b, d.b));
	if (op == 2) {
		vec3 hsv = rgb2hsv(s);
		hsv.z = rgb2hsv(d).z;
		return hsv2rgb(hsv);
	}
	if (op == 3) return min(s, d);
	if (op == 4) return luminance601(s) < luminance601(d) ? s : d;
	if (op == 5) return abs(d - s);
	if (op == 6) return vec3(divide_ch(s.r, d.r), divide_ch(s.g, d.g), divide_ch(s.b, d.b));
	if (op == 7) return vec3(dodge_ch(s.r, d.r), dodge_ch(s.g, d.g), dodge_ch(s.b, d.b));
	if (op == 8) return floor(s + d);
	if (op == 9) {
		vec3 hsv = rgb2hsv(d);
		hsv.x = rgb2hsv(s).x;
		return hsv2rgb(hsv);
	}
	if (op == 10) return vec3(hard_light_ch(s.r, d.r), hard_light_ch(s.g, d.g), hard_light_ch(s.b, d.b));
	if (op == 11) return max(s, d);
	if (op == 12) return luminance601(s) > luminance601(d) ? s : d;
	if (op == 13) return s * d;
	if (op == 14) return vec3(overlay_ch(s.r, d.r), overlay_ch(s.g, d.g), overlay_ch(s.b, d.b));
	if (op == 15) return s + d - s * d;
	if (op == 16) return d;
	if (op == 17) return (vec3(1.0) - s) * s * d + s * (vec3(1.0) - (vec3(1.0) - s) * (vec3(1.0) - d));
	if (op == 18) return vec3(pin_light_ch(s.r, d.r), pin_light_ch(s.g, d.g), pin_light_ch(s.b, d.b));
	if (op == 19) {
		vec3 hsv = rgb2hsv(d);
		hsv.y = rgb2hsv(s).y;
		return hsv2rgb(hsv);
	}
	if (op == 20) return s - d;
	if (op == 21) return vec3(vivid_light_ch(s.r, d.r), vivid_light_ch(s.g, d.g), vivid_light_ch(s.b, d.b));
	if (op == 22) return blend_luminosity(s, d);
	return d;
}

vec3 color_adjust(vec3 pixel) {
	pixel = max(vec3(0.0), (pixel - vec3(0.5)) * contrast + vec3(0.5) + vec3(brightness));
	if (abs(hue) > 0.0001) {
		vec3 hsv = rgb2hsv(pixel);
		hsv.x = fract(hsv.x + hue);
		pixel = hsv2rgb(hsv);
	}
	pixel = pow(max(pixel, vec3(1e-6)), vec3(1.0 / max(gamma, 0.001)));
	float luma = luminance709(pixel);
	pixel = vec3(luma) + saturation * (pixel - vec3(luma));
	return max(vec3(0.0), pixel);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec4 color = texture(screen_texture, uv);
	if (intensity <= 0.0001) {
		COLOR = color;
	} else {
		vec2 res = use_virtual_resolution ? max(virtual_resolution, vec2(1.0)) : (1.0 / max(SCREEN_PIXEL_SIZE, vec2(1e-5)));
		vec2 px_step = 1.0 / res;

		float f1 = luminance_sample(0.0, 0.0, uv, px_step);
		float f =
			luminance_sample(-1.0, -1.0, uv, px_step) * 0.0833333 +
			luminance_sample(-1.0,  0.0, uv, px_step) * 0.0833333 +
			luminance_sample(-1.0,  1.0, uv, px_step) * 0.0833333 +
			luminance_sample( 0.0, -1.0, uv, px_step) * 0.0833333 +
			f1 * 0.3333333 +
			luminance_sample( 0.0,  1.0, uv, px_step) * 0.0833333 +
			luminance_sample( 1.0, -1.0, uv, px_step) * 0.0833333 +
			luminance_sample( 1.0,  0.0, uv, px_step) * 0.0833333 +
			luminance_sample( 1.0,  1.0, uv, px_step) * 0.0833333;

		f = (f - f1) * (edges * 100.0);
		f = f1 - f;

		float mask_val = dither_mask(floor(uv * res));
		vec3 pixel = (f >= mask_val) ? vec3(1.0) : vec3(0.0);

		if (invert_color) {
			pixel = vec3(1.0) - pixel;
		}

		pixel = color_blend(blend_mode, color.rgb, pixel);

		if (color_mode == 0) {
			pixel *= tint_color.rgb;
		} else if (color_mode == 1) {
			float lum = clamp((luminance709(pixel) - lum_range_min) / max(lum_range_max - lum_range_min, 1e-5), 0.0, 1.0);
			if (use_gradient_tex) {
				pixel = texture(gradient_tex, vec2(lum, 0.5)).rgb;
			} else {
				pixel = mix(color0.rgb, color1.rgb, lum);
			}
		} else if (color_mode == 2) {
			pixel *= mix(color1.rgb, color0.rgb, clamp(uv.y + (gradient_horizontal_offset - 1.0), 0.0, 1.0));
		} else if (color_mode == 3) {
			pixel *= mix(color0.rgb, color1.rgb, clamp(uv.x + (gradient_vertical_offset - 1.0), 0.0, 1.0));
		} else if (color_mode == 4) {
			pixel *= mix(color0.rgb, color1.rgb, clamp(distance(vec2(0.5, 0.5), uv) * gradient_radius, 0.0, 1.0));
		}

		float rc = max(float(red_count), 1.0);
		float gc = max(float(green_count), 1.0);
		float bc = max(float(blue_count), 1.0);
		pixel.r = floor(rc * pixel.r + 0.5) / rc;
		pixel.g = floor(gc * pixel.g + 0.5) / gc;
		pixel.b = floor(bc * pixel.b + 0.5) / bc;

		pixel = color_adjust(pixel);
		COLOR = vec4(mix(color.rgb, clamp(pixel, vec3(0.0), vec3(1.0)), intensity), color.a);
	}
}
