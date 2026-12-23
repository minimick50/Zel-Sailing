shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// A window from the inside: whatever the sky and the sea are doing, and it moves when you do.
uniform vec4 high : source_color = vec4(0.3, 0.6, 0.9, 1.0);
uniform vec4 low : source_color = vec4(0.8, 0.9, 1.0, 1.0);
uniform vec4 sea : source_color = vec4(0.1, 0.35, 0.45, 1.0);
uniform vec4 land : source_color = vec4(0.3, 0.45, 0.35, 1.0);
uniform float night = 0.0;
uniform float rain = 0.0;
uniform float warm = 0.0;
// 0 the sea, 1 snow coming down, 2 a bog, 3 nothing but earth.
uniform int outlook = 0;
global uniform sampler2D noise_rg : filter_linear, repeat_enable;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float cloudy(vec2 p) {
	return textureLod(noise_rg, p / 256.0, 0.0).r * 0.65 + textureLod(noise_rg, p * 2.3 / 256.0, 0.0).r * 0.35;
}

void fragment() {
	vec3 dir = normalize(at - INV_VIEW_MATRIX[3].xyz);
	// It's a small window, and you're mostly looking down at it: tip what's out there up to meet you.
	float up = dir.y + 0.10 + (at.y - floor(at.y / 100.0) * 100.0 - 1.6) * 0.16;
	float round_ = atan(dir.x, dir.z);
	vec3 col;
	if (up > 0.0) {
		col = mix(low.rgb, high.rgb, smoothstep(0.0, 0.55, up));
		float c = smoothstep(0.52, 0.70, cloudy(vec2(round_ * 9.0 + TIME * 0.05, up * 26.0)));
		col = mix(col, mix(low.rgb, vec3(1.0), 0.55) * (1.0 - 0.75 * night), c * 0.6 * (1.0 - 0.7 * night));
		float hill = 0.035 + 0.055 * cloudy(vec2(round_ * 13.0 + 40.0, 3.0)) * smoothstep(0.45, 0.62, cloudy(vec2(round_ * 4.0 + 9.0, 60.0)));
		if (up < hill - 0.035) {
			col = mix(land.rgb, low.rgb, 0.35);
		}
		vec2 star = vec2(round_ * 60.0, up * 60.0);
		vec2 cell = floor(star);
		float r = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
		col += vec3(0.9, 0.95, 1.0) * step(0.93, r) * night * (1.0 - rain) * (1.0 - smoothstep(0.05, 0.22, length(fract(star) - 0.5)));
	} else {
		float glint = cloudy(vec2(round_ * 40.0, up * 180.0 + TIME * 0.7));
		col = mix(sea.rgb, low.rgb, 0.30 * smoothstep(-0.4, 0.0, up) + 0.25 * smoothstep(0.60, 0.72, glint));
	}
	if (outlook == 1) {
		vec2 f = vec2(round_ * 22.0 + sin(TIME * 0.6 + up * 9.0) * 0.4, up * 22.0 + TIME * 1.1);
		vec2 g = floor(f);
		float r = fract(sin(dot(g, vec2(41.3, 17.7))) * 9341.7);
		col = mix(col, vec3(0.94, 0.97, 1.0), step(0.55, r) * (1.0 - smoothstep(0.08, 0.20, length(fract(f) - vec2(0.3 + 0.4 * r, 0.5)))) * (1.0 - 0.4 * night));
	} else if (outlook == 2) {
		float glow = smoothstep(0.60, 0.85, cloudy(vec2(round_ * 11.0, up * 20.0 - TIME * 0.25)));
		col = mix(col * vec3(0.55, 0.75, 0.65), vec3(0.45, 0.90, 0.62), glow * 0.6);
	} else if (outlook == 3) {
		col = vec3(0.13, 0.09, 0.07) * (0.7 + 0.6 * cloudy(vec2(round_ * 30.0, up * 60.0)));
	}
	if (rain > 0.05) {
		vec2 f = vec2(UV.x * 16.0, UV.y * 7.0 - TIME * 1.6);
		float r = fract(sin(floor(f.x) * 91.7) * 4375.5);
		f.y += r * 7.0;
		float run = smoothstep(0.16, 0.0, abs(fract(f.x) - 0.5)) * smoothstep(0.35, 1.0, fract(f.y * (0.4 + 0.4 * r)));
		col = mix(col, low.rgb * 1.1, run * rain * 0.5);
	}
	// At night it's mostly the room you're standing in.
	vec2 e = min(UV, 1.0 - UV);
	col = mix(col, vec3(1.0, 0.66, 0.34), warm * 0.16 * (1.0 - smoothstep(0.0, 0.4, min(e.x, e.y))));
	ALBEDO = col;
}
