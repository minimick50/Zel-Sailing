shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// The green fire in the Phantom's hold: flat tongues climbing past each other.
uniform vec4 hot : source_color = vec4(0.88, 1.0, 0.82, 1.0);
uniform vec4 mid : source_color = vec4(0.28, 0.98, 0.58, 1.0);
uniform vec4 low : source_color = vec4(0.05, 0.48, 0.34, 1.0);
uniform float power = 1.0;

varying vec3 local;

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
	local = VERTEX;
}

void fragment() {
	vec2 q = vec2(local.z * 8.0 + local.x * 6.5, local.y * 5.5 - TIME * 1.9);
	float n = vnoise(q) * 0.6 + vnoise(q * vec2(2.3, 1.7) + 7.0 + vec2(0.0, -TIME)) * 0.4;
	n += 0.10 - local.y * 0.35 + 0.34 * smoothstep(0.7, 1.2, local.z);
	vec3 col = mix(low.rgb, mid.rgb, step(0.42, n));
	col = mix(col, hot.rgb, step(0.62, n));
	ALBEDO = col * power;
}
