// Shared painted-toon look for toon.gdshader and toon_double.gdshader.
uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 shade_tint : source_color = vec4(0.42, 0.45, 0.68, 1.0);
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float rim_strength = 0.22;
uniform float grain = 0.14;
uniform int surface = 0;
uniform bool can_fade = true;
uniform vec4 emblem_color : source_color = vec4(0.0);
uniform float seam_count = 7.0;
// 0 gull crest, 1 crossed bones on a disc, 2 diamond, 3 disc and ring, 4 ring and cross, -1 none.
uniform int emblem_kind = 0;
uniform vec4 emblem_color2 : source_color = vec4(0.1, 0.09, 0.11, 1.0);
uniform float band_on = 1.0;
// Island banks (surface 6): grass drapes over the edge down to about grass_line.
uniform vec4 albedo2 : source_color = vec4(0.42, 0.58, 0.3, 1.0);
uniform float grass_line = 1.45;
uniform vec2 emblem_at = vec2(0.5, 0.4);
// Land (surface 7): albedo is the rock, albedo2 the grass, and these two the rest.
uniform vec4 land_sand : source_color = vec4(0.8, 0.7, 0.5, 1.0);
uniform vec4 land_earth : source_color = vec4(0.5, 0.4, 0.3, 1.0);
// How flat it has to be for anything to stay on it. Snow is less fussy than grass.
uniform float cling = 0.80;
// Ground with a fire under it.
uniform float embers = 0.0;
// And ground that only looks like grass to a map.
uniform bool snowy = false;
varying float trod;
// Sculpted models keep a palette slot in COLOR.r, baked soft shadow in COLOR.g
// and brightness in COLOR.b (0.5 is as painted). Plain meshes read as white.
uniform bool use_pal = false;
// A slot with alpha under 0.5 is hidden; alpha above 1 makes it shine.
uniform vec4 pal[16] : source_color;
// Stones laid as one piece keep their own soft shade and brightness in UV2.
uniform bool laid = false;
// Things from the cold end. 1: slots 0 and 1 are ice you can see a little way into, and 2 is snow. 2: it's stone, and 15 is the snow on it.
uniform int frosty = 0;
// Joined pieces carry their own paint on their points instead of in albedo.
uniform bool tinted = false;
uniform int bark_slot = -1;     // which of its colours is tree
uniform int birch_slot = -1;    // and which is birch
varying flat vec3 tint;
// Afloat: the grain goes along with it, and isn't something it's sailing through.
uniform bool afloat = false;
varying vec3 own_pos;
varying vec3 own_nrm;
// A rock that's been sculpted with its own cracks says so in COLOR.a.
varying flat int carved;
varying flat int surf;

// People: what each slot is made of. 0 skin, 1 hair, 2 wool, 3 linen, 4 leather, 5 metal, 6 straw, 7 fur, 8 plain.
uniform bool cast = false;
uniform int stuff[16];
// Creatures: how long it is, nose to tail, so that a big one's spots are bigger; and whether it stands up straight.
uniform float hide_long = 1.0;
uniform bool hide_upright = false;
uniform vec3 hide_mid = vec3(0.0);   // the middle of it, by the same measure
varying vec3 rest;
varying float sheen;
varying float tight;
varying float flesh;

#include "res://shaders/occlude.gdshaderinc"
#include "res://shaders/face.gdshaderinc"

varying vec3 world_pos;
varying vec3 world_nrm;

global uniform sampler2D noise_rg : filter_linear, repeat_enable;

// How bright the net of light is that the top of the sea throws on the bottom of it. Nought, up here.
global uniform float sea_light;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	// One fetch holds two layers: green is red moved on by the step between layers.
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	vec2 uv = i.xy + vec2(37.0, 17.0) * i.z + f.xy;
	vec2 two = textureLod(noise_rg, (uv + 0.5) / 256.0, 0.0).rg;
	return mix(two.x, two.y, f.z);
}

uniform float sway = 0.0;
uniform float sway_floor = 0.0;
// Knee-high things get out of the way of knees.
uniform bool brush = false;
// Flags ripple away from the pole edge (UV.x = 0).
uniform float flutter = 0.0;

#ifdef MEADOW
// How high the ground is, whether it's free, and which way it leans.
uniform sampler2D lay : filter_linear, repeat_disable;
uniform vec4 lay_box = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 hero = vec3(0.0, -99.0, 0.0);
uniform vec2 wind = vec2(1.0, 0.0);
uniform float blow = 1.0;
uniform float reach = 26.0;
uniform float plot = 0.5;
uniform vec2 eye = vec2(0.0);
uniform vec4 tip : source_color = vec4(0.6, 0.7, 0.3, 1.0);
varying float rise;
varying float wave;

