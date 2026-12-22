shader_type spatial;
// The sea bed: sand in ripples, a cobbled street under it, and light netted over everything.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float yard_z = -82.0;
global uniform float sea_time;
varying vec3 p;

void vertex() {
	p = VERTEX;
}

float cobble(vec2 q) {
	vec2 n = floor(q);
	q.x += 0.5 * mod(n.y, 2.0);
	vec2 f = abs(fract(q) - 0.5) * 2.0;
	return (1.0 - smoothstep(0.72, 0.95, f.x)) * (1.0 - smoothstep(0.72, 0.95, f.y));
}

void fragment() {
	float big = texture(noise_tex, p.xz * 0.021).r;
	float mid = texture(noise_tex, p.xz * 0.09).g;
	float rip = sin(p.x * 1.1 + p.z * 3.4 + big * 9.0 + mid * 3.0) * 0.5 + 0.5;
	vec3 sand = mix(vec3(0.42, 0.40, 0.31), vec3(0.62, 0.58, 0.44), big);
	sand *= 0.90 + rip * 0.14;
	// The street, and the ring of flags in the churchyard, drowned in drifts.
	float street = (1.0 - smoothstep(3.6, 5.0, abs(p.x + sin(p.z * 0.11) * 0.8))) * smoothstep(-16.0, -22.0, p.z) * smoothstep(yard_z - 4.0, yard_z + 8.0, p.z);
	float r = distance(p.xz, vec2(0.0, yard_z));
	float ring = 1.0 - smoothstep(12.0, 14.5, r);
	float laid = max(street, ring) * smoothstep(0.30, 0.52, mid * 0.65 + (1.0 - big) * 0.55);
	vec2 q = ring > 0.5 ? vec2(atan(p.x, p.z - yard_z) * floor(max(r, 1.0) / 1.1) * 0.95, r / 1.1) : p.xz * vec2(1.05, 1.5);
	float stone = cobble(q);
	vec3 set_ = mix(vec3(0.16, 0.20, 0.20), vec3(0.40, 0.44, 0.42) * (0.82 + 0.3 * fract(sin(dot(floor(q), vec2(12.9, 78.2))) * 437.5)), stone);
	vec3 col = mix(sand, set_, laid);
	// Two drifting nets of light, brightest where they cross.
	float a = texture(noise_tex, p.xz * 0.055 + vec2(sea_time * 0.012, 0.0)).b;
	float b = texture(noise_tex, p.xz * 0.047 - vec2(0.0, sea_time * 0.014)).b;
	float net = smoothstep(0.50, 0.80, a * b * 1.9);
	ALBEDO = col;
	EMISSION = col * vec3(0.45, 0.95, 0.90) * net * 0.75;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
