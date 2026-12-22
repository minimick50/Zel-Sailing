shader_type spatial;
// A hanging curtain of rain on the inside of a wide cylinder.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.44, 0.50, 0.60);
uniform float strength = 1.0;
uniform float turns = 40.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float hnoise(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(vec2(i, 3.0)), hash(vec2(i + 1.0, 3.0)), f * f * (3.0 - 2.0 * f));
}

void fragment() {
	float u = UV.x * turns;
	float v = UV.y;
	// Broad falls with clear gaps between them.
	float fall = smoothstep(0.40, 0.72, hnoise(mod(u * 0.35, turns * 0.35)) * 0.7 + hnoise(u * 1.3 + 40.0) * 0.3);
	float lane = floor(u * 9.0 + v * 2.0);
	float s = fract(v * 2.2 - TIME * (1.1 + hash(vec2(lane, 1.0)) * 0.9) + hash(vec2(lane, 2.0)));
	float x = abs(fract(u * 9.0 + v * 2.0) - 0.5) * 2.0;
	float streak = smoothstep(0.5, 1.0, s) * (1.0 - smoothstep(0.10, 0.5, x)) * step(0.35, hash(vec2(lane, 7.0)));
	float ends = smoothstep(0.0, 0.10, v) * (1.0 - smoothstep(0.80, 1.0, v));
	ALBEDO = mix(tint, vec3(0.80, 0.88, 0.96), streak * 0.55);
	ALPHA = (fall * 0.34 + streak * (0.12 + 0.20 * fall)) * ends * strength;
}