void vertex() {
	// UV: across the blade, and up it. UV2: which blade of the clump.
	surf = 1;
	carved = 0;
	tint = vec3(1.0);
	trod = 0.0;
	vec3 spot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 id = vec3(floor(spot.xz / plot + 0.5), UV2.x);
	float r1 = hash3(id + 0.37);
	float r2 = hash3(id.yxz + 5.11);
	float r3 = hash3(id.zxy + 9.73);
	vec3 root = spot;
	root.xz += (vec2(r1, r2) - 0.5) * plot * 1.9;
	vec4 at = textureLod(lay, (root.xz - lay_box.xy) / lay_box.zw, 0.0);
	root.y = at.r;
	float up = sqrt(max(1.0 - at.b * at.b - at.a * at.a, 0.0));
	// The same sums the ground does to decide where its grass stops.
	vec3 q = vec3(root.x, 0.0, root.z);
	float a = vnoise(q * 0.8);
	float b = vnoise(q * 3.2 + 4.0);
	float line = grass_line + (a - 0.5) * 0.45 + (b - 0.5) * 0.18;
	float lean = up + (vnoise(root * 0.7) - 0.5) * 0.17 + (b - 0.5) * 0.07;
	float room = smoothstep(0.01, 0.07, lean - cling) * smoothstep(0.02, 0.22, root.y - line) * smoothstep(0.45, 0.8, at.g);
	room *= 1.0 - smoothstep(reach * 0.62, reach, distance(root.xz, eye));
	// Thick here, thin there.
	float lush = vnoise(q * 0.23 + 13.0);
	room *= smoothstep(0.02, 0.30, lush + (r3 - 0.5) * 0.30);
	float high = (0.21 + 0.20 * r3 * r3 + 0.26 * smoothstep(0.42, 0.78, lush)) * room;
	float t = UV.y;
	float turn = r2 * 6.2832;
	vec2 across = vec2(cos(turn), sin(turn));
	// Gusts go over it in long waves.
	float roll = dot(root.xz, wind);
	wave = vnoise(vec3(root.xz * 0.11 - wind * TIME * 0.62 * (0.5 + blow), 2.0));
	wave = smoothstep(0.42, 0.82, wave) * blow;
	float shake = 0.10 * sin(TIME * (2.2 + r1) + roll * 0.9 + r3 * 6.0) + 0.10;
	vec2 push = wind * (shake + 0.75 * wave) + vec2(across.y, -across.x) * (0.18 + 0.22 * r1);
	vec2 off = root.xz - hero.xz;
	float by = 1.0 - smoothstep(0.25, 1.0, length(off));
	by *= 1.0 - smoothstep(0.6, 1.6, abs(root.y - hero.y));
	push += normalize(off + 0.001) * by * 1.7;
	float lie = clamp(length(push), 0.0, 1.5);
	vec3 p = root;
	p.xz += across * UV.x * (0.036 + 0.022 * r3) * (1.0 - t * t) * step(0.001, room);
	p.xz += push * high * t * t * 0.9;
	p.y += high * t * (1.0 - 0.30 * lie * t) - 0.07 * (1.0 - t);
	if (room < 0.06) {
		p = root - vec3(0.0, 2.0, 0.0);
	}
	VERTEX = p - spot;
	NORMAL = normalize(vec3(at.b, up, at.a));
	rise = t;
	world_pos = root;
	world_nrm = NORMAL;
	own_pos = root;
	own_nrm = NORMAL;
}
#else
void vertex() {
	tint = COLOR.rgb;
	rest = CUSTOM0.xyz;
	// A trodden path is slot 1 on the land.
	trod = smoothstep(0.04, 0.09, COLOR.r);
	// Joined scenery also says on its points what it is made of.
	surf = surface < 0 ? int(COLOR.a * 8.0 + 0.5) : surface;
	carved = abs(COLOR.a - 0.902) < 0.006 ? 1 : 0;
	if (laid) {
		COLOR.gb *= UV2;
	}
	if (sway > 0.0) {
		vec3 base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float h = max(VERTEX.y - sway_floor, 0.0);
		float gust = sin(TIME * 1.7 + base.x * 0.35 + base.z * 0.21) * 0.6 + sin(TIME * 3.1 + base.z * 0.5) * 0.4;
		// A batch of trees keeps how far each part bends in its colour's alpha.
		float bend = tinted ? sway * COLOR.a : sway;
		VERTEX.x += gust * bend * h;
		VERTEX.z += gust * bend * h * 0.5;
		if (brush) {
			vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
			vec2 off = at.xz - player_pos.xz;
			float by = (1.0 - smoothstep(0.15, 0.95, length(off))) * (1.0 - smoothstep(0.7, 1.6, abs(at.y - player_pos.y)));
			vec3 push = vec3(normalize(off + 0.001) * by * 0.55, -by * 0.45).xzy * min(h, 1.0);
			mat3 m = mat3(MODEL_MATRIX);
			VERTEX += push * m / dot(m[0], m[0]);
		}
	}
	if (flutter > 0.0) {
		vec3 fb = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float ph = TIME * 6.5 - UV.x * 5.5 + UV.y * 0.8 + fb.x * 0.7 + fb.z * 0.4;
		VERTEX.z += (sin(ph) + 0.35 * sin(ph * 1.7 + 1.0)) * flutter * UV.x;
		VERTEX.y -= UV.x * UV.x * flutter * (0.6 + 0.3 * sin(TIME * 1.3 + fb.x));
		NORMAL = normalize(NORMAL + vec3(cos(ph) * 0.75 * UV.x, 0.0, 0.0));
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	own_pos = afloat ? VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)) : world_pos;
	own_nrm = afloat ? NORMAL : world_nrm;
}
#endif

float sea_net(vec3 p, float up) {
	vec2 q = p.xz + p.y * vec2(0.35, 0.22);
	float a = vnoise(vec3(q * 0.95, TIME * 0.42));
	float b = vnoise(vec3(q.yx * 1.05 + 11.0, TIME * 0.36 + 5.0));
	float line = 1.0 - smoothstep(0.0, 0.17, abs(a - b));
	return line * line * smoothstep(-0.05, 0.7, up);
}

float gull_crest(vec2 uv) {
	// A ring with a seabird in it, centred on the cloth. 1 inside the paint.
	vec2 p = (uv - emblem_at) / 0.2;
	p.y = -p.y;
	float ring = abs(length(p) - 1.0) - 0.055;
	vec2 w = vec2(-abs(p.x), p.y + 0.12);
	vec2 c = vec2(-0.4, -0.18);
	float d;
	if (w.y > c.y && w.x > -0.82) {
		d = abs(length(w - c) - 0.4);
	} else {
		d = min(length(w - vec2(-0.8, c.y)), length(w - vec2(0.0, c.y)));
	}
	float thick = mix(0.09, 0.03, clamp(-w.x / 0.8, 0.0, 1.0));
	float bird = d - thick;
	return 1.0 - smoothstep(-0.015, 0.015, min(ring, bird));
}

vec3 cloth(vec3 col, vec2 uv) {
	// Sailcloth: stitched panels, a darker hem, a row of reef points, the crest.
	float su = fract(uv.x * seam_count);
	float seam = 1.0 - smoothstep(0.0, 0.025, min(su, 1.0 - su));
	col *= 1.0 - seam * 0.12;
	float stitch = step(0.5, fract(uv.y * 60.0)) * (1.0 - smoothstep(0.0, 0.01, abs(su - 0.05)));
	col *= 1.0 - stitch * 0.08;
	float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	col *= 1.0 - (1.0 - smoothstep(0.018, 0.026, edge)) * 0.22;
	if (flutter <= 0.0) {
		vec2 rp = vec2(fract(uv.x * 14.0) - 0.5, (uv.y - 0.2) * 14.0);
		col *= 1.0 - (1.0 - smoothstep(0.12, 0.18, length(rp))) * 0.35;
		col *= 1.0 - (1.0 - smoothstep(0.0, 0.006, abs(uv.y - 0.2))) * 0.08;
	}
	if (emblem_color.a > 0.0) {
		float aa = fwidth(uv.y) * 1.5;
		float band = band_on * smoothstep(0.72 - aa, 0.72 + aa, uv.y) * (1.0 - smoothstep(0.85 - aa, 0.85 + aa, uv.y));
		vec2 ep = (uv - emblem_at) / 0.2;
		ep.y = -ep.y;
		float ea = fwidth(ep.x) * 1.2;
		float shape = 0.0;
		float inner = 0.0;
		if (emblem_kind == 0) {
			shape = gull_crest(uv);
		} else if (emblem_kind == 1) {
			// The landlord's key.
			vec2 kp = vec2(ep.x * 0.88 + ep.y * 0.30, ep.y * 0.88 - ep.x * 0.30) * 0.86;
			float key = abs(length(kp - vec2(0.0, 0.56)) - 0.34) - 0.13;
			key = min(key, max(abs(kp.x) - 0.115, abs(kp.y + 0.38) - 0.66));
			key = min(key, max(abs(kp.x - 0.27) - 0.25, min(abs(kp.y + 0.92), abs(kp.y + 0.56)) - 0.105));
			shape = 1.0 - smoothstep(-ea, ea, key);
		} else if (emblem_kind == 2) {
			shape = 1.0 - smoothstep(1.0 - ea, 1.0 + ea, abs(ep.x) * 1.15 + abs(ep.y));
			inner = 1.0 - smoothstep(0.32 - ea, 0.32 + ea, abs(ep.x) * 1.15 + abs(ep.y));
		} else if (emblem_kind == 3) {
			shape = 1.0 - smoothstep(1.0 - ea, 1.0 + ea, length(ep));
			inner = 1.0 - smoothstep(0.06 - ea, 0.06 + ea, abs(length(ep) - 0.62));
		} else if (emblem_kind == 4) {
			float ring = abs(length(ep) - 1.0) - 0.08;
			float cross_ = min(abs(ep.x - ep.y), abs(ep.x + ep.y)) * 0.7071 - 0.09;
			cross_ = max(cross_, length(ep) - 0.92);
			shape = 1.0 - smoothstep(-ea, ea, min(ring, cross_));
		}
		col = mix(col, emblem_color.rgb * (1.0 - seam * 0.12), max(band, shape) * emblem_color.a);
		col = mix(col, emblem_color2.rgb, inner * shape);
		float edge_line = (1.0 - smoothstep(0.0, aa * 1.5, abs(uv.y - 0.735))) + (1.0 - smoothstep(0.0, aa * 1.5, abs(uv.y - 0.835)));
		col = mix(col, col * 1.25 + 0.08, edge_line * 0.5 * emblem_color.a * band_on);
	}
	return col;
}

