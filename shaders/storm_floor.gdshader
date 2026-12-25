shader_type spatial;
render_mode cull_back, specular_disabled;
// The floor of Storm Isle: slabs that lightning's been at for a hundred years. Each has its own height, lean and colour,
// with its edges knocked off, and there's rain standing in what's between them. When the rods are talking, so is that.
uniform float live = 0.0;      // how much of the lightning's got into the cracks
uniform float flash = 0.0;     // when the sky lights up
uniform float far = 11.6;      // how far out it goes, in metres
uniform vec3 stone : source_color = vec3(0.345, 0.335, 0.430);
uniform vec3 rust : source_color = vec3(0.400, 0.315, 0.315);
uniform vec3 water : source_color = vec3(0.085, 0.105, 0.165);
global uniform sampler2D noise_rg : filter_linear, repeat_enable;
varying vec3 wpos;
varying vec3 from_middle;
varying float wet;

float vnoise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(noise_rg, (i + f + 0.5) / 256.0, 0.0).r;
}

vec2 toss(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	from_middle = VERTEX;
}

void fragment() {
	vec2 at = from_middle.xz;
	vec2 p = at * 0.50 + (vec2(vnoise(at * 1.3), vnoise(at * 1.3 + 40.0)) - 0.5) * 0.34 + 50.0;
	vec2 n = floor(p);
	vec2 f = fract(p);
	float a = 9.0;
	float b = 9.0;
	vec2 to_a = vec2(0.0);
	vec2 to_b = vec2(0.0);
	vec2 mine = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = g + 0.12 + 0.76 * toss(n + g) - f;
			float d = dot(o, o);
			if (d < a) {
				b = a;
				to_b = to_a;
				a = d;
				to_a = o;
				mine = n + g;
			} else if (d < b) {
				b = d;
				to_b = o;
			}
		}
	}
	// How far it is to the edge of this one, in metres, and which way.
	vec2 way = normalize(to_b - to_a);
	float edge = dot(0.5 * (to_a + to_b), way) / 0.50;
	vec2 heart = at + to_a / 0.50;
	vec2 luck = toss(mine + 7.0);
	vec2 luck2 = toss(mine + 91.0);
	if (length(heart) > far + (luck.x - 0.5) * 2.4) {
		discard;
	}
	float dist = length(wpos - INV_VIEW_MATRIX[3].xyz);
	float near = 1.0 - smoothstep(14.0, 40.0, dist);
	float rough = vnoise(at * 3.1);
	float grit = vnoise(at * 11.0);
	float gap = 0.035 + 0.055 * luck.y * vnoise(at * 0.7 + 9.0) * 2.0;
	float chip = (rough - 0.5) * 0.10 + (grit - 0.5) * 0.045 * near;
	float in_ = edge - gap - chip * smoothstep(0.35, 0.0, edge);
	float crack = 1.0 - smoothstep(-0.012, 0.012 + 0.0016 * dist, in_);
	// The edges are worn round, and the top of it's not level.
	float bevel = (1.0 - smoothstep(0.0, 0.15, in_)) * (1.0 - crack);
	vec2 lean = (luck - 0.5) * 0.17 + way * bevel * 0.95;
	float e = 0.05;
	lean += vec2(vnoise((at + vec2(e, 0.0)) * 3.1) - rough, vnoise((at + vec2(0.0, e)) * 3.1) - rough) / e * -0.055 * near;
	// Hit so often that it's gone black in rays from the middle.
	float r = length(at);
	vec2 out_ = at / max(r, 0.01);
	float ray = vnoise(out_ * 4.4 + r * 0.16 + 30.0);
	float burnt = smoothstep(0.42, 0.72, ray * 0.55 + vnoise(at * 0.42 + 70.0) * 0.45) * (1.0 - smoothstep(6.0, 11.0, r));
	vec3 col = mix(stone, rust, smoothstep(0.62, 0.95, luck2.x) * 0.75) * (0.80 + 0.36 * luck2.y);
	col *= 0.90 + 0.13 * rough + 0.09 * (grit - 0.5) * near;
	// A paler line along where it's been knocked, and hair-cracks across some.
	col *= 1.0 + 0.16 * bevel;
	float hair = abs(dot(at - heart, normalize(luck - 0.5 + 0.001)) + (vnoise(at * 2.2 + 11.0) - 0.5) * 0.45);
	col *= 1.0 - 0.42 * (1.0 - smoothstep(0.008, 0.022 + 0.001 * dist, hair)) * step(0.55, luck2.y) * near;
	col = mix(col, col * vec3(0.44, 0.42, 0.52), burnt * 0.8);
	// Wet all over, wetter where it's low.
	float damp = smoothstep(0.50, 0.70, vnoise(at * 0.55 + 21.0) + (0.5 - luck.x) * 0.25);
	col *= mix(1.0, 0.74, damp);
	wet = max(damp * 0.75, crack);
	vec3 nrm = normalize(vec3(-lean.x, 1.0, -lean.y));
	nrm = mix(nrm, normalize(vec3((vnoise(at * 5.0 + TIME * 0.9) - 0.5) * 0.12, 1.0, (vnoise(at * 5.0 + 70.0 - TIME * 0.8) - 0.5) * 0.12)), crack);
	NORMAL = normalize((VIEW_MATRIX * vec4(nrm, 0.0)).xyz);
	col = mix(col, water, crack);
	// What sky there is, lying in it.
	float slant = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	col = mix(col, vec3(0.36, 0.42, 0.54), slant * wet * 0.55);
	ALBEDO = col;
	float run = vnoise(out_ * 2.6 + vec2(r * 1.1 - TIME * 3.4, 20.0)) * vnoise(at * 1.9 + TIME * 0.7);
	EMISSION = vec3(0.45, 0.80, 1.0) * live * smoothstep(0.24, 0.52, run) * (crack * 1.5 + 0.35 * smoothstep(0.20, 0.0, in_)) + vec3(0.62, 0.72, 0.90) * flash * (0.10 + 0.5 * wet * slant + 0.16 * bevel);
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	vec3 h = normalize(LIGHT + VIEW);
	float glint = pow(max(dot(NORMAL, h), 0.0), 70.0) * wet;
	if (LIGHT_IS_DIRECTIONAL) {
		float on = (smoothstep(-0.02, 0.10, ndl) * 0.35 + smoothstep(0.35, 0.95, ndl) * 0.65) * smoothstep(0.2, 0.7, ATTENUATION);
		DIFFUSE_LIGHT += (mix(vec3(0.36, 0.38, 0.52), vec3(1.06, 1.04, 1.0), on) + smoothstep(0.35, 0.65, glint) * 0.8) * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += (smoothstep(-0.2, 0.6, ndl) + smoothstep(0.3, 0.6, glint) * 1.5) * ATTENUATION * LIGHT_COLOR / PI;
	}
}
