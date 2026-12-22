shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// The funnel itself: a fine polar mesh that fills the hole the wide sea leaves,
// painted in flat steps from sea colour down to a black throat.
#include "res://shaders/wave.gdshaderinc"

uniform float t = 0.0;
uniform float spin = 0.0;
uniform vec2 centre = vec2(0.0);
uniform float radius = 18.0;
uniform vec4 deep : source_color = vec4(0.03, 0.18, 0.28, 1.0);
uniform vec4 crest : source_color = vec4(0.09, 0.42, 0.46, 1.0);
uniform vec4 foam : source_color = vec4(0.9, 0.93, 0.9, 1.0);
uniform vec4 sky : source_color = vec4(0.75, 0.82, 0.86, 1.0);
uniform vec3 sun_dir = vec3(0.4, 0.7, 0.3);

varying vec3 wpos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Noise that joins up after `per` cells across, so it can wrap round the funnel.
float ring_noise(vec2 x, float per) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, per);
	float b = mod(i.x + 1.0, per);
	return mix(mix(hash(vec2(a, i.y)), hash(vec2(b, i.y)), f.x), mix(hash(vec2(a, i.y + 1.0)), hash(vec2(b, i.y + 1.0)), f.x), f.y);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float far = distance(w.xz, CAMERA_POSITION_WORLD.xz);
	w.y = wave_h(w.xz, t) + 0.04 + far * 0.0015;
	wpos = w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	vec2 d = wpos.xz - centre;
	float r = length(d) / radius;
	float turn = atan(d.y, d.x) / TAU;
	float lr = log(r + 0.05);
	float dist = distance(CAMERA_POSITION_WORLD, wpos);
	float near = 1.0 - smoothstep(60.0, 190.0, dist);

	// Everything rides round with the arms and slides down the hole.
	float a = turn + spin / TAU * 0.25;
	float slide = spin * 0.55;
	float rag = ring_noise(vec2(a * 14.0, lr * 5.0 + slide), 14.0);
	float fine = ring_noise(vec2(a * 40.0 + 7.0, lr * 13.0 + slide * 2.0), 40.0);

	// Long scratches of foam dragged round the wall.
	float comb = ring_noise(vec2(a * 9.0 + lr * 1.0, lr * 26.0 + slide * 1.6), 9.0);
	float comb2 = ring_noise(vec2(a * 5.0 + 3.0, lr * 9.0 + slide * 1.2), 5.0);

	// Lace: small holes in the foam, stretched along the current.
	float lace = ring_noise(vec2(a * 64.0 + lr * 9.0, lr * 34.0 + slide * 2.2), 64.0) * 0.6 + ring_noise(vec2(a * 150.0 + 5.0, lr * 62.0 + slide * 2.6), 150.0) * 0.4;

	float arm = abs(fract(a * 4.0 + lr * 1.05 + (rag - 0.5) * 0.12) - 0.5) * 2.0;
	float wide = mix(0.15, 0.27, smoothstep(0.1, 0.8, r));
	float body = 1.0 - smoothstep(wide - 0.02, wide + 0.02, arm + (fine - 0.5) * 0.22 + (rag - 0.5) * 0.30 + (lace - 0.5) * 0.42);
	float frill = 1.0 - smoothstep(wide * 2.1, wide * 2.1 + 0.04, arm + (fine - 0.35) * 1.2);

	float lip = 1.0 - smoothstep(0.040, 0.046, abs(r - 0.93 - (rag - 0.5) * 0.07) + (fine - 0.5) * 0.05 + (lace - 0.5) * 0.10);
	float collar = 1.0 - smoothstep(0.022, 0.032, abs(r - 0.115 - (rag - 0.5) * 0.05) + (fine - 0.5) * 0.05);

	// Past the lip there are only streaks of foam being drawn in over the open sea.
	if (r > 0.93 + (rag - 0.5) * 0.10) {
		float reach = 1.0 - smoothstep(0.95, 1.32, r + (rag - 0.5) * 0.2);
		float shred = step(1.0 - reach * 0.55, 0.35 + comb * 0.45 + (1.0 - arm) * 0.35);
		if (max(lip, shred * step(0.02, reach)) < 0.5) {
			discard;
		}
	}

	float e = 0.5;
	vec3 n = normalize(vec3(wave_h(wpos.xz - vec2(e, 0.0), t) - wave_h(wpos.xz + vec2(e, 0.0), t), 2.0 * e,
		wave_h(wpos.xz - vec2(0.0, e), t) - wave_h(wpos.xz + vec2(0.0, e), t)));
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	float lit = dot(n, normalize(sun_dir)) - normalize(sun_dir).y;

	// Flat steps of colour with torn edges.
	float down = 1.0 - r + (comb2 - 0.5) * 0.20 + (comb - 0.5) * 0.10 - lit * 0.45;
	vec3 teal = mix(deep.rgb, crest.rgb, 1.25) + 0.02;
	vec3 col = mix(deep.rgb, crest.rgb, 0.45);
	col = mix(col, teal, step(0.10, down));
	col = mix(col, mix(deep.rgb, crest.rgb, 0.55), step(0.34, down));
	col = mix(col, deep.rgb * 0.85, step(0.53, down));
	col = mix(col, deep.rgb * 0.45, step(0.70, down));
	col = mix(col, deep.rgb * 0.12, step(0.84, down));
	col = mix(col, sky.rgb, pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0) * 0.4 * smoothstep(0.25, 0.8, r));

	float scratch = step(0.70, comb) * smoothstep(0.14, 0.3, r) * mix(0.35, 0.7, near);
	vec3 pale = mix(col, mix(teal, foam.rgb, 0.45), scratch);
	pale = mix(pale, mix(teal, foam.rgb, 0.35), frill * (1.0 - body) * 0.8 * smoothstep(0.06, 0.25, r));
	float white = max(max(body * smoothstep(0.05, 0.10, r), lip), collar);
	vec3 froth = foam.rgb * mix(0.55, 1.0, smoothstep(0.04, 0.55, r));
	froth = mix(froth, mix(teal, froth, 0.62), step(0.60, lace) * mix(0.5, 1.0, near));
	ALBEDO = mix(pale, froth, white);
}