vec3 snow_paint(vec3 col, vec3 p, float up, float near) {
	// Drifts, blue in the hollows; the wind's fingermarks; and a glint here and there.
	float lie = vnoise(p * vec3(0.17, 0.0, 0.17) + 9.0);
	float drift = sin(p.x * 0.55 + p.z * 1.05 + vnoise(p * vec3(0.30, 0.0, 0.30)) * 7.0) * 0.5 + 0.5;
	col *= mix(vec3(0.60, 0.69, 0.82), vec3(0.83, 0.835, 0.84), smoothstep(0.22, 0.74, drift * 0.45 + lie * 0.62));
	if (near <= 0.0) {
		return col;
	}
	float comb = sin(p.x * 3.1 + p.z * 5.2 + vnoise(p * vec3(0.8, 0.0, 0.8)) * 6.0) * 0.5 + 0.5;
	col *= 1.0 - 0.055 * smoothstep(0.62, 0.95, comb) * near * up;
	vec3 cell = floor(p * 7.0);
	float r = hash3(cell);
	float dot_ = 1.0 - smoothstep(0.05, 0.16, length(fract(p * 7.0) - 0.5));
	return col + vec3(0.35) * step(0.955, r) * dot_ * near * (0.5 + 0.5 * sin(TIME * 2.2 + r * 900.0));
}

vec3 grass_paint(vec3 col, vec3 p, float up, float near) {
	if (snowy) {
		return snow_paint(col, p, up, near);
	}
	// Sunny and shady patches, then little painted blade flecks.
	float patch = vnoise(p * vec3(0.13, 0.0, 0.13) + 3.1);
	col = mix(col * vec3(0.84, 0.9, 0.9), col * vec3(1.02, 1.01, 0.90), smoothstep(0.3, 0.7, patch));
	if (near <= 0.0) {
		return col;
	}
	float fleck = vnoise(p * vec3(6.0, 1.0, 1.6)) * vnoise(p * vec3(1.4, 1.0, 5.0) + 7.0);
	col = mix(col, col * vec3(1.10, 1.09, 0.98), smoothstep(0.42, 0.6, fleck) * up * near * 0.75);
	col = mix(col, col * vec3(0.8, 0.86, 0.9), smoothstep(0.5, 0.75, vnoise(p * 3.3 + 11.0)) * up * near * 0.4);
	return col;
}

float split_in(vec3 p) {
	// One of the white cracks you see inside a block of ice: a thin line where two lots of noise agree.
	float a = vnoise(p * vec3(1.15, 0.62, 1.15));
	float b = vnoise(p.zxy * vec3(1.05, 1.05, 0.70) + 13.0);
	return (1.0 - smoothstep(0.0, 0.030, abs(a - b))) * smoothstep(0.40, 0.62, vnoise(p * 0.55 + 4.0));
}

vec3 ice_paint(vec3 col, vec3 p, vec3 nrm, vec3 into, float near) {
	// A winter to a band, and air shut in some of them. Then, close to, what's down inside it:
	// things further in slide against things nearer the top as you walk by.
	float year = vnoise(vec3(p.x * 0.22, p.y * 1.35 + p.x * 0.12, p.z * 0.22) + 2.0);
	col *= 0.96 + 0.18 * year;
	float cloud = smoothstep(0.52, 0.80, vnoise(p * vec3(0.55, 0.95, 0.55) + 8.0));
	col = mix(col, vec3(0.74, 0.88, 0.95), cloud * 0.30);
	if (near <= 0.0) {
		return col;
	}
	vec3 deep = into / max(-dot(into, nrm), 0.45);
	vec3 far_in = p + deep * 0.62;
	col *= 1.0 - near * 0.16 * smoothstep(0.46, 0.66, vnoise(far_in * 1.4 + 3.0));
	col = mix(col, vec3(0.62, 0.84, 0.94), near * 0.30 * split_in(far_in * 1.25 + 6.0));
	col = mix(col, vec3(0.80, 0.94, 1.0), near * 0.42 * split_in(p + deep * 0.20));
	// Bubbles, in strings.
	vec3 q = (p + deep * 0.12) * vec3(7.0, 4.6, 7.0);
	float r = hash3(floor(q));
	float dot_ = 1.0 - smoothstep(0.06 + 0.12 * r, 0.12 + 0.14 * r, length(fract(q) - 0.5));
	col += vec3(0.16, 0.18, 0.18) * dot_ * step(0.86, fract(r * 7.3)) * smoothstep(0.48, 0.62, vnoise(p * vec3(1.3, 0.3, 1.3) + 9.0)) * near;
	return col;
}

// How the sea leaves its floor: combed, the lines running into each other. How far across them this is.
float combed(vec2 q) {
	return (q.x * 0.86 + q.y * 0.50) * 1.9 + vnoise(vec3(q * 0.22, 3.0)) * 5.0 + vnoise(vec3(q * 0.9, 8.0)) * 1.3;
}

float bark(vec3 p) {
	// How far a tree's bark stands out, in metres: long plates of it, with cracks between that split and join going up.
	float a = abs(vnoise(vec3(p.x * 6.5, p.y * 1.15, p.z * 6.5)) * 2.0 - 1.0);
	float b = abs(vnoise(vec3(p.x * 14.0 + 9.0, p.y * 2.7, p.z * 14.0)) * 2.0 - 1.0);
	return 0.052 * smoothstep(0.0, 0.42, a) + 0.018 * smoothstep(0.0, 0.5, b);
}

vec3 bark_paint(vec3 col, vec3 p, float near) {
	float deep = 1.0 - smoothstep(0.012, 0.050, bark(p));
	col *= 0.90 + 0.22 * vnoise(p * vec3(2.4, 0.8, 2.4) + 4.0);
	col = mix(col, col * vec3(0.92, 1.10, 0.80), 0.55 * smoothstep(0.55, 0.75, vnoise(p * 1.3 + 17.0)));
	return col * (1.0 - (0.10 + 0.38 * near) * deep);
}

