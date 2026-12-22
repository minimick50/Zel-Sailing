shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, blend_mix;

// Rotten sailcloth: ragged ends, moth holes with burning green edges, and nearly
// nothing left of it at the bottom. UV.y runs from the yard (0) to the foot (1).
uniform vec4 cloth : source_color = vec4(0.15, 0.27, 0.25, 1.0);
uniform vec4 edge : source_color = vec4(0.30, 1.0, 0.62, 1.0);
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float seed = 0.0;
uniform float belly = 0.9;
uniform float ragged = 0.45;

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
	vec2 u = UV;
	float loose = u.y * u.y;
	float ph = TIME * 2.1 + seed * 3.0;
	float bulge = sin(u.x * PI) * sin(min(u.y * 1.15, 1.0) * PI * 0.62) * belly * (0.85 + 0.15 * sin(TIME * 0.8 + seed));
	float flap = (sin(u.x * 9.0 - ph * 1.4 + u.y * 5.0) * 0.16 + sin(u.x * 21.0 + ph * 2.3) * 0.07) * loose;
	VERTEX.z += -bulge + flap;
	VERTEX.y += loose * 0.10 * sin(u.x * 6.0 + ph);
	NORMAL = normalize(vec3(cos(u.x * PI) * belly * 1.6 + cos(u.x * 9.0 - ph * 1.4 + u.y * 5.0) * 0.7 * loose, -0.25, 1.0));
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 u = UV;
	// Long torn streamers at the foot, then holes, then a nibbled leech.
	float strip = vnoise(vec2(u.x * 7.0 + seed * 9.0, seed)) * 0.62 + vnoise(vec2(u.x * 22.0 + seed * 5.0, 3.0)) * 0.30 + vnoise(vec2(u.x * 60.0, u.y * 6.0)) * 0.08;
	float a = 1.0 - ragged * strip * 1.45 - u.y;
	float hole = vnoise(u * vec2(4.0, 3.2) + seed * 7.0) * 0.7 + vnoise(u * vec2(12.0, 9.0) + seed) * 0.3;
	float b = 0.735 - 0.16 * u.y - hole;
	float side = min(u.x, 1.0 - u.x) - 0.045 * vnoise(vec2(u.y * 17.0 + seed, 1.0)) - 0.02 * vnoise(vec2(u.y * 50.0, 2.0));
	float d = min(min(a, b * 0.9), side * 1.6);
	if (d < 0.0) {
		discard;
	}
	float seam = 1.0 - smoothstep(0.0, 0.030, abs(fract(u.x * 5.0) - 0.5));
	vec3 n = NORMAL;
	float ndv = abs(dot(n, VIEW));
	float fold = vnoise(vec2(u.x * 10.0 + seed, u.y * 1.6));
	vec3 col = cloth.rgb * (0.65 + 0.45 * step(0.5, fold) + 0.35 * step(0.55, ndv)) * (1.0 - seam * 0.35);
	// The rot glows where it is still eating.
	float burn = 1.0 - smoothstep(0.0, 0.020 + 0.018 * vnoise(u * 30.0 + TIME * 1.5), d);
	float haze = 1.0 - smoothstep(0.0, 0.11, d);
	col += edge.rgb * (burn * 1.05 + haze * 0.34);
	float thin = smoothstep(0.30, 0.95, u.y);
	col += edge.rgb * 0.13 * thin;
	ALBEDO = mix(col, flash.rgb, flash.a * 0.7);
	ALPHA = clamp(mix(0.96, 0.52, thin) + burn * 0.5, 0.0, 1.0);
}
