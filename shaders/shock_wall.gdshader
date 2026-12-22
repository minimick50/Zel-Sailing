shader_type spatial;
// The Squall King's shockwave: a rolling wall of torn turf with spray flying off the top.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float radius = 1.0;
uniform float fade = 0.0;
uniform vec3 turf : source_color = vec3(0.20, 0.17, 0.25);
uniform vec3 clod : source_color = vec3(0.33, 0.29, 0.37);
uniform vec3 spray : source_color = vec3(0.72, 0.92, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float s = UV.x * 6.2832 * radius;
	float h = UV.y;
	float roll = TIME * 5.0;
	float top = 0.52 + 0.26 * vnoise(vec2(s * 1.3, roll * 0.5)) + 0.30 * vnoise(vec2(s * 4.1, roll)) - fade * 0.9;
	if (h > top) {
		// Drops thrown clear of the crest.
		vec2 c = vec2(s * 2.6, h * 4.5 - roll * 1.3);
		vec2 id = floor(c);
		float d = length(fract(c) - 0.5 - (vec2(hash(id), hash(id + 5.0)) - 0.5) * 0.4);
		if (hash(id + 9.0) < 0.62 || d > 0.20 * (1.6 - h) || fade > 0.4) {
			discard;
		}
		ALBEDO = spray;
	} else {
		float earth = 0.44 + 0.30 * (vnoise(vec2(s * 2.2, roll * 0.7 + 7.0)) - 0.5) * 2.0;
		vec3 col = mix(turf, clod, step(0.52, vnoise(vec2(s * 3.4, h * 5.0 - roll))));
		col = mix(col, turf * 0.6, 1.0 - smoothstep(0.0, 0.16, h));
		if (h > earth) {
			float lace = vnoise(vec2(s * 5.0, h * 6.0 - roll * 1.4));
			if (lace < 0.26) {
				discard;
			}
			col = mix(spray * vec3(0.62, 0.74, 0.86), spray, step(0.48, lace));
		}
		if (h > top - 0.07) {
			col = vec3(0.96, 1.0, 1.0);
		}
		ALBEDO = col;
	}
}
