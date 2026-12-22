shader_type spatial;
// Paint and scorch marks that darken whatever they lie on, so they sit in its light and shade.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;

// 0 the Maw's duelling ring, 1 the burnt ground of Storm Isle.
uniform int kind = 0;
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

float cracks(vec2 p) {
	// Distance to the nearest edge between scattered cells.
	vec2 n = floor(p);
	vec2 f = fract(p);
	float a = 9.0;
	float b = 9.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = vec2(hash(n + g), hash(n + g + 17.3));
			float d = length(g + o - f);
			if (d < a) {
				b = a;
				a = d;
			} else if (d < b) {
				b = d;
			}
		}
	}
	return b - a;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	vec3 col = vec3(1.0);
	if (kind == 0) {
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
	} else {
		float edge = 1.0 - smoothstep(0.80, 1.0, r + (vnoise(wpos.xz * 0.9) - 0.5) * 0.16);
		float ash = vnoise(wpos.xz * 0.34 + 4.0) * 0.6 + vnoise(wpos.xz * 1.1) * 0.4;
		float a = atan(p.y, p.x);
		float ray = vnoise(vec2(a * 7.0 + vnoise(wpos.xz * 0.5) * 1.6, r * 1.4));
		float burnt = smoothstep(0.42, 0.66, ash * 0.62 + ray * 0.38);
		col = mix(col, vec3(0.60, 0.58, 0.70), burnt * 0.85);
		float c = cracks(wpos.xz * 0.52 + vnoise(wpos.xz * 1.6) * 0.35);
		float width = 0.018 + 0.05 * smoothstep(0.35, 0.75, vnoise(wpos.xz * 0.21 + 31.0));
		float aa = fwidth(c);
		col *= mix(vec3(1.0), vec3(0.34, 0.32, 0.42), (1.0 - smoothstep(width, width + 0.02 + aa, c)) * (1.0 - smoothstep(0.10, 0.4, aa)));
		float pebble = step(0.93, hash(floor(wpos.xz * 4.2))) * (1.0 - smoothstep(0.16, 0.24, length(fract(wpos.xz * 4.2) - 0.5)));
		col *= 1.0 - pebble * 0.28;
		ALBEDO = vec3(0.045, 0.040, 0.075);
		ALPHA = clamp(1.0 - dot(col, vec3(0.30, 0.45, 0.25)), 0.0, 1.0) * edge;
	}
}
