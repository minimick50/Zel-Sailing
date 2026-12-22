// Whirlpools are real holes in the sea. Must match main.wave_height().
// x, y = centre (world x, z), z = radius, w = depth. Radius 0 switches one off.
global uniform vec4 whirl_a;
global uniform vec4 whirl_b;
global uniform vec4 whirl_c;

vec2 whirl_one(vec2 p, vec4 w) {
	float k = 1.0 - distance(p, w.xy) / max(w.z, 0.001);
	if (k <= 0.0) {
		return vec2(0.0);
	}
	return vec2(smoothstep(0.0, 0.6, k), w.w * pow(k, 2.2));
}

// x = how far the swell is flattened (0 to 1), y = how far the surface drops.
vec2 whirl_at(vec2 p) {
	return whirl_one(p, whirl_a) + whirl_one(p, whirl_b) + whirl_one(p, whirl_c);
}

// The wide sea leaves these discs open; whirlpool.gd draws a finer mesh there.
bool whirl_hole(vec2 p) {
	return distance(p, whirl_a.xy) < whirl_a.z * 0.9 || distance(p, whirl_b.xy) < whirl_b.z * 0.9 || distance(p, whirl_c.xy) < whirl_c.z * 0.9;
}