vec3 sand_paint(vec3 col, vec3 p, float up, float near) {
	// Sand: wind ripples, speckles, and a darker wet band at the waterline.
	float rip = sin(p.x * 2.6 + p.z * 1.1 + vnoise(p * 0.8) * 4.0) * 0.5 + 0.5;
	col *= 1.0 + (rip - 0.5) * 0.07 * up * near;
	vec3 cell = floor(p * 9.0);
	float spk = hash3(cell);
	float dot_ = 1.0 - smoothstep(0.12, 0.2, length(fract(p * 9.0) - 0.5));
	col *= 1.0 - step(0.88, spk) * dot_ * 0.14 * near + step(0.97, spk) * dot_ * 0.14 * near;
	float wet = 1.0 - smoothstep(0.35, 0.95, p.y);
	col = mix(col, col * vec3(0.68, 0.72, 0.78), wet * 0.8);
	return col;
}

float joints(vec3 p, float near) {
	// Joints down the face, and blocks between them a shade lighter or darker.
	vec3 at = vec3(p.x * 0.42 + p.y * 0.06, p.y * 0.57, p.z * 0.42 - p.y * 0.06) + (vnoise(p * 0.45) - 0.5) * 0.9;
	at.xz += 0.37 * floor(at.y);
	float tone = 0.93 + 0.13 * hash3(floor(at) + 3.0);
	vec3 gapd = min(fract(at), 1.0 - fract(at)) / vec3(0.42, 0.57, 0.42);
	float joint = 1.0 - smoothstep(0.02, 0.07, min(gapd.y, min(gapd.x, gapd.z)));
	return tone * (1.0 - 0.20 * joint * near * smoothstep(0.40, 0.62, vnoise(p * 0.6 + 3.0)));
}

float relief(vec3 p) {
	// How far the face of a cliff stands out here, in metres. The same blocks as joints() draws, each a bit proud or shy of
	// the next and leaning its own way, with a groove between; some of them split again; and all of it rough.
	vec3 at = vec3(p.x * 0.42 + p.y * 0.06, p.y * 0.57, p.z * 0.42 - p.y * 0.06) + (vnoise(p * 0.45) - 0.5) * 0.9;
	at.xz += 0.37 * floor(at.y);
	vec3 cell = floor(at);
	vec3 f = at - cell;
	vec3 r = vec3(hash3(cell + 3.0), hash3(cell + 17.3), hash3(cell + 41.7));
	float h = dot(f - 0.5, (r - 0.5) * vec3(1.25, 1.0, 1.25)) + r.y * 0.16;
	vec3 gap = min(f, 1.0 - f) / vec3(0.42, 0.57, 0.42);
	h -= 0.10 * (1.0 - smoothstep(0.0, 0.10, min(gap.y, min(gap.x, gap.z))));
	if (r.x > 0.42) {
		vec3 a2 = at * vec3(2.0, 2.6, 2.0) + r * 5.0;
		vec3 c2 = floor(a2);
		vec3 f2 = a2 - c2;
		vec3 r2 = vec3(hash3(c2 + 5.1), hash3(c2 + 23.9), hash3(c2 + 57.2));
		h += dot(f2 - 0.5, (r2 - 0.5) * vec3(0.46, 0.34, 0.46)) + r2.y * 0.05;
		vec3 g2 = min(f2, 1.0 - f2) / vec3(0.84, 1.48, 0.84);
		h -= 0.035 * (1.0 - smoothstep(0.0, 0.05, min(g2.y, min(g2.x, g2.z))));
	}
	return h + vnoise(p * 1.05) * 0.22 + vnoise(p * 3.3 + 4.0) * 0.060 + vnoise(p * vec3(9.0, 12.0, 9.0)) * 0.016;
}

vec3 stone_paint(vec3 col, vec3 p, float up, float near, bool own) {
	// Stone: soft strata and cracks; tops catch moss-green light.
	float strata = sin(p.y * 3.2 + vnoise(p * 0.6) * 3.0) * 0.5 + 0.5;
	col *= 0.93 + strata * 0.1;
	if (!own) {
		col *= joints(p, near);
	}
	col = mix(col, col * vec3(0.86, 1.05, 0.8), smoothstep(0.7, 0.95, up) * smoothstep(0.45, 0.7, vnoise(p * 0.9)) * 0.7);
	if (own && near > 0.0) {
		// Close to: a bit of grain, and whatever's been growing on it.
		float speck = vnoise(p * 19.0);
		col *= 1.0 + near * 0.13 * (speck - 0.5);
		float old = smoothstep(0.60, 0.70, vnoise(p * 1.9 + 7.0)) * smoothstep(0.42, 0.60, vnoise(p * 9.0 + 3.0) * 0.7 + speck * 0.3);
		col = mix(col, vec3(0.74, 0.74, 0.56) * (0.55 + 0.6 * dot(col, vec3(0.33))), old * near * 0.38 * smoothstep(-0.2, 0.3, up));
	}
	return col;
}

vec3 leaf_paint(vec3 col, vec3 p, float up, float near) {
	// Leaves in clumps: sun on some, the next lot in their shade, and a yellower one here and there.
	float big = vnoise(p * vec3(0.9, 1.2, 0.9) + 5.0);
	col = mix(vec3(dot(col, vec3(0.30, 0.55, 0.15))), col, 1.20);
	// A wood a long way off is one dark thing on a light one, and you want to be able to tell.
	col *= mix(vec3(0.66, 0.90, 0.72), vec3(1.0), 0.35 + 0.65 * near);
	col = mix(col * vec3(0.80, 0.90, 0.94), col * vec3(1.07, 1.11, 0.92), smoothstep(0.30, 0.68, big));
	if (near <= 0.0) {
		return col;
	}
	float dab = vnoise(p * vec3(6.4, 9.0, 6.4));
	float fine = vnoise(p.zxy * 14.0 + 2.0);
	float leafy = dab * 0.65 + fine * 0.35;
	col *= 1.0 + near * (0.09 * smoothstep(0.52, 0.64, leafy) - 0.10 * smoothstep(0.46, 0.34, leafy));
	return mix(col, col * vec3(1.12, 1.05, 0.72), near * 0.6 * smoothstep(0.66, 0.74, fine) * up);
}

