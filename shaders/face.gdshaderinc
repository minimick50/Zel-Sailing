// Faces are painted by the shader on to a sculpted head, in metres from between the eyes (UV).
// The sculpt has the brow, the sockets, the lids and the lips on it already (tools/blender/figure.py);
// this puts the eyes in, and lets them blink and glance, and the mouth talk.
uniform bool has_face = false;
// Eye: distance from the nose line, height, half width, half height.
uniform vec4 eye_shape = vec4(0.0615, -0.002, 0.0300, 0.0195);
uniform vec4 iris_color : source_color = vec4(0.25, 0.5, 0.55, 1.0);
uniform vec4 line_color : source_color = vec4(0.13, 0.07, 0.06, 1.0);
uniform vec4 brow_color : source_color = vec4(0.2, 0.12, 0.08, 1.0);
// Brow: height above the eye, tilt (+ is stern), half thickness, half length.
uniform vec4 brow_shape = vec4(0.0370, 0.0, 0.0058, 0.0310);
// Mouth: height, half width, smile, lip fullness.
uniform vec4 mouth_shape = vec4(-0.1083, 0.0290, 0.25, 0.2);
uniform vec4 lip_color : source_color = vec4(0.72, 0.34, 0.30, 1.0);
uniform vec4 blush_color : source_color = vec4(0.90, 0.40, 0.30, 0.35);
// How far the top lid hangs (0 wide awake, 1 shut) and its slant (+ is angry).
uniform vec2 lid = vec2(0.12, 0.0);
uniform float lashes = 0.0;
// 1 draws the eyes as happy closed arcs.
uniform float squint = 0.0;
uniform float age = 0.0;
uniform float freckles = 0.0;
uniform float stubble = 0.0;
uniform float talk = 0.0;
uniform float face_seed = 0.0;
uniform vec2 look = vec2(0.0);
uniform float eye_glow = 0.0;
// What this one's not wearing that the sculpt was: a patch, a beard. They left their shadows behind.
uniform vec2 shed = vec2(0.0);

float no_shadow(vec2 q) {
	vec2 p = vec2(abs(q.x), q.y);
	float eye = 1.0 - smoothstep(0.052, 0.090, length((p - vec2(eye_shape.x, eye_shape.y)) * vec2(0.85, 1.0)));
	float strap = 1.0 - smoothstep(0.012, 0.034, abs(p.y - eye_shape.y - (p.x - eye_shape.x) * 0.2));
	float jaw = smoothstep(-0.026, -0.056, q.y - 0.55 * max(p.x - 0.055, 0.0));
	return max(shed.x * max(eye, strap * step(eye_shape.x, p.x)), shed.y * jaw) * 0.86;
}

float face_h(float n) {
	return fract(sin(n * 78.233) * 43758.5453);
}

float face_line(float d, float aa) {
	return 1.0 - smoothstep(-aa, aa, d);
}

