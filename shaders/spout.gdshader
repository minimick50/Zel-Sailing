shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// A waterspout's column: one smooth tube that sways, twists and is painted with
// diagonal bands of torn water. Drawn twice, the outer copy only as flying scraps.
// UV.x runs round the column, UV.y from the sea (0) to the cloud (1).
uniform float t = 0.0;
// 0 = nothing, 1 = a full column from sea to cloud.
uniform float grow = 1.0;
// 0 = whole, 1 = every drop has fallen.
uniform float fall = 0.0;
// How badly the middle is torn open after a hit, and where round it.
uniform float bite = 0.0;
uniform float bite_at = 0.0;
uniform float shell = 0.0;
uniform float tall = 34.0;
uniform vec4 deep : source_color = vec4(0.05, 0.22, 0.30, 1.0);
uniform vec4 crest : source_color = vec4(0.16, 0.45, 0.52, 1.0);
uniform vec4 foam : source_color = vec4(0.86, 0.94, 0.97, 1.0);
uniform vec4 sky : source_color = vec4(0.5, 0.6, 0.68, 1.0);
uniform vec3 sun_dir = vec3(0.4, 0.7, 0.3);
uniform float flash = 0.0;

varying float high;
varying vec3 nrm;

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

float profile(float y) {
	// Wide skirt of torn sea, a waist, then a long flare into the cloud.
	float r = mix(1.45, 2.3, y) + 3.0 * exp(-y * 24.0) + 7.5 * pow(y, 3.6);
	// It lets down out of the cloud and is drawn up off the sea at the same time.
	float mid = smoothstep(0.0, 0.55, abs(y - 0.30) + grow * 0.9 - 0.35);
	return r * mix(0.15, 1.0, grow) * mid;
}

// Must match waterspout.gd sway().
vec2 sway(float y) {
	float k = y * y * (3.0 - 2.0 * y);
	return vec2(sin(t * 0.9 + y * 4.2) * 1.9 + sin(t * 0.37 + y * 2.0) * 1.6, cos(t * 0.75 + y * 3.7) * 1.9 + sin(t * 0.43 + 2.0 + y * 1.7) * 1.6) * k;
}

void vertex() {
	float y = UV.y;
	float a = UV.x * TAU;
	float r = profile(y) * (1.0 + shell * 0.22) + shell * 0.45;
	float lobes = sin(a * 3.0 + y * 22.0 - t * 11.7) * 0.10 + sin(a * 2.0 + y * 13.0 - t * 7.8) * 0.12 + sin(y * 17.0 - t * 2.6) * 0.07;
	r *= 1.0 + lobes * (1.0 + bite) + fall * 0.9;
	float drop = fall * fall * (0.35 + 0.65 * y);
	vec2 s = sway(y);
	VERTEX = vec3(cos(a) * r + s.x, max(y * tall * (1.0 - drop) - fall * 1.2, -0.6), sin(a) * r + s.y);
	high = y;
	nrm = normalize((MODEL_MATRIX * vec4(cos(a + lobes * 1.6), -0.12, sin(a + lobes * 1.6), 0.0)).xyz);
}