vec3 land_paint(vec3 rock, vec3 p, float up, float near, float k, inout float bare) {
	// The land past the greens. What it's made of goes by how steep it is and how high up.
	vec3 q = vec3(p.x, 0.0, p.z);
	float a = vnoise(q * 0.8);
	float b = vnoise(q * 3.2 + 4.0);
	float line = grass_line + (a - 0.5) * 0.45 + (b - 0.5) * 0.18;
	float lean = up + (vnoise(p * 0.7) - 0.5) * 0.17 + (b - 0.5) * 0.07;
	float worn = smoothstep(0.42, 0.58, trod + (b - 0.5) * 0.5);
	if (worn > 0.5 && p.y > 1.1) {
		vec3 col = mix(land_earth.rgb, land_sand.rgb, 0.45) * k;
		float peb = smoothstep(0.60, 0.72, vnoise(p * vec3(4.0, 2.0, 4.0)));
		col *= 0.95 + 0.12 * peb * near;
		return col * mix(0.82, 1.0, smoothstep(0.5, 0.75, worn));
	}
	if (lean > cling && p.y > line) {
		vec3 col = grass_paint(albedo2.rgb * k, p, max(up, 0.5), near);
		// A darker lip where it stops.
		float lip = min(smoothstep(cling, cling + 0.06, lean), smoothstep(0.0, 0.09, p.y - line));
		return col * mix(0.84, 1.0, lip);
	}
	if (p.y < line && lean > 0.62) {
		return sand_paint(land_sand.rgb * k, p, up, near) * mix(0.84, 1.0, smoothstep(0.0, 0.12, line - p.y));
	}
	if (lean > min(0.67, cling)) {
		// Bare earth, with stones in it, between the grass and the drop.
		float strata = sin(p.y * 7.5 + vnoise(p * 0.9) * 2.5) * 0.5 + 0.5;
		vec3 col = land_earth.rgb * k * (0.9 + strata * 0.14);
		float stone = smoothstep(0.62, 0.70, vnoise(p * vec3(1.6, 2.6, 1.6)));
		col = mix(col, rock * k * 1.08, stone * 0.8);
		return col * mix(0.74, 1.0, smoothstep(0.80, 0.74, lean));
	}
	// Cliff: broad beds of darker and lighter rock, and the sea's tidemark along the bottom.
	float bed = p.y * 0.36 + vnoise(p * vec3(0.10, 0.22, 0.10)) * 1.5;
	float f = fract(bed);
	float tone = mix(0.91, 1.04, smoothstep(0.05, 0.14, f) * (1.0 - smoothstep(0.58, 0.72, f)));
	tone *= joints(p, near);
	vec3 col = rock * k * tone;
	// Moss where the wet sits.
	col = mix(col, col * vec3(0.84, 1.04, 0.76), smoothstep(0.35, 0.6, up) * smoothstep(0.45, 0.7, vnoise(p * 0.9)) * 0.6);
	col = mix(col, land_earth.rgb * k, 0.22 * smoothstep(0.45, 0.70, vnoise(p * vec3(0.45, 0.12, 0.45) + 7.0)));
	bare = 1.0;
	if (near > 0.0) {
		// Whatever's been growing on it, and a bit of grain.
		float speck = vnoise(p * 17.0);
		col *= 1.0 + near * 0.12 * (speck - 0.5);
		float old = smoothstep(0.60, 0.70, vnoise(p * 1.7 + 7.0)) * smoothstep(0.42, 0.60, vnoise(p * 8.0 + 3.0) * 0.7 + speck * 0.3);
		col = mix(col, vec3(0.74, 0.74, 0.56) * (0.55 + 0.6 * dot(col, vec3(0.33))), old * near * (embers > 0.0 || snowy ? 0.05 : 0.22));
	}
	float tide = 1.0 - smoothstep(0.55, 1.0, p.y + (b - 0.5) * 0.5);
	return mix(col, col * vec3(0.50, 0.58, 0.55), tide * 0.85);
}

float cracks(vec3 p) {
	// Wandering lines, thick here and none at all over there. 1 in the middle of one.
	vec3 q = vec3(p.x, p.y * 0.5, p.z);
	float line = abs(vnoise(q * 0.46 + vnoise(q * 1.5) * 0.55) - 0.5);
	float some = smoothstep(0.44, 0.60, vnoise(q * 0.12 + 21.0));
	return clamp(1.0 - line / 0.075, 0.0, 1.0) * some;
}

vec3 painted(vec3 base, vec3 p, vec3 nrm, float dist, inout float hot, inout float bare) {
	// Fine detail fades out with distance so far isles stay clean, not noisy.
	float near = 1.0 - smoothstep(25.0, 70.0, dist);
	float gr = surf == 4 ? grain * 0.5 : grain;
	float n = gr > 0.0 ? vnoise(p * 0.35) * 0.65 + vnoise(p * vec3(2.2, 0.7, 2.2)) * 0.35 : 0.5;
	vec3 col = base * (1.0 - gr * 0.5 + gr * n);
	float up = clamp(nrm.y, 0.0, 1.0);
	if (surf == 1) {
		col = grass_paint(col, p, up, near);
	} else if (surf == 2 || surf == 9) {
		col = sand_paint(col, p, up, near);
	} else if (surf == 3) {
		col = stone_paint(col, p, up, near, carved == 1);
		bare = carved == 1 ? 0.0 : 0.8;
	} else if (surf == 6) {
		// A grassy lip with ragged drips over a bank of layered earth and stone.
		vec3 flat_p = vec3(p.x, 0.0, p.z);
		float line = grass_line + (vnoise(flat_p * 0.8) - 0.5) * 0.45 + (vnoise(flat_p * 3.2 + 4.0) - 0.5) * 0.18;
		line -= smoothstep(0.6, 0.82, vnoise(flat_p * 4.5 + 9.0)) * 0.3;
		if (p.y > line) {
			col = grass_paint(albedo2.rgb * (1.0 - gr * 0.5 + gr * n), p, max(up, 0.5), near);
			col *= 1.0 - (1.0 - smoothstep(0.0, 0.07, p.y - line)) * 0.12;
		} else {
			float strata = sin(p.y * 7.5 + vnoise(p * 0.9) * 2.5) * 0.5 + 0.5;
			col *= 0.9 + strata * 0.14;
			float stone = smoothstep(0.62, 0.7, vnoise(p * vec3(1.6, 2.6, 1.6)));
			col = mix(col, col * vec3(0.95, 0.97, 1.04) * 1.12, stone * 0.6);
			col *= mix(0.62, 1.0, smoothstep(0.0, 0.22, line - p.y));
		}
	} else if (surf == 8) {
		col = leaf_paint(col * 1.10, p, up, near);
	} else if (surf == 7) {
		col = land_paint(base, p, up, near, 1.0 - gr * 0.5 + gr * n, bare);
	} else if (surf == 10) {
		col = bark_paint(col, p, near);
	} else if (surf == 4) {
		// Wood: long grain streaks.
		vec3 an = abs(nrm);
		vec2 q = an.y > 0.6 ? (afloat ? p.zx : p.xz) : (an.x > an.z ? p.zy : p.xy);
		float g = vnoise(vec3(q.x * 0.8, q.y * 14.0, 0.0)) * 0.6 + vnoise(vec3(q.x * 2.5, q.y * 30.0, 3.0)) * 0.4;
		col *= 0.95 + smoothstep(0.3, 0.8, g) * 0.08 * near;
	}
	if (embers > 0.0 && (surf == 7 || surf == 6) && p.y > 1.3) {
		float c = cracks(p) * smoothstep(0.35, 0.7, up);
		// Scorched either side, and lit from underneath, on and off, like breathing.
		col *= 1.0 - 0.55 * smoothstep(0.0, 0.55, c);
		float glow = smoothstep(0.62, 0.82, c) * embers;
		float breath = 0.72 + 0.28 * sin(TIME * 1.1 + vnoise(p * 0.2) * 14.0);
		col = mix(col, mix(vec3(0.92, 0.20, 0.05), vec3(1.0, 0.66, 0.22), smoothstep(0.80, 0.96, c)), glow);
		hot = glow * breath * 1.7;
	}
	// Warm the tops, cool the undersides a touch.
	col *= mix(vec3(0.86, 0.9, 1.02), vec3(1.05, 1.02, 0.95), clamp(nrm.y * 0.5 + 0.5, 0.0, 1.0));
	return col;
}

