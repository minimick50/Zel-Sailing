shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/wave.gdshaderinc"
#include "res://shaders/skyglow.gdshaderinc"

global uniform float sea_time;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;
// r = how shallow, g = closeness to a beach. Covers shore_box metres round the origin.
uniform sampler2D shore_tex : repeat_disable, filter_linear;
uniform float shore_box = 900.0;
uniform vec4 deep : source_color = vec4(0.03, 0.18, 0.28, 1.0);
uniform vec4 crest : source_color = vec4(0.09, 0.42, 0.46, 1.0);
uniform vec4 foam : source_color = vec4(0.9, 0.93, 0.9, 1.0);
uniform vec4 sky : source_color = vec4(0.75, 0.82, 0.86, 1.0);
uniform vec4 sky_top : source_color = vec4(0.13, 0.42, 0.86, 1.0);
uniform vec4 shallow : source_color = vec4(0.2, 0.72, 0.7, 1.0);
uniform vec4 sun_col : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform vec3 sun_dir = vec3(0.4, 0.7, 0.3);
// xy = where the wind blows, zw = an offset that keeps the pattern still under
// the camera while the wind turns.
uniform vec4 wind = vec4(1.0, 0.0, 0.0, 0.0);
uniform float haze_d = 0.0045;
uniform float rain = 0.0;
// Lamps mirrored in the water: xyz = place, w = strength.
uniform vec4 lamps[8];
uniform vec3 lamp_cols[8];
uniform int lamp_count = 0;

varying vec3 wpos;
// Height, slope along x, slope along z, storm strength.
varying vec4 swell;

void vertex() {
	float t = sea_time;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// The far rim is one long triangle from here to the horizon, so lay it flat.
	float rim = 1.0 - smoothstep(420.0, 460.0, max(abs(VERTEX.x), abs(VERTEX.z)));
	float h = wave_h(w.xz, t);
	float e = 0.8;
	swell = vec4(h, (wave_h(w.xz + vec2(e, 0.0), t) - wave_h(w.xz - vec2(e, 0.0), t)) / (2.0 * e),
		(wave_h(w.xz + vec2(0.0, e), t) - wave_h(w.xz - vec2(0.0, e), t)) / (2.0 * e), squall_f(w.xz)) * rim;
	w.y += h * rim;
	VERTEX.y += h * rim;
	wpos = w;
}

vec2 drop_rings(vec2 p, float t) {
	// Rings opening where raindrops land. Returns a slope.
	vec2 c = floor(p);
	vec2 f = fract(p) - 0.5;
	vec3 r = fract(vec3(c.xyx) * vec3(0.1031, 0.1030, 0.0973));
	r += dot(r, r.yxz + 33.33);
	r = fract((r.xxy + r.yzz) * r.zyx);
	float age = fract(t * 1.35 + r.z);
	float jump = floor(t * 1.35 + r.z);
	vec2 at = (fract(r.xy + jump * vec2(0.37, 0.73)) - 0.5) * 0.4;
	vec2 d = f - at;
	float l = length(d);
	float ring = 1.0 - smoothstep(0.0, 0.05, abs(l - age * 0.30));
	return d / max(l, 0.01) * ring * (1.0 - age) * (1.0 - age);
}

