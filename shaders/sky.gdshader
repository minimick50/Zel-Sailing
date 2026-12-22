shader_type sky;

#include "res://shaders/skyglow.gdshaderinc"

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 top : source_color = vec4(0.13, 0.42, 0.86, 1.0);
uniform vec4 mid : source_color = vec4(0.4, 0.66, 0.93, 1.0);
uniform vec4 hor : source_color = vec4(0.72, 0.86, 0.95, 1.0);
uniform vec3 sun_v = vec3(0.4, 0.7, 0.3);
uniform vec3 moon_v = vec3(-0.4, -0.7, 0.3);
uniform vec4 sun_tint : source_color = vec4(1.0, 0.95, 0.78, 1.0);
// 1 when the sun sits on the horizon, 0 when it is well up.
uniform float low_sun = 0.0;
// 0 new, 0.5 full.
uniform float phase = 0.45;
uniform float night = 0.0;
// 0 clear, 1 a lid of storm cloud.
uniform float cover = 0.0;
uniform vec4 cover_col : source_color = vec4(0.36, 0.4, 0.47, 1.0);
uniform vec4 wisp_col : source_color = vec4(1.0);
uniform float wisp_a = 0.5;
uniform vec2 drift = vec2(0.0);
uniform float turn = 0.0;
uniform float flash = 0.0;

vec2 on_disc(vec3 d, vec3 c) {
	vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), c));
	return vec2(dot(d, r), dot(d, cross(c, r))) / max(dot(d, c), 0.001);
}

vec3 paint_sun(vec3 col, vec3 d, float clear_) {
	float c = dot(d, sun_v);
	if (c < 0.8 || sun_v.y < -0.2) {
		return col;
	}
	vec2 p = on_disc(d, sun_v);
	float l = length(p);
	float a = atan(p.y, p.x);
	float r = 0.042 * mix(1.0, 1.5, low_sun);
	float up = smoothstep(-0.004, 0.006, d.y);
	vec3 rim = mix(sun_tint.rgb, vec3(1.0, 0.36, 0.1), low_sun * 0.7);
	// Air glowing round it.
	col = mix(col, sun_tint.rgb, exp(-l * mix(9.0, 5.5, low_sun)) * mix(0.42, 0.6, low_sun) * clear_);
	float e = r * (1.0 + 0.011 * sin(a * 5.0 + turn * 3.0) + 0.008 * sin(a * 11.0 - turn * 5.0));
	// Tapered rays, long and short by turns.
	float n = 14.0;
	float s = a / 6.28318 * n + turn * 2.0;
	float k = mod(floor(s), 2.0);
	float side = abs(fract(s) - 0.5) / n * 6.28318 * l;
	float from = e * 1.75;
	float reach = (l - from) / (e * mix(0.55, 1.3, k));
	float ray = (1.0 - smoothstep(-0.0008, 0.0008, side - e * 0.085 * (1.0 - reach))) * step(0.0, reach) * step(reach, 1.0);
	col = mix(col, sun_tint.rgb, ray * 0.5 * (1.0 - reach * 0.7) * up * clear_ * (1.0 - low_sun * 0.6));
	// A pale ring, then the disc.
	float ring = 1.0 - smoothstep(-0.001, 0.001, abs(l - e * 1.38) - e * 0.09);
	col = mix(col, sun_tint.rgb, ring * 0.42 * up * clear_);
	float disc = 1.0 - smoothstep(-0.001, 0.001, l - e);
	float inner = 1.0 - smoothstep(-0.0015, 0.0015, length(p - vec2(-0.12, 0.14) * e) - e * 0.8);
	vec3 face = mix(rim, mix(sun_tint.rgb, vec3(1.0, 0.99, 0.93), 0.75 - low_sun * 0.45), 0.35 + inner * 0.65);
	return mix(col, face * 1.08, disc * up * clear_);
}