// Lumps, of all sizes, no two in a line.
float domes(vec3 p) {
	vec3 i = floor(p - 0.5);
	float best = 0.0;
	for (int k = 0; k < 8; k++) {
		vec3 c = i + vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1));
		float h = hash3(c);
		vec3 at = c + 0.5 + (vec3(h, fract(h * 17.31), fract(h * 71.77)) - 0.5) * 0.62;
		float d = length(p - at) / mix(0.20, 0.50, fract(h * 37.7));
		best = max(best, 1.0 - d * d);
	}
	return max(best, 0.0);
}

// One laid over the next, like slates: how high up it this is, and x is how near its edge.
vec2 slated(vec2 q) {
	vec2 best = vec2(0.0);
	for (int k = 1; k >= 0; k--) {
		float row = floor(q.y) + float(k);
		vec2 at = vec2(fract(q.x + 0.5 * mod(row, 2.0)) - 0.5, q.y - row);
		float d = length(at * vec2(1.05, 0.82));
		if (d < 0.66) {
			best = vec2(smoothstep(0.66, 0.50, d), 0.5 - at.y * 0.5);
		}
	}
	return best;
}

vec2 round_it(vec3 p) {
	// Which one of them this is: round the body, and along it.
	return hide_upright ? vec2(atan(p.x - hide_mid.x, p.z - hide_mid.z) * 3.2, -p.y * 15.0) : vec2(atan(p.x - hide_mid.x, p.y - hide_mid.y) * 4.0, p.z * 17.0);
}

float stands_up(int what, vec3 p) {
	// How far a creature's hide stands out here. 8 warts, 9 fur, 11 feathers, 12 shell, 13 scales, 14 wet and smooth.
	if (what == 8) {
		return 0.0125 * domes(p * 10.0) + 0.0045 * domes(p * 24.0 + 7.0) + 0.0016 * vnoise(p * 70.0);
	}
	if (what == 9) {
		return 0.0065 * vnoise(vec3(p.x * 62.0, p.y * 20.0, p.z * 24.0)) + 0.0045 * vnoise(vec3(p.x * 130.0, p.y * 34.0, p.z * 46.0) + 5.0);
	}
	if (what == 11 || what == 13) {
		vec2 q = slated(round_it(p) * (what == 13 ? 1.45 : 1.0));
		return (what == 13 ? 0.0055 : 0.0085) * (q.y * 0.8 + q.x * 0.4);
	}
	if (what == 12) {
		return 0.0065 * vnoise(p * 9.0) + 0.0042 * domes(p * 21.0) - 0.0030 * domes(p * 34.0 + 3.0);
	}
	return 0.0060 * vnoise(p * 7.0) + 0.0012 * vnoise(p * 30.0);
}

vec3 hide_of(vec3 col, int what, vec3 p, float dist, out vec3 feel) {
	float near = 1.0 - smoothstep(9.0, 26.0, dist);
	float big = vnoise(p * 4.6 + 3.0);
	feel = vec3(0.0, 24.0, 0.0);
	if (what == 8) {
		// Blotches with a dark edge to them, a pale tip to every wart, and wet.
		float blot = big * 0.72 + vnoise(p * 11.0 + 9.0) * 0.28;
		col *= mix(vec3(1.0), vec3(0.66, 0.68, 0.74), smoothstep(0.50, 0.56, blot));
		col *= mix(1.0, 0.80, smoothstep(0.045, 0.0, abs(blot - 0.50)));
		col *= 1.0 + near * (0.30 * smoothstep(0.35, 0.9, domes(p * 10.0)) - 0.05);
		feel = vec3(0.60, 34.0, 0.35);
		return col;
	}
	if (what == 9) {
		float lie = vnoise(vec3(p.x * 62.0, p.y * 20.0, p.z * 24.0));
		float fine = vnoise(vec3(p.x * 130.0, p.y * 34.0, p.z * 46.0) + 5.0);
		feel = vec3(0.10 * lie, 14.0, 0.0);
		return col * (0.90 + 0.16 * big + near * (0.24 * (lie - 0.5) + 0.18 * (fine - 0.5)));
	}
	if (what == 11 || what == 13) {
		vec2 cell = round_it(p) * (what == 13 ? 1.45 : 1.0);
		vec2 q = slated(cell);
		float one = hash3(vec3(floor(cell), 4.0));
		if (what == 13) {
			feel = vec3(0.85 * (0.4 + 0.6 * q.x), 40.0, 0.0);
			return col * (0.92 + 0.12 * big) * mix(vec3(1.0), vec3(0.70 + 0.42 * q.y + 0.10 * one) * mix(0.78, 1.0, q.x), near);
		}
		feel = vec3(0.16, 18.0, 0.0);
		return col * (0.93 + 0.12 * big) * mix(1.0, (0.86 + 0.18 * q.y + 0.08 * one) * mix(0.80, 1.0, q.x), near);
	}
	if (what == 12) {
		// Freckled, chalky in the hollows, polished on top.
		float freck = smoothstep(0.62, 0.70, vnoise(p * 30.0 + 11.0) * 0.6 + big * 0.4);
		col = mix(col, col * vec3(1.32, 1.24, 1.12) + 0.03, freck * 0.55 * near);
		col *= 0.86 + 0.24 * vnoise(p * 9.0);
		feel = vec3(0.70, 46.0, 0.0);
		return col;
	}
	col *= mix(vec3(0.86, 0.88, 0.92), vec3(1.05), smoothstep(0.36, 0.60, big * 0.7 + vnoise(p * 13.0) * 0.3));
	feel = vec3(0.75, 40.0, 0.2);
	return col;
}

vec3 worn_by(vec3 col, int what, float dist, out vec3 feel) {
	// What it's made of, close to. Drawn where it was sewn, not where it's got to since.
	float near = 1.0 - smoothstep(5.0, 13.0, dist);
	// feel: how much it shines, how tightly, and whether there's blood in it.
	feel = vec3(0.0, 24.0, 0.0);
	float big = vnoise(rest * 7.0 + 3.0);
	if (what == 0) {
		feel = vec3(0.10, 10.0, 1.0);
		return col * mix(vec3(1.0), mix(vec3(0.97, 0.93, 0.92), vec3(1.03, 1.02, 1.00), vnoise(rest * 26.0)), near);
	}
	if (what == 1) {
		// Combed, more or less.
		float lockn = vnoise(vec3(rest.x * 62.0, rest.y * 8.0, rest.z * 62.0));
		float fine = vnoise(vec3(rest.x * 190.0, rest.y * 15.0, rest.z * 190.0));
		feel.xy = vec2(0.42 * (0.35 + 0.65 * lockn), 20.0);
		return col * (0.90 + 0.10 * big + near * (0.26 * (lockn - 0.5) + 0.20 * (fine - 0.5)));
	}
	if (what == 2 || what == 3) {
		// Woven, one way and the other; and it's been washed.
		float f = what == 2 ? 520.0 : 760.0;
		vec3 q = rest * f;
		float weave = sin(q.y + q.x * 0.5) * sin(q.x + q.z - q.y * 0.5);
		float fade = near * (1.0 - smoothstep(1.2, 3.0, dist));
		float slub = vnoise(vec3(rest.x * 11.0, rest.y * 46.0, rest.z * 11.0));
		return col * (0.93 + 0.13 * big + near * 0.10 * (slub - 0.5) + fade * (what == 2 ? 0.050 : 0.030) * weave);
	}
	if (what == 4) {
		float scuff = vnoise(rest * vec3(34.0, 21.0, 34.0));
		float grainy = vnoise(rest * 120.0);
		feel.xy = vec2(0.26 * smoothstep(0.30, 0.75, 1.0 - scuff), 26.0);
		return col * (0.88 + 0.16 * big + near * (0.20 * (scuff - 0.5) + 0.12 * (grainy - 0.5)));
	}
	if (what == 5) {
		feel.xy = vec2(1.0, 60.0);
		return col * (0.84 + 0.22 * vnoise(rest * 20.0));
	}
	if (what == 6) {
		float reed = sin(atan(rest.x, rest.z) * 90.0) * sin(rest.y * 700.0);
		return col * (0.92 + 0.12 * big + near * 0.12 * reed);
	}
	if (what == 7) {
		float tuft = vnoise(vec3(rest.x * 58.0, rest.y * 22.0, rest.z * 58.0));
		return col * (0.80 + 0.40 * tuft * mix(0.6, 1.0, near));
	}
	return col;
}

