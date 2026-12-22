shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// The turning underside of a waterspout's cloud: dark bands wound in to the middle,
// where it sags down to meet the column. Drawn on a flat disc of radius 1.35.
uniform float t = 0.0;
uniform float show = 1.0;
uniform float flash = 0.0;
uniform vec2 flash_at = vec2(0.0);
uniform vec4 dark : source_color = vec4(0.075, 0.095, 0.14, 1.0);
uniform vec4 pale : source_color = vec4(0.30, 0.36, 0.45, 1.0);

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
	at = VERTEX.xz / 1.35;
	float r = length(at);
	float a = atan(at.y, at.x);
	VERTEX.y += -5.0 * pow(max(1.0 - r, 0.0), 2.6) + 2.4 * r * r + 0.7 * sin(a * 3.0 + r * 9.0 + t * 0.7) * r;
}

void fragment() {
	float r = length(at);
	float lr = log(r + 0.12);
	float a = atan(at.y, at.x) / TAU - t * 0.09;
	float n1 = ring_noise(vec2(a * 8.0 - lr * 5.0, lr * 4.0 + t * 0.12), 8.0);
	float n2 = ring_noise(vec2(a * 21.0 - lr * 13.0, lr * 9.0 + t * 0.25), 21.0);
	float n = n1 * 0.62 + n2 * 0.38;
	if (r > show * (0.70 + 0.42 * n1 + 0.10 * n2)) {
		discard;
	}
	float shade = n + 0.30 * r - 0.10;
	vec3 col = mix(dark.rgb, pale.rgb, 0.18);
	col = mix(col, mix(dark.rgb, pale.rgb, 0.42), step(0.46, shade));
	col = mix(col, mix(dark.rgb, pale.rgb, 0.70), step(0.62, shade));
	col = mix(col, dark.rgb * 0.7, step(n, 0.30));
	float near = 1.0 - smoothstep(0.1, 0.8, distance(at, flash_at));
	ALBEDO = col + vec3(0.60, 0.74, 1.0) * flash * (0.15 + near * (0.4 + step(0.5, n) * 0.5));
}
