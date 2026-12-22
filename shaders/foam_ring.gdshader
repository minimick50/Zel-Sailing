shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/wave.gdshaderinc"

global uniform float sea_time;
// Foam colour under the present sky, and how much night there is.
global uniform vec4 sea_foam;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float inner = 0.55;
uniform float shore_seed = 0.0;
uniform float shore_jit = 0.0;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += wave_h(w.xz, sea_time) + 0.06;
}

void fragment() {
	// Lacy surf that washes in and out against the beach.
	float t = sea_time;
	vec2 uv = UV * 2.0 - 1.0;
	float a = atan(uv.y, uv.x);
	float wob = (sin(a * 3.0 + shore_seed) * 0.5 + sin(a * 7.0 + shore_seed * 2.3) * 0.3 + sin(a * 13.0 + shore_seed * 4.1) * 0.2) * shore_jit;
	float r = length(uv) - wob;
	vec2 q = uv * 1.9 + shore_seed;
	float swash = sin(t * 0.8 + a * 2.0 + shore_seed) * 0.018 + (texture(noise_tex, q * 0.35).r - 0.5) * 0.05;
	float from = smoothstep(inner - 0.04 + swash, inner + 0.01 + swash, r);
	float edge = from * (1.0 - smoothstep(inner + 0.01 + swash, inner + 0.15 + swash, r));
	float lace = texture(noise_tex, q + vec2(t * 0.008, -t * 0.006)).b * 0.7 + texture(noise_tex, q * 0.45 - t * 0.004).g * 0.3;
	float foam = smoothstep(1.0 - edge * 0.72, 1.07 - edge * 0.72, lace);
	float shallow = from * (1.0 - smoothstep(inner + 0.05, 0.85, r));
	ALBEDO = mix(sea_foam.rgb * vec3(0.32, 0.60, 0.56), sea_foam.rgb, clamp(foam * 1.4, 0.0, 1.0));
	ALPHA = clamp(foam * 0.85 + shallow * 0.16, 0.0, 0.88);
}