void fragment() {
	if (whirl_hole(wpos.xz)) {
		discard;
	}
	float t = sea_time;
	vec3 to_cam = CAMERA_POSITION_WORLD - wpos;
	float dist = length(to_cam);
	vec3 v = to_cam / dist;
	float near = 1.0 - smoothstep(30.0, 150.0, dist);
	float sf = swell.w;
	float h = swell.x / (1.0 + sf * 2.2);
	vec2 p = wpos.xz;
	// x runs down the wind, y across it.
	vec2 w = vec2(dot(p, wind.xy), dot(p, vec2(-wind.y, wind.x))) + wind.zw;

	vec2 chop_uv = w * vec2(0.026, 0.0125) - vec2(t * 0.032, t * 0.003);
	vec4 chop = texture(noise_tex, chop_uv);
	vec4 ripple = texture(noise_tex, w * vec2(0.085, 0.05) + vec2(-t * 0.055, t * 0.012));
	vec4 fine = texture(noise_tex, w * vec2(0.27, 0.15) + vec2(-t * 0.09, -t * 0.03));
	vec4 patches = texture(noise_tex, w * vec2(0.0052, 0.0083) - vec2(t * 0.002, 0.0));

	vec2 slope = swell.yz;
	vec2 fuzz = (chop.rg - 0.5) * 0.20 + (ripple.rg - 0.5) * 0.17 * (0.35 + near * 0.65);
	float wet = 0.0;
	if (rain > 0.02 && dist < 46.0) {
		float k = rain * (1.0 - smoothstep(18.0, 46.0, dist));
		vec2 dr = drop_rings(p * 1.5, t) + drop_rings(p * 2.3 + 7.7, t * 1.2 + 0.4);
		fuzz += dr * 0.55 * k;
		wet = clamp(length(dr), 0.0, 1.0) * k;
	}
	fuzz *= 1.0 + sf * 0.6;
	vec3 n = normalize(vec3(-slope.x - fuzz.x, 1.0, -slope.y - fuzz.y));
	float fres = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0);

	// Painted planes: the sides of the swells fall into three flat tones with ragged edges.
	float lift = h * 0.62 - dot(slope, sun_dir.xz) * 1.5 + (chop.r - 0.5) * 0.85 + (ripple.g - 0.5) * 0.22 * near;
	float soft = 0.035 + dist * 0.0022;
	lift += (fine.r - 0.5) * 0.20 * near;
	float tone = smoothstep(-0.16 - soft, -0.16 + soft, lift) * 0.42 + smoothstep(0.34 - soft, 0.34 + soft, lift) * 0.58;
	vec3 col = mix(deep.rgb, crest.rgb, tone * 0.72 + smoothstep(-0.7, 0.8, h) * 0.22);

	// Shallows fan out from each shore, with light netted over the sand.
	vec2 shore = texture(shore_tex, p / shore_box + 0.5).rg;
	float shoal = shore.r * shore.r;
	vec3 lagoon = mix(shallow.rgb, shallow.rgb * 1.18 + 0.03, tone);
	col = mix(col, lagoon, smoothstep(0.02, 0.75, shoal) * 0.9);
	float net = texture(noise_tex, p * 0.075 + fuzz * 0.12 + vec2(t * 0.008, 0.0)).b * texture(noise_tex, p * 0.061 - fuzz * 0.12 - vec2(0.0, t * 0.009)).b;
	col += sun_col.rgb * shallow.rgb * smoothstep(0.62, 0.86, net) * smoothstep(0.15, 0.7, shoal) * near * 0.35;

	// The water mirrors more sky the flatter you look across it.
	vec3 mirror = mix(sky.rgb, sky_top.rgb, clamp(0.35 + (n.z * v.z + n.x * v.x) * 1.6, 0.0, 0.8));
	col = mix(col, mirror, fres * 0.55);

	// Foam streaks combed out along the wind, gathered in patches.
	float cover = 0.04 + 0.20 * smoothstep(0.40, 0.95, patches.g) + sf * 0.14;
	vec2 bend = w + vec2(0.0, (patches.r - 0.5) * 2.6);
	// The ripples fray their edges; left alone, up close, they look ruled.
	vec2 frayed = bend + vec2((fine.g - 0.5) * 2.2, (ripple.g - 0.5) * 1.15 + (fine.r - 0.5) * 0.55) * near;
	float comb = texture(noise_tex, frayed * vec2(0.024, 0.062) - vec2(t * 0.012, 0.0)).a;
	float comb_far = texture(noise_tex, bend * vec2(0.0085, 0.0175) - vec2(t * 0.004, 0.0)).a;
	comb = mix(comb, comb_far, smoothstep(35.0, 95.0, dist));
	float suds = texture(noise_tex, w * vec2(0.23, 0.42) - vec2(t * 0.03, 0.0)).b;
	float strand = clamp((comb - 1.0 + cover) / cover, 0.0, 1.0);
	strand = clamp(strand - smoothstep(0.62, 0.22, suds) * 0.75 * near, 0.0, 1.0);
	float streak = smoothstep(0.05, 0.55, strand) * smoothstep(0.34, 0.66, mix(0.62, fine.g, near * 0.8) * 0.6 + ripple.r * 0.4);
	float white = streak * 0.46 * (1.0 - shoal) * (1.0 - smoothstep(120.0, 330.0, dist));

	// Whitecaps break on the tallest crests and trail lace down the wind.
	float top_ = smoothstep(0.30, 0.78, h + (patches.r - 0.5) * 0.35 + sf * 0.25);
	float lip = smoothstep(0.80, 0.90, chop.r) * top_;
	float tail = smoothstep(0.62, 0.95, texture(noise_tex, chop_uv - vec2(0.030, 0.0)).r) * top_;
	float lace = texture(noise_tex, w * vec2(0.10, 0.19) - vec2(t * 0.02, 0.0)).b;
	float threads = texture(noise_tex, bend * vec2(0.060, 0.17) - vec2(t * 0.028, 0.0)).a;
	float froth = threads * 0.62 + fine.g * 0.38;
	float spread = max(smoothstep(0.74, 0.98, chop.r) * top_ * 0.78, tail * 0.42);
	float caps = smoothstep(1.0 - spread, 1.07 - spread, froth) * (0.65 + lip * 0.35);
	white = max(white, caps);

	// Surf rolls up the beach in broken lines.
	// shore.g holds how far off the beach is, from 3 m up it (1) to 15 m out (0).
	float off = (1.0 - shore.g) * 18.0 - 3.0;
	float s = clamp(1.0 - off / 15.0, 0.0, 1.0);
	if (off < 4.0) {
		// Lace along the waterline, washing in and out.
		float swash = sin(t * 0.8 + (p.x - p.y) * 0.16) * 0.40 + (texture(noise_tex, p * 0.022).r - 0.5) * 1.6;
		float hem = smoothstep(-1.5, -0.4, off + swash) * (1.0 - smoothstep(-0.2, 2.2, off + swash));
		float thread = texture(noise_tex, p * 0.070 + vec2(t * 0.008, -t * 0.006)).b * 0.7 + texture(noise_tex, p * 0.032 - t * 0.004).g * 0.3;
		vec4 bits = texture(noise_tex, p * 0.21 + fuzz * 0.2 - vec2(t * 0.012, -t * 0.009));
		thread += ((bits.b * 0.65 + bits.r * 0.35) - 0.56) * 0.62 * near;
		white = max(white, smoothstep(1.0 - hem * 0.62, 1.09 - hem * 0.62, thread) * 0.76);
	}
	if (s > 0.02) {
		float roll = fract(s * 3.1 - t * 0.11 + (patches.r - 0.5) * 0.5 + (chop.r - 0.5) * 0.35);
		float front = smoothstep(0.62, 0.90, roll) * (1.0 - smoothstep(0.93, 1.0, roll));
		float surf = smoothstep(1.0 - front * 0.60, 1.08 - front * 0.60, lace * 0.56 + suds * 0.24 + ripple.g * 0.2) * smoothstep(0.18, 0.80, s);
		// Up close a sheet of foam is mostly holes.
		float holes = smoothstep(0.40, 0.56, texture(noise_tex, p * 0.115 + fuzz * 0.25 - vec2(t * 0.010, t * 0.006)).b * 0.6 + fine.r * 0.4);
		white = max(white, surf * mix(1.0, 0.06 + 0.72 * holes, near) * 0.86);
	}
	col = mix(col, foam.rgb, white);
	col += foam.rgb * wet * 0.16;

	// Sun or moon broken up on the ripples, sharp rather than smeared.
	vec3 ns = normalize(n + vec3(fine.r - 0.5, 0.0, fine.g - 0.5) * 0.22 * (0.25 + near * 0.75));
	vec3 r = reflect(-v, ns);
	float spec = max(dot(r, sun_dir), 0.0);
	float glint = smoothstep(0.976, 0.990, spec) * smoothstep(0.40, 0.62, fine.b * 0.4 + ripple.r * 0.6);
	// At your feet it's a scatter of sparks, not a sheet.
	float close = 1.0 - smoothstep(8.0, 40.0, dist);
	// Further off the sparks are bigger, and there's more of them, and by the time it's the horizon it can be a sheet.
	float sparks = mix(fine.r, texture(noise_tex, w * vec2(0.62, 0.40) + vec2(t * 0.11, -t * 0.07)).b, smoothstep(0.0, 0.5, close));
	float scatter = 1.0 - smoothstep(45.0, 170.0, dist);
	glint *= mix(1.0, smoothstep(0.58 + 0.02 * close, 0.68 + 0.02 * close, sparks), scatter * 0.94);
	col += sun_col.rgb * (glint * 1.5 + pow(spec, 40.0) * mix(0.22, 0.12, close)) * (1.0 - rain * 0.8);

	// Lamps ashore and afloat wobble down the water toward you.
	for (int i = 0; i < lamp_count; i++) {
		vec3 to_l = lamps[i].xyz - wpos;
		float dl = dot(to_l, to_l);
		vec3 lr = reflect(-v, ns);
		float g = max(dot(lr, to_l * inversesqrt(dl)), 0.0);
		float bar = smoothstep(0.955, 0.995, g) * (0.3 + smoothstep(0.35, 0.7, fine.b * 0.5 + ripple.r * 0.5));
		col += lamp_cols[i] * lamps[i].w * (bar * 60.0 / (60.0 + dl * 0.06) * 0.8 + 1.4 / (3.0 + dl * 0.35));
	}

	col = mix(col, col * vec3(0.55, 0.62, 0.68), sf * 0.55);
	float fog = 1.0 - exp(-dist * haze_d);
	ALBEDO = mix(col, haze_col(-v), fog);
}
