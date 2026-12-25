shader_type spatial;
// The duelling ring on the Maw's deck: paint that darkens whatever it lies on, so it sits in its light and shade.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 paint : source_color = vec3(1.0, 0.24, 0.20);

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
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float aa = fwidth(r) * 1.2;
	float ring = 1.0 - smoothstep(0.055 - aa, 0.055 + aa, abs(r - 0.90));
	ring = max(ring, 1.0 - smoothstep(0.014 - aa, 0.014 + aa, abs(r - 0.79)));
	float bar = min(abs(p.x - p.y), abs(p.x + p.y)) * 0.7071;
	ring = max(ring, (1.0 - smoothstep(0.045 - aa, 0.045 + aa, bar)) * step(r, 0.42));
	ring = max(ring, 1.0 - smoothstep(0.018 - aa, 0.018 + aa, abs(r - 0.42)));
	// Years of boots, worn along the grain.
	float wear = vnoise(vec2(wpos.x * 21.0, wpos.z * 2.4)) * 0.55 + vnoise(vec2(wpos.x * 3.1, wpos.z * 1.7) + 9.0) * 0.45;
	ring *= smoothstep(0.24, 0.42, wear);
	if (ring < 0.02) {
		discard;
	}
	ALBEDO = paint * 0.62;
	ALPHA = ring * 0.80;
}
