shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Where lightning is about to land: the sea humps up, sparks crawl inward
// and a bright ring draws tight. Lies on the swell.

#include "res://shaders/wave.gdshaderinc"

global uniform float sea_time;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
// 0 as it starts, 1 as the bolt lands.
uniform float k = 0.0;
uniform float reach = 4.6;

varying vec2 off;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	off = VERTEX.xz / reach;
	float r = length(off);
	float hump = pow(max(1.0 - r * r, 0.0), 2.0) * 1.5 * k * k;
	w.y = wave_h(w.xz, sea_time) + 0.14 + hump;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(w, 1.0));
}

void fragment() {
	float r = length(off);
	float a = atan(off.y, off.x);
	float t = sea_time;
	// Crooked threads running to the middle.
	float tick = floor(t * 10.0);
	float arcs = 0.0;
	for (int i = 0; i < 2; i++) {
		float n = 7.0 + float(i) * 4.0;
		float s = a / 6.28318 * n + float(i) * 0.4;
		float id = floor(s) * 0.618 + tick * 0.37 + float(i) * 0.21;
		float zig = (abs(fract(r * 3.1 + id * 3.7) - 0.5) - 0.25) * 1.5 + (abs(fract(r * 8.3 + id * 9.1) - 0.5) - 0.25) * 0.7;
		float th = abs(fract(s) - 0.5 + zig * 0.42) * r / n * 6.28318;
		float on = step(0.42, fract(id * 5.3));
		arcs = max(arcs, on * (1.0 - smoothstep(0.010, 0.034, th)) + on * 0.45 * exp(-th * 22.0));
	}
	arcs *= smoothstep(0.02, 0.12, r) * (1.0 - smoothstep(0.86, 0.96, r));
	float rim = 1.0 - smoothstep(0.025, 0.055, abs(r - 0.93));
	float shut = 1.0 - smoothstep(0.015, 0.05, abs(r - 0.94 * (1.0 - k)));
	float beat = 0.6 + 0.4 * sin(t * (12.0 + k * 26.0));
	float core = exp(-r * r * 5.0) * (0.35 + 0.65 * k);
	float foam = smoothstep(0.62, 0.8, texture(noise_tex, off * 0.55 + vec2(0.0, t * 0.02)).b) * smoothstep(1.0, 0.5, r) * k;
	vec3 blue = vec3(0.40, 0.72, 1.0);
	ALBEDO = mix(mix(vec3(0.10, 0.34, 0.56), blue, clamp(core + beat * 0.25, 0.0, 1.0)), vec3(0.95, 0.98, 1.0), clamp(arcs + shut * 0.9 + rim * 0.6 + foam * 0.5, 0.0, 1.0));
	float glow = (arcs * (0.5 + k * 0.5) + rim * 0.75 * beat + shut * 0.8 + core * 0.8);
	ALPHA = clamp(glow + 0.55 * (1.0 - smoothstep(0.8, 1.0, r)) * (0.6 + k * 0.4) + foam * 0.4, 0.0, 1.0) * (1.0 - smoothstep(0.98, 1.0, r));
}
