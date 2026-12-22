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
	float bend = (texture(noise_tex, off * 0.16 + floor(t * 9.0) * 0.137).r - 0.5) * 2.6;
	float th = abs(fract((a + bend * (1.1 - r * 0.6)) * 9.0 / 6.28318) - 0.5) * r;
	float arcs = (1.0 - smoothstep(0.012, 0.05, th)) * smoothstep(0.10, 0.25, r) * (1.0 - smoothstep(0.88, 0.98, r));
	arcs *= step(0.35, fract(floor((a + bend) * 9.0 / 6.28318) * 0.618 + floor(t * 9.0) * 0.37));
	float rim = 1.0 - smoothstep(0.02, 0.05, abs(r - 0.94));
	float shut = 1.0 - smoothstep(0.015, 0.05, abs(r - 0.94 * (1.0 - k)));
	float beat = 0.6 + 0.4 * sin(t * (12.0 + k * 26.0));
	float core = exp(-r * r * 7.0) * k;
	float foam = smoothstep(0.62, 0.8, texture(noise_tex, off * 0.55 + vec2(0.0, t * 0.02)).b) * smoothstep(1.0, 0.5, r) * k;
	vec3 blue = vec3(0.40, 0.72, 1.0);
	ALBEDO = mix(mix(vec3(0.05, 0.22, 0.36), blue, core * 0.7), vec3(0.95, 0.98, 1.0), clamp(arcs + shut * 0.9 + rim * 0.6 + foam * 0.5, 0.0, 1.0));
	float glow = (arcs * (0.5 + k * 0.5) + rim * 0.75 * beat + shut * 0.8 + core * 0.8);
	ALPHA = clamp(glow + 0.42 * (1.0 - smoothstep(0.8, 1.0, r)) * (0.5 + k * 0.5) + foam * 0.4, 0.0, 1.0) * (1.0 - smoothstep(0.98, 1.0, r));
}