vec3 face_paint(vec3 skin, vec2 q, float t, out float glow, out float wet) {
	glow = 0.0;
	wet = 0.0;
	float aa = clamp(max(fwidth(q.x), fwidth(q.y)), 0.0002, 0.012) * 0.75;
	vec3 col = skin;
	vec2 p = vec2(abs(q.x), q.y);
	float side = sign(q.x);
	float w = eye_shape.z;
	float h = eye_shape.w;
	// Blood near the surface: cheeks, nose, chin. Less of it round the eyes.
	float ck = length((p - vec2(eye_shape.x * 1.28, -0.048)) / vec2(0.038, 0.027));
	float ns = length((q - vec2(0.0, -0.054)) / vec2(0.026, 0.020));
	float cn = length((q - vec2(0.0, -0.158)) / vec2(0.030, 0.018));
	col = mix(col, blush_color.rgb, blush_color.a * (0.85 * exp(-ck * ck * 1.3) + 0.55 * exp(-ns * ns * 1.5) + 0.25 * exp(-cn * cn * 1.5)));
	float hollow = length((p - vec2(eye_shape.x - 0.004, eye_shape.y + 0.004)) / vec2(0.044, 0.030));
	col *= mix(vec3(1.0), vec3(0.86, 0.79, 0.80), exp(-hollow * hollow * 1.1) * (0.55 + 0.45 * age));
	if (stubble > 0.0) {
		float jaw = smoothstep(-0.052, -0.080, q.y + p.x * 0.15) * smoothstep(0.0, 0.020, length((q - vec2(0.0, -0.108)) / vec2(1.5, 0.9)) - 0.016);
		jaw = max(jaw, smoothstep(0.012, 0.0, abs(q.y + 0.088) - 0.006) * smoothstep(0.040, 0.028, p.x));
		vec2 c = floor(q * 520.0);
		float tick = step(0.55, face_h(c.x * 1.7 + c.y * 9.1)) * smoothstep(0.0016, 0.0006, aa);
		col = mix(col, col * vec3(0.70, 0.68, 0.72), jaw * stubble * (0.62 + 0.38 * tick));
	}
	if (freckles > 0.0) {
		vec2 c = floor(q * 118.0);
		vec2 o = vec2(face_h(c.x + c.y * 13.0), face_h(c.x * 7.0 + c.y)) - 0.5;
		float spot = length(fract(q * 118.0) - 0.5 - o * 0.5) - 0.12 - 0.14 * face_h(c.x * 5.3 + c.y);
		float zone = exp(-ck * ck * 0.8) + exp(-ns * ns * 0.8);
		col = mix(col, col * vec3(0.80, 0.62, 0.50), face_line(spot, aa * 118.0) * step(0.42, face_h(c.x * 3.1 + c.y * 5.7)) * clamp(zone, 0.0, 1.0) * freckles * 0.85);
	}
	if (age > 0.0) {
		// Crow's feet. He laughs, or he's been looking into the wind.
		vec2 c = p - vec2(eye_shape.x + w * 1.10, eye_shape.y);
		for (int i = -1; i <= 1; i++) {
			float d = abs(c.y - float(i) * 0.0062 - c.x * float(i) * 0.45) - 0.0007;
			col = mix(col, col * vec3(0.74, 0.62, 0.60), face_line(max(d, abs(c.x - 0.009) - 0.008), aa) * age * 0.75);
		}
	}
	// Mouth: colour on the lips, a dark line between them, and an inside when it opens.
	vec2 m = q - vec2(0.0, mouth_shape.x);
	float mw = max(mouth_shape.y, 0.0);
	if (mw > 0.0) {
		float u = clamp(m.x / mw, -1.15, 1.15);
		float mid = mouth_shape.z * mw * 0.62 * (u * u - 0.30);
		float dome = sqrt(max(1.0 - u * u, 0.0));
		float gape = talk * (0.30 + 0.70 * abs(sin(t * 9.0 + 2.0 * sin(t * 3.7)))) * 0.0185 * dome;
		float full = mouth_shape.w;
		float bow = 0.0011 * cos(u * 8.0) * step(abs(u), 0.42);
		float up = mid + (0.0062 + 0.0026 * full) * pow(dome, 0.8) + bow;
		float dn = mid - gape - (0.0078 + 0.0034 * full) * pow(dome, 0.7);
		float lip = face_line(max(max(m.y - up, dn - m.y), abs(m.x) - mw * 0.98), aa * 1.6 + 0.0004);
		col = mix(col, lip_color.rgb, lip * lip_color.a * clamp(0.26 + 0.66 * full, 0.0, 0.95));
		wet = lip * 0.22 * smoothstep(0.0, 0.5, full);
		float inside = max(max(m.y - mid, mid - gape - m.y), abs(m.x) - mw);
		vec3 deep = mix(vec3(0.30, 0.07, 0.08), vec3(0.74, 0.32, 0.31), smoothstep(mid - gape * 0.50, mid - gape, m.y));
		deep = mix(deep, vec3(0.95, 0.93, 0.87), step(mid - gape * 0.34, m.y));
		col = mix(col, deep, face_line(inside, aa) * step(0.0012, gape));
		float th = 0.00165 * (1.0 - 0.55 * u * u);
		float stroke = max(abs(m.y - mid) - th, abs(m.x) - mw);
		vec2 corner = vec2(abs(m.x) - mw * 0.99, m.y - mouth_shape.z * mw * 0.62 * 0.70);
		stroke = min(stroke, length(corner / vec2(1.35, 1.0)) - 0.0019);
		col = mix(col, mix(line_color.rgb, skin * vec3(0.45, 0.25, 0.24), 0.45), face_line(stroke, aa) * 0.90);
	}
	// Eyes.
	vec2 e = p - eye_shape.xy;
	float u = e.x / w;
	float beat = t * 0.29 + face_seed * 7.13;
	float cyc = fract(beat);
	float twice = step(0.7, face_h(floor(beat) + face_seed));
	float blink = 1.0 - smoothstep(0.012, 0.03, abs(cyc - 0.5));
	blink = max(blink, twice * (1.0 - smoothstep(0.012, 0.03, abs(cyc - 0.57))));
	// An almond: highest a bit in from the middle, lowest a bit out from it, and the outer corner up a touch.
	float tilt = u * h * (0.10 - 0.16 * age);
	float uu = clamp(u + 0.10 * (1.0 - u * u), -1.0, 1.0);
	float ul = clamp(u - 0.14 * (1.0 - u * u), -1.0, 1.0);
	float arch = h * pow(max(1.0 - uu * uu, 0.0), 0.62) + tilt;
	float bot = -h * 0.74 * pow(max(1.0 - ul * ul, 0.0), 0.70) + tilt;
	float top = min(arch, h * (1.0 - lid.x * 1.75) + (e.x + w * 0.2) * lid.y + tilt);
	top = mix(max(top, bot), bot + 0.0012, blink);
	float in_x = abs(e.x) - w;
	if (squint > 0.5) {
		float arc = h * 0.55 * (1.0 - u * u) - h * 0.30;
		float d = max(abs(e.y - arc) - 0.0030 * (1.0 - 0.45 * abs(u)), abs(e.x) - w * 1.02);
		col = mix(col, line_color.rgb, face_line(d, aa));
	} else {
		float open = max(max(e.y - top, bot - e.y), in_x);
		float k = floor(t * 0.63 + face_seed * 3.0);
		float f = smoothstep(0.86, 0.94, fract(t * 0.63 + face_seed * 3.0));
		vec2 g0 = vec2(face_h(k + face_seed), face_h(k * 1.7 + 4.0)) - 0.5;
		vec2 g1 = vec2(face_h(k + 1.0 + face_seed), face_h((k + 1.0) * 1.7 + 4.0)) - 0.5;
		vec2 gaze = clamp(look + mix(g0, g1, f) * vec2(0.55, 0.3), vec2(-1.0), vec2(1.0));
		vec2 ic = vec2(gaze.x * side * w * 0.26 - w * 0.03, gaze.y * h * 0.20 + h * 0.07);
		float big = h * 0.90;
		vec2 iv = (e - ic) / big;
		float ir = length(iv);
		float ia = aa / big;
		// The white isn't. It's in the shade of the lid, and pinker in the corners.
		vec3 white = mix(vec3(0.93, 0.91, 0.87), vec3(0.86, 0.66, 0.60), smoothstep(0.62, 1.0, abs(u)) * 0.7);
		float spoke = 0.5 + 0.5 * sin(atan(iv.y, iv.x) * 19.0 + 3.0 * sin(atan(iv.y, iv.x) * 5.0));
		vec3 iris = iris_color.rgb * mix(0.62, 1.42, smoothstep(0.65, -0.75, iv.y));
		iris = mix(iris, iris_color.rgb * 1.75 + 0.05, (1.0 - smoothstep(0.42, 0.72, ir)) * 0.45);
		iris *= 0.86 + 0.26 * spoke * smoothstep(0.35, 0.6, ir);
		iris = mix(iris, iris_color.rgb * 0.20, smoothstep(0.76, 1.0, ir));
		vec3 ball = mix(white, iris, 1.0 - smoothstep(1.0 - ia, 1.0 + ia, ir));
		ball = mix(ball, vec3(0.030, 0.020, 0.030), 1.0 - smoothstep(0.43 - ia, 0.43 + ia, ir));
		ball *= mix(vec3(0.50, 0.44, 0.50), vec3(1.0), smoothstep(-h * 0.02, h * 0.62, top - e.y));
		// One window, in the same place in both eyes, and a little of the sea underneath.
		vec2 r = vec2(e.x * side, e.y) - vec2(ic.x * side, ic.y);
		ball = mix(ball, vec3(1.0), face_line(length(r - vec2(-big * 0.34, big * 0.36)) - big * 0.20, aa));
		ball += iris_color.rgb * 0.45 * (1.0 - smoothstep(0.0, 0.30, abs(length(iv - vec2(0.0, 0.12)) - 0.68))) * smoothstep(-0.15, -0.70, iv.y) * step(ir, 0.98);
		float a_in = face_line(open, aa);
		col = mix(col, ball, a_in);
		glow = a_in * (0.10 + eye_glow);
		wet = max(wet, a_in);
		// The lashes make a line along the top, thicker towards the outside.
		float th = (0.0019 + 0.0013 * smoothstep(-w, w, e.x) + 0.0008 * lashes) * smoothstep(1.06, 0.86, abs(u));
		float lash = max(max(e.y - top - th, top - e.y - 0.0004), in_x - 0.0006);
		if (lashes > 0.0) {
			vec2 wv = e - vec2(w * 0.90, mix(tilt, bot, blink) + h * 0.10);
			float wing = max(abs(wv.y - wv.x * 0.62) - 0.0021 * (1.0 - wv.x / 0.0105), max(-wv.x, wv.x - 0.0105));
			lash = min(lash, wing + (1.0 - min(lashes, 1.0)) * 0.004);
		}
		float under = max(max(bot - e.y - 0.0010, e.y - bot), in_x);
		col = mix(col, mix(skin * vec3(0.72, 0.52, 0.50), line_color.rgb, 0.25), face_line(under, aa) * 0.85);
		col = mix(col, line_color.rgb, face_line(lash, aa));
	}
	// Brows: thick at the nose end, gone by the other, and made of hairs.
	vec2 b = e - vec2(w * 0.10, brow_shape.x - blink * 0.002);
	float bu = clamp(b.x / brow_shape.w, -1.0, 1.0);
	float by = brow_shape.y * b.x + 0.0058 * (1.0 - bu * bu) - 0.0035 * smoothstep(0.2, 1.0, bu);
	float bt = brow_shape.z * (1.0 - 0.72 * smoothstep(-0.25, 1.0, bu)) * smoothstep(-1.05, -0.72, bu);
	float hairs = sin((b.x * 0.82 - (b.y - by) * 0.95) * 1500.0 + 4.0 * sin(b.x * 260.0));
	bt *= 1.0 + 0.16 * hairs * smoothstep(0.0012, 0.0004, aa);
	float brow = max(abs(b.y - by) - bt, abs(b.x) - brow_shape.w);
	col = mix(col, brow_color.rgb * (1.0 + 0.16 * hairs * smoothstep(0.0012, 0.0004, aa)), face_line(brow, aa + 0.0004) * step(0.0003, brow_shape.z) * 0.94);
	return col;
}