void fragment() {
	float y = high;
	float a = UV.x;
	// Everything is stretched along one steep spiral and climbs it.
	float u = a - t * 0.62 + y * (1.9 + shell * 0.7) + 0.05 * sin(y * 23.0 - t * 1.7);
	float n1 = ring_noise(vec2(u * 7.0 + shell * 3.0, y * 7.0 - t * 1.3), 7.0);
	float n2 = ring_noise(vec2(u * 19.0 + 3.0, y * 17.0 - t * 2.6), 19.0);
	float n3 = ring_noise(vec2(u * 46.0 + 9.0, y * 44.0 - t * 5.0), 46.0);
	float rope = 0.5 + 0.5 * sin((u * 3.0) * TAU + (n1 - 0.5) * 2.2);
	float mixed = n1 * 0.42 + n2 * 0.34 + n3 * 0.24;
	// The skirt is wide and low, so it needs a finer grain than the column.
	float low = smoothstep(0.14, 0.02, y);
	float lace = ring_noise(vec2(u * 52.0 + 5.0, y * 170.0 - t * 5.0), 52.0) * 0.6 + ring_noise(vec2(u * 120.0, y * 380.0 - t * 9.0), 120.0) * 0.4;
	mixed = mix(mixed, mixed * 0.45 + lace * 0.55, low);

	vec3 view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float face = abs(dot(nrm, view));
	float cover = 1.0;
	if (shell > 0.5) {
		// Only scraps: sheets of spray torn off the column and flung round with it.
		cover = step(0.655 - 0.08 * smoothstep(0.16, 0.0, y) - 0.05 * smoothstep(0.55, 0.8, y), mixed + (rope - 0.5) * 0.10);
	} else {
		// A ragged silhouette, and daylight through the thinnest water.
		cover = step(0.02 + 0.30 * n2 * n1 * 2.0, face + rope * 0.10);
		cover *= step(0.265, mixed + 0.25 * smoothstep(0.42, 0.62, abs(y - 0.42)));
	}
	// Top frays away inside the cloud; the foot frays into spray.
	cover *= step(smoothstep(0.90, 1.0, y), 0.15 + n1 * 0.75);
	cover *= step(smoothstep(0.05, 0.0, y) * 0.75, n2 + 0.12);
	// While it forms or fails there is a gap between the two halves.
	cover *= step((1.0 - grow) * 1.5 * smoothstep(0.75, 0.0, abs(y - 0.30)), 0.25 + n1 * 0.6);
	if (bite > 0.0) {
		float da = abs(fract(a - bite_at + 0.5) - 0.5) * 5.0;
		float hole = length(vec2(da, (y - 0.20) * 6.5));
		cover *= step(bite * 0.95, hole + (n2 - 0.5) * 0.7 + (n1 - 0.5) * 0.4 + (1.0 - bite) * 0.4);
	}
	cover *= step(fall * 1.08, 0.12 + n1 * 0.45 + n3 * 0.5);
	if (cover < 0.5) {
		discard;
	}

	float lit = dot(nrm, normalize(sun_dir)) * (FRONT_FACING ? 1.0 : -0.4);
	float tone_ = lit * 0.45 + (rope - 0.5) * 0.45 + (n2 - 0.5) * 0.45 + (n3 - 0.5) * 0.15 + y * 0.10;
	vec3 col = mix(deep.rgb, crest.rgb, 0.10) * 0.8;
	col = mix(col, mix(deep.rgb, crest.rgb, 0.60), step(-0.20, tone_));
	col = mix(col, mix(crest.rgb, sky.rgb, 0.22), step(0.10, tone_));
	col = mix(col, mix(crest.rgb, sky.rgb, 0.62), step(0.38, tone_));
	float white = step(0.62 - 0.16 * smoothstep(0.12, 0.0, y) + 0.07 * smoothstep(0.3, 0.9, y), mixed + (rope - 0.5) * 0.16);
	col = mix(col, foam.rgb * mix(1.0, 0.82, step(0.55, mix(n3, lace, low))), white);
	col = mix(col, mix(sky.rgb, foam.rgb, 0.55), step(face, 0.34) * step(0.42, n2) * 0.75);
	if (shell > 0.5) {
		col = mix(foam.rgb, sky.rgb, 0.18 + 0.35 * step(0.5, mix(n3, lace, low)));
	}
	if (!FRONT_FACING) {
		col *= 0.55;
	}
	// Darkens into the cloud it hangs from.
	col = mix(col, deep.rgb * 0.75 + vec3(0.02), smoothstep(0.55, 1.0, y) * 0.62);
	ALBEDO = mix(col, vec3(1.0), flash * 0.55);
}