#ifdef MEADOW
void fragment() {
	sheen = 0.0;
	tight = 24.0;
	flesh = 0.0;
	// The ground's own paint at the root, sunnier towards the tip.
	float n = vnoise(world_pos * 0.35) * 0.65 + vnoise(world_pos * vec3(2.2, 0.7, 2.2)) * 0.35;
	vec3 col = grass_paint(albedo2.rgb * (1.0 - grain * 0.5 + grain * n), world_pos, 1.0, 1.0);
	col *= mix(vec3(0.86, 0.9, 1.02), vec3(1.05, 1.02, 0.95), 0.96);
	col *= mix(0.77, 1.07, rise);
	col = mix(col, tip.rgb, rise * rise * (0.34 + 0.40 * wave));
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
#else
void fragment() {
	// The sun looks through a box, not a lens, so this leaves shadows whole.
	if (can_fade && PROJECTION_MATRIX[3][3] < 0.5 && occluding(world_pos, INV_VIEW_MATRIX[3].xyz, FRAGCOORD.xy, surface == 7 ? normalize(world_nrm).y : -9.0)) {
		discard;
	}
	float dist = length(world_pos - INV_VIEW_MATRIX[3].xyz);
	vec3 base = tinted ? tint : albedo.rgb;
	float shine = 0.0;
	int which = clamp(int(COLOR.r * 15.9375), 0, 15);
	if (use_pal) {
		vec4 slot = pal[which];
		if (slot.a < 0.5) {
			discard;
		}
		base = slot.rgb * COLOR.b * 2.0;
		shine = max(slot.a - 1.0, 0.0);
	}
	float lit_up = 0.0;
	float bare = 0.0;
	vec3 col = painted(base, own_pos, normalize(own_nrm), dist, lit_up, bare);
	// Close to, bare rock's got some shape to it. It's all done with which way the light thinks it's facing.
	float shape = bare * (1.0 - smoothstep(16.0, 48.0, dist));
	if (shape > 0.0) {
		vec3 n0 = normalize(world_nrm);
		vec3 t1 = normalize(abs(n0.y) < 0.9 ? cross(vec3(0.0, 1.0, 0.0), n0) : cross(vec3(1.0, 0.0, 0.0), n0));
		vec3 t2 = cross(n0, t1);
		float step_ = max(dist * 0.0022, 0.010);
		float stands = relief(world_pos);
		vec3 lean = (t1 * (relief(world_pos + t1 * step_) - stands) + t2 * (relief(world_pos + t2 * step_) - stands)) / step_;
		// Never so much that an edge turns to noise.
		lean *= min(1.0, 1.05 / max(length(lean), 1e-4)) * shape;
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n0 - lean), 0.0)).xyz);
		// And the bottom of a groove doesn't see much sky.
		col *= mix(1.0, 0.80 + 0.20 * smoothstep(-0.05, 0.16, stands), shape * 0.8);
	}
	if (use_pal && which == birch_slot) {
		// White paper, with dashes across it, and black where it's split.
		float seen = 1.0 - smoothstep(14.0, 40.0, dist);
		float dash = smoothstep(0.66, 0.71, vnoise(vec3(world_pos.x * 3.2, world_pos.y * 10.5, world_pos.z * 3.2)));
		float fine = smoothstep(0.68, 0.74, vnoise(vec3(world_pos.x * 6.5 + 7.0, world_pos.y * 27.0, world_pos.z * 6.5)));
		float scar = smoothstep(0.735, 0.775, vnoise(world_pos * vec3(1.5, 2.1, 1.5) + 31.0));
		col *= 0.93 + 0.10 * vnoise(world_pos * vec3(1.2, 3.4, 1.2) + 3.0);
		col = mix(col, vec3(0.30, 0.27, 0.27), max(max(dash * 0.80, fine * 0.45) * (0.35 + 0.65 * seen), scar * 0.88));
	}
	if (surf == 10 || (use_pal && which == bark_slot)) {
		float seen = 1.0 - smoothstep(12.0, 32.0, dist);
		if (surf != 10) {
			col = bark_paint(col, world_pos, 1.0 - smoothstep(8.0, 40.0, dist));
		}
		if (seen > 0.0) {
			vec3 n0 = normalize(world_nrm);
			vec3 t1 = normalize(cross(abs(n0.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0), n0));
			vec3 t2 = cross(n0, t1);
			float e = max(dist * 0.0022, 0.012);
			float h = bark(world_pos);
			vec3 lean = (t1 * (bark(world_pos + t1 * e) - h) + t2 * (bark(world_pos + t2 * e) - h)) / e;
			lean *= min(1.0, 0.95 / max(length(lean), 1e-4)) * seen;
			NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n0 - lean), 0.0)).xyz);
		}
	}
	if (surf == 9) {
		float seen = 1.0 - smoothstep(10.0, 34.0, dist);
		if (seen > 0.0) {
			// One side of each is steeper than the other, and it's smooth in places.
			float along = combed(world_pos.xz);
			float w = fract(along);
			float up_ = smoothstep(0.0, 0.66, w) * (1.0 - smoothstep(0.66, 1.0, w));
			float here = 0.25 + 0.75 * smoothstep(0.34, 0.58, vnoise(vec3(world_pos.xz * 0.13 + 20.0, 1.0)));
			float h = up_ * up_ * here;
			// Which way that runs over the ground, from how it runs over the screen.
			vec2 ax = dFdx(world_pos.xz);
			vec2 ay = dFdy(world_pos.xz);
			float area = ax.x * ay.y - ax.y * ay.x;
			vec2 over = vec2(dFdx(along), dFdy(along));
			vec2 lean = vec2(over.x * ay.y - over.y * ax.y, over.y * ax.x - over.x * ay.x) / (abs(area) < 1e-9 ? 1e-9 : area);
			lean *= min(1.0, 7.0 / max(length(lean), 1e-4));
			lean *= (w < 0.66 ? 1.5 : -2.9) * sqrt(max(h, 0.0)) * 0.115 * seen;
			NORMAL = normalize((VIEW_MATRIX * vec4(normalize(world_nrm - vec3(lean.x, 0.0, lean.y)), 0.0)).xyz);
			// What's fine and dark gathers in the bottoms.
			col *= mix(vec3(1.0), mix(vec3(0.80, 0.82, 0.86), vec3(1.07, 1.06, 1.03), h), seen);
		}
	}
	if (surf == 5) {
		col = cloth(albedo.rgb, UV);
	}
	sheen = 0.0;
	tight = 24.0;
	flesh = 0.0;
	if ((frosty == 1 && which < 3) || (frosty == 2 && which == 15)) {
		float close = 1.0 - smoothstep(14.0, 40.0, dist);
		if (which > 1) {
			// Snow that's been lying: a comb of wind, a hollow or two, and the odd glint.
			float lie = vnoise(world_pos * vec3(0.45, 0.9, 0.45) + 9.0) * 0.6 + vnoise(world_pos * vec3(1.7, 2.6, 1.7)) * 0.4;
			// (All of that's for close to. A long way off it's just white.)
			col *= mix(vec3(1.0), mix(vec3(0.77, 0.85, 0.95), vec3(0.925, 0.93, 0.94), smoothstep(0.30, 0.62, lie)), 1.0 - 0.75 * smoothstep(30.0, 90.0, dist));
			vec3 q = world_pos * 8.0;
			float r = hash3(floor(q));
			col += vec3(0.30) * step(0.95, r) * (1.0 - smoothstep(0.05, 0.16, length(fract(q) - 0.5))) * close * (0.5 + 0.5 * sin(TIME * 2.2 + r * 900.0));
		} else {
			col = ice_paint(col, world_pos, world_nrm, (world_pos - INV_VIEW_MATRIX[3].xyz) / max(dist, 0.01), close);
			sheen = 0.42;
			tight = 34.0;
		}
	}
	if (cast) {
		vec3 feel;
		int what = stuff[which];
		if (what >= 8 && what <= 14) {
			vec3 p = rest / hide_long;
			col = hide_of(col, what, p, dist, feel);
			float shown = 1.0 - smoothstep(8.0, 24.0, dist);
			if (shown > 0.0) {
				// Lean the light by how the hide goes up and down across the screen.
				vec3 sx = dFdx(VERTEX);
				vec3 sy = dFdy(VERTEX);
				float h = stands_up(what, p);
				vec2 over = vec2(stands_up(what, p + dFdx(rest) / hide_long), stands_up(what, p + dFdy(rest) / hide_long)) - h;
				// (However much bigger than it was made it is.)
				over *= length(sx) / max(length(dFdx(rest)), 1e-6) * hide_long * shown;
				vec3 r1 = cross(sy, NORMAL);
				vec3 r2 = cross(NORMAL, sx);
				float det = dot(sx, r1);
				vec3 lean = sign(det) * (over.x * r1 + over.y * r2) / max(abs(det), 1e-9);
				lean *= min(1.0, 1.1 / max(length(lean), 1e-4));
				NORMAL = normalize(NORMAL - lean);
			}
		} else {
			col = worn_by(col, what, dist, feel);
		}
		sheen = feel.x;
		tight = feel.y;
		flesh = feel.z;
	}
	if (has_face && abs(UV.x) < 1.0) {
		float wet = 0.0;
		col = face_paint(col, UV, TIME, lit_up, wet);
		sheen = mix(sheen, 0.55, wet);
		tight = mix(tight, 70.0, wet);
		flesh *= 1.0 - wet;
	}
	// Where new land runs in under an old beach it was baked in the dark. Down there it isn't.
	float shade = surf == 7 ? max(COLOR.g, 0.85 * (1.0 - smoothstep(1.4, 2.3, world_pos.y))) : COLOR.g;
	if (has_face && use_pal && which == 0 && shed.x + shed.y > 0.0 && abs(UV.x) + abs(UV.y) < 0.4) {
		shade = max(shade, no_shadow(UV));
	}
	ALBEDO = tinted ? col : col * mix(vec3(0.34, 0.31, 0.46), vec3(1.0), shade);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	// A faint one tints it all over. A strong one, when it's been hit, goes round the edges, so you can still see what it is.
	float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.5);
	float struck = flash.a * mix(1.0, 0.24 + 1.15 * edge, smoothstep(0.24, 0.62, flash.a));
	EMISSION = emission_color.rgb * emission_color.a + flash.rgb * struck + ALBEDO * (lit_up + shine);
	if (sea_light > 0.0) {
		EMISSION += ALBEDO * vec3(0.86, 1.0, 0.94) * sea_net(world_pos, world_nrm.y) * sea_light;
	}
}
#endif

