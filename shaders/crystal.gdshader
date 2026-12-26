shader_type spatial;
render_mode unshaded, shadows_disabled;

// Crystals with a light in them. Every face is its own, you can see a bit of a way in, and the stone they're stuck in is stone.
uniform vec4 tint : source_color = vec4(0.35, 0.95, 0.90, 1.0);
uniform vec4 stone : source_color = vec4(0.30, 0.26, 0.38, 1.0);
uniform float power = 1.0;

varying vec3 wpos;
varying vec3 wnrm;
varying float tall;
varying vec3 paint;
varying float beat;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	paint = COLOR.rgb;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tall = VERTEX.y;
	vec3 at = MODEL_MATRIX[3].xyz;
	beat = 0.92 + 0.08 * sin(TIME * (0.7 + 0.5 * fract(at.x * 0.37)) + at.z);
}

void fragment() {
	vec3 look = normalize(wpos - CAMERA_POSITION_WORLD);
	vec3 n = normalize(cross(dFdx(wpos), dFdy(wpos)));
	n *= dot(n, look) > 0.0 ? -1.0 : 1.0;
	float soft = paint.g;
	if (int(paint.r * 15.9375) == 1) {
		// The stone, with what's coming off them on it.
		float lit = 0.35 + 0.65 * max(dot(wnrm, normalize(vec3(0.3, 1.0, 0.2))), 0.0);
		ALBEDO = stone.rgb * lit * soft * 0.55 + tint.rgb * 0.16 * power * soft;
	} else {
		float facing = abs(dot(n, look));
		float rim = pow(1.0 - facing, 2.2);
		float face = 0.5 + 0.5 * dot(n, normalize(vec3(0.45, 0.72, 0.38)));
		// What's inside, a hand's breadth down, and further down again.
		vec3 bent = normalize(look - n * 0.55);
		float near = vnoise((wpos + bent * 0.16) * vec3(5.0, 2.2, 5.0));
		float deep = vnoise((wpos + bent * 0.45) * vec3(3.1, 1.3, 3.1) + 7.0);
		float vein = smoothstep(0.075, 0.0, abs(near - 0.5)) * 0.55;
		float heart = smoothstep(0.35, 0.85, deep) * exp(-max(tall, 0.0) * 0.9);
		float body = mix(0.16, 0.74, face * face) * mix(0.75, 1.0, soft);
		vec3 c = tint.rgb * body;
		c = mix(c, tint.rgb * vec3(0.45, 0.40, 0.75), (1.0 - face) * 0.45);
		c += tint.rgb * (heart * 0.75 + vein * 0.45) * beat;
		c += mix(tint.rgb, vec3(1.0), 0.55) * rim * 0.55;
		c += vec3(1.0) * pow(max(dot(reflect(look, n), normalize(vec3(-0.35, 0.85, 0.40))), 0.0), 26.0) * 0.8;
		ALBEDO = c * power;
	}
}
