shader_type spatial;
// A ribbon of falling water: UV.y runs from the spring (0) to where it is only mist (1).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 body : source_color = vec3(0.56, 0.82, 0.94);
uniform vec3 foam : source_color = vec3(0.96, 0.99, 1.0);
uniform vec3 light = vec3(1.0);
uniform float len = 30.0;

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
	float y = UV.y * len;
	float x = abs(UV.x - 0.5) * 2.0;
	float run = y - TIME * mix(2.0, 9.0, smoothstep(0.10, 0.3, UV.y));
	float a = vnoise(vec2(UV.x * 9.0, run * 0.42));
	float b = vnoise(vec2(UV.x * 21.0 + 4.0, run * 0.9));
	float k = a * 0.6 + b * 0.4;
	float thin = smoothstep(0.25, 1.0, UV.y);
	vec3 col = mix(body, foam, step(0.50 - thin * 0.12, k));
	col = mix(col, foam, smoothstep(0.62, 0.8, x));
	float edge = 1.0 - smoothstep(0.80, 1.0, x + (b - 0.5) * 0.5);
	float al = edge * smoothstep(thin * 0.95 - 0.12, thin * 0.95 + 0.05, k) * (1.0 - smoothstep(0.55, 1.0, UV.y));
	ALBEDO = col * light;
	ALPHA = al * 0.94;
}