vec3 paint_moon(vec3 col, vec3 d, float clear_) {
	float c = dot(d, moon_v);
	if (c < 0.86 || night < 0.01) {
		return col;
	}
	vec2 p = on_disc(d, moon_v) / 0.056;
	float l = length(p);
	float up = smoothstep(-0.004, 0.02, d.y) * clear_ * night;
	float full = 0.5 - 0.5 * cos(phase * 6.28318);
	col += vec3(0.30, 0.42, 0.70) * (exp(-l * 0.55) * 0.55 + exp(-l * 0.16) * 0.10) * up * (0.35 + 0.65 * full);
	float disc = 1.0 - smoothstep(-0.02, 0.02, l - 1.0);
	if (disc <= 0.0) {
		return col;
	}
	// The day's edge crosses the face as the nights go by.
	float w = sqrt(max(1.0 - p.y * p.y, 0.0));
	float edge = w * cos(phase * 6.28318);
	float lit = phase < 0.5 ? p.x - edge : -p.x - edge;
	lit = smoothstep(-0.03, 0.05, lit + 0.04 * sin(p.y * 11.0));
	vec3 face = vec3(1.0, 0.97, 0.86);
	float m = 1.0 - smoothstep(0.30, 0.33, length((p - vec2(-0.32, 0.30)) * vec2(1.0, 1.15)));
	m = max(m, 1.0 - smoothstep(0.20, 0.23, length(p - vec2(0.30, 0.46))));
	m = max(m, 1.0 - smoothstep(0.25, 0.28, length((p - vec2(0.22, -0.28)) * vec2(0.85, 1.1))));
	m = max(m, 1.0 - smoothstep(0.12, 0.15, length(p - vec2(-0.40, -0.36))));
	m = max(m, 1.0 - smoothstep(0.09, 0.12, length(p - vec2(-0.02, -0.70))));
	face = mix(face, vec3(0.80, 0.80, 0.80), m * 0.75);
	face *= 1.0 - smoothstep(0.80, 0.86, l) * 0.06;
	vec3 dark = col + vec3(0.035, 0.05, 0.09);
	return mix(col, mix(dark, face, lit), disc * up);
}

void sky() {
	vec3 d = EYEDIR;
	float y = max(d.y, 0.0);
	vec3 low = haze_col(d);
	vec3 col = mix(hor.rgb, mid.rgb, smoothstep(0.0, 0.26, y));
	col = mix(col, top.rgb, smoothstep(0.14, 0.8, y));
	if (AT_CUBEMAP_PASS) {
		COLOR = mix(low, col, smoothstep(0.0, 0.14, y));
	} else {
		float clear_ = 1.0 - cover;
		vec2 q = d.xz / (y + 0.16);
		if (night > 0.01) {
			// A faint river of stars across the sky.
			float b = dot(d, normalize(vec3(0.55, 0.42, -0.72)));
			float river = exp(-b * b * 16.0);
			float dust = texture(noise_tex, q * 0.13 + 0.3).g * 0.6 + texture(noise_tex, q * 0.41).g * 0.4;
			river *= smoothstep(0.25, 0.85, dust) * smoothstep(0.03, 0.3, y);
			col += mix(vec3(0.10, 0.11, 0.26), vec3(0.20, 0.26, 0.42), river) * river * 0.55 * night * clear_;
		}
		col = mix(low, col, smoothstep(0.0, 0.15, y));
		col = paint_sun(col, d, clear_);
		col = paint_moon(col, d, clear_);
		// High brushed cloud.
		float comb = texture(noise_tex, (q + drift) * vec2(0.055, 0.21)).g;
		float hair = texture(noise_tex, (q + drift * 1.4) * vec2(0.10, 0.30)).a;
		float where = texture(noise_tex, (q + drift) * 0.035 + 0.17).g;
		float wisp = smoothstep(0.62, 1.05, comb * 0.72 + hair * 0.30) * smoothstep(0.35, 0.75, where);
		wisp *= smoothstep(0.02, 0.16, y) * (1.0 - smoothstep(0.62, 0.95, y));
		col = mix(col, wisp_col.rgb, wisp * wisp_a * clear_);
		if (cover > 0.005) {
			// A low, heavy lid in three painted tones, torn along the edges.
			vec2 u = d.xz / (y + 0.30);
			float big = texture(noise_tex, (u + drift * 2.2) * 0.16).g;
			float mids = texture(noise_tex, (u + drift * 3.0) * 0.47 + 0.4).g;
			float lid = big * 0.68 + mids * 0.32 + (texture(noise_tex, (u + drift * 3.4) * 1.3).r - 0.5) * 0.08;
			float tone = smoothstep(0.36, 0.42, lid) * 0.5 + smoothstep(0.58, 0.63, lid) * 0.5;
			vec3 lidc = mix(cover_col.rgb * 0.62, cover_col.rgb * 1.22, tone);
			lidc = mix(low, lidc, smoothstep(0.0, 0.24, y));
			lidc += vec3(0.55, 0.62, 0.8) * flash * (0.35 + tone * 0.65);
			float have = smoothstep(1.0 - cover * 1.25, 1.18 - cover * 1.18, lid * 0.5 + 0.5 * cover);
			col = mix(col, lidc, have);
		}
		// Break up banding in the dark gradients.
		float g = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
		COLOR = max(col + g * (0.003 + 0.004 * max(col.r, max(col.g, col.b))), vec3(0.0));
	}
}
