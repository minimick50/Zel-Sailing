shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// Green light lying on the water round the Phantom Ship, broken up by the swell.
#include "res://shaders/wave.gdshaderinc"

uniform float t = 0.0;
uniform float power = 1.0;
uniform vec4 tint : source_color = vec4(0.12, 0.80, 0.48, 1.0);

varying vec2 at;
varying vec3 wpos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = VERTEX.xz / 1.35;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w.y = wave_h(w.xz, t) + 0.05;
	wpos = w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	float r = length(at);
	float n = vnoise(wpos.xz * vec2(0.55, 0.9) + vec2(t * 0.35, -t * 0.22)) * 0.6 + vnoise(wpos.xz * vec2(1.7, 2.4) - vec2(t * 0.5, 0.0)) * 0.4;
	float g = max(1.0 - r, 0.0);
	float steps_ = 0.10 * g + 0.17 * step(0.62, g + (n - 0.5) * 0.7) + 0.13 * step(0.36, g + (n - 0.5) * 0.7) + 0.35 * step(0.78, n) * g;
	ALBEDO = tint.rgb * steps_ * power;
}
