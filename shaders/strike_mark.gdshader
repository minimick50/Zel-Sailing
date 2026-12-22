shader_type spatial;
// Where lightning is about to land, and what it leaves. p runs to 1 at the edge of the danger.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// Warning: fill climbs 0 to 1 until it hits. Afterwards: spent is true and cool climbs 0 to 1.
uniform float fill = 0.0;
uniform float cool = 0.0;
uniform bool spent = false;
uniform float seed = 0.0;
uniform vec3 gold : source_color = vec3(1.0, 0.78, 0.26);
uniform vec3 cold : source_color = vec3(0.50, 0.86, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float spark(vec2 p, float w) {
	// Thin wandering threads: where two smooth noises cross.
	float n = vnoise(p) - vnoise(p * 1.7 + 13.0);
	return 1.0 - smoothstep(0.0, w, abs(n));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.5;
	float r = length(p);
	float a = atan(p.y, p.x);
	float ring_n = floor(a * 4.77 + seed);
	float saw = abs(fract(a * 4.77 + seed) - 0.5) * 2.0;
	float jag = (saw - 0.5) * 0.085 + (hash(vec2(ring_n, seed)) - 0.5) * 0.07;
	float rr = r + jag;
	vec3 col = vec3(0.0);
	float al = 0.0;
	if (!spent) {
		float in_ = 1.0 - smoothstep(0.98, 1.0, rr);
		// Scorched ground inside the ring.
		col = vec3(0.03, 0.03, 0.07);
		al = in_ * (0.30 + 0.25 * fill);
		// Arcs creep from the rim to the middle.
		float front = 1.0 - fill * 1.05;
		float reach = smoothstep(front - 0.02, front + 0.16, rr) * in_;
		float k = max(spark(p * 3.4 + vec2(TIME * 1.9, seed), 0.075), spark(p * 5.6 - vec2(seed, TIME * 2.6), 0.06) * 0.8);
		float buzz = 0.75 + 0.25 * sin(TIME * 47.0 + seed * 9.0);
		col = mix(col, mix(cold, vec3(1.0), k * 0.7), k * reach * buzz);
		al = max(al, k * reach * buzz);
		float lip = (1.0 - smoothstep(0.0, 0.10, abs(rr - front))) * in_ * 0.55;
		col = mix(col, cold, lip);
		al = max(al, lip);
		// Broken marks scratched just inside the edge.
		float cell = a * 3.82 + seed * 2.0;
		float id = floor(cell);
		vec2 c = vec2(fract(cell) - 0.5, (r - 0.76) * 9.0);
		float h = hash(vec2(id, seed + 3.0));
		float lean = (h - 0.5) * 0.7;
		float mark = 1.0 - smoothstep(0.045, 0.075, abs(c.x - c.y * lean));
		mark = max(mark, (1.0 - smoothstep(0.045, 0.075, abs(c.x + c.y * (0.65 - lean) - 0.12))) * step(0.45, h) * step(0.0, c.y));
		mark *= 1.0 - smoothstep(0.42, 0.5, abs(c.y));
		col = mix(col, mix(gold, cold, reach), mark * 0.9);
		al = max(al, mark * (0.55 + 0.4 * fill));
		// The edge itself, always easy to read.
		float edge = 1.0 - smoothstep(0.028, 0.05, abs(rr - 0.955));
		col = mix(col, gold * (0.95 + 0.45 * fill), edge);
		al = max(al, edge * (0.80 + 0.20 * fill));
	} else {
		float soot = (1.0 - smoothstep(0.35, 1.0, r + (vnoise(vec2(a * 3.0, seed)) - 0.5) * 0.5));
		col = vec3(0.04, 0.035, 0.06);
		al = soot * 0.72 * (1.0 - smoothstep(0.7, 1.0, cool));
		// Splits that run outward from the hit.
		float n = 7.0;
		float bend = a * n / 6.2832 + (vnoise(vec2(r * 5.0, seed)) - 0.5) * 0.55 + (vnoise(vec2(r * 14.0, seed + 5.0)) - 0.5) * 0.18;
		float id = floor(bend);
		float len = 0.55 + 0.42 * hash(vec2(id, seed));
		float w = max(0.050 * (1.0 - r / len), 0.0);
		float line = abs(fract(bend) - 0.5) * r * 6.2832 / n;
		float split_ = (1.0 - smoothstep(w, w + 0.018, line)) * step(r, len);
		split_ = max(split_, 1.0 - smoothstep(0.05, 0.13, r));
		vec3 hot = mix(vec3(1.0), cold, smoothstep(0.0, 0.18, cool));
		hot = mix(hot, vec3(1.0, 0.45, 0.14), smoothstep(0.2, 0.5, cool));
		hot = mix(hot, vec3(0.16, 0.05, 0.05), smoothstep(0.5, 0.9, cool));
		col = mix(col, hot, split_);
		al = max(al, split_ * (1.0 - smoothstep(0.85, 1.0, cool)));
	}
	if (al < 0.01) {
		discard;
	}
	ALBEDO = col;
	ALPHA = al;
}