void light() {
	float ndl = dot(NORMAL, LIGHT);
	if (!LIGHT_IS_DIRECTIONAL) {
		// Lamps and fires: soft falloff, no flat fill across their whole range.
		DIFFUSE_LIGHT += smoothstep(-0.2, 0.4, ndl) * ATTENUATION * LIGHT_COLOR / PI;
	} else {
		// A crisp painted terminator with a soft half-tone band, shadows tinted cool.
		float lit = smoothstep(-0.02, 0.08, ndl) * 0.7 + smoothstep(0.35, 0.55, ndl) * 0.3;
		lit *= mix(0.0, 1.0, smoothstep(0.3, 0.6, ATTENUATION));
		vec3 band = mix(shade_tint.rgb, vec3(1.08, 1.04, 0.98), lit);
		// The edge of a shadow on skin is warm, because there's somebody in there.
		band += flesh * vec3(0.30, 0.07, 0.03) * lit * (1.0 - lit) * 4.0 * 0.55;
		DIFFUSE_LIGHT += band * LIGHT_COLOR / PI;
		// Back rim of light on silhouettes so characters pop off the background.
		float rim = smoothstep(0.6, 0.85, 1.0 - dot(NORMAL, VIEW)) * smoothstep(-0.2, 0.3, ndl) * rim_strength;
		DIFFUSE_LIGHT += vec3(rim) * LIGHT_COLOR / PI;
		if (sheen > 0.0) {
			float glint = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), tight);
			glint = smoothstep(0.18, 0.62, glint) * 0.75 + glint * 0.25;
			DIFFUSE_LIGHT += (vec3(0.30) + ALBEDO) / max(ALBEDO + 0.18, vec3(0.18)) * glint * sheen * 0.55 * smoothstep(0.3, 0.6, ATTENUATION) * LIGHT_COLOR / PI;
		}
		if (surf == 8) {
			// And through leaves, greener.
			DIFFUSE_LIGHT += smoothstep(0.05, -0.65, ndl) * mix(0.35, 1.0, ATTENUATION) * 0.30 * vec3(0.92, 1.0, 0.52) * LIGHT_COLOR / PI;
		}
		if (surf == 5) {
			// Sun through the cloth: the shaded side of a sail glows warm.
			DIFFUSE_LIGHT += smoothstep(0.0, -0.5, ndl) * 0.45 * vec3(1.0, 0.95, 0.85) * LIGHT_COLOR / PI;
		}
	}
}
