// The drowned look shared by the Phantom Ship and her crew: black bodies that
// catch cold light only along their edges. Palette slots as in toon_core.
uniform vec4 pal[16] : source_color;
uniform vec4 edge : source_color = vec4(0.30, 1.0, 0.62, 1.0);
uniform vec4 moon : source_color = vec4(0.50, 0.70, 0.95, 1.0);
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float fire = 1.0;

varying vec3 wpos;
varying vec3 local;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local = VERTEX;
}

// Body colour plus the light that creeps over it. rim comes back 0 to 1.
vec3 haunt(vec3 vert_col, vec3 n, vec3 v, vec3 wn, out float rim) {
	vec4 slot = pal[clamp(int(vert_col.r * 15.9375), 0, 15)];
	vec3 base = slot.rgb * vert_col.b * 2.0;
	float ao = mix(0.30, 1.0, vert_col.g);
	float ndv = clamp(dot(n, v), 0.0, 1.0);
	float grain = vnoise(wpos * vec3(2.2, 5.0, 2.2) + vec3(0.0, -TIME * 0.35, 0.0));
	rim = smoothstep(0.50, 0.60, 1.0 - ndv + (grain - 0.5) * 0.22) * 0.45 + smoothstep(0.74, 0.82, 1.0 - ndv + (grain - 0.5) * 0.14) * 0.55;
	rim *= mix(0.45, 1.0, vert_col.g);
	// Moonlight falls in two flat steps from high on one side.
	float lit = dot(wn, normalize(vec3(-0.45, 0.8, 0.35)));
	vec3 col = base * ao * (vec3(0.55) + moon.rgb * (0.55 * step(0.12, lit) + 0.75 * step(0.62, lit)));
	// Veins of light crawl up out of the wet.
	float vein = 1.0 - smoothstep(0.0, 0.035, abs(vnoise(wpos * 0.9 + vec3(0.0, -TIME * 0.22, 0.0)) - 0.5));
	vein *= smoothstep(0.45, 0.75, vnoise(wpos * 0.5 + vec3(TIME * 0.1)));
	col += edge.rgb * vein * 0.22 * fire;
	col += edge.rgb * rim * 0.85 * fire;
	col += slot.rgb * max(slot.a - 1.0, 0.0) * fire;
	return mix(col, flash.rgb, flash.a * 0.8);
}
