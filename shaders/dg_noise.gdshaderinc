// Small helpers shared by the dungeon effects.
float dg_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float dg_noise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dg_hash(i), dg_hash(i + vec2(1, 0)), f.x), mix(dg_hash(i + vec2(0, 1)), dg_hash(i + vec2(1, 1)), f.x), f.y);
}

// A net of bright, crisp threads, as light makes through moving water.
float dg_caustic(vec2 p, float t) {
	p += 0.35 * vec2(dg_noise(p * 0.7 + t * 0.21), dg_noise(p * 0.7 + 9.0 - t * 0.18));
	float d = 1.0;
	for (int k = 0; k < 2; k++) {
		vec2 q = p * (1.0 + 0.7 * float(k)) + float(k) * 4.7;
		vec2 c = floor(q);
		float a = 9.0;
		float b = 9.0;
		for (int i = -1; i <= 1; i++) {
			for (int j = -1; j <= 1; j++) {
				vec2 g = c + vec2(float(i), float(j));
				vec2 o = vec2(dg_hash(g), dg_hash(g + 31.7));
				o = 0.5 + 0.42 * sin(t * (0.7 + 0.3 * float(k)) + 6.2831 * o);
				float r = length(g + o - q);
				if (r < a) {
					b = a;
					a = r;
				} else if (r < b) {
					b = r;
				}
			}
		}
		d = min(d, (b - a) * (1.0 + float(k) * 0.8));
	}
	return smoothstep(0.16, 0.0, d);
}
