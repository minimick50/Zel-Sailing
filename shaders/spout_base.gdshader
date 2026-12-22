shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// The patch of sea a waterspout tears up: arms of foam wound in toward its foot.
#include "res://shaders/wave.gdshaderinc"

uniform float t = 0.0;
uniform float clock = 0.0;
uniform float radius = 10.0;
uniform float grow = 1.0;
uniform vec4 crest : source_color = vec4(0.16, 0.45, 0.52, 1.0);
uniform vec4 foam : source_color = vec4(0.86, 0.94, 0.97, 1.0);

varying vec2 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ring_noise(vec2 x, float per) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, per);
	float b = mod(i.x + 1.0, per);
	return mix(mix(hash(vec2(a, i.y)), hash(vec2(b, i.y)), f.x), mix(hash(vec2(a, i.y + 1.0)), hash(vec2(b, i.y + 1.0)), f.x), f.y);
}

void vertex() {
	at = VERTEX.xz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// The sea humps up toward the column.
	w.y = wave_h(w.xz, t) + 0.10 + 0.9 * grow * pow(max(1.0 - length(at) / 0.55, 0.0), 2.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	float r = length(at) / 1.35;
	float turn = atan(at.y, at.x) / TAU;
	float lr = log(r + 0.05);
	float a = turn - clock * 0.42;
	float n = ring_noise(vec2(a * 12.0, lr * 6.0 + clock * 1.4), 12.0);
	float f = ring_noise(vec2(a * 34.0, lr * 15.0 + clock * 3.0), 34.0);
	float arm = abs(fract(a * 5.0 - lr * 1.3 + (n - 0.5) * 0.2) - 0.5) * 2.0;
	float lace = ring_noise(vec2(a * 70.0 + lr * 10.0, lr * 36.0 + clock * 3.6), 70.0) * 0.6 + ring_noise(vec2(a * 160.0, lr * 70.0 + clock * 5.0), 160.0) * 0.4;
	float edge = grow * (1.0 - r);
	float d = arm + (f - 0.5) * 0.4 + (n - 0.5) * 0.4 + (lace - 0.5) * 0.9;
	if (d > edge * 0.95 || r > grow) {
		discard;
	}
	vec3 col = mix(crest.rgb, foam.rgb, step(d, edge * 0.75) * 0.7 + 0.3);
	ALBEDO = mix(col, foam.rgb * 0.85, step(0.58, lace) * 0.6);
}
